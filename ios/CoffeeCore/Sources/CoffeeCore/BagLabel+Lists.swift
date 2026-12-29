import Foundation

/// Reading details that no label or word gives away, by the lines around
/// them: notes one to a line, a variety between the origin and process, and
/// a producer under the coffee's name.
extension BagLabel {
    // MARK: Notes stacked one to a line

    /// Tasting notes printed one to a line. Three or more lines the same
    /// size are notes, and not a name that wraps, when they're the biggest
    /// over a table of details, as in H&S's pictures of its coffees; or when
    /// there's a bigger name and a list of the origin and process, as on a
    /// Bean's Beans bag.
    static func stackedNotes(in lines: [Line], besides others: Set<Int>) -> [Int] {
        guard !lines.contains(where: { notes(in: $0.text) != nil }) else { return [] }
        let candidates = lines.indices.filter { !others.contains($0) && isNote(lines[$0]) }
        let stacks = candidates.map { stack(from: $0, of: candidates, in: lines) }
        guard let notes = stacks.max(by: { $0.count < $1.count }), (3...6).contains(notes.count) else { return [] }

        let size = notes.map { lines[$0].height }.max() ?? 0
        let isTable = lines.contains { isFieldLabel($0.text) || labelBesideValue($0.text) != nil }
        let rest = lines.indices.filter { !notes.contains($0) }.map { lines[$0].text }.filter { $0.split(separator: " ").count <= 6 }
        let hasOrigin =
            rest.contains { !names(in: $0, from: countries).isEmpty } && rest.contains { !wordSet(fold($0)).isDisjoint(with: processWords) }
        let hasName = lines.indices.contains { index in
            !others.contains(index) && lines[index].height > size * 1.3 && nameCandidate(lines[index]) != nil
        }
        return isTable && !hasName || hasOrigin && hasName ? notes : []
    }

    /// The lines under this one, each about its size and evenly close.
    private static func stack(from first: Int, of candidates: [Int], in lines: [Line]) -> [Int] {
        var stack = [first]
        while let next = lineBelow(stack[stack.count - 1], in: lines, within: 3), candidates.contains(next), stack.count < 7 {
            let ratio = lines[next].height / lines[first].height
            guard ratio > 0.7 && ratio < 1.4 else { break }
            stack.append(next)
        }
        return stack
    }

    private static func isNote(_ line: Line) -> Bool {
        !line.text.contains(where: \.isNumber) && line.text.split(separator: " ").count <= 3 && !isLabel(line.text) && !isProcess(line.text)
            && nameCandidate(line) != nil && names(in: line.text, from: countries + varieties).isEmpty
    }

    /// Whether the line is only a process: "Slow Dry Washed".
    private static func isProcess(_ text: String) -> Bool {
        let words = wordSet(fold(text))
        return !words.isDisjoint(with: processWords) && words.isSubset(of: processWords.union(processQualifiers))
    }

    // MARK: Notes that wrap

    /// A list of notes whose last goes on to the next line, and that line:
    /// "plumcot · muscat grape · wildflower" over "honey". The next line is
    /// more of the list when the list stops at a comma, or when it starts in
    /// lowercase; and it's a process, not a note, if the label has no other.
    static func wrappedNotes(in lines: [Line]) -> (notes: String, line: Int)? {
        for index in lines.indices {
            let text = lines[index].text.trimmingCharacters(in: .whitespaces)
            guard let list = notes(in: text), let next = lineBelow(index, in: lines, within: 1) else { continue }
            let line = lines[next]
            let endsInSeparator = text.last.map(listSeparators.contains) == true
            let ratio = line.height / lines[index].height
            let others = lines.indices.filter { $0 != next && $0 != index }
            guard endsInSeparator || line.text.first?.isLowercase == true, ratio > 0.6 && ratio < 1.3,
                !line.text.contains(where: \.isNumber), !isLabel(line.text), line.text.split(separator: " ").count <= 3,
                [countries, regions, varieties].allSatisfy({ names(in: line.text, from: $0).isEmpty }),
                process(in: line.text) == nil || others.contains(where: { process(in: lines[$0].text) != nil })
            else { continue }
            return (list + (endsInSeparator ? ", " : " ") + tidy(line.text), next)
        }
        return nil
    }

    // MARK: Details by their place

    /// The variety on a line of its own between the origin and the process,
    /// whether or not the app knows it: "Marshell" between "Cajamarca, Peru"
    /// and "Natural".
    static func variety(underPlaceIn lines: [Line]) -> String {
        for index in lines.indices where place(in: lines[index].text) != nil {
            guard let variety = lineBelow(index, in: lines, within: 2), let process = lineBelow(variety, in: lines, within: 2),
                isProcess(lines[process].text), !isProcess(lines[variety].text)
            else { continue }
            let known = names(in: lines[variety].text, from: varieties)
            return known.isEmpty ? tidy(lines[variety].text) : known.joined(separator: ", ")
        }
        return ""
    }

    /// The producer: "Ayele Tulu & Family", or the smaller line under a
    /// coffee's name that has its origin right over it, as H&S prints them.
    static func producer(in lines: [Line], title: [Int]) -> String {
        if let family = lines.first(where: { fold($0.text).hasSuffix("& family") || fold($0.text).hasSuffix(" and family") }) {
            return tidy(family.text, name: true)
        }
        // "Processed at Goro washing station"
        let processedAt = "processed at "
        if let station = lines.first(where: { fold($0.text).hasPrefix(processedAt) }) {
            return tidy(String(station.text.dropFirst(processedAt.count)).capitalized, name: true)
        }
        guard let first = title.first, let last = title.last, let under = lineBelow(last, in: lines, within: 1), !title.contains(under),
            lines[under].height < lines[last].height * 0.9, isNote(lines[under]),
            lines.contains(where: { line in
                place(in: line.text) != nil && line.y >= lines[first].middle && line.y - lines[first].top < lines[first].height
                    && line.overlapsHorizontally(lines[first])
            })
        else { return "" }
        return tidy(lines[under].text, name: true)
    }
}
