# Findora

Findora is a desktop Flutter file finder. It indexes only user-selected folders and stores filename, extension, size, and modified-time metadata locally. It does not read file contents during search.

## Search modes

The search toolbar has two modes:

- **Regular search** keeps the existing filename and directory matching behavior.
- **Natural language** sends the query to a configured OpenAI-compatible chat-completions endpoint and converts the structured response into a validated search request. The index worker then applies filename, category, modified-time, and ordering filters.

Natural-language mode is disabled by default. Relative dates use the local calendar. “Last week” means the previous calendar week, and wording such as “created last week” uses the indexed modified timestamp.

When natural-language mode is enabled, Findora sends the search phrase and configured file-category definitions to the cloud provider. It does not send indexed file names, paths, contents, or other file metadata.

## Settings

Use **Tools → File categories** to edit the extension lists for Video, Audio, Image, Document, Archive, and custom categories. Changes take effect without reindexing.

Use **Tools → AI settings** to configure the OpenAI-compatible provider:

- API key
- API base URL, defaulting to `https://api.openai.com/v1`
- Model name, defaulting to `gpt-4o-mini`

The API key is stored in the operating system's secure credential store. On
Linux, Findora requires `libsecret` and an available Secret Service provider
such as GNOME Keyring or KWallet:

```bash
sudo apt install libsecret-1-0 libsecret-1-dev
```

Existing API keys from older Findora versions are migrated from local
preferences into secure storage on the next launch. The key is then removed
from the local database. Use a credential with only the access required for
this feature.

## Development

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
```
