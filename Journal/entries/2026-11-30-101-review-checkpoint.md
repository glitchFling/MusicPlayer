# Mid-review checkpoint — verified and pending

The relocated media snapshot run 46500553446 is queued for both jobs. No new runtime test has run.

| Area | Verified | Still pending |
| --- | --- | --- |
| Build and packaging | Device builds, unsigned IPA integrity, generated source list and plist | Physical Mac signing workflow |
| Queue | Portable ordering, empty state, and restored-source tests | Clear All simulator run after the strengthened fixture assertion; playback and route checks on iPhone |
| Playlists | Creation and relaunch with the default icon in simulator | Files, Photos, and camera on iPhone |
| Backups and presets | Compilation and source review of restore, conflicts, and rollback | End-to-end restore and relaunch with real files |
| Optional add-ons | Opt-in simulator type-check and separate package builds | User-facing meter, audio, and cache runtime behavior |

No source changes or duplicate run in this pass. Next: check the existing run, then assess reproducible checks for the unresolved backup and preset workflows.
