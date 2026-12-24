import XCTest

/// End-to-end wiring checks. Game rules are covered by LagoonaKit's tests.
@MainActor
final class SmokeTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(skipIntro: Bool = true) {
        app.launchArguments = skipIntro ? ["-uiTesting", "-skipIntro"] : ["-uiTesting"]
        app.launch()
    }

    func testIntroThenPlayAnEasyGame() {
        launch(skipIntro: false)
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

    /// Regression: pencil marks used to make their cell taller and knock the row out of line.
    func testNotesDoNotChangeCellSizes() {
        launch()
        let startEasy = app.buttons["Start Easy"]
        XCTAssertTrue(startEasy.waitForExistence(timeout: 10))
        startEasy.tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 10))

        let cells = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Row '"))
        let empty = cells.matching(NSPredicate(format: "label ENDSWITH 'empty'")).firstMatch
        XCTAssertTrue(empty.waitForExistence(timeout: 5))
        let row = String(empty.label.split(separator: ",")[0])  // "Row 4"
        empty.tap()

        app.buttons["Notes"].tap()
        for digit in ["1", "2", "5", "9"] { app.buttons[digit].tap() }
        app.buttons["Notes"].tap()

        let frames = cells.matching(NSPredicate(format: "label BEGINSWITH %@", "\(row), column "))
            .allElementsBoundByIndex
            .map(\.frame)
        XCTAssertEqual(frames.count, 9, "expected 9 cells in \(row)")
        for f in frames {
            XCTAssertEqual(f.height, frames[0].height, accuracy: 0.5, "every cell in \(row) keeps the same height")
            XCTAssertEqual(f.minY, frames[0].minY, accuracy: 0.5, "every cell in \(row) stays on the same line")
        }
    }

    /// Regression (TestFlight build 4): after starting from the New game sheet and going
    /// back, Continue did nothing and Home had no tab bar.
    func testContinueAfterStartingFromSheet() {
        launch()
        let newGame = app.buttons["New game"]
        XCTAssertTrue(newGame.waitForExistence(timeout: 10))
        newGame.tap()
        let start = app.buttons["newGameStart"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 15), "game opens")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        let resume = app.buttons["Continue"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 3), "Home shows its tab bar")
        resume.tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5), "Continue reopens the game")

        // And once more, to catch a stale path on the second trip.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5), "Continue works every time")
    }

    func testTabsOpen() {
        launch()
        XCTAssertTrue(app.tabBars.buttons["Daily"].waitForExistence(timeout: 10))
        for tab in ["Daily", "Stats", "Settings", "Play"] {
            app.tabBars.buttons[tab].tap()
        }
        XCTAssertTrue(app.buttons["Start Easy"].waitForExistence(timeout: 5))
    }
}
