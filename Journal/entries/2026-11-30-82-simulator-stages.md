# Simulator workflow — separate runtime stages

Split simulator compilation/selection, boot, install/seed, and XCTest into separate bounded steps. This avoids charging slow simulator setup against the test timeout and shows exactly which operation failed. The same selected iPhone, artifact path, and app ID are shared through the job environment.

Pushed aad62bed555b5c961014cfb0e1012057c5ced883 on the main review branch using the original Arm runner. Earlier Intel and Arm observations remain in the journal. Whitespace checks passed. No releases or app source changed.

Next: inspect this run for runner acquisition and separate boot, install, and test results.
