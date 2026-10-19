import XCTest

/// End-to-end wiring checks. Game rules are covered by LagoonaKit's tests.
final class SmokeTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
    }

    func testIntroThenPlayAnEasyGame() {
        XCTAssertTrue(app.buttons["Skip"].waitForExistence(timeout: 10))
        app.buttons["Skip"].tap()

        let startEasy = app.buttons["Start Easy"]
        XCTAssertTrue(startEasy.waitForExistence(timeout: 10))
        startEasy.tap()

        let pause = app.buttons["Pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 10))

        let emptyCell = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label ENDSWITH %@", "empty")).firstMatch
        XCTAssertTrue(emptyCell.waitForExistence(timeout: 5))
        let label = emptyCell.label
        emptyCell.tap()
        app.buttons["1"].tap()
        let changed = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
        XCTAssertFalse(changed.exists, "placing a number should change the cell")

        pause.tap()
        let resume = app.buttons["Resume"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5))
    }

    func testTabsOpen() {
        app.buttons["Skip"].tap()
        for tab in ["Daily", "Stats", "Settings", "Play"] {
            app.tabBars.buttons[tab].tap()
        }
        XCTAssertTrue(app.buttons["Start Easy"].waitForExistence(timeout: 5))
    }
}
