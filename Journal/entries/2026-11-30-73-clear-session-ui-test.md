# Simulator runtime coverage — persisted empty session

Added a test-only generator for a one-second silent WAV and a matching library manifest in a fresh simulator app container. Added a UI assertion that starts with the seeded song, confirms Clear All, relaunches the app, and verifies that the queue stays empty. The fixture is not bundled with the app and does not exercise the document picker.

Generated the fixture in an isolated build folder and verified the manifest and WAV frame count. Whitespace checks passed.

Next: wire the fixture generator into the simulator job after installation and before launch, then run the two UI tests together. No release was published.
