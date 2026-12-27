import XCTest

final class HostedKassalappSearchUITests: XCTestCase {
    @MainActor
    func testGrandiosaAndCoopJamAgainstLocalSupabase() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SPOR_HOSTED_NAME_SEARCH_QA"] == "1")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--skip-auth", "-demoModeActive", "NO"]
        app.launch()
        XCTAssertTrue(app.buttons["Søk"].waitForExistence(timeout: 15))
        app.buttons["Søk"].tap()
        let search = app.textFields["food-search-field"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("grandiosa")
        app.buttons["food-search-submit"].firstMatch.tap()
        let grandiosa = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS[c] %@",
            "food-search-result-", "Grandiosa"
        )).firstMatch
        XCTAssertTrue(grandiosa.waitForExistence(timeout: 30))

        let clear = app.buttons["Tøm søket"]
        XCTAssertTrue(clear.exists)
        clear.tap()
        search.tap()
        search.typeText("coop bringebærsyltetøy")
        app.buttons["food-search-submit"].firstMatch.tap()
        XCTAssertTrue(app.buttons["food-search-global"].waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["Prøv igjen"].exists)
    }
    @MainActor
    func testStagingGrandiosaOpensProductDetails() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SPOR_HOSTED_NAME_SEARCH_QA"] == "1")
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demoModeActive", "NO"]
        app.launch()
        let home = app.buttons["onboarding-go-home"]
        if home.waitForExistence(timeout: 8) { home.tap() }
        let searchButton = app.buttons["Søk"]
        XCTAssertTrue(searchButton.waitForExistence(timeout: 15))
        searchButton.tap()
        let search = app.textFields["food-search-field"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Grandiosa")
        app.buttons["food-search-submit"].firstMatch.tap()
        let results = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS[c] %@",
            "food-search-result-", "Grandiosa"
        ))
        XCTAssertTrue(results.firstMatch.waitForExistence(timeout: 30))
        results.firstMatch.tap()
        XCTAssertTrue(app.buttons["product-detail-close"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] %@", "Grandiosa"))
            .firstMatch.waitForExistence(timeout: 10))
    }
}
