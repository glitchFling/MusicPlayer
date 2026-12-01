# iOS UI test integration — generated project

Added a dedicated UI-testing bundle to the generated Xcode project. Its target has the app as a dependency and the scheme includes the test bundle in the test action only. The device archive action still builds the app target alone.

Verified the generator's Bash syntax, generated a fresh project, and parsed the shared scheme XML to verify the test reference. The project has not yet been built or tested with Xcode. Next: invoke the scheme's test action using the available iPhone simulator in CI and inspect the first run.
