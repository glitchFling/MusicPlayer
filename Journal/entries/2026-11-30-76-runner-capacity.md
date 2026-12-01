# Clear All runtime check — hosted runner retry

GitHub canceled both jobs in run 46452122604 before acquiring any macOS runner. Neither job executed a step, so the simulator test did not run and no code failure was observed. Requested one retry of the failed jobs on the same commit.

No source changes or releases were made. Next: inspect the retry before making any changes to the fixture or app.
