import XCTest

final class MealShareUITests: XCTestCase {
    @MainActor
    func testSelectAllStylesAndCancelWithoutLogging() throws {
        try checkSharing(largeText: false)
    }

    @MainActor
    func testStyleControlsWithLargestText() throws {
        try checkSharing(largeText: true)
    }

    @MainActor
    func testSelectCardFormats() {
        let app = openMealShare(largeText: false)
        let formats = app.segmentedControls["meal-share-format"]
        XCTAssertTrue(formats.waitForExistence(timeout: 5))
        for format in ["3:4", "9:16"] {
            formats.buttons[format].tap()
            XCTAssertTrue(formats.buttons[format].isSelected)
            XCTAssertLessThanOrEqual(app.buttons["meal-share-customize"].frame.maxY,
                                     app.buttons["meal-share-export"].frame.minY - 12)
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "meal-share-format-\(format.replacingOccurrences(of: ":", with: "x"))"
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
        app.buttons["meal-share-close"].tap()
        app.buttons["saved-meal-share"].tap()
        XCTAssertTrue(app.segmentedControls["meal-share-format"].buttons["9:16"].isSelected)
        app.buttons["meal-share-close"].tap()
    }

    @MainActor
    func testStickerVoiceOverReadsNutritionAndActions() throws {
        #if compiler(>=6.4)
        // The speech service is absent from the Xcode 26 SDK used by CI.
        guard #available(iOS 27.0, *) else { throw XCTSkip("VoiceOver speech automation requires iOS 27") }
        let app = openMealShare(largeText: false)
        app.segmentedControls["meal-share-output"].buttons["Klistremerke"].tap()
        enableAllShareContent(in: app)
        dismissNotificationBanners()
        let voiceOver = XCUIDevice.shared.voiceOverService
        // XCTest teardown runs even when an assertion stops the test early.
        // This dedicated QA workflow starts with VoiceOver disabled.
        addTeardownBlock { @MainActor in
            try voiceOver.disable()
            XCTAssertFalse(voiceOver.isEnabled)
        }
        try voiceOver.enable()
        let expected = ["protein", "karbohydrater", "fett", "lagre bilde", "del klistremerket"]
        var heard = Set<String>()
        // Enabling VoiceOver may focus the last touched control. Start at the sheet header.
        var reachedStart = false
        for _ in 0..<25 {
            let speech = try voiceOver.moveBackward().utterance.lowercased()
            if speech.contains("lukk") { reachedStart = true; break }
        }
        XCTAssertTrue(reachedStart, "VoiceOver must reach the sheet's close button")
        for _ in 0..<30 {
            let speech = try voiceOver.moveForward().utterance.lowercased()
            for value in expected where speech.contains(value) { heard.insert(value) }
            if heard.contains("lagre bilde") && heard.contains("del klistremerket") { break }
        }
        for value in expected { XCTAssertTrue(heard.contains(value), "VoiceOver must announce \(value)") }
        #else
        throw XCTSkip("VoiceOver speech automation requires the Xcode 27.2 SDK")
        #endif
    }

    @MainActor
    func testSaveMealCardToPhotos() {
        checkSaveToPhotos(sticker: false)
    }

    @MainActor
    func testSaveTransparentStickerToPhotos() {
        checkSaveToPhotos(sticker: true)
    }

    @MainActor
    private func checkSaveToPhotos(sticker: Bool) {
        let app = openMealShare(largeText: false)
        if sticker { app.segmentedControls["meal-share-output"].buttons["Klistremerke"].tap() }
        enableAllShareContent(in: app)
        let save = app.buttons["meal-share-save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertTrue(save.isEnabled)
        XCTAssertTrue(app.buttons["meal-share-export"].isEnabled)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "meal-share-save-and-share"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        save.tap()
        // Only authorize adding synthetic QA exports; never request library read access.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let saved = app.alerts.staticTexts["Bildet er lagret i Bilder."]
        let deadline = Date().addingTimeInterval(45)
        while !saved.exists && Date() < deadline {
            let permission = springboard.alerts.firstMatch
            let allow = permission.buttons.matching(NSPredicate(
                format: "label CONTAINS[c] 'add' OR label CONTAINS[c] 'legg' OR label == 'Tillat' OR label == 'Allow'")).firstMatch
            if permission.exists && allow.exists { allow.tap() }
            // Face ID must be completed by the device owner; never automate that dialog.
            Thread.sleep(forTimeInterval: 0.5)
        }
        XCTAssertTrue(saved.exists, "Saving requires the owner to complete any Photos Face ID prompt")
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue(save.isEnabled)
        XCTAssertTrue(app.buttons["meal-share-export"].isEnabled)
        app.buttons["meal-share-close"].tap()
        XCTAssertTrue(app.buttons["saved-meal-log"].exists)
    }

    @MainActor
    func testShareBreakfastFromHomeAsStickerAndRecoverEmptySelection() {
        checkHomeSticker(largeText: false)
    }

    @MainActor
    func testHomeStickerWithLargestText() {
        checkHomeSticker(largeText: true)
    }

    @MainActor
    private func checkHomeSticker(largeText: Bool) {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["--skip-auth", "-demoModeActive", "YES", "-mealShareOutput", "card",
            "-UIPreferredContentSizeCategoryName", largeText ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryL"]
        app.launch()
        let menu = app.buttons["home-diary-menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        for _ in 0..<5 {
            if menu.isHittable { break }
            app.collectionViews.firstMatch.swipeUp()
        }
        menu.tap()
        app.buttons["Del måltid"].tap()
        let breakfast = app.buttons["Frokost"]
        XCTAssertTrue(breakfast.waitForExistence(timeout: 5))
        breakfast.tap()
        let outputs = app.segmentedControls["meal-share-output"]
        XCTAssertTrue(outputs.waitForExistence(timeout: 5))
        outputs.buttons["Klistremerke"].tap()
        let tones = app.segmentedControls["meal-share-sticker-tone"]
        XCTAssertTrue(tones.waitForExistence(timeout: 5))
        tones.buttons["Mørk tekst"].tap()
        XCTAssertTrue(tones.buttons["Mørk tekst"].isSelected)
        let selection = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Velg matvarer ('")).firstMatch
        makeVisible(selection, in: app)
        selection.tap()
        let rows = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH 'meal-share-log-'"))
        XCTAssertGreaterThan(rows.count, 0)
        for row in rows.allElementsBoundByIndex {
            makeVisible(row, in: app)
            row.tap()
        }
        XCTAssertFalse(app.buttons["meal-share-export"].isEnabled)
        XCTAssertTrue(app.buttons["meal-share-close"].exists)
        let first = rows.firstMatch
        makeVisible(first, in: app)
        first.tap()
        XCTAssertTrue(app.buttons["meal-share-export"].isEnabled)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "home-meal-sticker-selection"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.buttons["meal-share-export"].tap()
        XCTAssertTrue(app.otherElements["meal-share-system-sheet"].waitForExistence(timeout: 8))
        dismissNotificationBanners()
        app.buttons["header.closeButton"].tap()
        app.buttons["meal-share-close"].tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
    }

    @MainActor
    private func openMealShare(largeText: Bool) -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["--skip-auth", "-demoModeActive", "YES", "-mealShareOutput", "card", "-UIPreferredContentSizeCategoryName",
                               largeText ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryL"]
        app.launch()
        XCTAssertTrue(app.buttons["Søk"].waitForExistence(timeout: 15))
        app.buttons["Søk"].tap()
        let library = app.buttons["food-search-saved-meals"]
        XCTAssertTrue(library.waitForExistence(timeout: 8))
        for _ in 0..<10 {
            if library.isHittable && library.frame.maxY < app.buttons["tab-log-food"].frame.minY { break }
            let list = app.collectionViews.firstMatch
            list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
                .press(forDuration: 0.05, thenDragTo: list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
        }
        XCTAssertLessThan(library.frame.maxY, app.buttons["tab-log-food"].frame.minY)
        library.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
        let meal = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'saved-meal-open-'")).firstMatch
        XCTAssertTrue(meal.waitForExistence(timeout: 8))
        meal.tap()
        let share = app.buttons["saved-meal-share"]
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        share.tap()
        return app
    }

    @MainActor
    private func checkSharing(largeText: Bool) throws {
        let app = openMealShare(largeText: largeText)
        let share = app.buttons["saved-meal-share"]
        if !largeText {
            let firstStyle = app.buttons["meal-share-style-light"]
            XCTAssertTrue(firstStyle.waitForExistence(timeout: 5))
            for style in ["light", "dark", "photo"] {
                XCTAssertLessThanOrEqual(app.buttons["meal-share-style-" + style].frame.maxY,
                                         app.buttons["meal-share-export"].frame.minY - 12)
            }
            XCTAssertLessThanOrEqual(app.buttons["meal-share-customize"].frame.maxY,
                                     app.buttons["meal-share-export"].frame.minY - 12)
        }
        for style in ["light", "dark", "photo"] {
            let button = app.buttons["meal-share-style-" + style]
            XCTAssertTrue(button.waitForExistence(timeout: 5))
            makeVisible(button, in: app)
            XCTAssertGreaterThanOrEqual(button.frame.minY, app.navigationBars["Del måltid"].frame.maxY)
            XCTAssertLessThanOrEqual(button.frame.maxY, app.buttons["meal-share-export"].frame.minY - 12)
            button.tap()
            let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: button)
            XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 3), .completed)
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "meal-share-\(style)-\(largeText ? "large" : "normal")"
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
        XCTAssertTrue(app.buttons["meal-share-export"].isEnabled)
        if !largeText {
            let customize = app.buttons["meal-share-customize"]
            makeVisible(customize, in: app)
            customize.tap()
            for nutrient in ["calories", "protein", "carbs", "fat", "logo"] {
                let toggle = app.switches["meal-share-include-" + nutrient]
                XCTAssertTrue(toggle.waitForExistence(timeout: 3))
                makeVisible(toggle, in: app)
                if toggle.value as? String == "1" { toggle.tap() }
                XCTAssertEqual(toggle.value as? String, "0")
            }
            makeVisible(customize, in: app)
            customize.tap()
            let customized = XCTAttachment(screenshot: app.screenshot())
            customized.name = "meal-share-no-nutrition"
            customized.lifetime = .keepAlways
            add(customized)
            app.buttons["meal-share-export"].tap()
            let systemSheet = app.otherElements["meal-share-system-sheet"]
            XCTAssertTrue(systemSheet.waitForExistence(timeout: 8))
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "meal-share-system-sheet"
            screenshot.lifetime = .keepAlways
            add(screenshot)
            dismissNotificationBanners()
            app.buttons["header.closeButton"].tap()
            XCTAssertTrue(systemSheet.waitForNonExistence(timeout: 5))
            XCTAssertTrue(app.buttons["meal-share-close"].waitForExistence(timeout: 5))
            app.buttons["meal-share-close"].tap()
            share.tap()
            makeVisible(customize, in: app)
            customize.tap()
            for nutrient in ["calories", "protein", "carbs", "fat", "logo"] {
                let toggle = app.switches["meal-share-include-" + nutrient]
                makeVisible(toggle, in: app)
                XCTAssertEqual(toggle.value as? String, "0")
                toggle.tap()
            }
        }
        app.buttons["meal-share-close"].tap()
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["saved-meal-log"].exists)
    }

    @MainActor
    private func enableAllShareContent(in app: XCUIApplication) {
        let customize = app.buttons["meal-share-customize"]
        makeVisible(customize, in: app)
        customize.tap()
        for nutrient in ["calories", "protein", "carbs", "fat", "logo"] {
            let toggle = app.switches["meal-share-include-" + nutrient]
            makeVisible(toggle, in: app)
            if toggle.value as? String == "0" { toggle.tap() }
            XCTAssertEqual(toggle.value as? String, "1")
        }
        makeVisible(customize, in: app)
        customize.tap()
    }

    @MainActor
    private func dismissNotificationBanners() {
        let banner = XCUIApplication(bundleIdentifier: "com.apple.springboard").otherElements["NotificationShortLookView"].firstMatch
        if banner.exists { banner.swipeUp() }
    }

    @MainActor
    private func makeVisible(_ element: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        for _ in 0..<12 {
            let top = app.navigationBars["Del måltid"].frame.maxY + 8
            // At large text sizes the save/share buttons stack vertically.
            let bottom = min(app.buttons["meal-share-save"].frame.minY,
                             app.buttons["meal-share-export"].frame.minY) - 12
            if element.isHittable && element.frame.minY >= top && element.frame.maxY <= bottom { return }
            let height = bottom - top
            XCTAssertGreaterThan(height, 44)
            let origin = app.coordinate(withNormalizedOffset: .zero)
            let startY = top + height * (element.frame.minY < top ? 0.3 : 0.7)
            let endY = top + height * 0.5
            origin.withOffset(CGVector(dx: app.frame.midX, dy: startY))
                .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: app.frame.midX, dy: endY)))
        }
        XCTFail("Control is obscured: \(element.identifier)")
    }
}
