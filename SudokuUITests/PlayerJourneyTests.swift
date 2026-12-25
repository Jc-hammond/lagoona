import XCTest

@MainActor
extension XCUIApplication {
    func goBack() {
        // On Duo the system Back control lives in the side toolbar.
        let back = buttons["BackButton"].firstMatch
        if back.exists {
            back.tap()
        } else {
            navigationBars.buttons.firstMatch.tap()
        }
    }
}

@MainActor
final class PlayerJourneyTests: XCTestCase {
    private let app = XCUIApplication()

    private func start(_ extra: [String] = []) {
        continueAfterFailure = false
        app.launchArguments = ["-uiTesting", "-skipIntro"] + extra
        app.launch()
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func press(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 15), "Missing \(label)", file: file, line: line)
        button.tap()
    }

    private func selectTab(_ title: String) {
        let tab = app.tabBars.buttons[title].firstMatch
        if tab.exists {
            tab.tap()
        } else {
            let button = app.buttons[title].firstMatch
            if button.exists {
                button.tap()
            } else {
                let item = app.descendants(matching: .any)[title].firstMatch
                XCTAssertTrue(item.waitForExistence(timeout: 5))
                item.tap()
            }
        }
    }

    func testHomeThemesAndDarkAppearance() {
        start()
        for theme in ["Ink", "Paper", "Grape", "Night", "Lagoon"] {
            selectTab("Settings")
            let swatch = app.buttons["\(theme) theme"].firstMatch
            XCTAssertTrue(swatch.waitForExistence(timeout: 5))
            swatch.tap()
            XCTAssertTrue(swatch.wait(for: \.isSelected, toEqual: true, timeout: 5))
            selectTab("Play")
            XCTAssertTrue(app.buttons["Play daily Sudoku"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.buttons["Start Easy"].isHittable)
            capture("Home-\(theme)")
        }
        selectTab("Settings")
        let dark = app.buttons["Dark"].firstMatch
        XCTAssertTrue(dark.waitForExistence(timeout: 5))
        dark.tap()
        XCTAssertTrue(dark.wait(for: \.isSelected, toEqual: true, timeout: 5))
        capture("Settings-dark")
        selectTab("Play")
        XCTAssertTrue(app.buttons["More levels"].waitForExistence(timeout: 5))
        capture("Home-dark")
    }

    func testAboutLinks() {
        start()
        selectTab("Settings")
        XCTAssertTrue(app.buttons["Lagoon theme"].waitForExistence(timeout: 5))
        // Bring the last section into view before querying its links.
        capture("Settings-light")
        app.swipeUp()
        let all = app.descendants(matching: .any)
        let privacy = all["Privacy policy"].firstMatch
        for _ in 0..<2 where !privacy.exists || !privacy.isHittable { app.swipeUp() }
        for name in ["Support", "Send feedback", "Privacy policy"] {
            XCTAssertTrue(all[name].firstMatch.isHittable, "Missing \(name)")
        }
        capture("About")
    }

    func testMoreLevelsAndResumeKeepRegularAndDailySeparate() {
        start()
        press("More levels")
        let master = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Master'")).firstMatch
        XCTAssertTrue(master.waitForExistence(timeout: 5))
        master.tap()
        capture("New-game")
        XCTAssertTrue(app.buttons["newGameStart"].label.contains("Master"))
        press("Close")
        XCTAssertTrue(app.buttons["newGameStart"].waitForNonExistence(timeout: 5))
        press("Start Medium")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 15))
        app.goBack()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Daily Sudoku"].isHittable)
        capture("Home-resume")
        press("Continue")
        XCTAssertTrue(app.staticTexts["Medium"].waitForExistence(timeout: 8))
    }

    func testTryADigitAndPencilMark() {
        continueAfterFailure = false
        app.launchArguments = ["-uiTesting"]
        app.launch()
        press("Try 2")
        XCTAssertTrue(app.staticTexts["That’s it! Each digit appears once."].exists)
        capture("01-practice")
        press("Next")
        press("Pencil 4")
        XCTAssertTrue(app.buttons["Pencil 4"].isSelected)
        capture("02-notes")
        press("Skip")
        XCTAssertTrue(app.buttons["Start Easy"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Play daily Sudoku"].isHittable)
        capture("03-home")
        selectTab("Daily")
        XCTAssertTrue(app.buttons["Play daily Sudoku"].firstMatch.waitForExistence(timeout: 8))
        capture("Calendar")
        selectTab("Stats")
        XCTAssertTrue(app.staticTexts["Recent solves"].firstMatch.waitForExistence(timeout: 8))
        capture("Stats-empty")
    }

    func testLargeTextCanStartQuietGame() {
        start(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        XCTAssertTrue(app.buttons["New game"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Play daily Sudoku"].isHittable)
        capture("04-home-large")
        press("New game")
        let startButton = app.buttons["newGameStart"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 8))
        XCTAssertTrue(startButton.isHittable)
        capture("05-new-large")
        let quiet = app.switches["Quiet mode"].firstMatch
        for _ in 0..<4 where !quiet.isHittable { app.swipeUp() }
        XCTAssertTrue(quiet.isHittable)
        quiet.tap()
        XCTAssertTrue(startButton.isHittable)
        press("newGameStart")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Quiet mode"].exists)
        XCTAssertFalse(app.staticTexts["Mistakes"].exists)
        XCTAssertFalse(app.staticTexts["Time"].exists)
        capture("06-quiet")
    }

    func testRelaunchRestoresTheSameGame() {
        app.launchEnvironment["LAGOONA_SAVE_TEST"] = UUID().uuidString
        start()
        press("Start Easy")
        press("Hint")
        let hint = app.buttons["Hint"]
        XCTAssertEqual(hint.value as? String, "2 left")
        XCUIDevice.shared.press(.home)
        // Home can leave the app visible on Duo. Verify the saved state after a cold launch.
        app.terminate()
        app.launch()
        press("Continue")
        XCTAssertTrue(hint.waitForExistence(timeout: 10))
        XCTAssertEqual(hint.value as? String, "2 left")
        XCTAssertTrue(app.buttons["dockUndo"].isEnabled)
        press("dockUndo")
        XCTAssertFalse(app.buttons["dockUndo"].isEnabled)
    }

    func testDailyLinkPreservesRegularGame() {
        // XCUIApplication.open launches the app anew. Use a real, isolated
        // save directory so the assertion checks the cold link path.
        app.launchEnvironment["LAGOONA_SAVE_TEST"] = UUID().uuidString
        start()
        press("Start Easy")
        press("Hint")
        let url = URL(string: "lagoona://daily/2026-10-01")!
        XCUIDevice.shared.press(.home)
        app.open(url)
        XCTAssertTrue(app.staticTexts["Daily · Oct 1"].waitForExistence(timeout: 12))
        press("Hint")
        capture("07-daily")
        app.goBack()
        selectTab("Play")
        press("Continue")
        XCTAssertTrue(app.staticTexts["Easy"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["Hint"].value as? String, "2 left")
        XCUIDevice.shared.press(.home)
        app.open(url)
        XCTAssertTrue(app.staticTexts["Daily · Oct 1"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons["Hint"].value as? String, "2 left")
    }

    func testDailyResultAndStatsAgree() {
        start(["-debugNearlySolvedDaily"])
        let daily = app.buttons["Play daily Sudoku"]
        XCTAssertTrue(daily.waitForExistence(timeout: 10))
        let hasClues = NSPredicate(format: "value CONTAINS %@", "clues")
        let ready = XCTNSPredicateExpectation(predicate: hasClues, object: daily)
        wait(for: [ready], timeout: 10)
        press("Play daily Sudoku")
        press("Hint")
        app.goBack()
        let resume = app.buttons["Continue daily Sudoku"]
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        XCTAssertTrue((resume.value as? String)?.contains("In progress") == true)
        capture("Daily-started")
        resume.tap()
        XCTAssertTrue(app.buttons["Hint"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons["Hint"].value as? String, "2 left")
        press("Hint")
        XCTAssertTrue(app.buttons["Next puzzle"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Flawless"].exists)
        capture("08-solved")
        press("Share")
        XCTAssertTrue(app.buttons["Share challenge link"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Share challenge link"].isHittable)
        XCTAssertTrue(app.buttons["Share result card"].isHittable)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        capture("09-share")
        press("Close sharing")
        press("Home")
        let solved = app.buttons["View daily Sudoku result"]
        XCTAssertTrue(solved.waitForExistence(timeout: 10))
        XCTAssertTrue((solved.value as? String)?.contains("Solved in") == true)
        capture("Daily-solved")
        selectTab("Stats")
        XCTAssertTrue(app.staticTexts["1 solve"].waitForExistence(timeout: 5))
        capture("10-stats")
    }

    func testLargeTextResultsKeepActionsAvailable() {
        start(["-debugNearlySolved", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        press("Continue")
        press("Hint")
        press("Hint")
        XCTAssertTrue(app.buttons["Next puzzle"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Next puzzle"].isHittable)
        XCTAssertTrue(app.buttons["Home"].isHittable)
        capture("11-results-large")
        press("Home")
        XCTAssertTrue(app.buttons["Start Easy"].waitForExistence(timeout: 10))
    }

    func testRegularResultToNextPuzzle() {
        start(["-debugNearlySolved"])
        press("Continue")
        press("Hint")
        press("Hint")
        press("Next puzzle")
        press("newGameStart")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 15))
    }
}
