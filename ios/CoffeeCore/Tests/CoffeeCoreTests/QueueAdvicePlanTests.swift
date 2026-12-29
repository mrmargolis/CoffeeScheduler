import Foundation
import Testing

@testable import CoffeeCore

/// Splits and freezes in an AI's reply: asked for, read and made.
@Suite struct QueueAdvicePlanTests {
    let store: CoffeeStore
    let today = "2026-02-01"

    /// Three 250 g bags, ready a day apart.
    init() throws {
        store = try CoffeeStore.inMemory()
        for (i, id) in ["guji", "huila", "kenya"].enumerated() {
            try store.db.run(
                "INSERT INTO beans (id, name, roaster, roast_date, weight_grams, archived) VALUES (?, ?, 'Roaster', ?, 250, 0)",
                [.text(id), .text(id.capitalized), .text("2026-01-0\(i + 1)")])
        }
    }

    private func beans() throws -> [Bean] { try store.beans(archived: false, today: today) }

    private func proposal(_ lines: String) throws -> QueueProposal {
        try QueueAdvice.proposal(from: "COFFEE ORDER\n" + lines, beans: try beans(), today: today)
    }

    private func prompt() throws -> String {
        QueueAdvice.prompt(beans: try beans(), settings: try store.settings(), skipRanges: [], today: today)
    }

    // MARK: - Asking

    @Test func asksWhetherToSplitOrFreeze() throws {
        let text = try prompt()
        #expect(text.contains("750 g to get through: about 17 days of coffee"))
        #expect(text.contains("Prefer splitting."))
        #expect(text.contains("| keep 100 g`"))
        // Its own examples aren't an order
        #expect(throws: QueueAdviceError.noOrder) { try QueueAdvice.proposal(from: text, beans: try beans(), today: today) }
    }

    @Test func saysWhatsAlreadySplitOrSetToFreeze() throws {
        try store.addBreak(beanID: "guji", afterGrams: 150)
        try store.updateBeanSettings(id: "kenya", BeanSettings(roastDate: "2026-01-03", freezeAfterGrams: 125))
        let text = try prompt()
        #expect(text.contains("150 g to drink, unopened\nAlready split"))
        #expect(text.contains("100 g to drink, unopened"))
        // Neither the rest nor what's to be frozen is counted twice
        #expect(text.contains("have 625 g to get through"))
        #expect(text.contains("Already set to freeze its last 125 g"))
    }

    // MARK: - Splitting

    @Test func splitsABagAndComesBackToTheRest() throws {
        let split = try proposal("guji | Guji | keep 100 g\nhuila | Huila\nkenya | Kenya\nguji-rest | Guji")
        #expect(split.plans == ["guji": .split(keeping: 100)])
        #expect(split.parts.map(\.bean.id) == ["guji", "huila", "kenya", "guji"])
        #expect(split.leftOut.isEmpty && split.unknown.isEmpty && split.unusable.isEmpty && !split.isCurrent)

        try store.use(split, today: today)
        let queue = QueueAdvice.parts(of: try beans())
        #expect(queue.map(\.bean.id) == ["guji", "huila", "kenya", "guji"])
        #expect(queue.map(QueueAdvice.gramsToDrink) == [150, 250, 250, 100])
        #expect(queue.map(\.displayOrder) == [1, 2, 3, 4])

        // The other bags are started sooner than after a whole bag
        let days = try store.schedule(start: today, end: "2026-02-28", today: today)
        #expect(Scheduler.startDates(days)["huila"] == "2026-02-04")
        #expect(Scheduler.finishDates(days)["guji"]! > Scheduler.finishDates(days)["kenya"]!)
    }

    @Test func splitsTwoBagsAtOnce() throws {
        let split = try proposal("guji | Guji | keep 130 g\nhuila | Huila | keep 100 g\nhuila-rest | Huila\nguji-rest | Guji\nkenya | Kenya")
        try store.use(split, today: today)
        let queue = QueueAdvice.parts(of: try beans())
        #expect(queue.map(\.bean.id) == ["guji", "huila", "huila", "guji", "kenya"])
        #expect(queue.map(QueueAdvice.gramsToDrink) == [120, 150, 100, 130, 250])
    }

    /// What's kept is counted from the end of the bag, so cups made between
    /// asking and pasting come out of the first part.
    @Test func cupsMadeSinceDontMoveTheSplit() throws {
        try store.db.run("INSERT INTO brews (bean_id, ground_coffee_grams, creation_date) VALUES ('guji', 45, '2026-01-31')")
        try store.use(try proposal("guji | Guji | keep 100 g\nguji-rest | Guji"), today: today)
        #expect(QueueAdvice.parts(of: try beans()).filter { $0.bean.id == "guji" }.map(QueueAdvice.gramsToDrink) == [105, 100])
    }

    @Test func aRestWithNoLineOfItsOwnGoesLast() throws {
        let split = try proposal("guji | Guji | keep 100 g\nhuila | Huila\nkenya | Kenya")
        #expect(split.parts.last?.isRest == true)
        #expect(split.leftOut == Set([try #require(split.parts.last).id]))
    }

    // MARK: - Freezing

    @Test func setsTheLastOfABagToFreeze() throws {
        let freeze = try proposal("guji | Guji | freeze last 100 g\nhuila | Huila\nkenya | Kenya")
        #expect(freeze.plans == ["guji": .freezeLast(100)])
        #expect(!freeze.isCurrent)
        try store.use(freeze, today: today)
        let guji = try #require(try store.bean(id: "guji", today: today))
        #expect(guji.freezeAfterGrams == 150)
        #expect(!guji.isFrozen)
    }

    @Test func freezesAWholeBagUntilADate() throws {
        let freeze = try proposal("kenya | Kenya | freeze until 2026-02-10\nguji | Guji\nhuila | Huila")
        try store.use(freeze, today: today)
        let kenya = try #require(try store.bean(id: "kenya", today: today))
        #expect(kenya.isFrozen && kenya.plannedThawDate == "2026-02-10" && kenya.displayOrder == 1)
        #expect(kenya.readyDate == "2026-02-11")
        #expect(try store.freezeEvents(beanID: "kenya").map(\.date) == [today])
        // It's passed over until it's out, then takes its place
        let days = try store.schedule(start: today, end: "2026-02-28", today: today)
        #expect(Scheduler.startDates(days)["kenya"] == "2026-02-10")
    }

    // MARK: - What can't be done

    @Test(arguments: [
        "keep 245 g", "keep 5 g", "keep 400 g", "keep half", "freeze", "freeze last 250 g", "freeze until 2026-01-31",
        "freeze until 2026-02-31", "freeze until March",
    ])
    func leavesTheBagWholeWhenThePlanDoesntWork(plan: String) throws {
        let result = try proposal("huila | Huila\nguji | Guji | \(plan)\nkenya | Kenya")
        #expect(result.plans.isEmpty)
        #expect(result.unusable == ["Guji: \(plan)"])
        #expect(result.parts.map(\.bean.id) == ["huila", "guji", "kenya"])
    }

    @Test func leavesBagsAlreadySplitOrSetToFreeze() throws {
        try store.addBreak(beanID: "guji", afterGrams: 150)
        try store.updateBeanSettings(id: "huila", BeanSettings(roastDate: "2026-01-02", freezeAfterGrams: 125))
        let result = try proposal("guji | Guji | keep 50 g\nguji-rest | Guji\nhuila | Huila | keep 50 g\nkenya | Kenya")
        #expect(result.plans.isEmpty)
        #expect(result.unusable.count == 2)
    }

    @Test func aRemarkInTheLastColumnIsNoPlan() throws {
        let result = try proposal("huila | Huila | nice and fresh\nguji | Guji | drink soon\n| 3 | kenya | Kenya | **keep 100 g** |")
        #expect(result.plans == ["kenya": .split(keeping: 100)])
        #expect(result.unusable.isEmpty)
    }

    // MARK: - Trying a proposal

    /// Each bag's run through the schedule, as (bag, start, end) in order.
    private func runs(_ days: [ScheduleDay]) -> [String] {
        Scheduler.partRuns(days).values.sorted { $0.start < $1.start }.map { "\($0.beanID) \($0.start)–\($0.end)" }
    }

    @Test(arguments: [
        "kenya | Kenya\nhuila | Huila\nguji | Guji",
        "guji | Guji | keep 100 g\nhuila | Huila\nkenya | Kenya\nguji-rest | Guji",
        "kenya | Kenya | freeze until 2026-02-10\nguji | Guji | freeze last 100 g\nhuila | Huila",
    ])
    func triesAProposalAsUsingItWould(reply: String) throws {
        try store.reorderQueue(["huila"])
        let proposal = try proposal(reply)
        let tried = try store.schedule(start: today, end: "2026-03-31", today: today, trying: proposal)
        // Nothing is saved
        #expect(try store.schedule(start: today, end: "2026-03-31", today: today) != tried)
        #expect(try beans().allSatisfy { $0.breaks.isEmpty && !$0.isFrozen && $0.freezeAfterGrams == nil })

        try store.use(proposal, today: today)
        #expect(runs(tried) == runs(try store.schedule(start: today, end: "2026-03-31", today: today)))
    }
}
