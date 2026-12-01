import XCTest

final class MusicPlayerSmokeTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testClearAllDataRemovesSeededLibrary() {
        let app = XCUIApplication()
        app.launch()
        let track = app.descendants(matching: .any)["session-song-00000000-0000-0000-0000-000000000001"].firstMatch
        if !track.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(track.waitForExistence(timeout: 5))
        app.swipeDown()
        app.buttons["Settings"].tap()
        let reset = app.buttons["Clear All Data"]
        XCTAssertTrue(reset.waitForExistence(timeout: 5))
        reset.tap()
        let confirmation = app.alerts["Clear all MusicPlayer data?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Clear All Data"].tap()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        let empty = app.staticTexts["No tapes in the session yet."]
        if !empty.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(empty.waitForExistence(timeout: 5))
        XCTAssertFalse(track.exists)
    }

    func testClearAllStaysEmptyAfterRelaunch() {
        let app = XCUIApplication()
        app.launch()
        let song = app.descendants(matching: .any)[
            "session-song-00000000-0000-0000-0000-000000000001"
        ].firstMatch
        if !song.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(song.waitForExistence(timeout: 5), app.debugDescription)

        let clear = app.buttons["Clear All"]
        XCTAssertTrue(clear.isEnabled && clear.isHittable, app.debugDescription)
        clear.tap()
        let confirmation = app.alerts.firstMatch
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5), app.debugDescription)
        confirmation.buttons["Clear All"].tap()
        XCTAssertTrue(app.staticTexts["No tapes in the session yet."].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        let empty = app.staticTexts["No tapes in the session yet."]
        if !empty.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(empty.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertFalse(song.exists)
    }

    func testPlaylistCanBeCreatedAndFoundAfterRelaunch() {
        let app = XCUIApplication()
        let playlistName = "Smoke \(UUID().uuidString.prefix(8))"
        app.launch()

        openPlaylists(in: app)
        app.buttons["Create playlist"].tap()
        let name = app.textFields["Playlist name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText(playlistName)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts[playlistName].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        openPlaylists(in: app)
        let playlist = app.staticTexts[playlistName]
        XCTAssertTrue(playlist.waitForExistence(timeout: 5))
        playlist.tap()

        let addSongs = app.buttons["Add Songs"]
        XCTAssertTrue(addSongs.waitForExistence(timeout: 5))
        if !addSongs.isHittable { app.swipeUp() }
        addSongs.tap()
        let seededTrack = app.buttons["playlist-picker-song-00000000-0000-0000-0000-000000000001"]
        XCTAssertTrue(seededTrack.waitForExistence(timeout: 5))
        seededTrack.tap()
        app.navigationBars["Add Songs"].buttons["Done"].tap()

        let play = app.buttons["Play Playlist"]
        XCTAssertTrue(play.waitForExistence(timeout: 5))
        XCTAssertTrue(play.isEnabled)
        play.tap()
        let backToLibrary = app.buttons["Back to library"]
        XCTAssertTrue(backToLibrary.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Smoke Test Audio"].exists)

        let favorite = app.buttons["toggle-song-favorite"]
        XCTAssertTrue(favorite.waitForExistence(timeout: 5))
        favorite.tap()
        let starred = NSPredicate(format: "label == %@", "Remove from favorites")
        XCTAssertEqual(XCTWaiter.wait(for: [
            XCTNSPredicateExpectation(predicate: starred, object: favorite)
        ], timeout: 5), .completed)

        backToLibrary.tap()
        XCTAssertTrue(app.descendants(matching: .any)["open-playlists"].firstMatch.waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        openPlaylists(in: app)
        app.staticTexts[playlistName].tap()
        let savedPlay = app.buttons["Play Playlist"]
        XCTAssertTrue(savedPlay.waitForExistence(timeout: 5))
        if !savedPlay.isHittable { app.swipeUp() }
        savedPlay.tap()
        XCTAssertTrue(favorite.waitForExistence(timeout: 5))
        XCTAssertEqual(XCTWaiter.wait(for: [
            XCTNSPredicateExpectation(predicate: starred, object: favorite)
        ], timeout: 5), .completed)
    }

    private func openPlaylists(in app: XCUIApplication) {
        let link = app.descendants(matching: .any)["open-playlists"].firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 10))
        link.tap()
        XCTAssertTrue(app.navigationBars["Playlists"].waitForExistence(timeout: 5))
    }

    func testArtworkThemePreferencePersistsAfterRelaunch() {
        let app = XCUIApplication()
        app.launch()

        let settings = app.buttons["Settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let artworkSync = app.switches["sync-with-artwork"]
        XCTAssertTrue(artworkSync.waitForExistence(timeout: 5))
        let originalValue = artworkSync.value as? String
        let changedValue = originalValue == "1" ? "0" : "1"
        toggleArtworkSync(artworkSync, expecting: changedValue)

        app.terminate()
        app.launch()
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        XCTAssertTrue(artworkSync.waitForExistence(timeout: 5))
        XCTAssertEqual(artworkSync.value as? String, changedValue)
        toggleArtworkSync(artworkSync, expecting: originalValue == "1" ? "1" : "0")
    }

    private func toggleArtworkSync(_ control: XCUIElement, expecting value: String) {
        control.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        let updated = NSPredicate(format: "value == %@", value)
        XCTAssertEqual(XCTWaiter.wait(for: [
            XCTNSPredicateExpectation(predicate: updated, object: control)
        ], timeout: 5), .completed)
    }
}
