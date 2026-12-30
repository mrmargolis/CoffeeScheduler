import Foundation

/// Labels that run several details together over a few close lines of one
/// size, as Base Coat's do: "ALO FAFICHO / ZERO HOUR / WASHED / 74158", and
/// a farm, producer, place and altitude under each other.
extension BagLabel {
    /// A block that reads on as a name (maybe none), process and variety.
    struct HeaderBlock {
        var name: String
        var process: String
        var variety: String
    }

    static func headerBlock(in lines: [Line], roaster: RoasterMatch) -> HeaderBlock? {
        let candidates = Set(
            lines.indices.filter { index in
                let line = lines[index]
                return !roaster.lines.contains(index) && !line.isSideways && !line.text.contains(where: "/|·•:".contains)
                    && place(in: line.text) == nil && notes(in: line.text) == nil && !isLabel(line.text)
            })
        let blocks = candidates.map { block(from: $0, of: candidates, in: lines) }.filter { $0.count >= 2 }
        // The longest first, and of two as long, the one that comes first
        let sorted = blocks.sorted { ($0.count, $1[0]) > ($1.count, $0[0]) }
        func text(of block: [Int]) -> String {
            block.map { lines[$0].text }.joined(separator: " ")
        }
        return sorted.lazy.compactMap { header(in: text(of: $0)) }.first
    }

    /// This line and those close under it, all about one size.
    private static func block(from first: Int, of candidates: Set<Int>, in lines: [Line]) -> [Int] {
        var block = [first]
        while let next = lineBelow(block[block.count - 1], in: lines, within: 0.6), block.count < 6 {
            guard candidates.contains(next), areOneSize(lines[first], lines[next]) else { break }
            block.append(next)
        }
        return block
    }

    private static func areOneSize(_ line: Line, _ other: Line) -> Bool {
        let ratio = other.height / line.height
        return ratio > 0.7 && ratio < 1.4
    }

    /// "LOT "LAGUNA" TRADITIONALLY WASHED SUDAN RUME" in its three parts;
    /// nil unless a variety the app knows comes after the process.
    private static func header(in text: String) -> HeaderBlock? {
        let words = text.split(separator: " ").map(String.init)
        let folded = words.map { fold($0).trimmingCharacters(in: .punctuationCharacters) }
        guard var start = folded.firstIndex(where: processWords.contains) else { return nil }
        var end = start + 1
        while end < words.count, processWords.contains(folded[end]) { end += 1 }
        while start > 0, isStep(folded[start - 1]) { start -= 1 }
        let process = words[start..<end].map { $0.contains(where: \.isNumber) ? $0.lowercased() : $0.capitalized }
        if end < words.count, folded[end] == "process" { end += 1 }

        let rest = words[end...].joined(separator: " ")
        let known = names(in: rest, from: varieties)
        guard !known.isEmpty else { return nil }
        return HeaderBlock(
            name: words[..<start].joined(separator: " "), process: process.joined(separator: " "),
            variety: known.count > 1 ? known.joined(separator: ", ") : tidy(rest))
    }

    /// A word before the process that's part of it: "Traditionally", "Zero
    /// Hour", "72hr", "3x3".
    private static func isStep(_ word: String) -> Bool {
        processQualifiers.contains(word) || ["zero", "hour", "hours", "hr", "hrs"].contains(word)
            || word.range(of: #"^\d{1,3}(?:x\d{1,2}|hrs?|h)?$"#, options: .regularExpression) != nil
    }

    // MARK: The farm, over its producer, place and altitude

    struct FarmBlock {
        var farm: Int
        var producer: Int
    }

    static func farmBlock(in lines: [Line]) -> FarmBlock? {
        for index in lines.indices where place(in: lines[index].text) != nil {
            guard let altitude = lineBelow(index, in: lines, within: 1), isAltitude(lines[altitude].text),
                let producer = lineOver(index, in: lines), let farm = lineOver(producer, in: lines)
            else { continue }
            return FarmBlock(farm: farm, producer: producer)
        }
        return nil
    }

    private static func isAltitude(_ text: String) -> Bool {
        text.range(of: #"(?i)^\d[\d.,\s–-]*m(?:asl)?\.?$"#, options: .regularExpression) != nil
    }

    /// The line close over this one, from the same left and the same size.
    private static func lineOver(_ index: Int, in lines: [Line]) -> Int? {
        lines.indices.first { other in
            lineBelow(other, in: lines, within: 1) == index && areOneSize(lines[index], lines[other])
                && abs(lines[other].x - lines[index].x) < lines[index].height * 2 && notes(in: lines[other].text) == nil
        }
    }

    // MARK: What they say

    /// The coffee's name from these blocks: the header's, but the farm's
    /// where the header has none or only a lot: "Finca San Luis "Laguna"".
    static func blockName(in lines: [Line], roaster: RoasterMatch) -> String? {
        guard let header = headerBlock(in: lines, roaster: roaster) else { return nil }
        let isLot = fold(header.name).hasPrefix("lot ")
        guard header.name.isEmpty || isLot else { return header.name }
        guard let farm = farmBlock(in: lines) else { return isLot ? header.name : nil }
        return lines[farm.farm].text + (isLot ? " " + header.name.dropFirst(4) : "")
    }

    static func blockDetails(in lines: [Line], roaster: RoasterMatch) -> BagDraft {
        var draft = BagDraft()
        if let header = headerBlock(in: lines, roaster: roaster) {
            draft.process = header.process
            draft.variety = header.variety
        }
        if let block = farmBlock(in: lines) {
            // "Alo Safo Site" over "Faficho Village": a village is a place
            let isPlace = fold(lines[block.producer].text).hasSuffix(" village")
            draft.producer = tidy(lines[isPlace ? block.farm : block.producer].text, name: true)
        }
        return draft
    }
}
