# Alternate simulator runner — timeout before XCTest

Run 46459895506 passed the device job and the simulator app build. The Intel simulator spent several minutes waiting for its system app. The combined step hit its 12-minute timeout before a successful app launch or any XCTest result appeared in the log.

This differs from the two Arm runner cancellations, which happened before jobs acquired a runner. The Clear All test remains unverified, with no assertion failure to diagnose. The prior playlist-only run stays green.

No source, branch, or release changed. Next: split simulator setup from test execution to give each its own timeout and clearer diagnostics. Avoid repeated identical reruns.
