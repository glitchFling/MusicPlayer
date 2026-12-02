# Artwork preference simulator failure

Run 46670785243 passed the device build. The test failed at the first assertion after tapping the switch, before relaunch. The switch still reported off. Updated the test to tap near the trailing switch control and wait for its accessibility value. The cause remains unconfirmed. Whitespace check passed. Resume by running the revised test on the review branch.
