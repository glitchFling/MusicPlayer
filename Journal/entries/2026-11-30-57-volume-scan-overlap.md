# VolumeWarning review — overlapping scans

The digital peak labels passed CI in run 46421725299. Default and optional app configurations built successfully.

Automatic and manual scans could start concurrently because the service always set isScanning to true. It now checks and sets that flag together on the main actor. A second request cannot reset progress or publish completion out of order.

Whitespace checks passed. The scan guard is local and awaits CI. Next: review what happens when new songs are imported during a scan, then verify the follow-up on the review branch.
