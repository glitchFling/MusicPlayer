# Super Preset review — isolated extraction

Each apply now writes tracks into a unique folder, so it cannot overwrite a track already loaded by another preset. The extractor rejects duplicate track IDs and validates the audio before playback. It shares the backup filename-extension rules and uses a distinct suffix for artwork. If apply fails, the new folder is removed. Successful restores retain the folder so session persistence can resolve those URLs at relaunch.

Whitespace checks passed. This change and the playback-success check are local and need an iOS build. Successful extractions still accumulate when a preset is repeatedly applied; review safe cleanup separately so active and saved sessions retain their sources.

Next: run CI on the paired preset fixes and review how exported Super Presets handle missing media.
