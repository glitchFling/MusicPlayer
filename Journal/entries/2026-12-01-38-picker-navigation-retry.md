# Mixed import picker navigation retry

The failure hierarchy showed Recents still selected and a visible Browse tab. The test had checked Browse only once without waiting for the picker to finish presenting. It now waits for Browse and searches for the device location across accessibility element types, with the MusicPlayer folder lookup scoped to the collection view.

Whitespace validation passed. No simulator rerun yet. Resume by pushing the scoped test change and checking the picker hierarchy if it still fails.
