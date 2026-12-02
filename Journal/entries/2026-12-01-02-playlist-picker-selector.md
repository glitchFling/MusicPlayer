# Playlist picker test selector

The playlist picker groups the song text, artwork, and add symbol inside a button. The smoke test now selects that button by its song UUID so it works independently of how SwiftUI exposes its child labels. The identifier matches the seeded WAV fixture. The diff passes the whitespace check. Resume with simulator verification on a dedicated branch.
