# Clear All simulator check queued

The simulator job installs the app, resolves its isolated data container, and seeds the silent track before its first launch. The iPhone simulator test suite then runs both the new Clear All case and the playlist persistence case. Pushed 5b73241f3c41c7ecf4e98127cb316336224bf2dc to the review branch. Whitespace checks passed. No release was published.

Next: verify both runtime tests and confirm the fixture survives the simulator install phase used by xcodebuild test.
