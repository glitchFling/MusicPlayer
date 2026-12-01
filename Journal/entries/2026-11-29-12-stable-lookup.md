# Release review — stable lookup and s2ios routing

The in-app updater now asks GitHub for the latest release directly. A listing page full of nightlies can no longer hide the stable release. It still validates the draft and prerelease flags and handles a missing stable release separately. Verified the live endpoint returns v1.0.0 and a MusicPlayer.ipa asset.

Ran a temporary copy of s2ios.bat inside build/s2ios-review. The default invocation saved the nightly in nightly/MusicPlayer.ipa, and the stable invocation saved v1.0.0/MusicPlayer.ipa. Both IPA archives passed ZIP integrity checks. The configured iCloud destination was not used during this test.

Whitespace checks passed. The updater change has not been compiled or pushed.

Next pass: examine failed-transfer handling, then run CI on the packaging and updater changes. Start the standalone package and optional add-on review afterward.
