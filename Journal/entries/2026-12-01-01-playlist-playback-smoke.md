# Playlist playback smoke coverage

Extended the playlist persistence smoke test to open the saved playlist, select the seeded WAV, start playback, and return directly to Library from the player. The fixture remains available in the song library after the separate session-clear test.

Verified the fixture title and accessibility labels against the repository and checked the diff for whitespace errors. Simulator execution is pending. Resume with an isolated CI run and check the picker selection and back navigation assertions.
