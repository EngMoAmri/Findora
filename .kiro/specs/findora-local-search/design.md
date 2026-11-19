# Design Document: Findora Local Search

## Overview

Findora is a native Flutter desktop MVP for Windows, macOS, and Linux. It lets a user select one to 100 readable local folders or mounted-drive roots, builds a session-only index from file-system metadata, and finds matching files by case-insensitive contiguous name/path matching or ordered-character fuzzy matching on names. The MVP deliberately excludes content reads, persistent indexes, cloud locations, accounts, and post-run background rescans.

The design uses Riverpod as the single state-management solution. A dedicated long-lived Dart worker isolate owns the in-memory index and performs all directory enumeration, metadata extraction, matching, ranking, and pagination preparation. The UI isolate only renders immutable state, schedules debounced work, and performs picker, clipboard, and native file-action calls.

### Key Decisions

| Decision | Rationale |
| --- | --- |
| One long-lived index/search worker isolate | Keeps both required workloads off the UI isolate and avoids retransferring up to 100,000 records for each search. The UI and worker exchange only sendable DTO maps, lists, strings, numbers, and ports. |
| One canonical index partition per selected root | Supports atomic root replacement after successful reindexing, safe removal of a location, and retention of prior records under a denied branch. |
| Deterministic relevance order, then pages of 100 | Page 1 is the ordered top 100, while every match remains reachable through pages as the requirements require. |
| Native picker and OS process adapters behind interfaces | Keeps platform details out of providers and presents actionable errors without reading file contents. |
| No automatic filesystem watching or persistence | Preserves the stated MVP boundary and ensures a new session always begins with no records. |

### Research Findings

- Flutter supports native Windows, macOS, and Linux desktop applications and desktop plugins ([Flutter desktop support](https://docs.flutter.dev/platform-integration/desktop)).
- [`file_selector`](https://pub.dev/packages/file_selector) provides native directory selection on the three target desktop platforms. Its macOS documentation also identifies the user-selected-file entitlement required for sandboxed apps.
- Dart isolates have isolated memory. `Isolate.run` requires inputs, results, and errors to be transferable, so protocol DTOs must not contain `File`, `Directory`, sockets, controllers, or Flutter objects ([Dart isolate API](https://api.flutter.dev/flutter/dart-isolate/Isolate/run.html)).
- Riverpod separates asynchronous state from widgets and exposes loading and failure state for rendering ([flutter_riverpod](https://pub.dev/packages/flutter_riverpod)). Its cancellation guidance supports debouncing work after typing stops ([Riverpod debounce guidance](https://riverpod.dev/docs/how_to/cancel)).
- `ListView.builder` provides builder-based creation for long lists, and Flutter’s `Shortcuts`/`Actions` framework maps desktop keyboard intents to focused controls ([long-list guidance](https://docs.flutter.dev/cookbook/lists/long-lists), [Actions and Shortcuts](https://flutter.dev/docs/development/ui/advanced/actions_and_shortcuts)).
- [`kiri_check`](https://pub.dev/packages/kiri_check) integrates property-based tests with `package:test` and supports generated data and stateful tests.

Content was rephrased for compliance with licensing restrictions.

## Architecture

```mermaid
flowchart LR
  U[User] --> UI[Flutter UI isolate]
  UI --> RP[Riverpod AppController]
  RP -->|IndexCommand / SearchCommand| WP[Worker protocol port]
  WP --> W[Long-lived index/search worker isolate]
  W -->|Progress / Completed / Failed / SearchCompleted| RP
  UI --> LS[LocationService]
  LS --> FP[file_selector]
  LS --> DS[disks_desktop]
  UI --> FA[FileActionService]
  FA --> OS[Native OS picker, file manager, opener, clipboard]
  W --> FS[Local file-system metadata]
```

The `ProviderScope` owns exactly one `AppController` `NotifierProvider`. It owns the worker lifecycle, keeps generation and request identifiers, and exposes one immutable `FindoraState`. Stateless UI widgets watch focused selectors of that state. Platform services are injected as providers, allowing unit tests to substitute fakes.

The worker starts after application initialization and is stopped when the provider scope is disposed. It owns `Map<String, RootIndexPartition>` keyed by normalized selected-root path. It never persists records. A new application launch creates a new empty worker partition map and an empty `FindoraState.fileRecordCount`.

A selected-root removal cancels the active run, removes the requested root plus any separately selected roots nested within it, removes their partitions and any matching records from overlapping partitions, increments `indexGeneration`, and invalidates all late events. This enforces exclusion of the removed path and every descendant even when selected roots overlap.

### Isolation Protocol and Lifecycle

The UI starts one worker isolate with a bootstrap `SendPort`; the worker responds with its command port. Commands and events are versioned maps with primitive, collection, and string values only.

| Message | Sent by | Required fields | Effect |
| --- | --- | --- | --- |
| `startIndex` | UI | `runId`, `roots`, `priorRecordsByRoot` | Rebuilds each root partition, emits progress and access failures, then returns an atomic replacement snapshot. |
| `cancelIndex` | UI | `runId` | Marks that run cancelled. The worker checks this token between entries and folders and emits `indexCancelled`; it does not publish a replacement snapshot. |
| `removeRoot` | UI | `rootPath`, `generation` | Deletes the partition for the removed root, every separately selected nested-root partition, and every record contained by that root before acknowledging the new generation. |
| `search` | UI | `requestId`, `indexGeneration`, `query` | Evaluates a valid nonempty query against the worker’s current partitions and returns ordered matches, complete count, timing, and page metadata. |
| `shutdown` | UI | none | Closes ports and terminates the worker cleanly. |
| `indexProgress` | worker | `runId`, `completedRoots`, `totalRoots`, `entriesExamined`, `recordsCreated` | Updates active progress only when `runId` is current. |
| `indexCompleted` | worker | `runId`, `partitions`, `accessFailures`, `elapsedMs` | Applies the snapshot only when the run is current and not cancelled. |
| `searchCompleted` | worker | `requestId`, `indexGeneration`, `orderedResults`, `totalCount`, `elapsedMs` | Applies results only when both identifiers remain current. |
| `operationFailed` | worker | operation identifier, error kind, affected path | Produces a visible, non-destructive error state. |

An index request increments `activeIndexRunId`, changes status to `running`, clears only the current-run progress and failure list, and leaves the displayed results usable until accepted results are superseded. A reindex cancels the preceding active run before dispatching the newest run. A cancellation is cooperative because synchronous directory iteration cannot be preempted at an individual system call. The `runId` guard makes a late event harmless.

A search request captures the current `indexGeneration` after an accepted index, root removal, or selected-root addition. Each query change increments `latestSearchRequestId`, cancels the pending debounce timer, and invalidates any earlier response. After exactly 250 milliseconds with no newer text-change event, a nonempty query of at most 256 Unicode code points dispatches one `search` command. Empty and oversized queries dispatch no worker search: they clear results, set the appropriate warning when oversized, and retain the index. A returned result is rendered only if its `requestId` equals `latestSearchRequestId` and its `indexGeneration` equals the current index generation. This gives latest-query-wins behavior even when an isolate cannot interrupt an already executing query.

## Components and Interfaces

### Application and State Components

| Component | Responsibility | Public interface |
| --- | --- | --- |
| `AppController` Riverpod notifier | Single application state owner; coordinates worker, debounce, selection, pages, and errors | `selectLocations()`, `removeLocation(root)`, `reindex()`, `setQuery(text)`, `selectPage(page)`, `selectResult(id)`, `invokeFileAction(action, result)` |
| `IndexSearchWorker` | Session-only root partitions, metadata traversal, search, sorting, and page calculation | Protocol commands/events above; no Flutter imports or mutable state shared with UI |
| `LocationService` | Lists currently available mounted roots and invokes native directory selection | `Future<LocationChoice?> chooseLocation()` and `Future<List<MountedRoot>> listMountedRoots()` |
| `FileActionService` | Opens a file, reveals its parent directory, and copies its absolute path | `Future<ActionResult> open(FileRecord)`, `reveal(FileRecord)`, `copyPath(FileRecord)` |
| `SearchMatcher` | Pure case-folded substring/fuzzy matching and relevance-key construction | `SearchMatch? match(FileRecord, normalizedQuery)` |
| `PathPolicy` | Normalizes paths and decides descendant membership without string-prefix mistakes | `normalizeRoot(path)`, `isWithin(candidate, root)` |
| `ResultsView` | Compact virtualized table, selection, context menu, and page controls | Receives `ResultsPageViewModel`, callbacks, focus node |

`FindoraState` is immutable and includes: selected locations; current query; `IndexState` (status, run id, completed/total roots, entries examined, records created, elapsed milliseconds, failures); `SearchState` (request id, elapsed milliseconds, complete count, warning/error); the ordered result list and current page index; and a selected-result identifier. It intentionally does not duplicate mutable worker index partitions.

### Directory Selection

The header’s location control opens a compact chooser containing two explicit sources: **Choose folder** opens `file_selector.getDirectoryPath()`, and **Mounted drives** lists currently available mountpoints supplied by `disks_desktop`. Choosing one root normalizes it through `PathPolicy`, verifies it exists and can enumerate metadata, rejects duplicates, and adds it only if the selected-root count remains from 1 through 100. A cancelled picker leaves state unchanged. An inaccessible candidate leaves all earlier choices unchanged and creates an error that includes the attempted path.

`PathPolicy` uses `package:path` with the host context for absolute conversion, normalization, basename, dirname, extension, and separator rules. It does not infer containment by raw text prefix: it calculates a relative path and treats the candidate as within the root only when that relative path is neither absolute nor begins with `..`. This prevents removal or access-failure preservation for sibling paths such as `/data/a` and `/data/archive`.

### Indexing Service

For each selected root, the worker enumerates using `dart:io` directory APIs recursively with links not followed. For every entity it first observes, it increments `entriesExamined`. It skips directories after scheduling their readable descendants and produces one candidate only for readable regular files. Metadata is obtained from file-system stat calls only: path, filename, extension, display file type, directory, byte length, and last-modified time. The worker never invokes a content-reading API.

The worker records `FileSystemException` or permission-denied failures with the failing normalized path. It skips that file or folder branch and continues remaining readable branches. On a root rebuild, it first retains the previous partition records located inside every denied path; then it merges those retained records with the newly scanned readable records, deduplicated by normalized absolute path. Thus a denied root retains its previous partition and a denied descendant retains only its previous branch, while readable siblings refresh. With no access failures, the completed root partition exactly replaces the old partition. During initial indexing a denied path has no earlier records to retain.

### Search and Results

The worker validates query length by Unicode code points, then case-folds the query and every compared name/path using the same locale-independent comparison policy. It evaluates each indexed `FileRecord` once and deduplicates by absolute path. A record matches when its folded filename contains the folded query, its folded directory path contains it, or every query character appears in its folded filename in increasing order. The pure matcher returns the class and a deterministic key.

The worker orders results by: filename prefix substring, other filename substring, directory-path substring, then fuzzy-only match; followed by fewer skipped characters for fuzzy matches; then folded filename, folded directory path, and absolute path. This order is part of the query result and is never recomputed in the UI. It produces all matching records and calculates `pageCount = ceil(totalCount / 100)`. Page one is the top 100 ordered results, not a search-result cap. Every later result belongs to exactly one contiguous page. The UI renders only `orderedResults.skip(page * 100).take(100)` for the selected page.

### Native File Actions

`FileActionService` validates that a result still has an absolute path, then delegates to platform-specific process invocations without a shell:

| Platform | Open file | Reveal containing folder |
| --- | --- | --- |
| Windows | `explorer.exe` with the file path | `explorer.exe` requesting selection of the file |
| macOS | `open` with the file path | `open -R` with the file path |
| Linux | `xdg-open` with the file path | `xdg-open` with the parent directory path |

The service uses argument lists, not constructed shell strings, so spaces and special characters remain one path argument. Clipboard writes use Flutter’s `Clipboard.setData`. A nonzero process exit, launch exception, missing executable, or clipboard exception returns `ActionResult.failure(action, absolutePath, message)`. The controller presents the action and path in a non-modal error while leaving results and selection intact.

### Compact Desktop UI and Keyboard Interaction

The desktop window has a single compact header: exactly one search input, one location-selection button, and one reindex button. A nearby status line contains index status and the most recently completed elapsed indexing milliseconds. The central area is a fixed-header table with Filename, Type, Directory, Size, and Modified columns. `ListView.builder` creates rows only around the visible viewport, with a cache extent limited to an immediate scroll buffer. A footer shows indexed-location completion progress while running, access-failure paths until the next run begins, search count/time, and page controls.

The root `Shortcuts` and `Actions` map Control+F to focus the sole search field, Control+O to location selection, and Control+R to reindexing all selected roots. The results focus region maps ArrowDown and ArrowUp to bounded selection changes in the current page, keeping the selected row visible; Enter invokes open for the selected result. Escape in the focused search input replaces its contents with the empty query. Double-click invokes open. Right-click selects the target row and shows an anchored action menu with Open, Reveal, and Copy path.

## Data Models

### FileRecord

`FileRecord` is an immutable, sendable value object. It is created only in the worker and serialized in protocol events as a JSON-like map.

| Field | Type | Constraints and source |
| --- | --- | --- |
| `id` | `String` | Stable for the active session: normalized absolute path. |
| `rootPath` | `String` | Normalized absolute selected-root path that owns the record. |
| `absolutePath` | `String` | Normalized absolute regular-file path. |
| `name` | `String` | Basename of `absolutePath`; never empty for a regular file. |
| `extension` | `String` | Host-path extension without leading dot; empty when absent. |
| `fileType` | `String` | Presentation label derived from extension, or `File` when absent; not content-derived MIME detection. |
| `directoryPath` | `String` | Normalized parent directory of `absolutePath`. |
| `sizeBytes` | `int` | Nonnegative metadata byte length at indexing time. |
| `modifiedAt` | `DateTime` / epoch milliseconds in DTO | Last-modified time available from metadata at indexing time. |

`RootIndexPartition` contains `rootPath` and `Map<String, FileRecord> recordsByAbsolutePath`. `AccessFailure` contains `path`, a display-safe error message, and the index run identifier. `SearchResult` wraps a `FileRecord` with match classification and sort key; it does not cause the filesystem to be read again. `ResultsPageViewModel` contains zero-based page index, page count, complete count, and at most 100 ordered `SearchResult` values.

All display formatting occurs in the UI from `sizeBytes` and `modifiedAt`, using the locale captured at application launch. Stored values remain raw to preserve stable sorting and avoid locale-dependent index data.


## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system-essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

Generated property testing applies to Findora’s pure, input-variable logic: path containment, location/index state transitions, recursive traversal over fake file systems, matching, pagination, and keyboard-selection reducers. It does not replace widget, native-plugin, process-launch, isolate-placement, or performance integration tests.

### Redundancy review

This property reflection consolidates the prework findings to avoid duplicate coverage. Valid and invalid location additions form one admission-state property. Recursive enumeration, record construction, and the no-content-read rule form one traversal property. Denied-entry continuation and preservation of prior denied-branch records form one reconciliation property. Page construction and selected-page presentation form one pagination property. Arrow navigation in both directions forms one bounded-state-machine property. The remaining properties each validate a distinct invariant.

### Property 1: Location admission preserves valid selections

For any normalized existing selected-root set and any candidate batch, confirming accessible, unique candidate roots within the one-through-100 limit retains each admitted root exactly once; confirming an inaccessible, duplicate, or over-limit candidate leaves all existing selected roots unchanged and reports the rejected path.

**Validates: Requirements 1.1, 1.2**

### Property 2: Root removal and containment respect path boundaries

For any selected root and any indexed records under that root, under its descendants, or in similarly named sibling paths, removing the root excludes exactly records contained by the host-compatible path policy and never excludes a sibling merely sharing a text prefix.

**Validates: Requirements 1.3, 9.3**

### Property 3: Metadata traversal is complete, unique, and content-free

For any generated readable directory tree, indexing produces exactly one FileRecord for every readable regular file and no other entry; every produced record preserves its available metadata-derived path, name, size, and modified time; and traversal never invokes a file-content read.

**Validates: Requirements 2.1, 2.3, 2.7**

### Property 4: Denied paths do not block readable siblings or erase prior denied branches

For any generated root tree, prior root partition, and set of denied files or folders, indexing omits denied entries, continues indexing every readable path outside a denied branch, refreshes those readable paths, and retains precisely the prior records within denied branches.

**Validates: Requirements 2.2, 4.4**

### Property 5: A successful root snapshot replaces its predecessor

For any existing root partition and any completed replacement snapshot without access failures, accepting the run leaves the root partition containing all and only the replacement snapshot records.

**Validates: Requirements 2.4**

### Property 6: Current-run progress and failures have bounded, correct lifetime

For any valid sequence of index progress, completion, failure, cancellation, and subsequent-run-start events, state displays only current-run progress with completed roots between zero and total roots, retains every current-run inaccessible path through completion, and clears that failure list only when the next run starts.

**Validates: Requirements 4.1, 4.3**

### Property 7: Debounce and request generations publish only the newest eligible search

For any sequence of query changes, fake-clock advances, index-generation changes, and out-of-order worker completions, every query that remains unchanged for 250 milliseconds dispatches exactly one evaluation when nonempty and within 256 code points, and UI state accepts only the response matching its latest request and current index generation.

**Validates: Requirements 5.1**

### Property 8: Search returns exactly the required unique matches

For any indexed FileRecord collection and any query containing from one through 256 Unicode code points, search returns each and only each record whose case-folded filename or directory path has the query as a contiguous substring or whose filename contains the query characters in order; no absolute path occurs more than once.

**Validates: Requirements 5.2**

### Property 9: Oversized queries preserve the index

For any in-memory index and any Search_Query longer than 256 Unicode code points, processing the query produces zero results and a warning while preserving all indexed FileRecords unchanged.

**Validates: Requirements 5.4**

### Property 10: Completed ordered results partition into an exhaustive selected page

For any ordered completed-search result collection and any valid selected page, completion records the full result count and nonnegative elapsed time, and pagination partitions the collection into disjoint ordered pages of at most 100 results such that the displayed page contains all and only its assigned results.

**Validates: Requirements 5.5, 6.1, 6.5**

### Property 11: Failed file actions preserve displayed results

For any displayed result set, selected result, supported file action, and action failure, the resulting UI state identifies the failed action and its absolute path while preserving the result set and selection.

**Validates: Requirements 7.6**

### Property 12: Keyboard navigation is bounded and reversible within a page

For any nonempty current Results_Page, valid initial selection, and sequence of ArrowDown and ArrowUp intents, the selected index remains within page bounds, moves by one only when a corresponding adjacent result exists, and an immediately reversed successful move restores the prior selection.

**Validates: Requirements 8.6, 8.7**

## Error Handling

| Situation | Handling and retained state |
| --- | --- |
| Picker cancellation | No error. Selected roots, index, query, and results remain unchanged. |
| Inaccessible selected root | Do not add it. Preserve earlier roots and show a path-specific location error. |
| Duplicate or over-limit root selection | Do not modify selection. Explain duplicate or the maximum of 100 roots. |
| Root removed during indexing | Cancel the active run; remove the requested root, separately selected descendant roots, their partitions, and matching records in overlapping partitions; increment the index generation; and ignore all late events from the cancelled run. |
| Unreadable file or directory | Worker captures the normalized inaccessible path, skips the item or branch, continues siblings, preserves prior records under denied branches, and reports failures until the next run starts. |
| Index worker failure or exit | Display an indexing failure with affected path when known, retain last accepted index/results, dispose the failed ports, and allow explicit reindexing to start a replacement worker. |
| Invalid empty query | Clear search results and count without invoking the worker. Retain index and status. |
| Query over 256 code points | Clear search results, display the limit warning, cancel the pending debounce, and retain index records. |
| Stale/cancelled worker event | Silently discard when run/request/generation identifiers no longer match. It cannot overwrite current UI state. |
| Search worker failure | Display a non-destructive search error and retain the last accepted results until a new valid query produces a replacement. |
| Native open, reveal, or clipboard failure | Show action, absolute path, and safe system message. Retain displayed results and selection. |
| File no longer exists after indexing | Treat attempted open/reveal as an action failure. Do not silently delete its indexed result; a future reindex reconciles it. |
| Unsupported or unavailable system opener | Return a platform-action failure naming the attempted command/action and path. |

Errors are user-visible text only and must not expose stack traces. Internal diagnostics may record exception type and operation identifier without file contents. All paths are treated as data and passed as argument values, never concatenated into a shell command.

## Testing Strategy

### Test Layers

| Layer | Scope | Requirements covered |
| --- | --- | --- |
| Unit tests | `PathPolicy`, `SearchMatcher`, ranking keys, `FileRecord` conversion, root reconciliation, pagination, debounce/reducer state, and platform command construction with fakes | Core state and error cases across Requirements 1–9 |
| Property tests | The 12 properties above against pure logic and fake filesystem/platform services | Requirements cited by each property |
| Widget tests | Header composition, status/footer presentation, result columns, page controls, focus, shortcuts, context menu, double-click, and copy/open dispatch with fake services | 1.4, 4.2, 5.3, 6.2–6.3, 7.1–7.2, 7.5, 8.1–8.5, 8.8–8.9, 9.4 |
| Isolate/protocol integration tests | Spawn the real worker isolate with fake filesystem adapters; assert sendable DTO serialization, run/request/generation filtering, cancellation, and worker identity instrumentation | 2.1–2.7, 3.1–3.2, 4.1–4.4, 5.1–5.5 |
| Performance integration tests | Controlled 100,000-record corpus and representative recursive fixture, with warm-up and documented test hardware | 3.3 and 5.6 |
| Desktop smoke/manual tests | Windows, macOS, and Linux builds; native directory selection, mounted roots, open/reveal behavior, clipboard, permissions, and non-browser desktop runtime | 7.3–7.4, 9.1–9.2 |

### Property-Based Tests

Use `kiri_check` with `package:test`, configured for a minimum of 100 trials per property. Generators must include mixed case, Unicode code points, whitespace, extensions/no extensions, deep and wide synthetic directory trees, denied subtrees, root/sibling prefix collisions, zero/99/100/101 location boundaries, result counts around 0/1/99/100/101, and out-of-order protocol events. Use fakes for file system, clock, worker transport, platform processes, and clipboard so properties never touch users’ actual files or applications.

Implement exactly one property test per numbered design property. Each test carries a comment in this format:

`Feature: findora-local-search, Property N: <property title>`

Examples of required tags are `Feature: findora-local-search, Property 3: Metadata traversal is complete, unique, and content-free` and `Feature: findora-local-search, Property 10: Completed ordered results partition into an exhaustive selected page`.

### Example, Boundary, and Integration Tests

Example tests cover the user-visible contracts that do not benefit from input generation: empty-query clearing, completed status formatting, named table columns, exact header controls, shortcut bindings, and context-menu actions. Boundary tests explicitly include a 256-code-point valid query and 257-code-point invalid query, no results, exactly 100 results, 101 results, a root access denial, a denied descendant with old records, and a file deleted between indexing and opening.

Performance tests measure only the worker portion for the 500-millisecond search target and separately assert that the UI accepts injected input events within one second while the worker has a representative index/search load. They must avoid relying on uncontrolled physical disks or external applications. Native action tests construct expected platform argument arrays in unit tests; guarded desktop smoke checks run only against temporary fixture files/directories and never open user-supplied paths during automated CI.

PBT is deliberately not used for rendering/layout, native picker/file-manager behavior, isolate placement, platform builds, or timing budgets. Those concerns are covered by widget, integration, performance, and smoke tests because repeated randomized execution would test framework or operating-system behavior rather than Findora’s own pure logic.
