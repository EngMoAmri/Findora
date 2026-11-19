# Implementation Plan: Findora Local Search

## Overview

Build the Flutter desktop MVP in dependency order: establish the Dart/Flutter project and Riverpod boundary, implement portable domain and search logic, add the long-lived isolate-backed index, coordinate it through application state and native adapters, then wire the compact desktop UI. Automated unit, widget, isolate/protocol integration, performance, and generated property tests verify the design without indexing real user locations or launching user-supplied files.

## Tasks

- [x] 1. Establish the Flutter desktop project and dependency boundary
  - [x] 1.1 Create the Flutter desktop application structure and configure supported Windows, macOS, and Linux runners
    - Create the application entry point, feature-oriented `lib/` directories, and test directories.
    - Configure desktop-only targets and package dependencies for `flutter_riverpod`, `file_selector`, `disks_desktop`, `path`, `intl`, and `kiri_check` with `package:test`.
    - _Requirements: 9.1, 9.2_

  - [x] 1.2 Configure the application root with exactly one Riverpod state-management solution
    - Wrap the desktop application in `ProviderScope` and create the top-level theme/window shell without browser UI dependencies.
    - Establish provider injection points for the worker, location, file-action, locale, clock, and filesystem abstractions.
    - _Requirements: 3.1, 3.2, 9.1, 9.2, 9.4_

- [x] 2. Implement portable domain, path, matching, and pagination logic
  - [x] 2.1 Define immutable domain models and sendable worker protocol DTOs
    - Create `FileRecord`, root partition, access failure, search result, page view model, index/search state, action result, protocol command/event DTO serializers, and immutable `FindoraState`.
    - Store raw byte counts and epoch timestamps, use normalized absolute-path IDs, and keep mutable index partitions out of UI state.
    - _Requirements: 2.3, 2.5, 2.6, 4.1, 4.3, 5.5, 6.1, 6.3, 9.3, 9.4_

  - [x] 2.2 Implement host-compatible path policy and selected-location admission/removal reducers
    - Normalize and compare absolute host paths using `package:path`, including descendant checks based on relative paths rather than text prefixes.
    - Admit only accessible, unique roots within the one-through-100 limit; preserve prior selections on rejection; remove nested selected roots and all contained records on removal.
    - _Requirements: 1.1, 1.2, 1.3, 9.3_

  - [x] 2.3 Implement pure query validation, matching, deterministic ranking, and page calculation
    - Count Unicode code points, case-fold query/name/directory values consistently, and implement filename/path substring plus ordered-character filename fuzzy matching.
    - Deduplicate by absolute path, apply the specified relevance sort key, calculate complete counts and pages of at most 100, and return no results for empty or oversized queries.
    - _Requirements: 5.2, 5.3, 5.4, 5.5, 6.1, 6.5_

  - [ ]* 2.4 Write generated property test for location admission
    - **Property 1: Location admission preserves valid selections**
    - Generate accessibility, uniqueness, and 0/99/100/101-root boundary cases; verify successful additions, unchanged rejections, and path-specific errors.
    - _Validates: Requirements 1.1, 1.2_

  - [ ]* 2.5 Write generated property test for path-boundary-safe root removal
    - **Property 2: Root removal and containment respect path boundaries**
    - Generate descendants and similarly prefixed sibling paths to verify removal excludes exactly contained records.
    - _Validates: Requirements 1.3, 9.3_

  - [ ]* 2.6 Write generated property test for required unique search matches
    - **Property 8: Search returns exactly the required unique matches**
    - Generate mixed-case Unicode names, directories, duplicate paths, substring, and fuzzy-only cases; compare against an independent oracle.
    - _Validates: Requirements 5.2_

  - [ ]* 2.7 Write generated property test for search completion pagination
    - **Property 10: Completed ordered results partition into an exhaustive selected page**
    - Generate ordered collections around 0/1/99/100/101 results and valid pages; verify count, timing, disjoint exhaustive pages, and selected-page contents.
    - _Validates: Requirements 5.5, 6.1, 6.5_

  - [ ]* 2.8 Write unit tests for model serialization, path policy, matcher ranking, query boundaries, and pagination
    - Cover extension/type derivation, round-trip protocol maps, 256 versus 257 code-point queries, empty query clearing, deterministic ties, and page navigation boundaries.
    - _Requirements: 2.3, 5.2–5.5, 6.1, 6.5, 9.3_

- [x] 3. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [x] 4. Implement the isolate-owned metadata index and search protocol
  - [x] 4.1 Implement the long-lived worker isolate bootstrap, versioned ports, lifecycle commands, and stale-event identifiers
    - Spawn one worker after app initialization; exchange only sendable maps and ports.
    - Support `startIndex`, cooperative `cancelIndex`, `removeRoot`, `search`, and `shutdown`, plus progress, completion, cancellation, and operation-failure events carrying run/request/generation identifiers.
    - _Requirements: 2.5, 2.6, 3.1, 3.2, 4.1, 4.3, 5.1_

  - [x] 4.2 Implement recursive metadata-only traversal and root-partition reconciliation inside the worker
    - Enumerate readable regular files exactly once without following links or reading file contents; construct metadata records using stat data only.
    - Capture normalized access-failure paths, skip inaccessible branches while continuing siblings, retain prior records precisely under denied branches, and atomically replace fully successful root snapshots.
    - _Requirements: 2.1–2.4, 2.7, 4.3, 4.4_

  - [x] 4.3 Implement worker-side search evaluation, ordering, and page metadata
    - Evaluate each valid nonempty query against current worker partitions, deduplicate overlapping-root records, and return complete ordered results, page metadata, and elapsed worker time.
    - Do not transfer the index to the UI or perform matching/order calculation on the UI isolate.
    - _Requirements: 3.2, 5.2, 5.5, 5.6, 6.1, 6.5_

  - [ ]* 4.4 Write generated property test for complete, unique, content-free metadata traversal
    - **Property 3: Metadata traversal is complete, unique, and content-free**
    - Use a fake filesystem to generate readable deep and wide trees and assert one metadata record per readable regular file with no content-read calls.
    - _Validates: Requirements 2.1, 2.3, 2.7_

  - [ ]* 4.5 Write generated property test for denied-branch reconciliation
    - **Property 4: Denied paths do not block readable siblings or erase prior denied branches**
    - Generate prior partitions and denied files/folders; verify refreshed readable records, exact denied-branch preservation, and sibling continuation.
    - _Validates: Requirements 2.2, 4.4_

  - [ ]* 4.6 Write generated property test for successful root replacement
    - **Property 5: A successful root snapshot replaces its predecessor**
    - Generate prior and successful replacement partitions without access failures and assert the accepted partition equals only the replacement snapshot.
    - _Validates: Requirements 2.4_

  - [ ]* 4.7 Write isolate/protocol integration tests for worker execution and cancellation
    - Spawn the real worker through fake filesystem transport and verify DTO-only messages, worker identity instrumentation, progress, cancellation, root removal, access-failure reports, and stale run/request/generation filtering.
    - _Requirements: 2.1–2.7, 3.1, 3.2, 4.1–4.4, 5.1–5.5_

- [x] 5. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [x] 6. Implement Riverpod orchestration and native desktop adapters
  - [x] 6.1 Implement the native location service and mounted-root chooser adapters
    - Wrap `file_selector` directory selection and `disks_desktop` mounted-root discovery behind injected interfaces.
    - Verify candidate accessibility before admission, preserve state on cancellation/rejection, and expose duplicate, inaccessible, and 100-root-limit errors with paths.
    - _Requirements: 1.1, 1.2, 1.4, 9.1, 9.3_

  - [x] 6.2 Implement platform-safe file-action and clipboard adapters
    - Build argument-list process invocations for Windows Explorer, macOS `open`/reveal, and Linux `xdg-open`; use Flutter clipboard APIs for path copying.
    - Return action-specific failures containing the absolute path without invoking a shell or mutating displayed results.
    - _Requirements: 7.3–7.6, 9.1_

  - [x] 6.3 Implement `AppController` worker lifecycle, index state, and non-destructive errors
    - Own the single immutable `FindoraState`, start and dispose the worker, issue reindex/removal commands, accept only current run snapshots, and retain accepted index/results where the requirements require.
    - Track visible statuses, root completion progress, elapsed indexing time, failures until the next run starts, location errors, and file-action errors.
    - _Requirements: 1.3, 2.4–2.6, 3.1, 4.1–4.4, 5.4, 7.6, 9.2_

  - [x] 6.4 Implement query debounce, request generation guards, result selection, page selection, and action dispatch in `AppController`
    - Dispatch exactly one eligible nonempty query after 250 milliseconds; clear empty/oversized results locally, warn for oversized input, and retain index records.
    - Reject stale worker replies by request ID and index generation, preserve failed-search results, and provide bounded page/result-selection reducers and native action callbacks.
    - _Requirements: 3.2, 5.1, 5.3–5.5, 6.2, 6.5, 7.1–7.6_

  - [ ]* 6.5 Write generated property test for indexing progress and access-failure lifetime
    - **Property 6: Current-run progress and failures have bounded, correct lifetime**
    - Generate progress, completion, failure, cancellation, and next-run sequences and verify current-run-only progress plus failure-list clearing rules.
    - _Validates: Requirements 4.1, 4.3_

  - [ ]* 6.6 Write generated property test for debouncing and stale worker responses
    - **Property 7: Debounce and request generations publish only the newest eligible search**
    - Use fake clock and transport sequences to verify exact 250-millisecond dispatch, valid-query eligibility, and current request/generation acceptance.
    - _Validates: Requirements 5.1_

  - [ ]* 6.7 Write generated property test for oversized-query index preservation
    - **Property 9: Oversized queries preserve the index**
    - Generate indexes and queries longer than 256 Unicode code points; verify warning and zero results without changes to indexed records.
    - _Validates: Requirements 5.4_

  - [ ]* 6.8 Write generated property test for failed file-action state preservation
    - **Property 11: Failed file actions preserve displayed results**
    - Generate displayed result sets, selections, action kinds, and adapter failures; verify error action/path while results and selection remain unchanged.
    - _Validates: Requirements 7.6_

  - [ ]* 6.9 Write unit tests for adapters and Riverpod controller state transitions
    - Use fakes to test picker cancellation, mounted choices, argument arrays, clipboard failure, reindex replacement, denied root behavior, worker restart, query clearing, and non-destructive error states.
    - _Requirements: 1.1–1.4, 3.1–3.3, 4.1–4.4, 5.1–5.5, 7.3–7.6, 9.2_

- [x] 7. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

- [x] 8. Build and wire the compact desktop search interface
  - [x] 8.1 Implement the application shell, focused header, status/footer, and locale-aware result formatting
    - Render exactly one search input, location-selection control, and reindex control in the header; render adjacent current status and most recently completed index duration.
    - Render current-run progress, retained access-failure paths, search count/time, pages, and locale-at-launch size and date/time values.
    - _Requirements: 4.1–4.3, 5.5, 6.2, 6.3, 8.1, 8.2, 9.4_

  - [x] 8.2 Implement the virtualized result table and page controls
    - Build the fixed-header Filename, Type, Directory, Size, and Modified columns with a `ListView.builder` and bounded cache extent.
    - Display only the selected page’s at-most-100 ordered results and provide direct page plus previous/next controls when available.
    - _Requirements: 6.1–6.5_

  - [x] 8.3 Implement keyboard, pointer, focus, and context-menu interactions
    - Bind Control+F, Control+O, and Control+R at the root; clear the focused search query on Escape.
    - Implement bounded ArrowUp/ArrowDown selection, Enter open, double-click open, right-click target selection, and an Open/Reveal/Copy path contextual menu wired to controller actions.
    - _Requirements: 7.1, 7.2, 8.3–8.9_

  - [ ]* 8.4 Write generated property test for bounded keyboard result selection
    - **Property 12: Keyboard navigation is bounded and reversible within a page**
    - Generate nonempty pages, initial selections, and arrow-intent sequences; verify bounds, one-step movement, and immediate reversal behavior.
    - _Validates: Requirements 8.6, 8.7_

  - [ ]* 8.5 Write widget tests for shell composition, results presentation, page controls, and locale formatting
    - Verify exact header controls, status/footer states, table column labels, virtualized list configuration, selected-page-only rows, page controls, empty results, and search timing/count display.
    - _Requirements: 4.1–4.3, 5.3, 5.5, 6.2–6.5, 8.1, 8.2, 9.4_

  - [ ]* 8.6 Write widget tests for keyboard, pointer, and contextual file actions
    - Verify shortcut bindings, focus movement, Escape clearing, bounded arrows, Enter/double-click open dispatch, right-click menu contents, and copy/reveal/open error presentation using fake services.
    - _Requirements: 7.1, 7.2, 7.5, 7.6, 8.3–8.9_

- [ ] 9. Add automated responsiveness and search-budget verification
  - [ ]* 9.1 Write controlled performance integration tests for the worker and UI event responsiveness
    - Use a deterministic 100,000-record corpus to assert worker search completes within 500 milliseconds under documented test conditions.
    - Inject search-text and window-input events during representative indexing/search work and assert the UI processes each within one second without accessing uncontrolled disks.
    - _Requirements: 3.3, 5.6_

- [x] 10. Final checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- Tasks marked with `*` are optional automated test tasks and can be skipped for a faster MVP; all implementation tasks remain required.
- Each generated property test must use `kiri_check` with `package:test`, run at least 100 trials, use fakes instead of actual user files or native applications, and carry the required `Feature: findora-local-search, Property N: <property title>` comment.
- The plan deliberately excludes documentation, manual smoke testing, deployment, filesystem watching, persistence, browser UI, cloud locations, and user accounts because they are outside the MVP requirements.
- Checkpoints validate only automated test suites already created by earlier tasks.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1"] },
    { "id": 1, "tasks": ["1.2"] },
    { "id": 2, "tasks": ["2.1"] },
    { "id": 3, "tasks": ["2.2"] },
    { "id": 4, "tasks": ["2.3"] },
    { "id": 5, "tasks": ["2.4", "2.5", "2.6", "2.7", "2.8"] },
    { "id": 6, "tasks": ["3"] },
    { "id": 7, "tasks": ["4.1"] },
    { "id": 8, "tasks": ["4.2"] },
    { "id": 9, "tasks": ["4.3"] },
    { "id": 10, "tasks": ["4.4", "4.5", "4.6", "4.7"] },
    { "id": 11, "tasks": ["5"] },
    { "id": 12, "tasks": ["6.1", "6.2"] },
    { "id": 13, "tasks": ["6.3"] },
    { "id": 14, "tasks": ["6.4"] },
    { "id": 15, "tasks": ["6.5", "6.6", "6.7", "6.8", "6.9"] },
    { "id": 16, "tasks": ["7"] },
    { "id": 17, "tasks": ["8.1"] },
    { "id": 18, "tasks": ["8.2"] },
    { "id": 19, "tasks": ["8.3"] },
    { "id": 20, "tasks": ["8.4", "8.5", "8.6"] },
    { "id": 21, "tasks": ["9.1"] },
    { "id": 22, "tasks": ["10"] }
  ]
}
```
