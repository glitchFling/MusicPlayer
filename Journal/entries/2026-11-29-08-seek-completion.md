# Playback lifecycle — seek completion

Normal playback already schedules completion with dataPlayedBack, but the seek path used the overload without a completion type. Since completion marks the song finished and advances the session, that path should wait for playback as well. Both paths now explicitly use dataPlayedBack. The load-generation guard remains in place for callbacks from earlier selections and seeks.

Whitespace checks passed. No iOS build or playback test was run for this change.

Next pass: review idle audio-session activation and then run a verification build with the playlist and playback follow-ups. On-device coverage should include seeking near the end of a track and confirming it plays through before advancing.
