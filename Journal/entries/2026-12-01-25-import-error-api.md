# Import error API follow-up

Traced the batch import's shared error channel to SongLibrary's three failure paths: security scope acquisition, AVAudioFile validation, and copying or saving the manifest. The optional ZIP path also shares that channel across its extracted entries, so deferring the alert alone would still lose errors inside archives.

Keep the existing optional-return APIs for their callers and expose a throwing import entry point for the picker. Have the picker collect errors by selected file and have archive handling report failures by entry in the same summary. This pass changed only the journal. No runtime verification was performed.
