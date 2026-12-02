# Artwork theme preference smoke coverage

Added a simulator smoke test that changes Sync With Artwork, relaunches, verifies the setting persisted, and restores the original value. It uses the existing Settings label and toggle identifier. The test covers preference persistence. Color rendering remains outside its assertions.

The working diff passed the whitespace check. Resume by pushing the test on the dedicated review branch and verifying it on the simulator.
