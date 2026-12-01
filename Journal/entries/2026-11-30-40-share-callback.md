# Settings review — share completion and iOS verification

The shared activity controller now dispatches its completion callback onto the main queue before callers mutate SwiftUI state. Pushed the update view cancellation and callback changes at fce5f45487c2a8e4f90b5758edd43b22c1dd842e on the existing review branch. Whitespace checks passed. No release was published.

Next: check CI, then inspect temporary filenames in song sharing. The single-song path currently appends the title directly, and archive exports with the same name can share a destination. Keep valid user-visible filenames while isolating their temporary paths.
