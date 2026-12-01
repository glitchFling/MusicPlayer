# Session persistence verification queued

Added portable coverage for retaining the saved ordering while selecting the restored source when two entries share an ID. The existing tests still cover an explicitly empty queue and missing IDs. These package tests do not exercise UserDefaults migration or an actual cold launch.

Pushed the stored-session change and the test to the review branch at 8e3b03330008b493bf7b2b80bc2daedf1fe227da. Whitespace checks passed. No release was published.

Next: confirm CI and audit Super Preset apply failures before writing extracted audio or changing the queue.
