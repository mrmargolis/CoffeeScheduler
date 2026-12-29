import Foundation

/// Reading a label by where its lines sit: a value beside or under its
/// label, lines of a value that wraps, notes stacked one to a line, and
/// text running up the side.
extension BagLabel {
    /// A label's text with each value put after its label ("VARIETY" beside
    /// "Catimor" is "VARIETY: Catimor"), and which lines were such values:
    /// none of them is the coffee's name.
    struct Layout {
        var texts: [String] = []
        var values: Set<Int> = []
    }

    static func layout(of lines: [Line], roaster: RoasterMatch) -> Layout {
        // "Finca" over "El Puente", the biggest text there is, is a name and not a label
        let headline = (lines.indices.filter { !roaster.lines.contains($0) }.map { lines[$0].height }.max() ?? 0) * 0.9
        var layout = Layout()
        for (index, line) in lines.enumerated() {
            if let producer = producedBy(line.text) {
                let value = producerLines(from: index, starting: producer, in: lines)
                layout.texts.append("Producer: " + value.text)
                layout.values.formUnion(value.lines.union([index]))
            } else if let stated = labelBesideValue(line.text) {
                layout.texts.append(stated)
                layout.values.insert(index)
            } else if isLabel(line.text), line.height < headline || line.text.hasSuffix(":") || lines.count == 1 {
                let value = valueLines(for: index, in: lines)
                guard !value.isEmpty, isFieldLabel(line.text) else { continue }
                let name = line.text.trimmingCharacters(in: .whitespaces.union([":"]))
                layout.texts.append(name + ": " + value.map { lines[$0].text }.joined(separator: " "))
                layout.values.formUnion(value)
            } else if !isLabel(line.text) {
                layout.texts.append(line.text)
            }
        }
        return layout
    }

    // MARK: A label and its value on one line

    /// "Diego Baraona" in "Produced by Diego Baraona"; empty when the name
    /// is on the next line.
    private static func producedBy(_ text: String) -> String? {
        for prefix in ["produced by", "grown by", "produit par"] where contains(fold(text), phrase: prefix) && fold(text).hasPrefix(prefix) {
            return text.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces.union([":"]))
        }
        return nil
    }

    /// "Process: Washed" for "Process - Washed", or for "PROCESS washed",
    /// whose label is told from the value by its capitals.
    private static func labelBesideValue(_ text: String) -> String? {
        if let dash = text.range(of: " - "), isFieldLabel(String(text[..<dash.lowerBound])) {
            return text[..<dash.lowerBound] + ": " + text[dash.upperBound...]
        }
        guard let space = text.firstIndex(of: " "), !text.contains(":") else { return nil }
        let label = text[..<space]
        let value = text[space...].trimmingCharacters(in: .whitespaces)
        let isTold = label == label.uppercased() && value != value.uppercased()
        return isTold && isFieldLabel(String(label)) && !isLabel(text) ? label + ": " + value : nil
    }

    // MARK: A value on other lines

    /// The value of the label at `index`: the line just right of it, or else
    /// the lines under it, up to the next label.
    private static func valueLines(for index: Int, in lines: [Line]) -> [Int] {
        let label = lines[index]
        let beside = lines.indices.filter { other in
            let line = lines[other]
            let gap = line.x - (label.x + label.width)
            return other != index && !line.isSideways && gap > -label.width * 0.1 && gap < label.width
                && abs(line.middle - label.middle) < max(line.height, label.height) * 0.6
        }
        .min { lines[$0].x < lines[$1].x }
        if let beside, !isLabel(lines[beside].text) { return [beside] }

        guard let first = lineBelow(index, in: lines, within: 3.5), !isLabel(lines[first].text) else { return [] }
        var value = [first]
        while value.count < 3, let next = lineBelow(value[value.count - 1], in: lines, within: 0.9), wraps(value[0], onto: next, in: lines) {
            value.append(next)
        }
        return value
    }

    /// The producer's name, which may go on to the next line: "Produced by
    /// Marysabel" over "Caballero & Moises Herrera".
    private static func producerLines(from index: Int, starting text: String, in lines: [Line]) -> (text: String, lines: Set<Int>) {
        var words = text
        var used: Set<Int> = []
        var last = index
        while words.split(separator: " ").count < 2, let next = lineBelow(last, in: lines, within: 1) {
            guard wraps(index, onto: next, in: lines), !lines[next].text.contains(",") else { break }
            words = (words + " " + lines[next].text).trimmingCharacters(in: .whitespaces)
            used.insert(next)
            last = next
        }
        return (words, used)
    }

    /// The nearest line under this one that starts about where it does or
    /// sits across its middle, no further than `within` of its height.
    private static func lineBelow(_ index: Int, in lines: [Line], within: Double) -> Int? {
        let line = lines[index]
        return lines.indices.filter { other in
            let candidate = lines[other]
            let gap = line.y - candidate.top
            return other != index && !candidate.isSideways && candidate.middle < line.y && gap <= line.height * within
                && candidate.overlapsHorizontally(line)
        }
        .max { lines[$0].top < lines[$1].top }
    }

    /// Whether a value goes on to a line under it: one printed the same
    /// size from the same left, that isn't a place or another label's.
    private static func wraps(_ first: Int, onto next: Int, in lines: [Line]) -> Bool {
        let (line, next) = (lines[first], lines[next])
        let folded = fold(next.text)
        return abs(next.x - line.x) < line.height * 2 && next.height > line.height * 0.7 && next.height < line.height * 1.4
            && !isLabel(next.text) && !next.text.contains(":") && producedBy(next.text) == nil && labelBesideValue(next.text) == nil
            && place(in: next.text) == nil && !["roast", "net ", "best "].contains(where: folded.hasPrefix)
    }

    // MARK: Notes stacked one to a line

    /// Tasting notes printed one to a line over a table of details, as the
    /// back of an H&S bag has them: three or more lines, the biggest there
    /// are, spaced further apart than a name that wraps.
    static func stackedNotes(in lines: [Line], besides others: Set<Int>) -> [Int] {
        let isTable = lines.contains { isFieldLabel($0.text) || labelBesideValue($0.text) != nil }
        let candidates = lines.indices.filter { !others.contains($0) && isNote(lines[$0]) }
        guard isTable, let tallest = candidates.map({ lines[$0].height }).max() else { return [] }
        let stack = candidates.filter { lines[$0].height >= tallest * 0.8 }.sorted { lines[$0].top > lines[$1].top }
        let isStacked = zip(stack, stack.dropFirst()).allSatisfy { upper, lower in
            let (upper, lower) = (lines[upper], lines[lower])
            let gap = (upper.y - lower.top) / tallest
            let isAligned = abs(upper.x - lower.x) < 0.03 || abs(upper.x + upper.width / 2 - lower.x - lower.width / 2) < 0.05
            return isAligned && gap > 0.8 && gap < 3
        }
        return stack.count >= 3 && stack.count <= 6 && isStacked ? stack : []
    }

    private static func isNote(_ line: Line) -> Bool {
        !line.text.contains(where: \.isNumber) && line.text.split(separator: " ").count <= 3 && !isLabel(line.text)
            && nameCandidate(line) != nil && names(in: line.text, from: countries + varieties).isEmpty
    }

    // MARK: Text running up the side

    /// The country, variety and process running up a bag's side in three
    /// columns, as September prints them. The country says what the others
    /// are, so a process with a name of its own ("Rainbow Wave") is read too.
    static func sideDetails(in lines: [Line]) -> BagDraft {
        var draft = BagDraft()
        var columns: [[Line]] = []
        for line in lines.filter({ $0.isSideways }).sorted(by: { $0.x < $1.x }) {
            // "Thermal" and "Shock", closer together than two columns are
            if let last = columns.last?.last, line.x - (last.x + last.width) < last.width * 0.8 {
                columns[columns.count - 1].append(line)
            } else {
                columns.append([line])
            }
        }
        let texts = columns.map { $0.map(\.text).joined(separator: " ") }
        guard texts.count == 3, let country = names(in: texts[0], from: countries).first else { return draft }
        let variety = names(in: texts[1], from: varieties).joined(separator: ", ")
        draft.country = country
        draft.variety = variety.isEmpty ? tidy(texts[1]) : variety
        draft.process = tidy(texts[2])
        return draft
    }

    // MARK: Places

    /// The place in a line that ends in a country after a comma: "Hayma
    /// Kharijiya" and "Yemen" in "Hayma Kharijiya, Yemen".
    static func place(in text: String) -> (region: String, country: String)? {
        let parts = text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard (2...4).contains(parts.count), let last = parts.last, let country = names(in: last, from: countries).first,
            wordSet(fold(last)).count <= fold(country).split(separator: " ").count,
            !text.contains(":"), parts.allSatisfy({ !$0.isEmpty && $0.split(separator: " ").count <= 4 })
        else { return nil }
        let rest = parts.dropLast().joined(separator: ", ")
        return (names(in: rest, from: regions).first ?? tidy(rest), country)
    }
}

extension BagLabel.Line {
    var middle: Double { y + height / 2 }

    /// Whether the text runs up or down the bag.
    var isSideways: Bool { height > width && text.count >= 3 }
}
