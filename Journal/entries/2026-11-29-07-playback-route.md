# Playback lifecycle — output routing and engine recovery

Reviewed audio engine startup, load and resume paths, and audio session interruption and route observers. A disconnected output previously triggered an unconditional engine start and allowed playback to continue on another output. MusicPlayer now pauses when the old audio device becomes unavailable. Other route changes leave recovery to the next explicit play or load.

A direct song selection previously called AVAudioPlayerNode.play without checking whether the engine was running. Loading now starts the engine if needed before replacing the active track, and reports an engine error if startup fails.

Whitespace checks passed. Device compilation and physical headphone-disconnect testing remain pending. This pass did not push.

Next pass: review audio session activation/deactivation around idle and paused playback, interruption recovery, and seek completion. Check both a cold album tap and audio interruption on device when available.
