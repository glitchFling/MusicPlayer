import XCTest
import PortableCore

final class SongSessionTests: XCTestCase {
    private struct Track: Identifiable {
        let id: Int
    }

    func testClearedSessionStaysEmptyAfterReload() {
        let library = [Track(id: 1), Track(id: 2)]
        var session = SongSession(library: library)
        session.add(library[0])
        XCTAssertEqual(session.ids, [1, 2])

        session.clear()
        XCTAssertTrue(SongSession(library: library, savedIDs: session.ids).songs.isEmpty)
    }

    func testRestorePreservesOrderAndIgnoresDuplicateAndMissingTracks() {
        let library = [Track(id: 1), Track(id: 2)]
        XCTAssertEqual(SongSession(library: library, savedIDs: [2, 3, 2, 1]).ids, [2, 1])
    }

    func testShuffleHasNoFallbackToIneligibleTracks() {
        let session = SongSession(library: [Track(id: 1), Track(id: 2)])
        XCTAssertNil(session.randomSong(excluding: 1) { _ in false })
        XCTAssertEqual(session.randomSong(excluding: 1) { _ in true }?.id, 2)
    }
}
