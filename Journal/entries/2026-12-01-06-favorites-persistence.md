# Favorites persistence review

Reviewed the favorite record and refresh paths. A toggle awaits the audio hash and atomic record write before publishing the star state. On relaunch, the store reads saved record filenames and resolves the current track and session tracks against those digests.

The current simulator suite does not exercise this path. Add the test to the verified playlist playback flow or seed a separate track so the clear-session test cannot remove its entry point. Verify that starring fills the player button, then relaunch and reselect the same track to verify the persisted state. No source changes in this pass.
