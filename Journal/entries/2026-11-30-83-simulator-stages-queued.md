# Simulator workflow — device build passed, simulator queued

GitHub Actions run 46467515346 acquired a runner for the device job and finished it successfully. The simulator job is still queued. The step split has not been exercised yet, and no test result can be inferred.

Reviewed the CI action references while waiting. The logs previously warned that checkout and artifact actions using Node 20 are being run on a newer runtime. This has not stopped the build. Review compatible action updates separately after the current runtime check settles so they do not confound the simulator diagnosis.

No source change or release in this pass. Next: inspect the existing simulator job, especially its boot and install steps.
