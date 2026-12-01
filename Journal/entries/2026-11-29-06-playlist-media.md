# Playlist review — media pickers and .plx storage

Verified that playlist records are staged in the destination directory and moved into place, preserve a version and ID, and reject duplicate filenames before saving. The existing CI snapshot passed, but no Files, Photos, or camera interactions were exercised on a device.

Found a race in Create Playlist: loading a Photos item is asynchronous, so a delayed result could replace a newer choice from Files or SF Symbols. Disabled the three alternate sources while the selected photo is loading and added an inline progress indicator. The photo selection can still be replaced. Camera denial now has a distinct message from an unavailable camera.

Whitespace checks passed. This follow-up is newer than GitHub Actions run 46352104931 and has not been built or pushed.

Next pass: review playback lifecycle, especially app switching, headphones being disconnected, and queued audio sessions. Keep the feature-level playlist tasks and the unsigned build separate from on-device verification.
