# Library persistence — import ordering

Ordinary imports previously published the song and reported success even when an atomic manifest write failed. The app and standalone Core now write the prospective manifest before publishing the track. They remove newly copied audio and artwork if that write fails. Full backup restore shares the throwing manifest writer in the app. Legacy manifest cleanup and explicit deletion behavior are outside this change.

Pushed review snapshot 4873537e2cf69c29fec18518644fab8aa7fbcf74 with the Shortcuts filename and manifest changes. Whitespace checks passed. No release was published.

Next: inspect CI and review whether session IDs and Super Preset audio sources agree across a cold relaunch.
