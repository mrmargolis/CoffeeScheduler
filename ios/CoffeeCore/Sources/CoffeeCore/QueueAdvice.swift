import Foundation

/// Asking AI what order to drink the bags in, and whether to split or freeze
/// any: the text to send it, and reading the plan back out of its reply. The
/// app passes both through the share sheet and the clipboard; nothing is sent
/// from here.
public enum QueueAdvice {
    /// The line that starts the order in a reply.
    static let marker = "COFFEE ORDER"

    /// What can be put in order, as the schedule drinks it now: the parts of
    /// the bags with coffee left, in the queue or due to come out of the freezer.
    public static func parts(of beans: [Bean]) -> [QueuePart<Bean>] {
        Scheduler.queue(beans.filter { !$0.isFrozen || hasThawDate($0) })
            .filter { gramsToDrink($0) > Scheduler.minDoseGrams }
    }

    /// What's left in the part alone. `leftGrams` counts what's still to be
    /// drunk before a rest too.
    static func gramsToDrink(_ part: QueuePart<Bean>) -> Double {
        min(part.leftGrams, max(0, part.bean.weightGrams - part.floorGrams - part.startGrams))
    }

    static func hasThawDate(_ bean: Bean) -> Bool { bean.plannedThawDate?.isEmpty == false }

    /// What a part is called in the text and the reply: the start of a bag's
    /// UUID, or all of it should two bags share that; a rest's own ID.
    static func codes(_ parts: [QueuePart<Bean>]) -> [String: String] {
        let bags = Set(parts.map(\.bean.id))
        let short = Dictionary(grouping: bags) { $0.prefix(8).lowercased() }
        return Dictionary(
            uniqueKeysWithValues: parts.map { part in
                let code = String(part.id.prefix(8))
                let isUnique = short[code.lowercased()]?.count == 1
                return (part.id, part.isRest || !isUnique ? part.id : code)
            })
    }

    // MARK: - Asking

    /// The message to send the AI: the bags, how the schedule uses their
    /// order, and how to write the order so `proposal` can read it.
    public static func prompt(beans: [Bean], settings: ScheduleSettings, skipRanges: [SkipRange], today: String) -> String {
        let parts = parts(of: beans)
        let codes = codes(parts)
        let inFreezer = beans.filter { $0.isFrozen && !hasThawDate($0) }
        var sections = [
            "What order should I drink these coffees in? Weigh up freshness, when each is ready, and variety "
                + "from one bag to the next, and whether splitting or freezing any would help. "
                + "Say briefly why, and ask me first if my preferences would change the answer.",
            rules(parts: parts, settings: settings, skipRanges: skipRanges, today: today),
            splitting,
            "My bags, in the order I'd drink them now, each with its code in brackets:\n\n"
                + parts.map { describe($0, code: codes[$0.id] ?? $0.id) }.joined(separator: "\n\n"),
        ]
        if !inFreezer.isEmpty {
            sections.append(
                "Also in the freezer with no thaw date. Leave these out of the order:\n"
                    + inFreezer.map { "- \(title($0))" }.joined(separator: "\n"))
        }
        sections.append(replyFormat)
        return sections.joined(separator: "\n\n")
    }

    /// When to split or freeze a bag. How long a coffee keeps once it's
    /// ready is the AI's call; the rest it needs before that isn't.
    private static let splitting = """
        Consider splitting bags, and freezing some, if I have more than I'll get through while it's good:
        - If several bags are ready around the same time, I can't drink them all near their ready dates one after another. \
        Splitting a bag means I drink part of it, move on to others, and come back to the rest later, so more of the bags are \
        started close to when they're ready, before they go stale.
        - Prefer splitting. Suggest the freezer only where a bag, or the rest of one, would go stale before I'd get to it. \
        Leave a bag whole when neither gains anything.
        - Judge for yourself how long each coffee stays good after its ready date, and once it's opened.
        - Freezing stops the clock: a bag's ready date moves later by the days it's frozen.
        - Split a bag once at most, and only one that isn't already split, frozen or set to freeze. Leave at \
        least \(grams(Scheduler.doseSizeGrams)) on each side, and make what's drunk first a multiple of \(grams(Scheduler.doseSizeGrams)) where you can: that's one cup.
        """

    private static let replyFormat = """
        Whenever you give an order, end with it in a code block that my app can read: the line \(marker), then a line for \
        every code above, first to drink at the top, written like this:

        ```
        \(marker)
        <code> | <coffee>
        ```

        To split or freeze a bag, add one of these to the end of its line, with your own amount or date:
        - `<code> | <coffee> | keep 100 g` splits it, with the last 100 g kept for later. Give the rest its own line, \
        `<code>-rest | <coffee>`, at the place where I should come back to it.
        - `<code> | <coffee> | freeze last 100 g` has me freeze the last 100 g when I get down to it. It stays out of the order \
        until I thaw it.
        - `<code> | <coffee> | freeze until YYYY-MM-DD` has me freeze the whole bag today and take it out on that date. Its line \
        still sets its place in the order.
        """

    private static func rules(
        parts: [QueuePart<Bean>], settings: ScheduleSettings, skipRanges: [SkipRange], today: String
    ) -> String {
        let total = parts.reduce(0) { $0 + gramsToDrink($1) }
        let supply = settings.dailyConsumptionGrams > 0 ? Int((total / settings.dailyConsumptionGrams).rounded()) : 0
        var lines = [
            "Today is \(today). I drink about \(grams(settings.dailyConsumptionGrams)) of coffee a day, and have \(grams(total)) to "
                + "get through: about \(days(supply)) of coffee.",
            "My app finishes each bag before the next, strictly in the order given. It doesn't wait for a bag to finish "
                + "resting, so one placed too high is drunk too early. A bag in the freezer is passed over until it's thawed.",
            "Each bag's rest and ready date below come from what I've set for its roaster or for the bag, with days in the "
                + "freezer already allowed for. Go by them rather than your own idea of how long a coffee should rest, and don't "
                + "ask me about rest.",
        ]
        if !skipRanges.isEmpty {
            let days = skipRanges.map { $0.startDate == $0.endDate ? $0.startDate : "\($0.startDate) to \($0.endDate)" }
            lines.append("I won't be drinking any on: \(days.joined(separator: ", ")).")
        }
        return lines.map { "- \($0)" }.joined(separator: "\n")
    }

    private static func describe(_ part: QueuePart<Bean>, code: String) -> String {
        let bean = part.bean
        var lines = ["[\(code)] \(title(bean))"]
        if let after = part.after, !part.isStarted {
            lines.append("The rest of this bag, kept for after a break at \(grams(after.afterGrams)). It has to come after the part before it.")
        }
        let origin = [bean.country, bean.region, bean.variety, bean.processing].compactMap { $0.map(oneLine) }.filter { !$0.isEmpty }
        if !origin.isEmpty { lines.append(origin.joined(separator: ", ")) }
        if let flavour = bean.flavourProfile.map(oneLine), !flavour.isEmpty { lines.append("Tasting notes: \(flavour)") }
        if let roasted = bean.roastDate, let ready = bean.readyDate {
            let frozen = bean.frozenDays > 0 ? " and \(days(bean.frozenDays)) frozen" : ""
            lines.append("Roasted \(roasted), ready \(ready) after \(days(bean.effectiveRestDays)) of rest\(frozen)")
        } else {
            lines.append("Roast date unknown, so it can't be scheduled yet")
        }
        lines.append("\(grams(gramsToDrink(part))) to drink, \(bean.remainingGrams < bean.weightGrams ? "opened" : "unopened")")
        if part.until != nil { lines.append("Already split: that's up to a break, and the rest has its own entry") }
        if let after = bean.freezeAfterGrams { lines.append("Already set to freeze its last \(grams(bean.weightGrams - after))") }
        if bean.isFrozen, let thaw = bean.plannedThawDate { lines.append("In the freezer until \(thaw)") }
        return lines.joined(separator: "\n")
    }

    private static func title(_ bean: Bean) -> String {
        [bean.name, bean.roaster].map(oneLine).filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private static func oneLine(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static func days(_ count: Int) -> String { "\(count) \(count == 1 ? "day" : "days")" }

    private static func grams(_ value: Double) -> String { "\(Int(value.rounded())) g" }
}
