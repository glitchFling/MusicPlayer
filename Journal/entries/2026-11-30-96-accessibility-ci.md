# Accessibility and Clear All fixture verification

The fixture uses a fixed song UUID in the fresh simulator container, and the UI test looks for that row's identifier rather than its accessible title. Pushed 3fc53e343184fb9ba29d8eb93dc17506ceb149f6 with the song-row and adjustable-control accessibility changes and the updated fixture test. Whitespace checks passed. No release was published.

Next: confirm device compilation and inspect the Clear All test result if a simulator runner is assigned. Check VoiceOver separately on an iPhone.
