# Backup runtime checks — expected results

Use a disposable simulator or a test library on an iPhone. Import the fixtures from build/review-backup-fixtures one at a time through Settings → Backup → Import.

| Fixture | Expected result |
| --- | --- |
| preset-only | Confirmation mentions preset replacement; Review Preset appears; the active song and queue are unchanged. |
| full | Confirmation mentions replacing the session; Review Audio appears in the queue; an existing library song is still stored. After relaunch, Review Audio remains in the queue. |
| duplicate-preset-filename | Import reaches confirmation, then reports the collision. Neither colliding preset is written. |
| unsupported-version | Shows the unsupported-version error before offering restore confirmation. |

Reviewed the confirmation and loading flow. Import asks before writes and read/encoding already use detached work. The final preset/library publication remains synchronous on the main actor, so a large restore can temporarily stall the spinner. Changing transaction boundaries requires a separate runtime test and is outside this verification pass.

No source, branch, or release changed. Next: audit backup user-visible progress and find a small verified improvement that keeps transaction ordering intact.
