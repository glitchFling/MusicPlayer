# Package and add-on inventory

The release packaging and stable-update changes passed both jobs in GitHub Actions run 46360614076. No release was published.

The standalone Swift packages are BetterMusic, Core, DeBlytes, FocusOnMe, Suitcase, and VirtualList. They target iOS 17. DeBlytes and VirtualList depend on Core. The app builds flattened sources, so its simulator check alone does not compile those package targets or exercise the add-on flag.

Added the PortableCore session regression tests to CI. They cover preserving an empty session after reload, ignoring missing or duplicate IDs, and excluding ineligible shuffle tracks. Removed the inaccurate claim that the simulator job builds every standalone package. Whitespace checks passed. The new test step has not run yet.

Next pass: add a dedicated diagnostic type-check for MUSICPLAYER_ADDONS and run the new checks on the review branch. Keep add-ons off in the default app.
