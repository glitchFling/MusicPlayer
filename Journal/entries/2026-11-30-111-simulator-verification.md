# v1.10 simulator verification

The review remains active until 9:44 PM America/Chicago.

- The preceding 110 journal entries document review and fixes across the app, optional packages, assets, documentation, release scripts, and automated tests.
- The review covered audio playback and seeking, artwork loading, session persistence, backup and restore, presets, playlist creation and playback, and IPA packaging.
- Release commit `604293a` shipped as stable `v1.10`. Both the iOS device build and simulator job passed in GitHub Actions run 46561403475, including its persistence smoke tests.
- The saved IPA reports version 1.10 and matches the GitHub release SHA-256. This pass changed no app code.
- Resume from v1.10 and inspect coverage gaps. The simulator smoke tests cover selected workflows. The latest playlist layout and Clear All Data still lack direct on-device verification.
