# VolumeWarning review — digital peak units

The optional meter displayed a fixed offset as a physical sound pressure level and described a digital threshold as a hearing safeguard. The display now subtracts the existing persistence offset and labels the result dBFS. Kept stored thresholds and cached peaks compatible, and removed the hearing-protection claim. Threshold decisions and the default build stay as before.

Whitespace checks and a text scan passed. The new labels have not been built or tested in the opt-in UI.

Next: verify optional configuration in CI; then assess the settings labels and whether the digital scale range matches actual sources.
