# Audio import — progress counts

The isolated song-export snapshot passed CI in run 46399892979.

The import overlay showed an indefinite spinner even though the importer tracked a selection count. It now displays how many selected files have been handled. ZIP imports count as one selected item each, like the file-picker total, even when an archive contains several songs. Failed items also advance the count after being handled. Per-file failures still use the existing library error flow.

Whitespace checks passed. The new overlay is local, and no on-device import or accessibility test was run.

Next: inspect optional ZIP extraction's temporary directory lifecycle and partial failures before sending the progress change to iOS CI.
