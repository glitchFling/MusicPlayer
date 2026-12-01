# Preset review — save filename collisions

Run 46380147238 passed all review CI checks for the Super Preset export and restore changes.

Ordinary preset replacement now uses the actual destination filename, including its sanitization. The store requires an explicit replacement flag if a file exists, and the UI passes it only after confirming. Super Preset save now rejects an occupied filename before reading audio, since that screen has no overwrite confirmation.

Whitespace checks passed. The filename changes are local and have not been built. Next: review preset delete error reporting and verify these save changes in CI.
