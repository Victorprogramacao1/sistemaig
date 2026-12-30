import XCTest

final class ProjectionTests:XCTestCase {
    @MainActor
    func testOpenApplyAndReopen() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        func tap(_ name:String) {
            let button = app.buttons[name].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout:15),name)
            button.tap()
        }
        tap("Menu")
        tap("Editar • Story")
        tap("Novo Story")
        XCTAssertTrue(app.navigationBars["Editar Story"].waitForExistence(timeout:10))
        tap("projection.open")
        let field = app.textFields["projection.input"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout:10))
        field.tap()
        field.typeText("20000")
        tap("projection.apply")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format:"label == %@", "Recalcular pelo primeiro Story")).firstMatch.waitForExistence(timeout:10))
        tap("Concluir")
        XCTAssertTrue(app.navigationBars["Editar página"].waitForExistence(timeout:10))
        tap("projection.open")
        XCTAssertTrue(field.waitForExistence(timeout:10))
        XCTAssertEqual(field.value as? String,"20000")
        tap("projection.cancel")
        XCTAssertTrue(app.buttons["projection.open"].firstMatch.waitForExistence(timeout:10))
        XCTAssertEqual(app.state,.runningForeground)
    }
}
