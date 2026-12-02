# Full data reset smoke test

Added an isolated simulator test that confirms Clear All Data and checks the Library after relaunch. CI excludes the reset from the shared persistence suite, then reinstalls and seeds the simulator app for the reset test. The diff passed the whitespace check. Resume by pushing the test and workflow together on the review branch and verifying the simulator result.
