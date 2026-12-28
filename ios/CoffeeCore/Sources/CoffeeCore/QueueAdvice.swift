import Foundation

/// Asking Claude what order to drink the bags in: the text to send it, and
/// reading the order back out of its reply. The app passes both through the
/// share sheet and the clipboard; nothing is sent from here.
public enum QueueAdvice {
    /// The line that starts the order in a reply.
    static let marker = "COFFEE ORDER"

    /// What can be put in order, as the schedule drinks it now: the parts of
    /// the bags with coffee left, in the queue or due to come out of the freezer.
    public static func parts(of beans: [Bean]) -> [QueuePart<Bean>] {
        Scheduler.queue(beans.filter { !$0.isFrozen || hasThawDate($0) })
            .filter { $0.leftGrams > Scheduler.minDoseGrams }
    }

    private static func hasThawDate(_ bean: Bean) -> Bool { bean.plannedThawDate?.isEmpty == false }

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

    /// The message to send Claude: the bags, how the schedule uses their
    /// order, and how to write the order so `proposal` can read it.
    public static func prompt(beans: [Bean], settings: ScheduleSettings, skipRanges: [SkipRange], today: String) -> String {
        let parts = parts(of: beans)
        let codes = codes(parts)
        let inFreezer = beans.filter { $0.isFrozen && !hasThawDate($0) }
        var sections = [
            "What order should I drink these coffees in? Weigh up freshness, when each is ready, and variety "
                + "from one bag to the next. Say briefly why, and ask me first if my preferences would change the answer.",
            rules(settings: settings, skipRanges: skipRanges, today: today),
            "My bags, in the order I'd drink them now, each with its code in brackets:\n\n"
                + parts.map { describe($0, code: codes[$0.id] ?? $0.id) }.joined(separator: "\n\n"),
        ]
        if !inFreezer.isEmpty {
            sections.append(
                "Also in the freezer with no thaw date. Leave these out of the order:\n"
                    + inFreezer.map { "- \(title($0))" }.joined(separator: "\n"))
        }
        sections.append(
            """
            Whenever you give an order, end with it in a code block that my app can read: the line \(marker), then a line for \
            every code above, first to drink at the top, written like this:

            ```
            \(marker)
            <code> | <coffee>
            ```
            """)
        return sections.joined(separator: "\n\n")
    }

    private static func rules(settings: ScheduleSettings, skipRanges: [SkipRange], today: String) -> String {
        var lines = [
            "Today is \(today). I drink about \(grams(settings.dailyConsumptionGrams)) of coffee a day.",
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
        lines.append("\(grams(part.leftGrams)) to drink, \(bean.remainingGrams < bean.weightGrams ? "opened" : "unopened")")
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

// MARK: - Reading the reply

/// The queue as a reply would have it, to look over before it's used.
public struct QueueProposal {
    /// Every part that can be ordered: the reply's, then any it left out.
    public let parts: [QueuePart<Bean>]
    /// IDs of parts the reply left out, which keep their order after the rest.
    public let leftOut: Set<String>
    /// Lines of the order that name no bag here, such as one since finished.
    public let unknown: [String]
    /// The queue is in this order already.
    public let isCurrent: Bool

    /// The queue's IDs, for `CoffeeStore.reorderQueue`.
    public var ids: [String] { parts.map(\.id) }
}

public enum QueueAdviceError: LocalizedError, Equatable {
    case noOrder

    public var errorDescription: String? {
        "There's no order for your bags in that text. Copy Claude's reply, or just the code block at the end of it, and paste again."
    }
}

extension QueueAdvice {
    /// The order in `reply`: the last block under the marker, or, without a
    /// marker, the lines that start with a bag's code. The text around it may
    /// be there too, and lines may be numbered or bulleted.
    public static func proposal(from reply: String, beans: [Bean]) throws -> QueueProposal {
        let current = parts(of: beans)
        let ids = Dictionary(codes(current).map { ($0.value.lowercased(), $0.key) }) { first, _ in first }
        let lines = reply.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        let starts = lines.indices.filter { isMarker(lines[$0]) }
        // With a marker but no codes under it, it's the message to Claude, not the reply
        let blocks = starts.isEmpty ? [lines[...]] : starts.reversed().map { lines[($0 + 1)...] }
        guard let found = blocks.lazy.map({ order(in: $0, ids: ids) }).first(where: { !$0.ids.isEmpty }) else {
            throw QueueAdviceError.noOrder
        }

        let leftOut = current.map(\.id).filter { !found.ids.contains($0) }
        let ordered = Scheduler.keepingPartsInOrder(found.ids + leftOut, parts: current)
        let byID = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })
        return QueueProposal(
            parts: ordered.compactMap { byID[$0] }, leftOut: Set(leftOut), unknown: found.unknown,
            isCurrent: ordered == current.map(\.id))
    }

    private static func isMarker(_ line: String) -> Bool {
        line.trimmingCharacters(in: .alphanumerics.inverted).uppercased() == marker
    }

    /// The parts named down to the end of the block, or the next one, each once.
    private static func order(in lines: ArraySlice<String>, ids: [String: String]) -> (ids: [String], unknown: [String]) {
        var found: [String] = []
        var unknown: [String] = []
        for line in lines {
            if isMarker(line) || (line.hasPrefix("```") && !found.isEmpty) { break }
            if let id = id(startingLine: line, ids: ids) {
                if !found.contains(id) { found.append(id) }
            } else if let bar = line.lastIndex(of: "|"), line.contains(where: \.isLetter) {
                let name = line[line.index(after: bar)...].trimmingCharacters(in: .whitespaces)
                unknown.append(name.isEmpty ? line : name)
            }
        }
        return (found, unknown)
    }

    /// The part whose code starts the line, after any number or bullet.
    private static func id(startingLine line: String, ids: [String: String]) -> String? {
        let words = line.lowercased().split { !($0.isLetter || $0.isNumber || $0 == "-" || $0 == ":") }
        return words.map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "-:")) }
            .filter { !$0.isEmpty }
            .prefix(2)
            .lazy.compactMap { ids[$0] }.first
    }
}
