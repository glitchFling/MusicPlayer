# Clear All runtime check — alternate hosted runner

Both attempts of run 46452122604 ended without acquiring a hosted macOS runner. No build or test step ran. GitHub lists macos-15-intel as a standard runner label, so a separate diagnostic branch uses that runner and matches the simulator type-check architecture to the host.

Pushed diagnostic snapshot 6ccbe5f7e8c29fe3f81ea862927a656ea29d6b88 to codex/review-ios-intel-2026-11-30. No app source, main review workflow, or release changed. The local working index was preserved.

Next: verify whether the Intel jobs acquire runners and inspect the test logs only if execution starts. Do not keep retrying identical canceled jobs without new evidence.
