# Playback queue — Previous history

Previous history used to record manual Next even when the new track failed to load, while automatic transitions and direct song selections left no history. Those paths now share a helper that records the prior track only after loading a different track successfully. Previous skips history entries that cannot be loaded. Repeat One and the fallback Previous path do not create a new history entry.

Whitespace checks passed. This change is local. Next: verify the replay and history changes together, then audit import/export filename handling on the standalone packages.
