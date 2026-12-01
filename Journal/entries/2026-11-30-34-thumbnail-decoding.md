# Large library review — thumbnail decoding

ArtworkView previously loaded the full image synchronously in its body, including for small rows. The view now requests a display-size ImageIO thumbnail off the main actor, decodes orientation, and caches decoded images with a 16 MiB cost limit. The request includes the file URL and pixel size. The view shows its existing placeholder while loading, and a canceled image request cannot overwrite the current result.

Whitespace checks passed. This change has not yet run on iOS. Next: push a review snapshot with the thumbnail, lazy list, and playlist storage feedback changes, and inspect CI for any isolation or type issues.
