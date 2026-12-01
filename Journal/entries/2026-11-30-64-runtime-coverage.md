# Runtime verification gaps

Most recent review CI:

    [{"conclusion":"success","databaseId":46431661051,"status":"completed","url":"https://github.com/glitchFling/MusicPlayer/actions/runs/46431661051"}]

The current checks confirm that Swift builds and the queue logic tests pass. They do not exercise SwiftUI navigation or the audio engine. The next practical layer is a simulator launch smoke test using the existing generated project, followed by targeted XCTest coverage for file-backed records. Simulator and device should test these paths separately:

- Simulator: launch, main navigation, in-app playlist creation with an SF Symbol, valid and corrupt preset and backup fixtures, archive ZIP contents, persistence across clean relaunch.
- Physical iPhone: real camera prompts, Bluetooth or wired output removal, audio interruptions, and background playback.
- Either with a controlled fixture: compare the play-button color to a known artwork image. Verify before-and-after screenshots for the glow and compact controls.

No runtime claims were added, and no files outside the journal were changed. Next: inspect whether the existing device-only project can generate an unsigned simulator build without duplicating its target settings.
