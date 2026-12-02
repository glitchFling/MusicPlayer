# v1.10 release verification

- The working branch points to release commit `604293a`. The only untracked item is a macOS AppleDouble sidecar.
- GitHub Actions run 46561403475 completed the device build and published the stable v1.10 release. The IPA reports bundle version 1.10 and the saved file matches the published SHA-256.
- The simulator job was still in progress at check-in. This pass changed no app code.
- For the final pass, record the simulator outcome and close the review at the scheduled deadline.
