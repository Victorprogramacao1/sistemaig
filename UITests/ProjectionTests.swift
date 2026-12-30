import XCTest

final class ProjectionTests:XCTestCase {
    @MainActor
    func testOpenApplyAndReopen() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        @MainActor func tap(_ name:String) {
            print("UI tap",name)
            let button = app.buttons[name].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout:15),name)
            button.tap()
        }
        tap("Menu")
        tap("Editar • Story")
        tap("Novo Story")
        XCTAssertTrue(app.navigationBars["Editar Story"].waitForExistence(timeout:10))
        tap("Concluir")
        XCTAssertTrue(app.navigationBars["Editar página"].waitForExistence(timeout:10))
        tap("Novo Story")
        XCTAssertTrue(app.navigationBars["Editar Story"].waitForExistence(timeout:10))
        tap("Concluir")
        XCTAssertTrue(app.navigationBars["Editar página"].waitForExistence(timeout:10))
        tap("Concluir")

        // Enter through the Story player, then the gear in Activity.
        tap("Story")
        tap("Atividade")
        tap("Editar Story")
        XCTAssertTrue(app.navigationBars["Editar Story"].waitForExistence(timeout:10))
        tap("projection.open")
        let field = app.textFields["projection.input"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout:10))
        field.tap()
        // The old form disappeared as soon as the keyboard appeared.
        Thread.sleep(forTimeInterval:1.2)
        XCTAssertTrue(field.exists)
        field.typeText("20000")
        tap("Ver prévia")
        XCTAssertTrue(app.descendants(matching:.any).matching(NSPredicate(format:"label CONTAINS %@", "19.800 visualizações")).firstMatch.waitForExistence(timeout:10))
        tap("projection.apply")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format:"label CONTAINS %@", "Recalcular pelo primeiro Story")).firstMatch.waitForExistence(timeout:10))
        tap("Concluir")
        tap("Editar Story")
        tap("projection.open")
        XCTAssertTrue(field.waitForExistence(timeout:10))
        XCTAssertEqual(field.value as? String,"20000")
        tap("projection.cancel")
        XCTAssertTrue(app.buttons["projection.open"].firstMatch.waitForExistence(timeout:10))
        tap("Concluir")
        tap("Voltar ao Story")
        tap("Fechar")
        tap("Menu")
        tap("Editar • Story")
        tap("projection.open")
        XCTAssertTrue(field.waitForExistence(timeout:10))
        XCTAssertEqual(field.value as? String,"20000")
        tap("projection.cancel")
        XCTAssertEqual(app.state,.runningForeground)
    }
}
