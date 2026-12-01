# Verification snapshot and iPhone smoke tests

Review snapshot 00979c1c4a5cf544062a8930a1f9e5942ebd6ad7 includes the FocusOnMe follow-up and matches current app sources. BackupView.swift and PlaylistView.swift are tracked on the review branch but remain untracked in the original local checkout. The local transfer batch file and journal stay outside the app snapshot. No release was published.

## Smoke test checklist

- Import two songs, switch apps while one plays, return, then confirm Clear All and relaunch.
- Import the same file twice through Shortcuts and verify the session contains one copy. Clear a playing session through Shortcuts while MusicPlayer is active.
- Seek near the end, verify the next song starts after audio ends, and check Previous returns to the earlier track. Disconnect headphones during playback and verify the player pauses.
- Save and apply a Super Preset, relaunch, and confirm the restored tracks remain playable. Try restoring an unreadable preset and check that the previous queue stays intact.
- Create playlists with a symbol, a Files image, a Photos image, and a camera image. Verify the saved .plx records appear after relaunch. Try a duplicate name and a camera denial.
- Export and restore a full backup from Files, then try a preset-only backup. Verify progress, destination, and file replacement prompts.
- Scroll a long library and switch covers rapidly. Check that the active thumbnail and play-button tint follow the current track.
- Share a song and a ZIP, dismiss the share sheet, and cancel an in-progress update download by leaving Updates.

Whitespace checks passed. Next: confirm CI and verify the resulting unsigned IPA. On-device steps are pending.
