# Library portability — recover moved app-owned files

Both library implementations now try to recover a missing audio or artwork URL from the current app-owned Songs or Artwork directory. Recovery requires the old path to have the matching parent directory name and looks for the exact stored filename. No recursive search or title-based matching occurs. Successfully resolved records retain their IDs and dates, and the manifest is rewritten after recovery.

The change cannot recover entries already discarded by older builds or media that was not moved with the container. Whitespace checks passed. The fix is local and still needs a build and a moved-container fixture test.

Next: check the existing accessibility CI and prepare a focused fixture for the recovery path.
