import XCTest

final class VisitFlowTests: XCTestCase {
    @MainActor
    func testRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["VISIT_TEST_STORE"] = UUID().uuidString
        app.launch()
        app.buttons["Log Visit"].tap()
        let shop = app.textFields["Shop name"]
        shop.tap()
        shop.typeText("Example Market")
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.buttons["Shop Closed"].tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Example Market"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["Example Market"].waitForExistence(timeout: 5))
    }
}
