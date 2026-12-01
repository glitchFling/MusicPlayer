# Backup review — immediate pass

## Reviewed

Traced the backup scope picker, binary property-list encoding, file exporter/importer, schema checks, restore staging, library manifest, and session persistence.

## Findings

- A full backup replaces the session without directly resetting the active player in ContentView. Before this pass, a track removed by a restore could keep playing, and Previous could reach tracks from the old queue. The same gap covered session clears from Shortcuts when the app process was active.
- SongLibrary.swift:149 trusts a matching song ID and the existence of its local file. If the backup has different audio or metadata for that same ID, restore silently keeps the existing copy. Decide whether to preserve the local copy with a conflict message or import a separate copy before changing this policy.
- BackupView.swift:106–116 writes presets in input order to sanitized filenames. Two names that sanitize to the same destination can overwrite each other within one imported backup. Validate destination uniqueness before making writes.
- The version and scope fields are validated before restoring, and library manifest writes are atomic. Preset rollback is best-effort and can still be interrupted by a process exit or a second I/O error.

## Change and verification

ContentView now reconciles playback with the session after any queue change. It removes stale history and selections, and unloads the player if the active song ID and file no longer match an entry in the queue. This comparison also covers a restored entry that keeps its ID but moves to another file.

git diff --check passed. Confirmed the generated plist declares the .vxmusic extension. No iOS runtime verification or push was performed in this pass.

## Resume here

Review collision handling in the preset stores and decide how full backups should handle a song ID collision. Then verify the full current checkout with an iOS build and exercise the round-trip, clear, and restore cases.
