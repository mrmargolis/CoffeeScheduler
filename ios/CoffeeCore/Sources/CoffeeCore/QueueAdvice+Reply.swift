import Foundation

/// A split or freeze a reply suggests for a bag.
public enum BagPlan: Hashable, Sendable {
    /// Break the bag with this much left, and come back to the rest.
    case split(keeping: Double)
    /// Freeze this much of the bag once it's drunk down to it.
    case freezeLast(Double)
    /// Freeze the whole bag now, until its thaw date.
    case freeze(until: String)
}

/// The queue as a reply would have it, to look over before it's used.
public struct QueueProposal {
    /// Every part that can be ordered, with the plans made: the reply's, then
    /// any it left out. The rest of a bag to be split has a stand-in break,
    /// numbered below zero until `CoffeeStore.use` adds the real one.
    public let parts: [QueuePart<Bean>]
    /// The splits and freezes to make, by bag.
    public let plans: [String: BagPlan]
    /// IDs of parts the reply left out, which keep their order after the rest.
    public let leftOut: Set<String>
    /// Lines of the order that name no bag here, such as one since finished.
    public let unknown: [String]
    /// Splits and freezes that can't be made, as "Guji: keep 400 g".
    public let unusable: [String]
    /// The queue is in this order already, with nothing to split or freeze.
    public let isCurrent: Bool

    public var ids: [String] { parts.map(\.id) }
}

public enum QueueAdviceError: LocalizedError, Equatable {
    case noOrder

    public var errorDescription: String? {
        "There's no order for your bags in that text. Copy the AI's reply, or just the code block at the end of it, and paste again."
    }
}

extension QueueAdvice {
    /// The order in `reply`, and the splits and freezes with it: the last
    /// block under the marker, or, without a marker, the lines that start
    /// with a bag's code. The text around it may be there too, and lines may
    /// be numbered or bulleted.
    public static func proposal(from reply: String, beans: [Bean], today: String) throws -> QueueProposal {
        let current = parts(of: beans)
        let block = try block(in: reply, ids: Dictionary(codes(current).map { ($0.value.lowercased(), $0.key) }) { first, _ in first })
        let (plans, unusable) = plans(in: block, parts: current, today: today)
        let planned = parts(of: planning(plans, for: beans, today: today))

        var named: [String] = []
        for line in block.lines {
            // The new rest of a split bag, or the part the code names
            let part = line.isNewRest ? planned.first { $0.bean.id == line.id && $0.isRest } : planned.first { $0.id == line.id }
            if let part, !line.isNewRest || isSplit(plans[line.id]), !named.contains(part.id) { named.append(part.id) }
        }
        let leftOut = planned.map(\.id).filter { !named.contains($0) }
        let ordered = Scheduler.keepingPartsInOrder(named + leftOut, parts: planned)
        let byID = Dictionary(uniqueKeysWithValues: planned.map { ($0.id, $0) })
        return QueueProposal(
            parts: ordered.compactMap { byID[$0] }, plans: plans, leftOut: Set(leftOut), unknown: block.unknown,
            unusable: unusable, isCurrent: plans.isEmpty && ordered == current.map(\.id))
    }

    // MARK: - Lines

    private struct Line {
        /// The part named; for a new rest, the bag it's from.
        var id: String
        /// "<code>-rest": the rest of a bag this reply splits.
        var isNewRest: Bool
        /// What to do with the bag, as written; nil for nothing.
        var plan: String?
    }

    private struct Block {
        var lines: [Line] = []
        var unknown: [String] = []
    }

    private static func block(in reply: String, ids: [String: String]) throws -> Block {
        let lines = reply.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        let starts = lines.indices.filter { isMarker(lines[$0]) }
        // With a marker but no codes under it, it's the message to the AI, not the reply
        let blocks = starts.isEmpty ? [lines[...]] : starts.reversed().map { lines[($0 + 1)...] }
        guard let found = blocks.lazy.map({ read($0, ids: ids) }).first(where: { !$0.lines.isEmpty }) else {
            throw QueueAdviceError.noOrder
        }
        return found
    }

    private static func isMarker(_ line: String) -> Bool {
        line.trimmingCharacters(in: .alphanumerics.inverted).uppercased() == marker
    }

    /// The lines down to the end of the block, or the next one.
    private static func read(_ lines: ArraySlice<String>, ids: [String: String]) -> Block {
        var block = Block()
        for text in lines {
            if isMarker(text) || (text.hasPrefix("```") && !block.lines.isEmpty) { break }
            let columns = text.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if var line = line(startingWith: text, ids: ids) {
                line.plan = columns.count > 2 ? columns.last.flatMap(planText) : nil
                block.lines.append(line)
            } else if text.contains("|"), text.contains(where: \.isLetter) {
                block.unknown.append(columns.count > 1 ? columns[1] : text)
            }
        }
        return block
    }

    /// The part whose code starts the line, after any number or bullet.
    private static func line(startingWith text: String, ids: [String: String]) -> Line? {
        let words = text.lowercased().split { !($0.isLetter || $0.isNumber || $0 == "-" || $0 == ":") }
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "-:")) }
            .filter { !$0.isEmpty }
        for word in words.prefix(2) {
            if let id = ids[word] { return Line(id: id, isNewRest: false) }
            if word.hasSuffix("-rest"), let id = ids[String(word.dropLast("-rest".count))] { return Line(id: id, isNewRest: true) }
        }
        return nil
    }

    // MARK: - Plans

    /// A line's last column, when it's a plan rather than a remark.
    private static func planText(_ column: String) -> String? {
        let text = column.trimmingCharacters(in: .alphanumerics.inverted)
        return ["keep", "split", "freeze"].contains { text.lowercased().hasPrefix($0) } ? text : nil
    }

    static func plan(from text: String) -> BagPlan? {
        let text = text.lowercased()
        if let match = text.firstMatch(of: /freeze until (\d{4}-\d{2}-\d{2})/) { return .freeze(until: String(match.1)) }
        if let match = text.firstMatch(of: /freeze (?:the )?last (\d+(?:\.\d+)?) ?g/) { return Double(match.1).map { .freezeLast($0) } }
        if let match = text.firstMatch(of: /keep (?:the )?(?:last )?(\d+(?:\.\d+)?) ?g/) { return Double(match.1).map { .split(keeping: $0) } }
        return nil
    }

    private static func plans(
        in block: Block, parts: [QueuePart<Bean>], today: String
    ) -> (plans: [String: BagPlan], unusable: [String]) {
        var plans: [String: BagPlan] = [:]
        var unusable: [String] = []
        for line in block.lines {
            guard let text = line.plan, let part = parts.first(where: { $0.id == line.id }) else { continue }
            let bean = part.bean
            if !line.isNewRest, plans[bean.id] == nil, let plan = plan(from: text), canUse(plan, for: bean, today: today) {
                plans[bean.id] = plan
            } else {
                unusable.append("\(bean.name): \(text)")
            }
        }
        return (plans, unusable)
    }

    /// Whether the bag has no split or freeze yet, and the plan leaves a cup
    /// on each side of it, or a day in the freezer.
    private static func canUse(_ plan: BagPlan, for bean: Bean, today: String) -> Bool {
        guard !bean.isFrozen, bean.breaks.isEmpty, bean.freezeAfterGrams == nil else { return false }
        switch plan {
        case .split(let grams), .freezeLast(let grams):
            return grams >= Scheduler.doseSizeGrams && grams <= bean.remainingGrams - Scheduler.doseSizeGrams
        case .freeze(let date):
            return DateUtils.dayNumber(date) != nil && DateUtils.addDays(date, 0) == date && date > today
        }
    }

    private static func isSplit(_ plan: BagPlan?) -> Bool {
        if case .split = plan { return true }
        return false
    }

    /// The bags as they'd be with the plans made.
    private static func planning(_ plans: [String: BagPlan], for beans: [Bean], today: String) -> [Bean] {
        beans.enumerated().map { index, bean in
            var bean = bean
            switch plans[bean.id] {
            case .split(let grams): bean.breaks = [BagBreak(id: -1 - index, afterGrams: bean.weightGrams - grams)]
            case .freezeLast(let grams): bean.freezeAfterGrams = bean.weightGrams - grams
            case .freeze(let date):
                bean.isFrozen = true
                bean.plannedThawDate = date
                bean.frozenDays += DateUtils.daysBetween(today, date)
            case nil: break
            }
            return bean
        }
    }
}
