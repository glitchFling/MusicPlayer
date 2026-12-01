# Release workflow — version and package path

Changed tag builds to strip the leading v before passing the marketing version to Xcode. The build job now packages the exact Release-iphoneos output and checks for Info.plist first. This avoids relying on a filesystem search and works with spaces in the checkout path.

Checked both tagged and branch version expansion with Bash and ran git diff --check. This workflow edit is local. No release was created.

The app updater filters out drafts and prereleases, but searches only the first page of the releases listing. A large number of nightlies could hide the latest stable release. The batch script stages the download before replacing the IPA. Review its current destination and failure behavior in a temporary folder next, then align the updater with GitHub's latest stable endpoint.
