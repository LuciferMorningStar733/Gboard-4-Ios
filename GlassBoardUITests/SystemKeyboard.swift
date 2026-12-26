import XCTest

// Real simulator Settings/application/keyboard extension UI. This is a
// system smoke test, not a substitute for simultaneous human thumb input.
final class SystemKeyboard: XCTestCase {
    private func screenshot(_ name:String) {
        let shot=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        shot.name=name; shot.lifetime = .keepAlways; add(shot)
    }
    private func visible(_ app:XCUIApplication,_ title:String) -> XCUIElement {
        app.descendants(matching:.any).matching(NSPredicate(format:"label ==[c] %@",title)).firstMatch
    }
    private func open(_ app:XCUIApplication,_ title:String,scroll:Bool=false)throws {
        // Settings exposed General as a Button. Avoid querying hittability
        // on arbitrary Any nodes: hidden duplicate labels can have no valid
        // activation point. XCTest can scroll real rows into view on tap.
        let predicate=NSPredicate(format:"label ==[c] %@",title)
        let button=app.buttons.matching(predicate).firstMatch
        let cell=app.cells.matching(predicate).firstMatch
        var found=button.exists ? button : cell.exists ? cell : visible(app,title)
        if scroll && !found.exists {
            for _ in 0..<5 {
                app.swipeUp()
                found=button.exists ? button : cell.exists ? cell : visible(app,title)
                if found.exists {break}
            }
        }
        guard found.waitForExistence(timeout:6) else {
            screenshot("Missing settings item "+title)
            XCTFail("Unable to locate \(title)")
            throw NSError(domain:"SynapseSystemQA",code:1)
        }
        found.tap()
    }
    func testSystemExtensionInstallAndActualTaps()throws {
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launch()
        let settings=XCUIApplication(bundleIdentifier:"com.apple.Preferences")
        settings.launch()
        try open(settings,"General",scroll:true)
        try open(settings,"Keyboard",scroll:true)
        try open(settings,"Keyboards")
        if !visible(settings,"Synapse").exists {
            let add=settings.descendants(matching:.any).matching(NSPredicate(format:"label BEGINSWITH[c] %@","Add New Keyboard")).firstMatch
            XCTAssertTrue(add.waitForExistence(timeout:6))
            add.tap()
            try open(settings,"Synapse",scroll:true)
        }
        screenshot("Synapse enabled in iOS Settings")
        app.activate()
        let field=app.textViews.matching(NSPredicate(format:"label ==[c] %@","Type here")).firstMatch
        let fallback=app.textFields["Type here"]
        let input=field.exists ? field : fallback
        for _ in 0..<4 {
            if input.exists && input.isHittable {break}
            app.swipeUp()
        }
        XCTAssertTrue(input.waitForExistence(timeout:8),"Playground field")
        input.tap()
        // The real keyboard window belongs to the system. Find the unique
        // globe accessibility label from Synapse; not any Apple keyboard key.
        let own=visible(app,"Switch keyboard for system dictation")
        if !own.exists {
            var switched=false
            for _ in 0..<4 {
                let globe=app.buttons.matching(NSPredicate(format:"label CONTAINS[c] %@","Next keyboard")).firstMatch
                let key=app.keys.matching(NSPredicate(format:"label CONTAINS[c] %@","Next keyboard")).firstMatch
                let next=globe.exists ? globe : key
                if next.exists {
                    next.press(forDuration:0.6)
                    let menu=visible(app,"Synapse")
                    if menu.waitForExistence(timeout:3) {
                        menu.tap()
                        if own.waitForExistence(timeout:5){switched=true;break}
                    } else { next.tap() }
                }
                if own.waitForExistence(timeout:3){switched=true;break}
            }
            if !switched {screenshot("Keyboard selection state")}
        }
        XCTAssertTrue(own.waitForExistence(timeout:8),"Synapse's real extension is not the selected keyboard")
        screenshot("Actual selected keyboard over playground")
        func tap(_ label:String)throws {
            let key=app.keys.matching(NSPredicate(format:"label ==[c] %@",label)).firstMatch
            let element=key.exists ? key : visible(app,label)
            guard element.waitForExistence(timeout:4) else {
                screenshot("Missing key "+label);XCTFail("Missing actual Synapse key \(label)")
                throw NSError(domain:"SynapseSystemQA",code:2)
            }
            element.tap()
        }
        for c in "hello" {try tap(String(c))}
        try tap("Space")
        try tap("2")
        try tap("5")
        try tap("?123")
        try tap("%")
        let value=String(describing:input.value ?? "")
        print("SYNAPSE_SYSTEM_UI playground value: \(value)")
        XCTAssertTrue(value.lowercased().hasSuffix("hello 25%"),"Actual host text from custom keyboard")
        screenshot("Host text from real Synapse key taps")
        try tap("Delete")
        XCTAssertTrue(String(describing:input.value ?? "").lowercased().hasSuffix("hello 25"))
        // Test field boundary with another text field in the same app.
        let search=app.textFields["Search field"]
        if search.exists && search.isHittable {
            search.tap()
            for c in "new" {try tap(String(c))}
            XCTAssertTrue(String(describing:search.value ?? "").lowercased().hasSuffix("new"))
            XCTAssertTrue(String(describing:input.value ?? "").lowercased().hasSuffix("hello 25"))
            screenshot("Two independent real host fields")
        }
    }
}
