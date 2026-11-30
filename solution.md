# MusicPlayer Build Architecture

MusicPlayer is a SwiftUI app targeting iOS 17. The app compiles the root Swift sources and the shared queue source from PortableCore into a single target.

## Build and verification

- `bash Scripts/generate-ios-project.sh` generates MusicPlayer.xcodeproj and copies the target sources and assets into MusicPlayerSrc.
- GitHub Actions builds the Release device app, packages it as an unsigned IPA, and uploads it as a workflow artifact.
- The simulator job runs the PortableCore tests, type-checks the default app and the optional add-on configuration, and builds the standalone packages for the iOS Simulator.
- The generated scheme also includes MusicPlayerSmokeTests. CI installs the app on an available iPhone simulator, seeds a test library in the simulator data container, and runs the playlist and Clear All relaunch cases. The seed is separate from the app bundle. Check the simulator job result before treating a device artifact as runtime-tested.
- On a Mac with Xcode and development signing configured, run `bash Scripts/build-ios.sh` with DEVELOPMENT_TEAM and PRODUCT_BUNDLE_IDENTIFIER set. The signed IPA goes to build/ios/MusicPlayer.ipa.

## Standalone packages

Frameworks contains six iOS Swift packages. DeBlytes and VirtualList depend on Core, which provides their Song and SongLibrary types. BetterMusic, FocusOnMe, and Suitcase have no package dependencies. These packages build separately in CI. The iOS app does not link them because it has app-local versions of their sources.

PortableCore is a separate Swift package for session logic and regression tests. The iOS app compiles its source directly.

The default app leaves the optional add-ons disconnected. MUSICPLAYER_ADDONS enables their integration for an opt-in build.
