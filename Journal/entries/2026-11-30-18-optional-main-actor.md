# Optional add-ons — main-actor artwork dispatch

Run 46365074909 passed the device build but found another add-on-only type-check error. MusicPlayer.load called the main-actor AspaltVision service synchronously. Playback now schedules optional analysis on the main actor and can continue loading independently.

Pushed review snapshot f6a3746e7847970f37d7cf56cb74a49847c28b9b after its whitespace check. No release was published.

Also compared the DeBlytes app and standalone package sources. Both open a missing cache destination for writing and both keep reading the entire source file into memory, despite the cache documentation. Treat staging and publication as the next scoped repair. Verify the new CI run before broadening the optional checks.
