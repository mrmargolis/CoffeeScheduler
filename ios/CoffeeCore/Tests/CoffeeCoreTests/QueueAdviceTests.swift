import Testing

@testable import CoffeeCore

/// The message that asks the AI for an order, and reading its reply.
@Suite struct QueueAdviceTests {
    let store: CoffeeStore
    let today = "2026-02-01"

    static let guji = "1a2b3c4d-0000-4000-8000-000000000001"
    static let huila = "2b3c4d5e-0000-4000-8000-000000000002"
    static let kenya = "3c4d5e6f-0000-4000-8000-000000000003"

    /// Three bags, roasted a day apart, none manually ordered.
    init() throws {
        store = try CoffeeStore.inMemory()
        for (i, bag) in [(Self.guji, "Guji"), (Self.huila, "Huila"), (Self.kenya, "Kenya")].enumerated() {
            try add(bag.0, bag.1, roasted: "2026-01-0\(i + 1)")
        }
    }

    private func add(_ id: String, _ name: String, roasted: String) throws {
        try store.db.run(
            "INSERT INTO beans (id, name, roaster, roast_date, weight_grams, archived) VALUES (?, ?, 'Roaster', ?, 250, 0)",
            [.text(id), .text(name), .text(roasted)])
    }

    private func beans() throws -> [Bean] { try store.beans(archived: false, today: today) }

    private func prompt() throws -> String {
        QueueAdvice.prompt(
            beans: try beans(), settings: try store.settings(), skipRanges: try store.skipRanges(from: today), today: today)
    }

    private func proposal(_ reply: String) throws -> QueueProposal {
        try QueueAdvice.proposal(from: reply, beans: try beans(), today: today)
    }

    private func names(_ reply: String) throws -> [String] { try proposal(reply).parts.map(\.bean.name) }

    // MARK: - Asking

    @Test func describesEachBagUnderItsCode() throws {
        try store.db.run(
            "UPDATE beans SET country = 'Ethiopia', processing = 'Natural', flavour_profile = 'Blueberry,\n jasmine' WHERE id = ?",
            [.text(Self.guji)])
        try store.db.run(
            "INSERT INTO brews (bean_id, ground_coffee_grams, creation_date) VALUES (?, 15, '2026-01-31')", [.text(Self.guji)])
        try store.saveSkipRange(replacing: nil, start: "2026-02-10", end: "2026-02-12", reason: "Away")
        let text = try prompt()
        #expect(
            text.contains(
                """
                [1a2b3c4d] Guji, Roaster
                Ethiopia, Natural
                Tasting notes: Blueberry, jasmine
                Roasted 2026-01-01, ready 2026-01-31 after 30 days of rest
                235 g to drink, opened
                """))
        #expect(text.contains("Today is 2026-02-01."))
        #expect(text.contains("2026-02-10 to 2026-02-12"))
    }

    /// The rest set in the app is all the AI needs: the bag's own, else its
    /// roaster's, else the default, with time in the freezer added.
    @Test func givesEachBagTheRestSetInTheApp() throws {
        try store.db.run("UPDATE beans SET roaster = 'Light' WHERE id IN (?, ?)", [.text(Self.guji), .text(Self.huila)])
        try store.setRoasterRestDays("Light", 45)
        try store.db.run("UPDATE beans SET rest_days = 10 WHERE id = ?", [.text(Self.huila)])
        try store.toggleFreeze(id: Self.kenya, today: "2026-01-10")
        try store.toggleFreeze(id: Self.kenya, today: "2026-01-17")
        let text = try prompt()
        #expect(text.contains("Roasted 2026-01-01, ready 2026-02-15 after 45 days of rest\n"))
        #expect(text.contains("Roasted 2026-01-02, ready 2026-01-12 after 10 days of rest\n"))
        #expect(text.contains("Roasted 2026-01-03, ready 2026-02-09 after 30 days of rest and 7 days frozen\n"))
        #expect(text.contains("Go by them rather than your own idea"))
    }

    @Test func leavesOutBagsThatCantBeOrdered() throws {
        try store.toggleFreeze(id: Self.huila, today: today)
        try store.db.run(
            "INSERT INTO brews (bean_id, ground_coffee_grams, creation_date) VALUES (?, 245, '2026-01-31')", [.text(Self.kenya)])
        let text = try prompt()
        #expect(!text.contains("[2b3c4d5e]"))
        #expect(text.contains("no thaw date. Leave these out of the order:\n- Huila, Roaster"))
        #expect(!text.contains("Kenya"))
    }

    @Test func bagsThatShareTheStartOfTheirIDsAreCodedInFull() throws {
        let twin = "1a2b3c4d-0000-4000-8000-00000000000f"
        try add(twin, "Twin", roasted: "2026-01-04")
        #expect(try prompt().contains("[\(twin)] Twin"))
        #expect(try names("COFFEE ORDER\n\(twin) | Twin\n\(Self.guji) | Guji") == ["Twin", "Guji", "Huila", "Kenya"])
    }

    // MARK: - Reading

    @Test func readsTheOrderFromAWholeReply() throws {
        let reply = """
            I'd open the Kenya first (3c4d5e6f), then 1a2b3c4d.

            ```
            COFFEE ORDER
            2b3c4d5e | Huila
            3c4d5e6f | Kenya
            1a2b3c4d | Guji
            ```

            1a2b3c4d is last because it keeps well.
            """
        let proposal = try proposal(reply)
        #expect(proposal.parts.map(\.bean.name) == ["Huila", "Kenya", "Guji"])
        #expect(proposal.leftOut.isEmpty && proposal.unknown.isEmpty && !proposal.isCurrent)
    }

    @Test func theLastOrderInAConversationWins() throws {
        let first = "COFFEE ORDER\n3c4d5e6f | Kenya\n2b3c4d5e | Huila\n1a2b3c4d | Guji"
        let second = "COFFEE ORDER\n2b3c4d5e | Huila\n1a2b3c4d | Guji\n3c4d5e6f | Kenya"
        #expect(try names(first + "\n\nOr instead:\n" + second) == ["Huila", "Guji", "Kenya"])
        // Its own message to the AI after it holds no order
        #expect(try names(second + "\n" + prompt()) == ["Huila", "Guji", "Kenya"])
    }

    @Test(arguments: [
        "3c4d5e6f | Kenya\r\n2b3c4d5e | Huila\r\n1a2b3c4d | Guji",
        "1. `3C4D5E6F` Kenya\n2. `2B3C4D5E` Huila\n3. `1A2B3C4D` Guji",
        "**Coffee order**\n\n- [3c4d5e6f] Kenya\n- [2b3c4d5e] Huila\n- [1a2b3c4d] Guji",
        "Coffee order:\n```\n3c4d5e6f\n2b3c4d5e\n2b3c4d5e\n1a2b3c4d\n```",
    ])
    func readsLooserLayouts(reply: String) throws {
        #expect(try names(reply) == ["Kenya", "Huila", "Guji"])
    }

    @Test func bagsLeftOutKeepTheirOrderAfterTheRest() throws {
        let proposal = try proposal("COFFEE ORDER\n3c4d5e6f | Kenya\nffffffff | Finished bag")
        #expect(proposal.parts.map(\.bean.name) == ["Kenya", "Guji", "Huila"])
        #expect(proposal.leftOut == [Self.guji, Self.huila])
        #expect(proposal.unknown == ["Finished bag"])
    }

    @Test func refusesTextWithNoOrder() throws {
        for text in ["", "Drink the Kenya first.", try prompt()] {
            #expect(throws: QueueAdviceError.noOrder) { try proposal(text) }
        }
    }

    @Test func saysWhenNothingChanges() throws {
        #expect(try proposal("COFFEE ORDER\n1a2b3c4d\n2b3c4d5e\n3c4d5e6f").isCurrent)
    }

    // MARK: - Using it

    @Test func theScheduleFollowsTheOrder() throws {
        try store.use(try proposal("COFFEE ORDER\n3c4d5e6f\n1a2b3c4d\n2b3c4d5e"), today: today)
        #expect(try beans().map(\.name) == ["Kenya", "Guji", "Huila"])
        let days = try store.schedule(start: today, end: today, today: today)
        #expect(days.first?.consumptions.first?.beanID == Self.kenya)
    }

    @Test func aBagDueToThawKeepsItsPlace() throws {
        try store.toggleFreeze(id: Self.huila, today: today)
        try store.db.run("UPDATE beans SET planned_thaw_date = '2026-02-03' WHERE id = ?", [.text(Self.huila)])
        #expect(try prompt().contains("In the freezer until 2026-02-03"))
        try store.use(try proposal("COFFEE ORDER\n2b3c4d5e\n3c4d5e6f\n1a2b3c4d"), today: today)

        let days = try store.schedule(start: today, end: "2026-02-03", today: today)
        #expect(days.map { $0.consumptions.first?.beanID } == [Self.kenya, Self.kenya, Self.huila])
        try store.autoThaw(today: "2026-02-03")
        #expect(try beans().first?.name == "Huila")
    }

    @Test func theRestOfABagStaysBelowIt() throws {
        try store.addBreak(beanID: Self.guji, afterGrams: 100)
        let rest = try #require(QueueAdvice.parts(of: try beans()).first(where: \.isRest)).id
        #expect(try prompt().contains("[\(rest)] Guji"))
        let above = try proposal("COFFEE ORDER\n\(rest)\n3c4d5e6f\n1a2b3c4d\n2b3c4d5e")
        #expect(above.ids == [Self.kenya, Self.guji, rest, Self.huila])

        let last = try proposal("COFFEE ORDER\n3c4d5e6f\n1a2b3c4d\n2b3c4d5e\n\(rest) | Guji")
        try store.use(last, today: today)
        #expect(QueueAdvice.parts(of: try beans()).map(\.id) == [Self.kenya, Self.guji, Self.huila, rest])
    }
}
