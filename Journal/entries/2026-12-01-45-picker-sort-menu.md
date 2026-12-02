# Files picker sort menu diagnosis

Run 46731847071 passed the device build. The simulator hierarchy confirmed that More opens view and sort settings. It contains no Select action. Removed that menu detour so the next test tries tapping files directly in the multi-file document picker. A missing fixture now includes the accessibility hierarchy in the test failure.

The diff passed whitespace validation. Resume by checking the direct selection flow on the review branch.
