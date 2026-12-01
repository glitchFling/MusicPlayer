# Large library review — lazy song rows

The Home screen lists every session song inside a scroll view. The song stack was eager, and each row loads artwork from disk while building its view. Switched the row stack to LazyVStack so the view can prioritize rows near the viewport. Existing row IDs, selection, and ordering are preserved.

Whitespace checks passed. No scrolling benchmark or iOS runtime test was run.

Next: move artwork decoding off the UI path and bound the thumbnail cache. Then verify that change, the lazy list, and the playlist read-error follow-up in one iOS snapshot.
