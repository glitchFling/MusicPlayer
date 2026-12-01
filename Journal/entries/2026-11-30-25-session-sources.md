# Session persistence — Super Preset sources

Run 46373641163 passed the device build, both app configurations, the portable tests, and the standalone framework builds after the library and Shortcuts changes.

The queue previously persisted IDs alone and reloaded them exclusively from SongLibrary. Applying a Super Preset can leave its songs in a different directory and was therefore unable to preserve those sources across relaunch. The saved session now stores ordered IDs plus source records only for tracks that resolve to a different URL than the library entry. Cold startup checks those files and avoids substituting another recording if a restored source is missing. Legacy saved ID arrays are still read.

Whitespace checks passed. The new session persistence change has not been built or pushed. Filesystem sandbox relocation and the lifetime of extracted preset audio are separate concerns.

Next: test migration, empty sessions, and same-ID restored files, then verify a fresh iOS build.
