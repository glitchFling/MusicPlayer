# Artwork review — fallback and rapid track changes

A failed artwork decode used to cache the neutral fallback permanently for that URL. Only successful palettes are now cached, so revisiting a track can retry a temporary failure. The generation check still prevents an older selection from updating the current palette, including when the next track hits the cache.

Pushed the present artwork sampler and fallback changes at ef246aa923955852bc25c04987261ee3324a747a on the review branch. Whitespace checks passed. No release was published. The artwork cache still assumes a file at a given URL is immutable during the app session.

Next: verify CI and review settings, especially toggles with no active integration and update-file cleanup.
