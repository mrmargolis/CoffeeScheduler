import XCTest

/// End-to-end tests: launch the app on a simulator over the sample data
/// (`-sample-data`, today pinned to Mon 2026-10-12, held in memory so every
/// test starts fresh) and drive it the way a person would.
///
/// Sample bags: Guji Hambela (in progress), La Esperanza and Gichathaini AA
/// (resting), Janson Gesha (frozen, thaws Oct 27), Daterra (finished), with a
/// trip Oct 16-18 and a 60 g day on Oct 14.
@MainActor
final class CoffeeE2ETests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-sample-data"]
        app.launch()
    }

    // MARK: Helpers

    /// The first element of any kind whose label contains `text`. SwiftUI
    /// often merges a row's texts into one label, so exact matches miss.
    private func element(containing text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text))
            .firstMatch
    }

    private func waitFor(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "Missing: \(element)", file: file, line: line)
    }

    /// Tap until `shown` appears: on a stalled simulator a tap can be
    /// dropped, and the screen it opens never comes.
    private func tap(_ element: XCUIElement, until shown: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<3 where !shown.exists {
            if element.isHittable { element.tap() }
            _ = shown.waitForExistence(timeout: 5)
        }
        waitFor(shown, file: file, line: line)
    }

    private func day(_ date: String) -> XCUIElement {
        app.buttons["day-\(date)"]
    }

    /// The schedule opens on the month grid; the day rows are in the list.
    private func showList() {
        let list = app.buttons["List"]
        waitFor(list)
        list.tap()
    }

    /// Drag a day's row right to show its swipe action. The date itself is
    /// too narrow for `swipeRight()` to travel far enough.
    private func revealSwipeAction(on day: XCUIElement) {
        let start = day.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 130, dy: 0)))
    }

    private func value(of element: XCUIElement) -> String {
        element.value as? String ?? ""
    }

    /// Wait for an element's accessibility value; "" also matches no value.
    private func expectValue(
        _ element: XCUIElement, _ expected: String, timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line
    ) {
        let predicate =
            expected.isEmpty
            ? NSPredicate(format: "value == nil OR value == ''")
            : NSPredicate(format: "value == %@", expected)
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout)
        XCTAssertEqual(result, .completed, "value is '\(value(of: element))', expected '\(expected)'", file: file, line: line)
    }

    /// Flip a SwiftUI Toggle. Tapping the row's middle doesn't, so tap the switch itself.
    private func flip(_ toggle: XCUIElement) {
        let inner = toggle.switches.firstMatch
        if inner.exists {
            inner.tap()
        } else {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        }
    }

    /// Replace a text field's contents. Focusing a number field selects it
    /// (selectsNumbersOnTap), but a moment later, so a double-tap's second
    /// tap could undo the selection and leave the cursor inside the number:
    /// "45" became "570". Tap once at the end, then delete what's there
    /// whether or not it's selected, and type.
    private func replaceText(in field: XCUIElement, with text: String, file: StaticString = #filePath, line: UInt = #line) {
        focus(field, file: file, line: line) { $0.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap() }
        let current = (field.value as? String) ?? ""
        type(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count) + text, into: field, toShow: text, file: file, line: line)
    }

    /// Type into the focused field and wait for it to show `shown`. A slow
    /// simulator can still be taking in the keys when `typeText` returns, and
    /// a tap on Save then saves half of them: "21" became "2".
    private func type(
        _ keys: String, into field: XCUIElement, toShow shown: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        field.typeText(keys)
        expectValue(field, shown, timeout: 15, file: file, line: line)
    }

    /// Tap a text field until it has the keyboard. A tap can land while its
    /// screen is still sliding in, and typing into a field without the
    /// keyboard fails the test.
    private func focus(
        _ field: XCUIElement, file: StaticString = #filePath, line: UInt = #line, by tap: (XCUIElement) -> Void = { $0.tap() }
    ) {
        let hasKeyboard = NSPredicate(format: "hasKeyboardFocus == true")
        for _ in 0..<3 {
            if field.isHittable { tap(field) }
            let focused = XCTNSPredicateExpectation(predicate: hasKeyboard, object: field)
            if XCTWaiter().wait(for: [focused], timeout: 3) == .completed { return }
        }
        XCTFail("Never got the keyboard: \(field)", file: file, line: line)
    }

    private func openTab(_ name: String) {
        let tab = app.tabBars.buttons[name]
        waitFor(tab)
        tab.tap()
    }

    // MARK: Schedule

    func testSkipADayFromItsOptions() {
        showList()
        let tuesday = day("2026-10-13")
        waitFor(tuesday)
        expectValue(tuesday, "")

        tuesday.tap()
        let skip = app.switches["Skip this day"]
        waitFor(skip)
        flip(skip)
        app.buttons["Done"].tap()

        expectValue(tuesday, "Skipped")
    }

    func testSwipeToSkipAndBack() {
        showList()
        let thursday = day("2026-10-15")
        waitFor(thursday)

        revealSwipeAction(on: thursday)
        let skip = app.buttons["Skip"]
        waitFor(skip)
        skip.tap()
        expectValue(thursday, "Skipped")

        revealSwipeAction(on: thursday)
        let unskip = app.buttons["Don't skip"]
        waitFor(unskip)
        unskip.tap()
        expectValue(thursday, "")
    }

    func testOverrideADaysCoffee() {
        showList()
        let tuesday = day("2026-10-13")
        waitFor(tuesday)
        tuesday.tap()

        let total = app.textFields.firstMatch
        waitFor(total)
        replaceText(in: total, with: "70")
        app.buttons["Set override"].tap()

        expectValue(tuesday, "70g day")

        // Clearing it takes the day back to normal
        tuesday.tap()
        let clear = app.buttons["Clear override"]
        waitFor(clear)
        clear.tap()
        expectValue(tuesday, "")
    }

    func testMonthViewStepsBetweenMonthsAndOpensADay() {
        // The month grid is the layout the schedule opens on
        waitFor(app.staticTexts["October 2026"])

        app.buttons["Next month"].tap()
        waitFor(app.staticTexts["November 2026"])
        app.buttons["Previous month"].tap()
        waitFor(app.staticTexts["October 2026"])

        let tuesday = app.buttons["month-day-2026-10-13"]
        waitFor(tuesday)
        tuesday.tap()
        waitFor(app.switches["Skip this day"])
    }

    // MARK: Beans

    func testFreezeABagFromTheList() {
        openTab("Beans")
        let kenya = element(containing: "Gichathaini AA")
        waitFor(kenya)

        kenya.swipeLeft()
        let freeze = app.buttons["Freeze"]
        waitFor(freeze)
        freeze.tap()
        let confirm = app.buttons["Freeze today"]
        waitFor(confirm)
        confirm.tap()

        // A frozen bag with no planned thaw says so in the Frozen section
        waitFor(element(containing: "No thaw date"))
    }

    func testTakeABreakFromABagInTheList() {
        openTab("Beans")
        let huila = element(containing: "La Esperanza")
        waitFor(huila)

        huila.swipeLeft()
        let takeBreak = app.buttons["Break"]
        waitFor(takeBreak)
        takeBreak.tap()
        // A full bag starts out at halfway
        let save = app.alerts.buttons["Save"]
        waitFor(save)
        save.tap()

        // The rest of the bag gets its own card, and the bag heads for the break
        waitFor(element(containing: "Rest after 125 g"))
        waitFor(element(containing: "break at 125 g"))
    }

    func testThawABagFromItsDetailScreen() {
        openTab("Beans")
        let gesha = element(containing: "Janson Gesha")
        waitFor(gesha)
        gesha.tap()
        waitFor(app.navigationBars["Janson Gesha"])

        let thaw = app.buttons["Thaw bag"]
        for _ in 0..<4 where !thaw.isHittable { app.swipeUp() }
        thaw.tap()
        let confirm = app.buttons["Thaw today"]
        waitFor(confirm)
        confirm.tap()

        // The freezer history now ends with a thaw, and the button offers a freeze
        waitFor(element(containing: "Thawed"))
        waitFor(app.buttons["Freeze bag"])
    }

    func testEditABagsRestDays() {
        openTab("Beans")
        let kenya = element(containing: "Gichathaini AA")
        waitFor(kenya)
        kenya.tap()

        let edit = app.buttons["Edit"]
        waitFor(edit)
        edit.tap()

        let restDays = app.textFields.firstMatch
        waitFor(restDays)
        focus(restDays)
        type("21", into: restDays, toShow: "21")
        app.buttons["Save"].tap()

        waitFor(element(containing: "21 d"))
    }

    // MARK: Accessibility

    /// What iOS's accessibility audit is asked to check on each screen: that
    /// VoiceOver has something to say about every element, and says the
    /// right kind of thing. Left out, as choices the design makes: contrast
    /// (dates outside the month and section labels are dim so that they
    /// recede), Dynamic Type and clipping (a cell of the month grid can't
    /// grow, so its text is a fixed size), and hit regions (a date in the
    /// grid is 32 points tall).
    private static let audited: XCUIAccessibilityAuditType = [.sufficientElementDescription, .elementDetection, .trait]

    /// Audits the screen, again if the audit runs out of time: on a slow
    /// CI machine the first one after launch can, every time the test is
    /// retried, while the next one in the same run finishes.
    private func audit(_ screen: String) throws {
        try XCTContext.runActivity(named: "Accessibility audit: \(screen)") { _ in
            for attempt in 1...3 {
                do {
                    try app.performAccessibilityAudit(for: Self.audited)
                    return
                } catch let error as NSError where Self.ranOutOfTime(error) && attempt < 3 {
                    sleep(2)
                }
            }
        }
    }

    /// "Audit failed to complete in time".
    private static func ranOutOfTime(_ error: NSError) -> Bool {
        error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56
    }

    func testScreensPassTheAccessibilityAudit() throws {
        waitFor(app.staticTexts["October 2026"])
        try audit("month")

        showList()
        waitFor(day("2026-10-13"))
        try audit("week list")

        openTab("Beans")
        let gesha = element(containing: "Janson Gesha")
        waitFor(gesha)
        try audit("beans")

        gesha.tap()
        waitFor(app.navigationBars["Janson Gesha"])
        try audit("bag detail")

        openTab("Dial-in")
        waitFor(app.descendants(matching: .any)["rating-finish"])
        try audit("dial-in")

        openTab("Settings")
        waitFor(app.buttons["Add a roaster"])
        try audit("settings")
    }
}

// MARK: Settings

extension CoffeeE2ETests {
    func testAddARoasterDefault() {
        openTab("Settings")
        let add = app.buttons["Add a roaster"]
        waitFor(add)
        XCTAssertFalse(element(containing: "Square Mile").exists)

        tap(add, until: app.navigationBars["Add a roaster"])
        let squareMile = app.buttons["Square Mile"]
        waitFor(squareMile)
        squareMile.tap()

        // Back in Settings, the roaster has its own row at the default rest
        waitFor(app.buttons["More rest days for Square Mile"])
    }

    func testAddSkipDaysWithAReason() {
        openTab("Settings")
        let add = app.buttons["Add skip days"]
        waitFor(add)
        add.tap()

        // Both dates start on today; the reason is the form's only text field
        let reason = app.textFields.firstMatch
        waitFor(reason)
        focus(reason)
        type("Lisbon", into: reason, toShow: "Lisbon")
        app.buttons["Save"].tap()
        waitFor(element(containing: "Lisbon"))

        openTab("Schedule")
        showList()
        let today = day("2026-10-12")
        waitFor(today)
        expectValue(today, "Skipped")
    }
}

// MARK: Dial-in

extension CoffeeE2ETests {
    /// Rate a cup on the Dial-in tab and get a suggestion, then clear it.
    func testRateACupForAdvice() {
        openTab("Dial-in")
        let finish = app.descendants(matching: .any)["rating-finish"]
        waitFor(finish)
        // Finish length: the leftmost stop, just right of the name column, is "much too low"
        finish.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.5)).tap()
        expectValue(finish, "Much too low")
        app.buttons["Drawdown: Slow"].tap()

        let suggestion = element(containing: "Grind coarser")
        for _ in 0..<4 where !suggestion.exists { app.swipeUp() }
        waitFor(suggestion)

        app.navigationBars["Dial-in"].buttons["Clear"].tap()
        expectValue(finish, "Not rated")
    }
}

// MARK: Asking AI

extension CoffeeE2ETests {
    /// Copy the list for the AI. Pasting the reply isn't covered: the test
    /// would have to write to the simulator's clipboard from another process.
    func testCopyTheListForAI() {
        openTab("Beans")
        tap(app.buttons["Ask AI"], until: app.navigationBars["Ask AI"])
        waitFor(app.buttons["Share the list"])
        XCTAssertFalse(app.buttons["Use order"].isEnabled)
        tap(app.buttons["Copy the list"], until: app.buttons["Copied"])
    }
}
