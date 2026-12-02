# Files picker Select diagnostics

The prior run reached the fixture folder and tapped More, then failed to find Select as a button. The log did not capture the menu hierarchy. The test now looks for an exposed Select action before opening the toolbar menu, allows either Select or Select Items across element types, and logs the hierarchy if the action is still missing.

Whitespace verification passed. The selector change is a hypothesis until it runs in the simulator. Resume by pushing the test-only diff to the review branch.
