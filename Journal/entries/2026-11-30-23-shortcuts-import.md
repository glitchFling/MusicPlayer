# Library import — Shortcuts titles and duplicate detection

The Shortcuts import uses a UUID temporary filename. Previously the library derived its display title and duplicate lookup key from that filename, so each run imported an identical file again. The shortcut now passes the original IntentFile filename stem separately while retaining a unique temporary path. The existing same-title, same-bytes lookup can reuse an existing library entry. The extension comes from the original filename when supplied.

Verified IntentFile.filename against Apple documentation and traced the override through the library import path. Whitespace checks passed. This change does not consolidate older duplicates or require a Favorites change.

Next: review manifest-write failure handling, then run a combined iOS verification build for the Shortcuts and library changes.
