# Archive review — standalone and app export parity

Run 46409211578 passed the iOS and package checks for replay and Previous history.

Both archive writers now stage the ZIP before publishing it. Earlier failures leave the existing output alone, and successful publication replaces or moves the staged ZIP. Staged track names use case-insensitive collision keys so archives remain usable on case-insensitive destinations. The standalone export accepts the same optional output directory and sanitizes the requested archive name; existing two-argument calls still work.

Whitespace checks passed. The archive changes are local and have not been built. Test successful replacement and failure preservation on an Apple filesystem and verify CI next.
