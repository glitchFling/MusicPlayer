# Song sharing — dismiss and cleanup

The temporary export folder now belongs to the presented share sheet, and the sheet's dismissal callback removes it even if the activity controller did not send completion. While the folder is in use, a second export cannot race to replace it.

Pushed 4a4de03fe8a430da245112e01ba60329f050f816 to verify these changes on the review branch. The standalone Core library still uses caller-selected names in the temporary folder. Changing that public API would affect consumers and is outside the app's share-sheet ownership change. No release was published, and whitespace checks passed.

Next: check CI and inspect song import progress reporting and its cancellation behavior.
