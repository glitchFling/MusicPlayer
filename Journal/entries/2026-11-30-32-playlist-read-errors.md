# Playlist review — visible storage errors

Run 46383049087 passed the device build, package tests, simulator checks, and standalone framework builds for the preset secure-save and delete feedback changes.

The playlist reader used to drop corrupt or unsupported .plx files silently. It now reports how many files could not be read while still displaying readable entries. It reloads when the app becomes active so edits made in Files can appear after returning to MusicPlayer. Imported artwork is already downsampled before storing. Externally edited .plx files can contain larger data and are currently read synchronously.

Whitespace checks passed. These changes are local and have not been built or pushed.

Next: review large library and artwork behavior on the player screens. Consider display responsiveness for long lists and repeated image decoding, then test both recent UI changes in CI.
