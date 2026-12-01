# CI coverage — optional add-ons and portable sessions

Added a simulator type-check with MUSICPLAYER_ADDONS defined after the default app type-check, plus the previously staged PortableCore test step. The device build stays in the default configuration. This checks flattened app sources, while standalone framework package builds remain separate work.

Pushed only the workflow change to the review branch at 1f77ae3 using a temporary index. Whitespace checks passed. No release was published.

Observed Actions state:

    [{"databaseId":46362815817,"status":"in_progress","url":"https://github.com/glitchFling/MusicPlayer/actions/runs/46362815817"}]

Next: inspect the portable tests and optional type-check results. Fix any add-on compile failures on the review branch, then audit the standalone framework packages.
