# Settings review — cancel abandoned IPA downloads

The artwork sampler and fallback fix passed the device and simulator checks in run 46393574190.

Leaving Updates previously cleaned up only files that had already finished downloading. A download still in flight had no cancellation path and could leave a temporary IPA after the view had gone away. The view now cancels its stored task on disappearance and removes a file if it arrives after cancellation. Canceled work does not present an error.

Whitespace checks passed. The settings change is local and needs an iOS check. BetterMusic and DeBlytes each expose settings in the opt-in configuration but currently have no playback caller for their processing/cache methods. Leave them disconnected by default.

Next: review the shared share-sheet cleanup callback and run CI on the settings changes.
