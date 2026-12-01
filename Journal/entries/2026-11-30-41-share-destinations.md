# Song sharing — isolated export destinations

Run 46396712497 passed the device and simulator verification after update-download cancellation.

Song sharing previously placed exports in the common temporary directory under their visible filename. It now creates a per-export directory for both individual songs and ZIP archives, preserving normal visible filenames. User-visible names that contain invalid filename characters are sanitized. Failed writes and activity-sheet completion remove the dedicated export folder.

Whitespace checks passed. No iOS build or share-sheet runtime test was run for this change.

Next: review temporary export cleanup if the activity controller is dismissed without completion, and check the standalone Core archive behavior before verifying both changes.
