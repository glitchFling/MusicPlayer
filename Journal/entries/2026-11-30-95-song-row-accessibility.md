# Song list accessibility — selection state

Selected rows now expose the selected trait to VoiceOver while sharing songs. The visual checkmark is hidden from accessibility because the button provides the selection state. Added a stable row identifier derived from the song UUID for simulator diagnostics.

Whitespace checks passed. No simulator interaction or device compile was run for this follow-up. Next: combine it with the player accessibility fixes and add the identifier to the Clear All fixture assertion when sending the next review snapshot.
