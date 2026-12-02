# Full data reset test isolation

Reviewed the reset action and simulator workflow. The workflow seeds a single app container before running the persistence tests. A full data reset removes that fixture's library manifest and WAV, so running it in the same suite would create an ordering dependency.

Use a separate simulator test invocation for the full reset. Uninstall and reinstall the simulator app and seed its new data container before that invocation. Verify the confirmation, return to Library, and empty library after relaunch. Target the exact test in the isolated invocation and exclude it from the persistence suite.

No source changes. Resume by adding the isolated test and workflow step together.
