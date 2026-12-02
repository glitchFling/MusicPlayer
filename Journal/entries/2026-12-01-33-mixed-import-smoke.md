# Mixed import picker smoke test

Added a simulator test that selects three WAV-named fixtures from the Files picker and checks that the failure summary names both rejected files while the valid track appears in the session. The persistence suite now seeds the picker fixtures. The isolated reset invocation retains its ordinary seed.

Whitespace validation passed. The Files picker labels and multi-select interaction are still unverified on the simulator. Resume by pushing the test, fixture script, and workflow together to the review branch and checking the picker steps in CI.
