import XCTest

final class DailyGoalsUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    private func openGoals(_ app: XCUIApplication) {
        let profile = app.buttons.matching(NSPredicate(format: "label == 'Profil' AND identifier != 'person.crop.circle'")).firstMatch
        XCTAssertTrue(profile.waitForExistence(timeout: 5))
        profile.tap()
        let goals = app.buttons["profile-edit-goals"]
        XCTAssertTrue(goals.waitForExistence(timeout: 5))
        scrollAboveTabBar(goals, in: app)
        goals.tap()
        XCTAssertTrue(app.navigationBars["Daglige mål"].waitForExistence(timeout: 3))
    }

    @MainActor
    private func scrollAboveTabBar(_ element: XCUIElement, in app: XCUIApplication) {
        let home = app.buttons["Hjem"].firstMatch
        XCTAssertTrue(home.exists)
        let visibleBottom = home.frame.minY - 8
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: min(0.65, (visibleBottom - 8) / app.frame.height)))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.3))
        for _ in 0..<8 {
            if element.isHittable && element.frame.maxY < visibleBottom { break }
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(element.isHittable)
        XCTAssertLessThan(element.frame.maxY, visibleBottom)
    }

    @MainActor
    private func replace(_ field: XCUIElement, with value: String) {
        field.tap()
        let old = field.value as? String ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count) + value)
    }

    @MainActor
    private func save(_ app: XCUIApplication) {
        if app.buttons["Ferdig"].exists { app.buttons["Ferdig"].tap() }
        let save = app.buttons["daily-goals-save"]
        if !save.isHittable { app.swipeUp() }
        save.tap()
        XCTAssertTrue(app.alerts["Målene er lagret på enheten"].waitForExistence(timeout: 3))
        app.alerts.buttons["Ferdig"].tap()
    }

    @MainActor
    func testHomeOffersGoalSetupUntilGoalIsSaved() {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-ml_local_profile", "", "-ml_local_mode_active", "NO", "-demoModeActive", "NO",
                               "-showGoalStatusOnHome", "YES"]
        app.launch()
        let home = app.buttons["onboarding-go-home"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        home.tap()

        let setup = app.buttons["home-setup-daily-goals"]
        let editor = app.navigationBars["Daglige mål"]
        XCTAssertTrue(setup.waitForExistence(timeout: 10))
        scrollAboveTabBar(setup, in: app)
        setup.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        let suggest = app.buttons["daily-goals-suggest"]
        let manual = app.staticTexts["Skriv inn egne mål"]
        XCTAssertTrue(suggest.isHittable)
        XCTAssertTrue(manual.exists)
        XCTAssertLessThan(suggest.frame.maxY, manual.frame.minY)
        suggest.tap()
        let calculator = app.navigationBars["Beregn forslag"]
        XCTAssertTrue(calculator.waitForExistence(timeout: 5))
        calculator.buttons["Avbryt"].tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.buttons["Avbryt"].tap()
        XCTAssertTrue(setup.waitForExistence(timeout: 5))
        scrollAboveTabBar(setup, in: app)
        setup.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))

        for (field, value) in [("calories", "2000"), ("protein", "100"), ("carbs", "250"), ("fat", "70")] {
            let input = app.textFields["daily-goals-\(field)"]
            XCTAssertTrue(input.waitForExistence(timeout: 5))
            scrollAboveTabBar(input, in: app)
            replace(input, with: value)
            let hideKeyboard = app.buttons["Ferdig"]
            XCTAssertTrue(hideKeyboard.waitForExistence(timeout: 3))
            hideKeyboard.tap()
        }

        openGoals(app)
        let profileCalories = app.textFields["daily-goals-calories"]
        scrollAboveTabBar(profileCalories, in: app)
        XCTAssertNotEqual(profileCalories.value as? String, "2000")
        replace(profileCalories, with: "2200")
        app.buttons["Ferdig"].tap()
        editor.buttons["Avbryt"].tap()

        app.buttons["Hjem"].firstMatch.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["daily-goals-calories"].value as? String, "2000")
        XCTAssertEqual(app.textFields["daily-goals-protein"].value as? String, "100")
        save(app)
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))
        XCTAssertFalse(setup.exists)
        let status = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "kcal igjen")).firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 5))
    }

    @MainActor
    func testHomeOmitsGoalSetupWhenEnergyIsHidden() {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-ml_local_profile", "", "-ml_local_mode_active", "NO", "-demoModeActive", "NO",
                               "-showGoalStatusOnHome", "NO"]
        app.launch()
        let home = app.buttons["onboarding-go-home"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        home.tap()
        XCTAssertTrue(app.buttons["Forrige dag"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["home-setup-daily-goals"].exists)
        openGoals(app)
    }

    @MainActor
    func testEditSaveAndRelaunchPreservesCustomMacros() {
        let app = XCUIApplication()
        app.launchArguments.append("--skip-auth")
        app.launch()
        openGoals(app)
        let protein = app.textFields["daily-goals-protein"]
        XCTAssertTrue(protein.waitForExistence(timeout: 3))
        let originalProtein = protein.value as! String
        let originalCarbs = app.textFields["daily-goals-carbs"].value as! String
        let originalCalories = app.textFields["daily-goals-calories"].value as! String
        replace(protein, with: "137,25")
        save(app)
        app.terminate()
        app.launch()
        openGoals(app)
        XCTAssertEqual(app.textFields["daily-goals-protein"].value as? String, "137,25")
        XCTAssertEqual(app.textFields["daily-goals-carbs"].value as? String, originalCarbs)
        XCTAssertEqual(app.textFields["daily-goals-calories"].value as? String, originalCalories)
        replace(app.textFields["daily-goals-protein"], with: originalProtein)
        save(app)
    }

    @MainActor
    func testInvalidInputAndCancelDoNotChangeSavedGoal() {
        let app = XCUIApplication()
        app.launchArguments.append("--skip-auth")
        app.launch()
        openGoals(app)
        let calories = app.textFields["daily-goals-calories"]
        let original = calories.value as! String
        replace(calories, with: "9999")
        app.buttons["Ferdig"].tap()
        app.swipeUp()
        app.buttons["daily-goals-save"].tap()
        app.swipeDown()
        XCTAssertTrue(app.staticTexts["Skriv et heltall mellom 1200 og 4500 kcal."].exists)
        app.navigationBars["Daglige mål"].buttons["Avbryt"].tap()
        openGoals(app)
        XCTAssertEqual(app.textFields["daily-goals-calories"].value as? String, original)
        app.navigationBars["Daglige mål"].buttons["Avbryt"].tap()
    }

    @MainActor
    func testSuggestionMustBeAppliedAndSavedExplicitly() throws {
        let app = XCUIApplication()
        // Synthetic adult profile in the argument domain; never persisted by this test.
        let details = try JSONSerialization.data(withJSONObject: [
            "weightKg": 70, "heightCm": 170, "birthDate": -315576000,
            "gender": "kvinne", "activityLevel": "moderat"
        ])
        let encodedDetails = "<" + details.map { String(format: "%02x", $0) }.joined() + ">"
        app.launchArguments += ["--skip-auth", "-personalDetails.00000000-0000-4000-8000-000000000001", encodedDetails]
        app.launch()
        openGoals(app)
        let calories = app.textFields["daily-goals-calories"]
        let suggest = app.buttons["daily-goals-suggest"]
        let original = calories.value as! String
        XCTAssertTrue(calories.isHittable)
        XCTAssertFalse(app.staticTexts["Skriv inn egne mål"].exists)
        XCTAssertTrue(suggest.exists)
        XCTAssertLessThan(calories.frame.maxY, suggest.frame.minY)
        app.swipeUp()
        app.buttons["daily-goals-suggest"].tap()
        let see = app.buttons["Se forslag"]
        let gain = app.buttons["goal-suggestion-intent-gain"]
        let maintain = app.buttons["goal-suggestion-intent-maintain"]
        let lose = app.buttons["goal-suggestion-intent-lose"]
        let pace = app.descendants(matching: .any).matching(identifier: "goal-suggestion-pace").firstMatch
        XCTAssertTrue(see.isHittable)
        XCTAssertTrue(maintain.isHittable)
        XCTAssertTrue(lose.isHittable)
        XCTAssertTrue(gain.isHittable)
        maintain.tap()
        XCTAssertFalse(pace.exists)
        gain.tap()
        XCTAssertTrue(pace.exists)
        see.tap()
        XCTAssertTrue(app.buttons["daily-goals-apply-suggestion"].waitForExistence(timeout: 3))
        let back = app.buttons["Tilbake"]
        if !back.isHittable { app.swipeUp() }
        back.tap()
        XCTAssertTrue(pace.exists)
        see.tap()
        app.navigationBars["Beregn forslag"].buttons["Avbryt"].tap()
        app.swipeDown()
        XCTAssertEqual(app.textFields["daily-goals-calories"].value as? String, original)
        app.swipeUp()
        app.buttons["daily-goals-suggest"].tap()
        app.buttons["Se forslag"].tap()
        app.buttons["daily-goals-apply-suggestion"].tap()
        app.navigationBars["Daglige mål"].buttons["Avbryt"].tap()
        openGoals(app)
        XCTAssertEqual(app.textFields["daily-goals-calories"].value as? String, original)
        app.navigationBars["Daglige mål"].buttons["Avbryt"].tap()
    }

    @MainActor
    func testSuggestionAcceptsMissingInputsInlineAndDiscardsThemWhenReopened() throws {
        let app = XCUIApplication()
        let details = try JSONSerialization.data(withJSONObject: ["heightCm": 170, "gender": "kvinne"])
        let encodedDetails = "<" + details.map { String(format: "%02x", $0) }.joined() + ">"
        app.launchArguments += ["--skip-auth", "-personalDetails.00000000-0000-4000-8000-000000000001", encodedDetails]
        app.launch()
        openGoals(app)
        let suggest = app.buttons["daily-goals-suggest"]
        scrollAboveTabBar(suggest, in: app)
        suggest.tap()

        let calculator = app.navigationBars["Beregn forslag"]
        XCTAssertTrue(calculator.waitForExistence(timeout: 5))
        let about = app.staticTexts["Om deg"]
        let goal = app.staticTexts["Hva er målet ditt?"]
        XCTAssertTrue(about.isHittable)
        XCTAssertTrue(goal.exists)
        XCTAssertLessThan(about.frame.maxY, goal.frame.minY)
        XCTAssertFalse(app.buttons["goal-suggestion-height"].exists)
        XCTAssertFalse(app.buttons["goal-suggestion-formula"].exists)
        let see = app.buttons["Se forslag"]
        XCTAssertTrue(see.waitForExistence(timeout: 3))
        XCTAssertFalse(see.isEnabled)
        let weight = app.buttons["goal-suggestion-weight"]
        let age = app.buttons["goal-suggestion-age"]
        let field = app.textFields["goal-measurement-value"]
        let apply = app.buttons["goal-measurement-apply"]
        for (button, value, unit) in [(weight, "72,5", "kg"), (age, "31", "år")] {
            for _ in 0..<5 where !button.isHittable { app.swipeUp() }
            XCTAssertTrue(button.isHittable)
            button.tap()
            XCTAssertTrue(field.waitForExistence(timeout: 3))
            let ruler = app.descendants(matching: .any).matching(identifier: "measurement-picker-ruler").firstMatch
            XCTAssertTrue(ruler.exists)
            XCTAssertFalse(see.exists)
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            let old = field.value as? String ?? ""
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count) + value)
            XCTAssertEqual(field.value as? String, value)
            app.buttons["goal-suggestion-hide-keyboard"].tap()
            let confirmed: String
            if unit == "år" {
                let start = ruler.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5))
                let end = start.withOffset(CGVector(dx: -36, dy: 0))
                start.press(forDuration: 0.05, thenDragTo: end)
                confirmed = try XCTUnwrap(field.value as? String)
                XCTAssertGreaterThan(try XCTUnwrap(Int(confirmed)), 31)
            } else {
                confirmed = value
            }
            for _ in 0..<5 where !apply.isHittable { app.swipeUp() }
            apply.tap()
            XCTAssertEqual(button.value as? String, "\(confirmed) \(unit)")
        }
        XCTAssertTrue(see.isEnabled)
        see.tap()
        XCTAssertTrue(app.buttons["daily-goals-apply-suggestion"].waitForExistence(timeout: 5))
        app.buttons["daily-goals-apply-suggestion"].tap()

        scrollAboveTabBar(suggest, in: app)
        suggest.tap()
        XCTAssertTrue(calculator.waitForExistence(timeout: 5))
        XCTAssertFalse(see.isEnabled)
    }

    @MainActor
    func testLargeTextKeepsFieldsAndSaveReachable() {
        let app = XCUIApplication()
        app.launchArguments += ["--skip-auth", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        openGoals(app)
        XCTAssertTrue(app.textFields["daily-goals-calories"].exists)
        let top = XCTAttachment(screenshot: app.screenshot())
        top.name = "Daglige mål – stor tekst"
        top.lifetime = .keepAlways
        add(top)
        let saveButton = app.buttons["daily-goals-save"]
        scrollAboveTabBar(saveButton, in: app)
        let bottom = XCTAttachment(screenshot: app.screenshot())
        bottom.name = "Daglige mål – lagring med stor tekst"
        bottom.lifetime = .keepAlways
        add(bottom)
        save(app)
    }

    @MainActor
    func testLegacySafeModeLaunchArgumentsDoNotHideGoalEditor() {
        let app = XCUIApplication()
        app.launchArguments += ["--skip-auth", "-safeModeEnabled", "YES", "-safeModeHideGoals", "YES", "-safeModeHideCalories", "YES"]
        app.launch()
        openGoals(app)
        XCTAssertTrue(app.textFields["daily-goals-calories"].exists)
        XCTAssertTrue(app.textFields["daily-goals-protein"].exists)
        XCTAssertTrue(app.textFields["daily-goals-carbs"].exists)
        XCTAssertTrue(app.textFields["daily-goals-fat"].exists)
        XCTAssertTrue(app.buttons["daily-goals-save"].exists)
        XCTAssertTrue(app.buttons["daily-goals-suggest"].exists)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Daglige mål – eldre visningsvalg ignoreres"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.navigationBars["Daglige mål"].buttons["Avbryt"].tap()
    }
}
