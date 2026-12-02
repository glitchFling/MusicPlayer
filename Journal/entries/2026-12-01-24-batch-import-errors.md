# Batch import error handling review

ContentView imports file-picker selections sequentially and tracks progress for each selected URL. SongLibrary exposes a single lastError, which a subsequent failed file can overwrite. ContentView observes that error during the import, so a batch can interrupt itself with an alert and lose context on earlier failures.

A scoped follow-up should defer batch feedback until the progress overlay closes and preserve each failed selection and its reason. Keep single-file picker errors and playback/export alerts independent. Check with one valid WAV and two unreadable files, then verify that the valid song remains in the session and both failures appear in the summary.

This pass reviewed the relevant code and changed only the journal. No simulator test was run.
