# Mixed import fixture entry point

The generated Info.plist enables file sharing and opening documents in place, so the app's Documents folder is the candidate source for simulator picker fixtures. Keep import inputs separate from the seeded library and use a valid WAV plus unreadable files with audio extensions. The expected outcome is a new session track and a summary naming each rejected file.

Verified both Info.plist flags in the generator. No source changes. Resume by adding the fixture files and validating that they appear in the simulator Files picker.
