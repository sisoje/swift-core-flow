import CoreFlowUITesting
import XCTest

final class FlowUpMainActorUITests: XCTestCase {
    @MainActor
    func testAPlainClosureHearsAMainActorFlow() {
        let app = XCUIApplication.launch(TestScenario.flowUpMainActor)
        XCTAssertTrue(app.buttons["send"].waitUntil(\.exists, equals: true, timeout: 5))
        app.buttons["send"].tapOrClick()

        XCTAssertTrue(app.logElement.waitUntil(\.label, equals: #"["send","heard"]"#, timeout: 5), app.logElement.label)
        XCTAssertEqual(app.logElement.logValues, ["hi", "hi"])
    }
}
