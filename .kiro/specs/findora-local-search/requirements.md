# Requirements Document

## Introduction

Findora is a desktop-focused Flutter MVP that lets a User select local folders or mounted drives, builds an in-memory index of readable files in the selected locations, and searches file metadata without reading file contents. The MVP prioritizes responsive indexing, search, navigation, and file-location actions. The MVP does not include content indexing, cloud locations, persistent indexes, user accounts, or automatic background rescans after an indexing run completes.

## Glossary

- **Findora_Desktop_Application**: The desktop application that coordinates location selection, indexing, search, results, and file actions.
- **User**: A person operating Findora_Desktop_Application on a supported desktop operating system.
- **Selected_Location**: A local folder or mounted drive root chosen by a User for indexing.
- **Indexing_Service**: The Findora_Desktop_Application component that enumerates file-system entries and creates File_Records.
- **Search_Service**: The Findora_Desktop_Application component that evaluates a Search_Query against File_Records.
- **File_Record**: An in-memory representation of one readable, non-directory local file containing a name, extension, file type, directory path, absolute path, size in bytes, and last-modified date and time.
- **Search_Query**: The text entered by a User to locate File_Records.
- **Fuzzy_Match**: A match in which the case-folded characters of a Search_Query occur in the case-folded file name in the same order, with intervening characters allowed.
- **Results_Page**: A set of at most 100 Search_Results and a page position within the complete result set.
- **Search_Result**: A File_Record returned by Search_Service for a Search_Query.
- **Results_View**: The scrollable list or table that presents Search_Results.
- **Virtualized_Results_View**: A Results_View that creates row widgets for visible Search_Results and a bounded scroll buffer rather than every Search_Result.
- **Index_Progress**: The number of file-system entries examined and the number of File_Records created during an active indexing run.
- **Index_Status**: A visible state that identifies whether indexing is idle, running, completed, or completed with access failures.
- **Permission_Denied_Location**: A Selected_Location or descendant folder that the operating system prevents Indexing_Service from reading.
- **File_Action_Menu**: The contextual menu for a selected Search_Result.
- **Open_Action**: An operating-system request to open the absolute path of a Search_Result with the default associated application.
- **Reveal_Action**: An operating-system request to display the parent directory of a Search_Result in the native file manager.
- **Copy_Path_Action**: An action that writes the absolute path of a Search_Result to the system clipboard.
- **Background_Isolate**: A Flutter isolate separate from the user-interface isolate that performs CPU-bound or file-system indexing and search work.
- **Search_Debounce_Interval**: A 250-millisecond interval following the most recent Search_Query change.

## Requirements

### Requirement 1: Select Index Locations

**User Story:** As a User, I want to choose local folders and mounted drives for indexing, so that Findora searches locations that matter to me.

#### Acceptance Criteria

1. WHEN a User confirms from 1 through 100 unique accessible local folders or mounted-drive roots in the location picker, THE Findora_Desktop_Application SHALL add each confirmed root as a Selected_Location.
2. IF a User confirms an inaccessible local folder or mounted-drive root, THEN THE Findora_Desktop_Application SHALL preserve every previously selected Selected_Location and display an error that identifies the inaccessible path.
3. WHEN a User removes a Selected_Location, THE Findora_Desktop_Application SHALL exclude the removed Selected_Location and every descendant path from all subsequent Search_Results.
4. WHEN a User requests location selection, THE Findora_Desktop_Application SHALL present controls for selecting local folders and currently available mounted drives.

### Requirement 2: Create an In-Memory Recursive File Index

**User Story:** As a User, I want Findora to index selected locations recursively, so that files in nested folders are searchable.

#### Acceptance Criteria

1. WHEN an indexing run starts for a Selected_Location, THE Indexing_Service SHALL enumerate every readable non-directory file exactly once in the Selected_Location and each readable descendant folder.
2. WHEN Indexing_Service encounters an unreadable folder or unreadable non-directory file, THE Indexing_Service SHALL omit the unreadable entry and continue traversal of readable paths outside the unreadable entry.
3. WHEN Indexing_Service encounters a readable non-directory file, THE Indexing_Service SHALL create one File_Record containing the absolute path, filename, size in bytes, and last-modified date and time available at indexing time.
4. WHEN an indexing run completes for a Selected_Location, THE Findora_Desktop_Application SHALL replace the File_Records for the Selected_Location with the File_Records produced by that indexing run.
5. WHEN a new application session starts, THE Findora_Desktop_Application SHALL contain zero File_Records.
6. THE Findora_Desktop_Application SHALL retain File_Records only in application memory during the active application session.
7. THE Indexing_Service SHALL create File_Records from file metadata without reading file contents.

### Requirement 3: Keep Indexing and Search Off the User-Interface Isolate

**User Story:** As a User, I want indexing and search to run in the background, so that Findora remains usable while processing large local locations.

#### Acceptance Criteria

1. WHEN Indexing_Service performs an indexing run, THE Indexing_Service SHALL perform file-system enumeration and File_Record construction in a Background_Isolate distinct from the user-interface isolate.
2. WHEN Search_Service evaluates a non-empty Search_Query, THE Search_Service SHALL perform match evaluation and result ordering in a Background_Isolate distinct from the user-interface isolate.
3. WHILE an indexing run or non-empty Search_Query evaluation is active, THE Findora_Desktop_Application SHALL apply each Search_Query text-change event and window-input event within 1 second of receiving the event.

### Requirement 4: Report Indexing Progress and Access Failures

**User Story:** As a User, I want to see indexing progress and access problems, so that I can understand the coverage and state of a local index.

#### Acceptance Criteria

1. WHILE Indexing_Service indexes one or more Selected_Locations, THE Findora_Desktop_Application SHALL display in the footer the count of completed Selected_Locations and the total count of Selected_Locations in the indexing run.
2. WHEN Indexing_Service completes an indexing run without access failures, THE Findora_Desktop_Application SHALL display an Index_Status of completed and an elapsed indexing time in nonnegative milliseconds.
3. IF Indexing_Service encounters one or more Permission_Denied_Locations, THEN THE Findora_Desktop_Application SHALL display each inaccessible path, retain the displayed inaccessible-path list until the next indexing run starts, and display an Index_Status of completed with access failures.
4. IF Indexing_Service encounters a Permission_Denied_Location, THEN THE Indexing_Service SHALL skip the inaccessible branch, continue indexing readable paths outside the inaccessible branch, and retain File_Records that existed before the indexing run for the inaccessible branch.

### Requirement 5: Search Indexed File Metadata

**User Story:** As a User, I want fast case-insensitive substring and fuzzy search, so that I can find local files from partial names.

#### Acceptance Criteria

1. WHEN a Search_Query remains unchanged for the Search_Debounce_Interval, THE Search_Service SHALL evaluate the current Search_Query once.
2. WHEN Search_Service evaluates a Search_Query containing from 1 through 256 Unicode code points, THE Search_Service SHALL return exactly once each File_Record whose case-folded name or case-folded directory path contains the case-folded Search_Query as a contiguous substring or whose name satisfies Fuzzy_Match.
3. WHEN Search_Service evaluates an empty Search_Query, THE Search_Service SHALL return zero Search_Results.
4. IF a Search_Query contains more than 256 Unicode code points, THEN THE Search_Service SHALL return zero Search_Results, THE Findora_Desktop_Application SHALL display a warning, and THE Findora_Desktop_Application SHALL retain the existing File_Records.
5. WHEN Search_Service completes a Search_Query evaluation, THE Findora_Desktop_Application SHALL display a nonnegative elapsed search time in milliseconds and the complete Search_Result count.
6. WHEN Search_Service evaluates a Search_Query against no more than 100,000 File_Records, THE Search_Service SHALL return the Search_Results within 500 milliseconds.

### Requirement 6: Page and Present Search Results

**User Story:** As a User, I want readable, scrollable search results, so that I can inspect matching local files efficiently.

#### Acceptance Criteria

1. WHEN Search_Service produces Search_Results, THE Findora_Desktop_Application SHALL assign every Search_Result to exactly one Results_Page containing no more than 100 Search_Results.
2. WHEN Search_Service produces one or more Results_Pages, THE Findora_Desktop_Application SHALL provide controls that select any Results_Page and, when present, the adjacent previous and next Results_Pages.
3. WHEN a Results_Page is displayed, THE Results_View SHALL display named columns for each Search_Result filename, extension or file type, directory path, size in bytes, and last-modified date and time.
4. WHILE a Results_Page contains more Search_Results than fit within the Results_View viewport, THE Virtualized_Results_View SHALL create row widgets only for Search_Results in the viewport and the immediate scroll buffer.
5. WHEN a User chooses a Results_Page, THE Results_View SHALL display all and only the Search_Results assigned to the chosen Results_Page.

### Requirement 7: Act on a Search Result

**User Story:** As a User, I want to open files, reveal containing folders, and copy paths from search results, so that I can act on located files.

#### Acceptance Criteria

1. WHEN a User double-clicks a Search_Result, THE Findora_Desktop_Application SHALL perform the Open_Action using the double-clicked Search_Result absolute path.
2. WHEN a User right-clicks a Search_Result, THE Findora_Desktop_Application SHALL display a File_Action_Menu containing Open_Action, Reveal_Action, and Copy_Path_Action for the right-clicked Search_Result.
3. WHEN a User selects Open_Action, THE Findora_Desktop_Application SHALL request that the operating system open the selected Search_Result absolute path.
4. WHEN a User selects Reveal_Action, THE Findora_Desktop_Application SHALL request that the operating system reveal the parent directory of the selected Search_Result absolute path.
5. WHEN a User selects Copy_Path_Action, THE Findora_Desktop_Application SHALL write the selected Search_Result absolute path to the system clipboard.
6. IF an Open_Action, Reveal_Action, or Copy_Path_Action receives an operating-system or clipboard failure, THEN THE Findora_Desktop_Application SHALL identify the failed action and associated Search_Result absolute path and retain the displayed Search_Results.

### Requirement 8: Provide a Focused Desktop Search Interface

**User Story:** As a User, I want a minimal keyboard-accessible search interface, so that I can navigate Findora without leaving the keyboard.

#### Acceptance Criteria

1. THE Findora_Desktop_Application SHALL display a header containing exactly one Search_Query input, a location-selection control, and a reindex control.
2. THE Findora_Desktop_Application SHALL display the current Index_Status and the most recently completed indexing time in the header or an adjacent status area.
3. WHEN a User presses Control+F, THE Findora_Desktop_Application SHALL move keyboard focus to the Search_Query input.
4. WHEN a User presses Control+O, THE Findora_Desktop_Application SHALL request location selection.
5. WHEN a User presses Control+R, THE Findora_Desktop_Application SHALL start an indexing run for all Selected_Locations.
6. WHEN Results_View has keyboard focus and a User presses ArrowDown with a next Search_Result present in the current Results_Page, THE Results_View SHALL select the next Search_Result.
7. WHEN Results_View has keyboard focus and a User presses ArrowUp with a previous Search_Result present in the current Results_Page, THE Results_View SHALL select the previous Search_Result.
8. WHEN Results_View has keyboard focus and a User presses Enter with a Search_Result selected, THE Findora_Desktop_Application SHALL perform the Open_Action using the selected Search_Result absolute path.
9. WHEN a User presses Escape while the Search_Query input has keyboard focus, THE Findora_Desktop_Application SHALL replace the Search_Query with an empty Search_Query.

### Requirement 9: Preserve MVP Technical Boundaries

**User Story:** As a User, I want Findora to remain a lightweight local-search application, so that the MVP starts quickly and handles local file metadata predictably.

#### Acceptance Criteria

1. THE Findora_Desktop_Application SHALL provide a native user interface for supported desktop operating systems without presenting the user interface in a browser.
2. THE Findora_Desktop_Application SHALL manage application state through exactly one state-management solution selected from Riverpod or GetX.
3. THE Findora_Desktop_Application SHALL use host-operating-system-compatible path handling for Selected_Location paths and File_Record paths.
4. THE Findora_Desktop_Application SHALL format displayed size values and last-modified date and time values using the locale active when Findora_Desktop_Application launches.
