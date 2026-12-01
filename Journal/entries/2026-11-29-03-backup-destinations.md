# Backup review — preset destination collisions

Continued from the immediate backup pass. Backup restore converts each preset name into its actual store filename. Different names can map to the same URL, so the earlier loop could write both and report success after discarding the first.

Restore now checks all destination paths before creating directories or writing preset files. A duplicate path returns a specific error. Existing presets with matching destinations can still be restored from a backup that contains one entry for each path.

Checked the control flow and ran git diff --check, including a separate whitespace check for the untracked BackupView.swift. No Swift build or iPhone test was run in this pass.

Resume with the song-ID collision policy in SongLibrary.restoreBackupSongs, then build and test backup round-trip and rollback on iOS. No changes were pushed.
