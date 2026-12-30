import Foundation

public enum BagReplyError: LocalizedError, Equatable {
    case noBag

    public var errorDescription: String? {
        "There are no bag details in that text. Copy the AI's reply, or just the code block at the end of it, and paste again."
    }
}

/// Asking an AI app to read photos of a bag, and reading its reply.
extension BagLabel {
    /// The line that starts the block to paste back.
    static let replyMarker = "BAG"

    private static let printedDateLabel = "Roast date as printed"

    /// The fields asked for, as the reply labels them. Not the link: it
    /// isn't on the bag.
    private static let replyLabels: [(label: String, field: BagField)] = [
        ("Coffee", .coffee), ("Roaster", .roaster), ("Roast date", .roastDate), ("Weight", .weight), ("Tasting notes", .notes),
        ("Country", .country), ("Region", .region), ("Producer", .producer), ("Variety", .variety), ("Process", .process),
    ]

    /// What to send with the photos.
    public static let photoPrompt = """
        These photos show one bag of coffee beans. Read its details for my coffee app.

        - Copy what's printed on the bag. Don't look anything up or fill in from what you know. Leave a line blank if the bag \
        doesn't say.
        - Coffee is this coffee's own name: often a farm, producer, lot or blend. It's never the roaster, a slogan or a tasting note.
        - Roaster is the company that roasted it. It may be only a logo.
        - Tasting notes are flavours, separated by commas.
        - Producer is a person, farm, washing station or cooperative. Region is a place within the country.
        - Variety is the plant, such as Gesha, SL28 or 74158. Process is how it was dried or fermented, such as Washed or Natural.
        - Roast date isn't a best-before date. Give it twice: exactly as printed, then as a date.

        End with a code block my app can read, with one line for each of these:

        ```
        \(replyMarker)
        Coffee: <name>
        Roaster: <name>
        \(printedDateLabel): <as on the bag>
        Roast date: <YYYY-MM-DD>
        Weight: <with its unit>
        Tasting notes: <a, b, c>
        Country: <name>
        Region: <name>
        Producer: <name>
        Variety: <name>
        Process: <name>
        ```
        """

    /// The bag in an AI's reply to `photoPrompt`: the last block under the
    /// marker, or, without one, the lines labelled as its lines are. All of
    /// it is a guess but a roaster the app knows.
    public static func details(
        inReply reply: String, knownRoasters: [String], today: String, monthFirst: Bool = regionIsMonthFirst
    ) throws -> BagDraft {
        let values = try replyValues(in: reply)
        var draft = BagDraft()
        for (label, field) in replyLabels {
            guard let value = values[label.lowercased()], let path = field.text else { continue }
            draft[keyPath: path] = tidy(value, name: [.coffee, .roaster, .process].contains(field))
        }
        draft.weightGrams = values["weight"].flatMap(weight(in:))
        draft.roastDate = roastDate(
            values["roast date"], printed: values[printedDateLabel.lowercased()], today: today, monthFirst: monthFirst)
        if let known = knownRoaster(named: draft.roaster, from: knownRoasters) {
            draft.roaster = known
            draft.certainty[.roaster] = .stated
        }
        guard BagField.allCases.contains(where: draft.has) else { throw BagReplyError.noBag }
        return draft
    }

    // MARK: - Lines

    /// Each line's value by its label, in lowercase.
    private static func replyValues(in reply: String) throws -> [String: String] {
        let lines = reply.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        let starts = lines.indices.filter { isReplyMarker(lines[$0]) }
        // The last block that says anything: the one in the prompt doesn't
        for start in starts.reversed() {
            let values = labelledValues(lines[(start + 1)...])
            if !values.isEmpty { return values }
        }
        // One "Coffee:" could be from any chat
        guard starts.isEmpty, case let values = labelledValues(lines[...]), values.count >= 2 else { throw BagReplyError.noBag }
        return values
    }

    private static func isReplyMarker(_ line: String) -> Bool {
        line.trimmingCharacters(in: .alphanumerics.inverted) == replyMarker
    }

    /// The first value for each label, down to the end of the block.
    private static func labelledValues(_ lines: ArraySlice<String>) -> [String: String] {
        let labels = Set(replyLabels.map { $0.label.lowercased() } + [printedDateLabel.lowercased()])
        var values: [String: String] = [:]
        var isInBlock = false
        for line in lines {
            if isReplyMarker(line) || (line.hasPrefix("```") && isInBlock) { break }
            // "- **Coffee:** Hanan Million" or "1. Coffee: Hanan Million"
            let plain = line.replacingOccurrences(of: "[*`]", with: "", options: .regularExpression)
            guard let colon = plain.firstIndex(of: ":") else { continue }
            let label = plain[..<colon].trimmingCharacters(in: .letters.inverted).lowercased()
            guard labels.contains(label) else { continue }
            isInBlock = true
            let value = plain[plain.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if values[label] == nil, !isBlank(value) { values[label] = value }
        }
        return values
    }

    /// Nothing, one of the prompt's own `<name>`s, or a way of saying the
    /// bag doesn't say.
    private static func isBlank(_ value: String) -> Bool {
        if value.hasPrefix("<") && value.hasSuffix(">") { return true }
        let words = value.lowercased().trimmingCharacters(in: .alphanumerics.inverted)
        return ["", "n/a", "na", "none", "blank", "unknown", "not printed", "not stated", "not shown", "not visible", "not listed"].contains(words)
    }

    // MARK: - The roast date

    /// The date the AI gave, if it's a real one that what's printed could
    /// mean; otherwise what's printed, as the app reads it.
    private static func roastDate(_ given: String?, printed: String?, today: String, monthFirst: Bool) -> String? {
        let given = given.flatMap { iso -> String? in
            guard let day = DateUtils.dayNumber(iso), DateUtils.isoString(dayNumber: day) == iso, iso <= today else { return nil }
            return iso
        }
        guard let printed else { return given }
        let readings = [monthFirst, !monthFirst].compactMap { pickedDate(in: printed, today: today, monthFirst: $0) }
        if let given, readings.isEmpty || readings.contains(given) { return given }
        return readings.first
    }
}
