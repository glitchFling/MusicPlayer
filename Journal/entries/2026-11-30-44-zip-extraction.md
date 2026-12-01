# ZIP imports — extraction ownership

Optional ZIP imports now extract off the UI thread into a caller-owned temporary folder. MusicPlayer removes that folder after import or failure. Both Suitcase implementations stage each entry separately to preserve distinct entries that otherwise map to the same path. Corrupt audio entries now fail extraction before the app starts importing the batch.

Whitespace checks passed. No ZIP fixture or iOS runtime was exercised. Check decompression and result limits separately before re-enabling the add-on. Next: verify these changes and import progress in CI, then audit the restored playback queue directly.
