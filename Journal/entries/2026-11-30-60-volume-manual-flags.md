# VolumeWarning — manual flags

Run 46424907620 passed device, simulator, and package verification for serialized scans. The optional scanner formerly replaced manual flags when a scan or threshold change reclassified the same song. It now keeps explicit manual flags separately and consults them before applying measured status. Existing cached peaks and aggregate flags are preserved. Old entries cannot reliably be distinguished as manual or measured.

Whitespace checks passed. The manual flag change is local and untested in the opt-in UI. Next: examine how the UI can return a manually flagged track to automatic classification, and verify the classifier changes in CI.
