import XCTest

final class MusicPlayerSmokeTests: XCTestCase {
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
