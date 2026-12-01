# Clean source reproduction and IPA metadata

Generated the Xcode project from a Git archive of review snapshot 00979c1. All 25 copied Swift sources match the generated Sources phase, including BackupView, PlaylistView, and SongSession. This was a fresh project-generation test, separate from the successful clean macOS CI build.

Read the compiled plist in the verified IPA. The branch marketing version is 1.0 and the minimum iOS version is 17.0. The release workflow supplies the CI build number. This check does not assert bit-for-bit package reproducibility.

No source changes were needed. Next: review remaining unresolved issues for what can be verified without an iPhone, prioritize in the journal, and avoid exercises that duplicate prior results.
