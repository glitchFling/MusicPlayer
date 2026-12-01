# Playlist runtime verification — in progress

Checked GitHub Actions run 46444413724:

    {"conclusion":"","jobs":[{"active":[],"conclusion":"success","name":"build"},{"active":["Launch MusicPlayer and test playlist persistence on an iPhone simulator"],"conclusion":"","name":"simulator-build"}],"status":"in_progress"}

The runtime step is bounded to 12 minutes. The device build and the UI test report separately. Leave the current run alone until it finishes, then use its log to distinguish app startup, simulator, signing, and assertion failures. No source changes or releases in this pass.
