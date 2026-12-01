import XCTest

/// Captures screenshots of the main screens with clearly marked sample data.
/// The images are attached to the test result; CI exports them as the
/// artifact "Pothos-screenshots". Real user data is never involved
/// (`-uitesting` uses an in-memory store).
final class ScreenshotTour: XCTestCase {

    override func setUp() {
        continueAfterFailure = true
    }

    /// The CI simulator runs in English – screenshots should show the German UI.
    private let german = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]

    private func snap(_ app: XCUIApplication, _ name: String) {
        _ = app.wait(for: .runningForeground, timeout: 2)
        Thread.sleep(forTimeInterval: 0.8)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func tapButton(_ app: XCUIApplication, beginningWith prefix: String) {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        var swipes = 0
        while !(button.exists && button.isHittable) && swipes < 6 {
            app.swipeUp()
            swipes += 1
        }
        if button.exists { button.tap() }
    }

    private func back(_ app: XCUIApplication) {
        let backButton = app.navigationBars.buttons.element(boundBy: 0)
        if backButton.exists { backButton.tap() }
    }

    func testScreenshotTour() {
        // Onboarding welcome
        let onboarding = XCUIApplication()
        onboarding.launchArguments = ["-uitesting"] + german
        onboarding.launch()
        snap(onboarding, "00 Onboarding")
        onboarding.terminate()

        let app = XCUIApplication()
        app.launchArguments = ["-uitesting", "-skipOnboarding", "-sampleData"] + german
        app.launch()
        let tabs = app.tabBars.buttons
        XCTAssertTrue(tabs.element(boundBy: 0).waitForExistence(timeout: 8))

        // Today
        snap(app, "01 Heute")
        app.swipeUp()
        snap(app, "02 Heute (weiter unten)")
        app.swipeUp()
        snap(app, "03 Heute (Ende)")

        // Morning check-in sheet
        app.swipeDown(); app.swipeDown(); app.swipeDown()
        let card = app.buttons["morningRitualCard"]
        if card.waitForExistence(timeout: 2) && card.isHittable {
            card.tap()
        } else {
            tapButton(app, beginningWith: "Morgen-Check-in")
        }
        snap(app, "04 Morgen-Check-in")
        let cancel = app.buttons["cancelMorning"].firstMatch
        if cancel.waitForExistence(timeout: 3) { cancel.tap() } else { app.swipeDown(velocity: .fast) }
        XCTAssertTrue(app.tabBars.buttons.element(boundBy: 1).waitForExistence(timeout: 5))

        // Strategy
        tabs.element(boundBy: 1).tap()
        snap(app, "05 Strategie")
        app.buttons["goalPortfolioLink"].firstMatch.tap()
        snap(app, "06 Ziel-Portfolio")
        back(app)
        tapButton(app, beginningWith: "Strategische Roadmap")
        snap(app, "07 Roadmap")
        back(app)
        tapButton(app, beginningWith: "Lebensvision")
        snap(app, "08 Future Self")
        back(app)

        // Development
        tabs.element(boundBy: 2).tap()
        snap(app, "09 Entwicklung")
        app.buttons["habitsLink"].firstMatch.tap()
        snap(app, "10 Gewohnheiten")
        back(app)
        tapButton(app, beginningWith: "Charakterentwicklung")
        snap(app, "11 Charakter-Radar")
        back(app)

        // Library
        tabs.element(boundBy: 3).tap()
        snap(app, "12 Bibliothek")

        // Chronicle
        tabs.element(boundBy: 4).tap()
        snap(app, "13 Chronik")
        tapButton(app, beginningWith: "Analytik")
        snap(app, "14 Analytik")
        app.swipeUp()
        snap(app, "15 Analytik (Scores)")
        back(app)
        tapButton(app, beginningWith: "Jahresbericht")
        snap(app, "16 Jahresbericht")
    }
}
