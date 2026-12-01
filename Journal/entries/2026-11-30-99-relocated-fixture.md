# Library portability — relocated-container fixture

Added an optional relocated-path mode to the existing test-only audio seeder. The manifest points to an absent Songs path while a WAV with the same name exists in the simulated current library. Verified that the original URL is absent, its parent matches, and the exact current file exists.

The default fixture remains unchanged so the still-unverified Clear All test has a single scenario to diagnose. Run 46493285613 was canceled before either runner was assigned.

Whitespace checks passed. No release or branch changed. Next: verify the library recovery changes using CI when runners are available, then run the relocated fixture separately from the ordinary one.
