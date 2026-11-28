# Findora

Findora is a desktop Flutter file finder for locating files across folders you choose. It is designed for people who need faster intelligent search.

## The problem

Searching across many folders can be slow when your computer has to scan each one repeatedly. Basic filename search also makes you guess exact names and struggles with searches like “videos modified last week.”.

## The solution

Findora builds a local index containing only the metadata needed for search:

- Filename
- File extension
- File size
- Modified time
- Directory path used for matching and display

## Features

- **Local indexed search** across selected folders.
- **Regular search** for filenames and directory paths.
- **Natural-language search** for queries involving file categories, dates, sizes, and sorting.
- **Selective indexing** with multiple user-selected locations.
- **Index exclusions** for hidden files, hidden directories, generated folders, and specific extensions.
- **Incremental updates** when watched files are added, removed, renamed, or modified.

## How it works

1. Open **Tools → Index settings** and add one or more folders.
2. Configure indexing rules such as hidden-file and extension exclusions.
3. Findora indexes the selected folders in a background worker and stores the metadata locally.
4. Enter a regular search query, or enable natural-language mode for a descriptive query, you must setup the ai provider at ai settings.
5. Findora watches selected folders and updates the local index incrementally. You can also start a full reindex from the Tools menu or footer.

## Search modes

The search toolbar has two modes:

- **Regular search** keeps the existing filename and directory matching behavior.
- **Natural language** sends the query to a configured OpenAI-compatible chat-completions endpoint and converts the structured response into a validated search request. The local index worker then applies filename, category, modified-time, and ordering filters.

> **Compatibility note:** Natural-language search has been tested with Gemini.

When natural-language mode is enabled, Findora sends the search phrase and configured file-category definitions to the cloud provider. It does not send indexed file names, paths, contents, or other file metadata.

### Example natural-language queries

Try queries such as:

- **“Show me the 20 largest video files modified last month.”** Finds video files in the configured Video category, applies the date range, sorts by size, and limits the result set to 20.
- **“Find screenshots from this month, newest first.”** Searches image files whose names match “screenshots,” restricts them to the current month, and sorts by modified time.
- **“Find documents with invoice in the filename that are larger than 5 MB, newest first.”** Combines a filename term with a file-size filter and modified-time sorting.

Natural-language results are translated into a validated structured query before the local index evaluates them. This keeps the cloud provider responsible for query interpretation while the file search remains local.

## Settings

### Index settings

Use **Tools → Index settings** to manage:

- Selected locations
- Hidden-file and hidden-directory behavior
- Excluded directory names
- Excluded file extensions
- Access failures from the latest index run

Saving indexing rules starts a new index run.

### AI settings

Use **Tools → AI settings** to configure the OpenAI-compatible provider and edit the extension lists for Video, Audio, Image, Document, Archive, and custom file categories. Category changes take effect without reindexing.

The AI provider settings include:

- API key
- API base URL, defaulting to `https://api.openai.com/v1`
- Model name, defaulting to `gpt-4o-mini`

The API key is stored in the operating system's secure credential store. On Linux, Findora requires `libsecret` and an available Secret Service provider such as GNOME Keyring or KWallet:

```bash
sudo apt install libsecret-1-0 libsecret-1-dev
```

## Privacy

Findora indexes only folders explicitly selected by the user. It stores file metadata locally and does not inspect file contents for search.

Natural-language mode is the only feature that can contact a remote service. The remote provider receives the search phrase and configured category definitions so it can produce a structured search request. File names, paths, file contents, and indexed metadata remain local.

## Development

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
```

## License

Findora is available under the [MIT License](LICENSE).
