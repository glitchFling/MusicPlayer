# Relocated media recovery — verification queued

Pushed a54538ca09239d71eabb819e7816189ac90b147b with library recovery in both versions of SongLibrary and the optional relocated fixture mode. The default simulator flow still uses the ordinary fixture. The temporary index preserved the local staging area. Whitespace checks passed and no release was published.

Next: confirm device and simulator job status. Only exercise the relocated fixture in CI after the ordinary UI test is stable.
