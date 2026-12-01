# Backup loading — separate preparation phase

The full export used a synthetic extra step, so progress could sit below completion during encoding with no explanation. The loading screen now shows progress for reading songs and switches to an indeterminate Preparing Backup File phase while encoding the archive. Added guards against overlapping backup operations. The restore transaction and its write ordering are unchanged.

Whitespace checks passed, including the untracked backup source. No iOS build or release ran this pass. Next: review memory use for full-session backups, prioritizing diagnostics and safe changes over a file-format rewrite.
