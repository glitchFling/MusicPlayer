# VolumeWarning — return to automatic status

Added a control in the optional track meter to remove a manual override and reclassify that track with the current measured peak and threshold. The control is shown only while an explicit override exists.

Pushed c1720303e9c18472062ae79307bc72d417425526 on the review branch with manual flag persistence and reset. Whitespace checks passed. No release was published.

Next: verify CI, then audit the threshold labels for unmeasured tracks or cached values below the measurement floor.
