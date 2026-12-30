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
            guard button.waitForExistence(timeout:15) else {
                XCTFail("Button missing: " + name + " " + app.buttons.allElementsBoundByIndex.map { $0.label }.prefix(25).joined(separator:", "))
                return
            }
            button.tap()
        }
        tap("Story")
        tap("Adicionar Story")
        tap("Concluir")
        tap("Atividade")
        tap("Adicionar Story")
        tap("Concluir")
        tap("Editar Story")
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
        tap("Novo Story")
        XCTAssertTrue(app.buttons["Tirar foto"].firstMatch.waitForExistence(timeout:15))
        // Both navigation bars have a Concluir button. The one behind the
        // Story form is still discoverable by accessibility but cannot be tapped.
        let done = app.buttons.matching(identifier:"Concluir").allElementsBoundByIndex
        guard let foreground = done.last(where: { $0.isHittable }) else {
            XCTFail("O editor não apresentou um botão Concluir acessível")
            return
        }
        foreground.tap()
        let newStory = app.buttons["Novo Story"].firstMatch
        XCTAssertTrue(newStory.waitForExistence(timeout:15))
        XCTAssertTrue(newStory.isHittable)
        XCTAssertEqual(app.state,.runningForeground)
    }
}
