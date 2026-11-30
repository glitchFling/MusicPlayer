import XCTest

final class MusicPlayerSmokeTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testClearAllStaysEmptyAfterRelaunch() {
        let app = XCUIApplication()
        app.launch()
        let song = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@", "Smoke Test Audio")
        ).firstMatch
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
        XCTAssertTrue(app.staticTexts[playlistName].waitForExistence(timeout: 5))
    }

    private func openPlaylists(in app: XCUIApplication) {
        let link = app.descendants(matching: .any)["open-playlists"].firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 10))
        link.tap()
        XCTAssertTrue(app.navigationBars["Playlists"].waitForExistence(timeout: 5))
    }
}
