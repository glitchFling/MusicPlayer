# Library portability review — absolute media URLs

The accessibility snapshot run 46493285613 still has both jobs queued.

Both app and standalone library manifests encode absolute file URLs. Startup then removes entries whose stored paths cannot be resolved and rewrites that filtered manifest. If an app-owned media directory survives a container relocation but its stored paths still point at the previous container, this can discard valid entries. The session IDs alone do not restore records once the manifest has discarded them.

No source change was made in this pass. Next: review recovery using the known app-owned Songs directory and filenames. Keep legacy manifest compatibility, avoid guessing when multiple candidates exist, and never rewrite until recovery has been attempted.
