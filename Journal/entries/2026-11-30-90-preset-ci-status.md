# Preset CI — split simulator steps in progress

Run 46480504976 acquired a simulator runner and reached the separately reported Boot the iPhone simulator stage. The device job was still queued. This is the first observed run of the split-stage workflow that reached simulator boot.

No source edits, duplicate build, or release were made. Next: inspect the existing run when it finishes. If boot passes, check the install/seed result before drawing conclusions about either UI test.
