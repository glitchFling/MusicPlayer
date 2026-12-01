# Clear All simulator — fixture visibility and diagnostics

Run 46480504976 executed the simulator test after compiling and installing the app. The playlist test passed again. Clear All failed at its first assertion because XCTest did not find the seeded track as a standalone StaticText. Subsequent confirmation failures may be consequences of that first issue. The device job was canceled before acquiring a runner.

The test now accepts a combined accessibility label, scrolls the lazy library before concluding the row is absent, checks that Clear All is enabled and hittable, and attaches the accessibility tree to failures. It stops on the first failure. These changes do not alter app behavior or the fixture manifest.

Whitespace checks passed. Next: run the improved test and use its diagnostics to distinguish fixture loss from row visibility. No release was published.
