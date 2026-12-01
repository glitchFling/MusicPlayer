# Playback lifecycle — idle audio session and follow-up build

MusicPlayer configured and activated the playback session during initialization, so simply opening the app could duck audio from another app. The audio graph is now configured without starting the engine. Loading and resuming activate the session first; unloading a running engine pauses it and asks iOS to notify other audio apps. When an interruption ends, playback can be restarted by the user.

Whitespace checks passed. The dedicated review branch received commit 7e0e94a for the playlist picker, route, seek, and session activation follow-ups. The original worktree and index were preserved. No release was published.

[GitHub Actions run 46356290317](https://github.com/glitchFling/MusicPlayer/actions/runs/46356290317) was queued at the time of writing.

Next: check the build result and verify the unsigned IPA. On-device playback checks should include starting with another app already playing, switching back after an interruption, unplugging headphones, and clearing the session.
