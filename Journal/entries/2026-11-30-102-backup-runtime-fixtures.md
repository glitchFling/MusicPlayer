# Backup runtime checks — reproducible fixtures

Run 46500553446 was canceled before either job acquired a runner. The relocated-media snapshot remains unverified on iOS.

Prepared four local binary .vxmusic fixtures under build/review-backup-fixtures. They cover a preset-only backup, a full backup with silent WAV audio, a pair of preset names that map to the same output filename, and an unsupported version. Parsed each property list back and verified its fields. They have not been opened in MusicPlayer.

No production source, branch, or release changed. Next: write the expected outcomes for device tests and review failure reporting around the backup confirmation sheet while CI remains unavailable.
