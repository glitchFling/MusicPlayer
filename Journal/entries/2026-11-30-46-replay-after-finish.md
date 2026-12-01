# Playback queue — replay after finish

Run 46404499710 passed the device build, both simulator configurations, portable tests, and standalone framework builds for the import and ZIP changes.

If an ended track remains selected and the user taps Play, the player previously started an audio node whose schedule had already completed. It now loads the selected track again, which queues the audio from the start. Paused tracks still resume through the existing play path. An ended track can remain selected when a queue transition cannot load a successor.

Whitespace checks passed. This replay change is local. Next: review Previous history after automatic transitions and failed Next attempts, then verify both playback fixes.
