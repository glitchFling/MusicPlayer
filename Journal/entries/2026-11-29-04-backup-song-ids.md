# Backup review — matching song IDs

A full restore previously accepted any existing file with the matching song ID, even if its bytes differed from the snapshot. It now compares audio bytes before reusing a matching file. A mismatch fails the restore and preserves existing songs, rather than silently returning a different recording. Identical audio still reuses the local entry and its metadata.

Traced the failure through the existing staged-file cleanup and preset rollback. Whitespace checks passed. Swift compilation and an on-device restore are pending. This pass did not push changes.

Next, verify the pending backup and playlist changes compile for iOS, then review .plx persistence and media pickers. The existing favorite design discussion remains outside the code changes.
