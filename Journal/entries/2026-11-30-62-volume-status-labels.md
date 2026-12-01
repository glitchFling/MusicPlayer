# VolumeWarning — unmeasured versus cleared

Run 46428302480 passed iOS and package CI for manual flag persistence and reset.

The optional meter now distinguishes a pending measurement, a measured track below the threshold, and a manual flag or clear. The waveform row uses a neutral appearance for unmeasured tracks, and values at the stored measurement floor show as at or below −100 dBFS.

Whitespace checks passed. The display follow-up is local and needs an iOS build. Next: verify the labels, then return to the remaining app/runtime checklist rather than repeatedly revisiting the same meter changes.
