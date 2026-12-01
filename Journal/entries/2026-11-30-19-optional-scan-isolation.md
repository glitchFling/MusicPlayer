# Optional add-ons — volume scan actor isolation

Run 46366254989 reached the optional simulator check and rejected a read of SessionModel.songs from nonisolated code. The session scan entry point now reads the queue on the main actor. Turning on the optional service schedules that work and the entry point checks that the service is still enabled.

Pushed the scoped fix as 63e8c36104184c61a770909a0cd0ef94c954c910 on the review branch. Whitespace checks passed. No release was published. This pass does not validate loudness estimates or enable VolumeWarning in the default app.

Next: verify the retry and continue the DeBlytes cache review.
