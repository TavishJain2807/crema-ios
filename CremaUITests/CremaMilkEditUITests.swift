import XCTest

final class CremaMilkEditUITests: XCTestCase {
    func testEditExistingLatteMilkTypeAndVolume() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitest-detail"]
        app.launch()

        // Open Edit sheet from ShotDetailView menu
        let menuBtn = app.buttons["detail_menu_button"].firstMatch
        XCTAssertTrue(menuBtn.waitForExistence(timeout: 5), "Detail menu button missing")
        menuBtn.tap()

        let editBtn = app.buttons["Edit"].firstMatch
        XCTAssertTrue(editBtn.waitForExistence(timeout: 3), "Edit menu item missing")
        editBtn.tap()

        XCTAssertTrue(app.staticTexts["Edit entry"].waitForExistence(timeout: 4), "Edit entry sheet did not open")

        // Scroll until Milk volume field and Milk type menu are visible
        let volumeField = app.textFields["milk_volume_field"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<6 where !volumeField.exists || !volumeField.isHittable {
            scroll.swipeUp()
        }
        XCTAssertTrue(volumeField.exists, "milk_volume_field missing")
        XCTAssertTrue(volumeField.isHittable, "milk_volume_field is not hittable")

        // 1. Test Milk Type Menu tap & selection
        let milkPicker = app.buttons["milk_type_picker"]
        XCTAssertTrue(milkPicker.exists, "milk_type_picker missing")
        XCTAssertTrue(milkPicker.isHittable, "milk_type_picker is not hittable")
        milkPicker.tap()

        let oatItem = app.buttons["Oat"].firstMatch
        XCTAssertTrue(oatItem.waitForExistence(timeout: 3), "Oat option did not open from Menu")
        oatItem.tap()
        XCTAssertTrue(milkPicker.label.contains("Oat") || app.staticTexts["Oat"].exists, "Milk type did not update to Oat")

        // 2. Test Milk Volume TextField tap & typing
        volumeField.tap()
        if let existing = volumeField.value as? String, !existing.isEmpty {
            let deletes = String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count)
            volumeField.typeText(deletes)
        }
        volumeField.typeText("185")
        XCTAssertEqual(volumeField.value as? String, "185", "Milk volume did not update to 185")

        // Dismiss keyboard and test Clear -> re-edit
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        app.buttons["Clear"].tap()
        milkPicker.tap()
        let soyItem = app.buttons["Soy"].firstMatch
        XCTAssertTrue(soyItem.waitForExistence(timeout: 3), "Soy option did not open after Clear")
        soyItem.tap()
        volumeField.tap()
        volumeField.typeText("210")
        XCTAssertEqual(volumeField.value as? String, "210", "Milk volume after Clear did not update to 210")
    }
}
