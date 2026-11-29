import Testing

@testable import CoffeeCore

@Suite struct MonthLabelsTests {
    /// October 2026: weeks start 09-28, 10-05, 10-12, 10-19, 10-26.
    private let month = "2026-10-01"

    private func bean(_ id: String, _ start: String, _ end: String, roaster: String = "Onyx") -> CalendarEvent {
        CalendarEvent(kind: .bean(id: id, roaster: roaster), title: "Bag \(id)", start: start, end: end)
    }

    private func labels(_ poster: MonthLabels, week: Int) -> [MonthLabels.Label] {
        poster.weeks[week].bars.map(\.label)
    }

    @Test func aWideSpanIsLabelledWithItsRoaster() {
        let poster = MonthLabels.layout(events: [bean("a", "2026-10-12", "2026-10-16")], month: month)
        #expect(labels(poster, week: 2) == [.text(title: "Bag a", subtitle: "Onyx")])
    }

    @Test func aOneDaySpanIsLabelledSmall() {
        let poster = MonthLabels.layout(events: [bean("a", "2026-10-14", "2026-10-15", roaster: "Sey")], month: month)
        #expect(labels(poster, week: 2) == [.compact(title: "Bag a", subtitle: "Sey")])
    }

    @Test func aBagsSeparateDaysAreEachNamed() {
        let events = [
            bean("a", "2026-10-11", "2026-10-12"),  // a Sunday
            bean("b", "2026-10-13", "2026-10-14"),
            bean("a", "2026-10-15", "2026-10-16"),
        ]
        let poster = MonthLabels.layout(events: events, month: month)
        #expect(labels(poster, week: 1) == [.compact(title: "Bag a", subtitle: "Onyx")])
        #expect(
            labels(poster, week: 2) == [.compact(title: "Bag b", subtitle: "Onyx"), .compact(title: "Bag a", subtitle: "Onyx")])
    }

    @Test func aSundayAndMondayAreNamedOnceOnTheSunday() {
        let poster = MonthLabels.layout(events: [bean("a", "2026-10-11", "2026-10-13")], month: month)
        #expect(labels(poster, week: 1) == [.compact(title: "Bag a", subtitle: "Onyx")])
        #expect(labels(poster, week: 2) == [.blank])
    }

    @Test func aBagRunningIntoTheNextWeekIsLabelledAgain() {
        let poster = MonthLabels.layout(events: [bean("a", "2026-10-14", "2026-10-21")], month: month)
        #expect(labels(poster, week: 2) == [.text(title: "Bag a", subtitle: "Onyx")])
        #expect(labels(poster, week: 3) == [.text(title: "Bag a", subtitle: "Onyx")])
        #expect(poster.weeks[3].bars[0].segment.isStart == false)
    }

    @Test func skipAndGapBarsKeepTheirReason() {
        let events = [
            CalendarEvent(kind: .skip, title: "Trip", start: "2026-10-12", end: "2026-10-13"),
            CalendarEvent(kind: .gap, title: "No coffee", start: "2026-10-14", end: "2026-10-17"),
        ]
        let poster = MonthLabels.layout(events: events, month: month)
        #expect(labels(poster, week: 2) == [.compact(title: "Trip", subtitle: nil), .text(title: "No coffee", subtitle: nil)])
    }

    @Test func aBagWithNoRoasterHasNoSubtitle() {
        let poster = MonthLabels.layout(events: [bean("a", "2026-10-12", "2026-10-16", roaster: "")], month: month)
        #expect(labels(poster, week: 2) == [.text(title: "Bag a", subtitle: nil)])
    }

    @Test func aBagsDaysJoinAcrossDaysItSharesWithAnother() {
        // As CalendarSpans gives them: a shared day is one event per bag
        let events = [
            bean("a", "2026-10-12", "2026-10-13"),
            bean("b", "2026-10-12", "2026-10-13"),
            bean("b", "2026-10-13", "2026-10-15"),
            bean("b", "2026-10-15", "2026-10-16"),
            bean("c", "2026-10-15", "2026-10-16"),
            bean("c", "2026-10-16", "2026-10-18"),
        ]
        let poster = MonthLabels.layout(events: events, month: month)
        let bars = poster.weeks[2].bars
        #expect(bars.map(\.segment.event.beanID) == ["a", "b", "c"])
        #expect(bars[1].segment.startColumn == 0 && bars[1].segment.endColumn == 3)
        #expect(bars[2].segment.startColumn == 3 && bars[2].segment.endColumn == 5)
        #expect(bars[0].label == .compact(title: "Bag a", subtitle: "Onyx"))
        #expect(bars[1].label == .text(title: "Bag b", subtitle: "Onyx"))
    }

    @Test func keepsABagsSeparateRunsApart() {
        let events = [bean("a", "2026-10-12", "2026-10-14"), bean("a", "2026-10-15", "2026-10-17")]
        let poster = MonthLabels.layout(events: events, month: month)
        #expect(poster.weeks[2].bars.count == 2)
    }

    @Test func aDayEitherSideOfALabelledWeekIsLeftBlank() {
        // Sunday into the next week, and the next week into a Monday
        let events = [bean("a", "2026-10-11", "2026-10-16"), bean("b", "2026-10-14", "2026-10-20")]
        let poster = MonthLabels.layout(events: events, month: month)
        #expect(labels(poster, week: 1) == [.blank])
        #expect(labels(poster, week: 2) == [.text(title: "Bag a", subtitle: "Onyx"), .text(title: "Bag b", subtitle: "Onyx")])
        #expect(labels(poster, week: 3) == [.blank])
    }

    @Test func aBagsOwnOneDayBarIsStillNamed() {
        let events = [bean("a", "2026-10-11", "2026-10-16"), bean("a", "2026-10-21", "2026-10-22")]
        let poster = MonthLabels.layout(events: events, month: month)
        #expect(labels(poster, week: 1) == [.blank])
        #expect(labels(poster, week: 3) == [.compact(title: "Bag a", subtitle: "Onyx")])
    }

    private func brewed(_ event: CalendarEvent) -> CalendarEvent {
        var event = event
        event.isActual = true
        return event
    }

    @Test func brewedAndProjectedDaysCanBeKeptApart() {
        let events = [brewed(bean("a", "2026-10-12", "2026-10-14")), bean("a", "2026-10-14", "2026-10-17")]
        let joined = MonthLabels.layout(events: events, month: month)
        #expect(joined.weeks[2].bars.count == 1)
        let apart = MonthLabels.layout(events: events, month: month, keepsBrewedApart: true)
        #expect(apart.weeks[2].bars.map(\.segment.event.isActual) == [true, false])
        #expect(labels(apart, week: 2) == [.text(title: "Bag a", subtitle: "Onyx"), .text(title: "Bag a", subtitle: "Onyx")])
    }

    @Test func aDayOfTheSameBagBesideItsNamedBarIsBlankWhenKeptApart() {
        // Brewed through Thursday, then one projected day on Friday
        let events = [brewed(bean("a", "2026-10-12", "2026-10-16")), bean("a", "2026-10-16", "2026-10-17")]
        let poster = MonthLabels.layout(events: events, month: month, keepsBrewedApart: true)
        #expect(labels(poster, week: 2) == [.text(title: "Bag a", subtitle: "Onyx"), .blank])
    }

    @Test func joiningAddsUpTheDaysAndGrams() {
        var first = bean("a", "2026-10-12", "2026-10-14")
        first.grams = 30
        first.meta = "2 d · 30 g"
        var shared = bean("a", "2026-10-14", "2026-10-15")
        shared.grams = 7.5
        shared.meta = "8 g"
        let poster = MonthLabels.layout(events: [first, shared], month: month)
        let event = poster.weeks[2].bars[0].segment.event
        #expect(event.grams == 37.5)
        #expect(event.meta == "3 d · 38 g")
    }

    @Test func coversEveryWeekOfTheMonth() {
        let poster = MonthLabels.layout(events: [], month: month)
        #expect(poster.weeks.map(\.monday) == MonthGrid.weeks(ofMonth: month))
    }
}
