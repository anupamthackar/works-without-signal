import XCTest

@MainActor
final class VisitFlowTests: XCTestCase {
    func testFailedVisitSurvivesRelaunch() {
        let app = logVisit("Example Market")
        capture(app, "Failed before termination")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["Example Market"].waitForExistence(timeout: 5))
        capture(app, "Same visit after relaunch")
        // A slow launch can cross the retry deadline before the first UI assertion.
        XCTAssertTrue(app.staticTexts["Synced"].waitForExistence(timeout: 25))
    }

    func testManualRetry() {
        let app = logVisit("Sample Florist")
        app.buttons["Retry Now"].tap()
        XCTAssertTrue(app.staticTexts["Synced"].waitForExistence(timeout: 5))
        capture(app, "Synced after manual retry")
    }

    func testAutomaticRetry() {
        let app = logVisit("Sample Corner")
        XCTAssertTrue(app.staticTexts["Synced"].waitForExistence(timeout: 25))
        capture(app, "Synced without tapping Retry Now")
    }

    private func logVisit(_ name: String) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["VISIT_TEST_STORE"] = UUID().uuidString
        app.launch()
        app.buttons["Log Visit"].tap()
        let shop = app.textFields["Shop name"]
        shop.tap()
        shop.typeText(name)
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.buttons["Shop Closed"].tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Failed"].waitForExistence(timeout: 5))
        return app
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let evidence = XCTAttachment(screenshot: app.screenshot())
        evidence.name = name
        evidence.lifetime = .keepAlways
        add(evidence)
    }
}
