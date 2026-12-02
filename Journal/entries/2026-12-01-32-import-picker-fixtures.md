# Mixed import picker fixtures

Added optional simulator fixtures under Documents/Smoke Import Fixtures. The fixture set has one valid WAV and two WAV-named files with invalid contents. The default seeding path still writes only the library fixture.

The Python fixture check confirmed the valid WAV opens and both invalid files are rejected. The diff passed the whitespace check. No simulator run yet. Resume by wiring a targeted simulator invocation and checking whether all fixture URLs are selectable in Files.
