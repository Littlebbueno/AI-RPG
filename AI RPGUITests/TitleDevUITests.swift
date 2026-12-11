import XCTest

/// Developer smoke UI test for spec 002 (QA owns the full blind suite).
final class TitleDevUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTitleToPlaceholders() throws {
        let app = XCUIApplication()
        app.launch()
        let screen = app.descendants(matching: .any)["title.screen"]
        XCTAssertTrue(screen.waitForExistence(timeout: 10))
        let name = app.staticTexts["title.name"]
        XCTAssertTrue(name.exists)
        XCTAssertEqual(name.label, "Pip Learns")
        XCTAssertEqual(app.staticTexts["title.subtitle"].label, "Teach a tiny robot brain")
        let pip = app.descendants(matching: .any)["title.pip"]
        XCTAssertTrue(pip.exists)
        XCTAssertEqual(pip.label, "Pip, a tiny robot")
        let start = app.buttons["title.start"]
        XCTAssertEqual(start.label, "Start")
        XCTAssertTrue(start.isHittable)

        start.tap()
        XCTAssertTrue(app.descendants(matching: .any)["placeholder.teach"].waitForExistence(timeout: 5))
        XCTAssertFalse(screen.exists)
        app.buttons["placeholder.next"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["placeholder.train"].waitForExistence(timeout: 5))
    }
}
