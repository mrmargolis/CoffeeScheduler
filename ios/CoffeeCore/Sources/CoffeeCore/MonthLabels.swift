/// A month's bars and what each one says, for the Schedule screen's grid,
/// the large widget and the shared poster. Each bag's days on end make one
/// bar, even across days it shares with another bag, so the bar is long
/// enough to name it, and each bag is named once per week it shows in.
public struct MonthLabels: Hashable, Sendable {
    /// What a bar shows.
    public enum Label: Hashable, Sendable {
        /// A bag's name over its roaster, or a skip or gap's reason alone.
        case text(title: String, subtitle: String?)
        /// The same for a bar only a day wide, which may have to be drawn
        /// smaller or cut short.
        case compact(title: String, subtitle: String?)
        /// Nothing: a day of a bag that's named beside it or in the week
        /// before or after.
        case blank
    }

    public struct Bar: Hashable, Sendable {
        public let segment: MonthGrid.Segment
        public let label: Label

        public init(segment: MonthGrid.Segment, label: Label) {
            self.segment = segment
            self.label = label
        }
    }

    public struct Week: Hashable, Sendable {
        public let monday: String
        public let bars: [Bar]
    }

    public let weeks: [Week]

    /// Lays out `events`, already joined, over the weeks of the month
    /// starting on `month`. A bar narrower than `minLabelColumns` days gets a
    /// compact label, and only if no other part of its bag's run is named:
    /// a bag on a Sunday and the Monday after is named on the Sunday, and a
    /// day either side of a named week is blank. `keepsBrewedApart` keeps
    /// brewed days and projected ones as separate bars, for a grid that
    /// draws them differently; they still count as one run for naming.
    public static func layout(
        events: [CalendarEvent], month: String, minLabelColumns: Int = 2, keepsBrewedApart: Bool = false
    ) -> MonthLabels {
        let (events, runOf) = runs(events, keepsBrewedApart: keepsBrewedApart)
        let mondays = MonthGrid.weeks(ofMonth: month)
        let segments = mondays.map { MonthGrid.segments(events, week: $0) }
        var named = Set(segments.joined().filter { width($0) >= minLabelColumns }.compactMap { runOf[$0.event] })
        let weeks = zip(mondays, segments).map { monday, week in
            Week(
                monday: monday,
                bars: week.map { segment in
                    if width(segment) >= minLabelColumns {
                        return Bar(segment: segment, label: label(segment.event, isCompact: false))
                    }
                    guard let run = runOf[segment.event], named.insert(run).inserted else {
                        return Bar(segment: segment, label: .blank)
                    }
                    return Bar(segment: segment, label: label(segment.event, isCompact: true))
                })
        }
        return MonthLabels(weeks: weeks)
    }

    /// Each bag's days on end as one event, even across days it shares with
    /// another bag, which the calendar splits into a day per bag; split
    /// where brewed days give way to projected ones if `keepsBrewedApart`.
    /// Each event comes with the number of the run it's part of.
    static func runs(_ events: [CalendarEvent], keepsBrewedApart: Bool) -> ([CalendarEvent], [CalendarEvent: Int]) {
        var result: [CalendarEvent] = []
        var run: [Int] = []
        var last: [String: Int] = [:]
        for event in events {
            if let id = event.beanID, let index = last[id], result[index].end == event.start {
                if !keepsBrewedApart || result[index].isActual == event.isActual {
                    result[index] = joined(result[index], event)
                    continue
                }
                run.append(run[index])
            } else {
                run.append(result.count)
            }
            if let id = event.beanID { last[id] = result.count }
            result.append(event)
        }
        return (result, Dictionary(zip(result, run), uniquingKeysWith: { first, _ in first }))
    }

    /// `event` added on to the end of `span`.
    private static func joined(_ span: CalendarEvent, _ event: CalendarEvent) -> CalendarEvent {
        var span = span
        span.end = event.end
        span.daysEarly = max(span.daysEarly, event.daysEarly)
        if let a = span.grams, let b = event.grams {
            span.grams = a + b
            span.meta = "\(DateUtils.daysBetween(span.start, span.end)) d · \(Int((a + b).rounded())) g"
        }
        return span
    }

    private static func width(_ segment: MonthGrid.Segment) -> Int {
        segment.endColumn - segment.startColumn + 1
    }

    private static func label(_ event: CalendarEvent, isCompact: Bool) -> Label {
        var subtitle: String?
        if case .bean(_, let roaster) = event.kind, !roaster.isEmpty { subtitle = roaster }
        return isCompact ? .compact(title: event.title, subtitle: subtitle) : .text(title: event.title, subtitle: subtitle)
    }
}
