import XCTest
import PortableCore

final class SongSessionTests: XCTestCase {
    private struct Track: Identifiable {
        let id: Int
    }

    private struct SourcedTrack: Identifiable {
        let id: Int
        let source: String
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

    func testRestoredTrackTakesPrecedenceOverMatchingLibraryID() {
        let restored = SourcedTrack(id: 1, source: "preset")
        let library = [SourcedTrack(id: 1, source: "library"), SourcedTrack(id: 2, source: "library")]
        let session = SongSession(library: [restored] + library, savedIDs: [2, 1])

        XCTAssertEqual(session.ids, [2, 1])
        XCTAssertEqual(session.songs.map(\.source), ["library", "preset"])
    }
}
