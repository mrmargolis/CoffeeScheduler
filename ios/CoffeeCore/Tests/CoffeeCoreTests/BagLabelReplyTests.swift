import Testing

@testable import CoffeeCore

@Suite struct BagLabelReplyTests {
    private let block = """
        BAG
        Coffee: HAMASHO BORENA
        Roaster: H&S Coffee Roasters
        Roast date as printed: ROASTED ON NOVEMBER 4 2026
        Roast date: 2026-11-04
        Weight: 125G / 4.4OZ
        Tasting notes: White Strawberry, Peach, Bergamot
        Country: Ethiopia
        Region: Bensa
        Producer: Daye Bensa
        Variety: Landrace
        Process: Anaerobic Washed
        """

    private func read(_ reply: String, known: [String] = [], monthFirst: Bool = true) throws -> BagDraft {
        try BagLabel.details(inReply: reply, knownRoasters: known, today: "2026-12-30", monthFirst: monthFirst)
    }

    private func expectBag(_ reply: String) throws {
        let draft = try read(reply)
        let expected: [BagField: String] = [
            .coffee: "Hamasho Borena", .roaster: "H&S Coffee Roasters", .roastDate: "2026-11-04", .weight: "125",
            .notes: "White Strawberry, Peach, Bergamot", .country: "Ethiopia", .region: "Bensa", .producer: "Daye Bensa",
            .variety: "Landrace", .process: "Anaerobic Washed",
        ]
        for field in BagField.allCases {
            #expect(draft.value(field) ?? "" == expected[field] ?? "", "\(field)")
            #expect(draft.has(field) == draft.isGuess(field), "\(field)")
        }
    }

    @Test func readsTheBlockOnItsOwn() throws {
        try expectBag(block)
    }

    @Test func readsTheWholeReply() throws {
        try expectBag("Here's the bag. Coffee: a nice one!\n\n```\n\(block)\n```\n\nRegion: I wasn't sure about this one.")
    }

    @Test func readsBoldBulletedAndNumberedLines() throws {
        let lines = block.split(separator: "\n").dropFirst()
        try expectBag("**BAG**\n" + lines.map { "- **" + $0.replacing(":", with: ":**", maxReplacements: 1) }.joined(separator: "\n"))
        try expectBag("BAG\n" + lines.enumerated().map { "\($0 + 1). \($1)" }.joined(separator: "\n"))
        // Without the marker
        try expectBag(lines.joined(separator: "\n"))
    }

    @Test func takesTheLastBlockInAChat() throws {
        try expectBag("\(BagLabel.photoPrompt)\n\nBAG\nCoffee: Wrong\n\nSorry, here it is again:\n\(block)")
    }

    @Test func leavesOutWhatTheBagDoesNotSay() throws {
        let draft = try read("BAG\nCoffee: Hanan Million\nRoaster:\nCountry: N/A\nRegion: (not printed)\nVariety: <name>\nAltitude: 1900m")
        #expect(BagField.allCases.filter(draft.has) == [.coffee])
    }

    @Test(arguments: ["", "Sorry, I can't see a bag.", "Coffee: my favourite drink", "BAG\nCoffee:\nRoaster:", BagLabel.photoPrompt])
    func saysWhenThereIsNoBag(reply: String) {
        #expect(throws: BagReplyError.noBag) { try read(reply) }
    }

    @Test func givesAKnownRoasterItsNameInTheApp() throws {
        let draft = try read(block, known: ["H&S", "September"])
        #expect(draft.roaster == "H&S" && !draft.isGuess(.roaster))
    }

    @Test func checksTheDateAgainstWhatIsPrinted() throws {
        func date(_ printed: String?, _ given: String?, monthFirst: Bool = true) throws -> String? {
            let lines = ["BAG", "Coffee: X", printed.map { "Roast date as printed: \($0)" }, given.map { "Roast date: \($0)" }]
            return try read(lines.compactMap { $0 }.joined(separator: "\n"), monthFirst: monthFirst).roastDate
        }
        // Either way round is what's printed
        #expect(try date("04/11/26", "2026-11-04") == "2026-11-04")
        #expect(try date("04/11/26", "2026-04-11") == "2026-04-11")
        // Not a date that's printed, real or past
        #expect(try date("04/11/26", "2026-10-04") == "2026-04-11")
        #expect(try date("04/11/26", "2026-10-04", monthFirst: false) == "2026-11-04")
        #expect(try date("Nov 4", "2027-11-04") == "2026-11-04")
        #expect(try date("Nov 4", "2026-02-30") == "2026-11-04")
        // Only one of the two
        #expect(try date("Nov 4 2026", nil) == "2026-11-04")
        #expect(try date(nil, "2026-11-04") == "2026-11-04")
        #expect(try date("4 novembre 2026", "2026-11-04") == "2026-11-04")
        #expect(try date(nil, nil) == nil)
    }

    @Test func correctsAllButWhatWasTyped() throws {
        var draft = BagDraft()
        draft.coffee = "Peach"
        draft.process = "Washed"
        draft.certainty[.process] = .stated
        draft.country = "Ethiopia"
        draft.url = "https://example.com"
        draft.type("Sidama", in: .region)
        let (corrected, fill) = draft.correcting(with: try read(block))
        #expect([corrected.coffee, corrected.process, corrected.region] == ["Hamasho Borena", "Anaerobic Washed", "Sidama"])
        #expect(corrected.isGuess(.process) && corrected.url == "https://example.com")
        #expect(fill.replaced.map(\.field) == [.coffee, .process] && fill.replaced.map(\.old) == ["Peach", "Washed"])
        #expect(!fill.filled.contains(.country) && fill.filled.contains(.producer) && fill.differing.isEmpty)
    }
}
