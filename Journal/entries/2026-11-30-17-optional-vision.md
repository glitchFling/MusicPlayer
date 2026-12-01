# Optional add-ons — artwork analysis compile fix

Run 46363949186 passed the device build, default simulator type-check, and all PortableCore tests. The new optional configuration check identified an invalid optional binding of a nonoptional pixel pointer in AspaltVision.

Moved pointer creation after an explicit three-byte length check. Pushed the change to the review branch at d117fad. The default app configuration still leaves add-ons off. No release was published.

Observed retry:

    [{"databaseId":46365074909,"status":"queued","url":"https://github.com/glitchFling/MusicPlayer/actions/runs/46365074909"}]

Next: verify the retry and review DeBlytes cache writes, then plan isolated simulator builds for the standalone frameworks.
