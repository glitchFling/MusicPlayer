# Player accessibility — adjustable controls

Run 46486001931 was canceled on both jobs before a runner became available. The Clear All diagnostic test has not run. No duplicate retry was started.

The position, speed, and reverb sliders were unlabeled controls alongside separate visible labels. Added explicit accessibility names and values. Position adjustments made outside a touch scrub now invoke seek directly, which covers input methods that do not issue a drag-completion callback.

Whitespace checks passed. The new change is local and still needs an iOS compile and VoiceOver smoke test. Next: review additional unlabeled controls or accessibility issues independently of the queued-runtime diagnosis.
