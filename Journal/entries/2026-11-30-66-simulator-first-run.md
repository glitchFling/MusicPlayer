# Simulator smoke check — first run

GitHub Actions run 46435188857 was checked during this pass:

    {"conclusion":"","jobs":[{"active":[],"conclusion":"success","name":"build","status":"completed"},{"active":["Build and launch MusicPlayer on an iPhone simulator"],"conclusion":"","name":"simulator-build","status":"in_progress"}],"status":"in_progress"}

The smoke step is intended to prove that the generated target can build, install, and launch on an available iPhone simulator. Once the first run settles, record the simulator result before adding further runtime assertions. If the runner cannot boot a device, preserve compile coverage and diagnose the runner separately. No code or release was changed this pass.
