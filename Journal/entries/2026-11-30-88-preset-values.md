# Preset validation — finite playback values

Ordinary and Super Presets now validate that decoded playback settings are finite before they are listed, opened, or applied. Backup decoding rejects the same invalid values across both preset types. These checks catch non-finite property-list values before they reach controls or AVFoundation. Finite values retain their existing treatment.

Whitespace checks passed. The deep-link and validation changes are local and have not yet run in CI. Next: build a snapshot with both and check its device job independently of simulator runner availability.
