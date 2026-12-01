# Simulator runtime test — playlist persistence case

Added a UI test under Tests/iOSSmoke that creates a uniquely named playlist through the main screen, verifies it appears, relaunches the app, and checks it is still listed. Added an accessibility identifier for the playlist link so the test does not depend on its button style. The test deliberately uses the default icon so it requires no device photo permissions or media fixtures.

Whitespace checks passed. The test is not wired to the generated project yet and has not run. Next: add the UI test bundle and scheme test action to the generated Xcode project, then run this case on CI.
