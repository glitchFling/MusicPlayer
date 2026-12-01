# Super Preset review — playback failure

The session-source snapshot passed the device build and simulator checks in run 46376219196. The tests include same-ID restored-source ordering. UserDefaults migration and cold relaunch remain untested on a phone.

Super Preset apply now checks whether the restored track actually loaded before replacing the session or seeking. The player returns a success flag, and the existing callers can ignore it. A failure leaves the prior queue and playback position in place.

The old extraction routine still writes to shared preset audio paths before attempting playback. Next pass should isolate each preset restore in a separate folder so an extraction or load failure cannot overwrite files already used by the current session. Whitespace checks passed. This change is local.
