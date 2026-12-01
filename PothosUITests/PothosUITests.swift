import XCTest

/// UI tests for the most important flows. They launch the app with an
/// in-memory store (`-uitesting`) so real data is never touched.
final class PothosUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(skipOnboarding: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uitesting"] + (skipOnboarding ? ["-skipOnboarding"] : [])
        app.launch()
        return app
    }

    func testOnboardingCanBeSkipped() {
        let app = launch(skipOnboarding: false)
        let skip = app.buttons["skipOnboarding"]
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        skip.tap()
        XCTAssertTrue(app.tabBars.buttons.element(boundBy: 0).waitForExistence(timeout: 5))
    }

    func testAllTabsOpen() {
        let app = launch()
        let tabs = app.tabBars.buttons
        XCTAssertTrue(tabs.element(boundBy: 0).waitForExistence(timeout: 5))
        for i in 0..<5 {
            tabs.element(boundBy: i).tap()
        }
    }

    func testMorningCheckInShortVersion() {
        let app = launch()
        // Before 14:00 the dashboard shows a prominent ritual card; the status chip is always there.
        let card = app.buttons["morningRitualCard"]
        if card.waitForExistence(timeout: 3) && card.isHittable {
            card.tap()
        } else {
            let chip = app.buttons["morningChip"]
            var swipes = 0
            while !(chip.exists && chip.isHittable) && swipes < 8 {
                app.swipeUp()
                swipes += 1
            }
            chip.tap()
        }
        // Multi-line text fields may be exposed as text views – match any element type.
        let mission = app.descendants(matching: .any).matching(identifier: "missionField").firstMatch
        if mission.waitForExistence(timeout: 3) {
            mission.tap()
            mission.typeText("Heute zählt die wichtigste Aufgabe.")
        }
        app.buttons["saveMorning"].tap()
        XCTAssertTrue(app.staticTexts["Heute zählt die wichtigste Aufgabe."].waitForExistence(timeout: 5))
    }

    func testCreateHabitAndCheckIt() {
        let app = launch()
        app.tabBars.buttons.element(boundBy: 2).tap()
        app.buttons["habitsLink"].firstMatch.tap()
        app.buttons["addHabit"].tap()
        let name = app.textFields["habitName"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        name.typeText("UI-Test-Gewohnheit")
        app.buttons["saveHabit"].tap()
        XCTAssertTrue(app.staticTexts["UI-Test-Gewohnheit"].waitForExistence(timeout: 5))
        app.tabBars.buttons.element(boundBy: 0).tap()
        let toggle = app.buttons["habitToggle-UI-Test-Gewohnheit"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.tap()
    }

    func testCreateGoal() {
        let app = launch()
        app.tabBars.buttons.element(boundBy: 1).tap()
        app.buttons["goalPortfolioLink"].firstMatch.tap()
        app.buttons["addGoal"].tap()
        let title = app.textFields["goalTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 3))
        title.tap()
        title.typeText("UI-Test-Ziel")
        app.buttons["saveGoal"].tap()
        XCTAssertTrue(app.staticTexts["UI-Test-Ziel"].waitForExistence(timeout: 5))
    }
}
