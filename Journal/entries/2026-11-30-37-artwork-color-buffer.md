# Artwork review — color sampling buffer

Prior UI verification status:

    [{"conclusion":"success","databaseId":46390414985,"status":"completed"}]

The thumbnail average and accent sampler handed Core Graphics a pointer formed by an implicit Swift array conversion, then drew outside that conversion's guaranteed lifetime. Bitmap creation and drawing now happen inside withUnsafeMutableBytes. The bitmap is specified as premultiplied RGBA in sRGB, matching the channels the sampler reads.

Whitespace checks passed. Color sampling is newer than the CI result above and has not been built. Next: review palette fallback caching and rapid selection changes, then verify the color changes.
