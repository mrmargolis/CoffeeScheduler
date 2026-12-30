import Foundation
import Testing

@testable import CoffeeCore

/// Reads each roaster's label as Add a bag does without the phone's
/// language model, and checks every field.
@Suite struct RoasterLabelTests {
    private func draft(_ label: RoasterLabel, knownRoasters: [String] = []) -> BagDraft {
        var draft = BagLabel.details(in: label.lines, today: "2026-12-29", monthFirst: true)
        draft.take(BagLabel.read(label.lines, knownRoasters: knownRoasters).tidied, knownRoasters: knownRoasters)
        return draft
    }

    @Test(arguments: RoasterLabel.all) func readsEveryField(label: RoasterLabel) {
        let draft = draft(label)
        for field in BagField.allCases {
            #expect(draft.value(field) ?? "" == label.expected[field] ?? "", "\(field)")
        }
    }

    private func label(_ name: String) throws -> RoasterLabel {
        try #require(RoasterLabel.all.first { $0.name == name })
    }

    private func checked(_ model: BagLabel.Reading, _ name: String) throws -> BagLabel.Reading {
        let lines = try label(name).lines
        return BagLabel.checked(model, guess: BagLabel.read(lines, knownRoasters: []), lines: lines, knownRoasters: []).tidied
    }

    @Test func rejectsAModelReadingTheLabelContradicts() throws {
        // A note or a variety off a list of details isn't the coffee
        let back = "H&S Boysenberry, Red Licorice, Chamomile, website details"
        for coffee in ["Boysenberry", "Catimor"] {
            #expect(try checked(.init(roaster: "Boysenberry", coffee: coffee), back) == .init(roaster: "", coffee: ""), "\(coffee)")
        }
        // Nor is a producer who's in the coffee's name the roaster
        #expect(
            try checked(.init(roaster: "AndCoffee", coffee: "Blueberry Cobbler"), "Bean's Beans AndCoffee Bombe, photo")
                == .init(roaster: "Bean's Beans", coffee: "AndCoffee Bombe"))
        // What a model might make of a label with no line that's only the name
        #expect(
            try checked(.init(roaster: "Lightly Toasted Coffee", coffee: "Omar Arango"), "Base Coat Laguna, photo")
                == .init(roaster: "Base Coat Coffee", coffee: "Finca San Luis \"Laguna\""))
        // The coffee isn't its own roaster
        #expect(
            try checked(.init(roaster: "Karinga", coffee: "Karinga"), "Tim Wendelboe Karinga")
                == .init(roaster: "Tim Wendelboe", coffee: "Karinga"))
        // The whole line, brackets and all
        #expect(
            try checked(.init(roaster: "TANAT", coffee: "Colombie - Finca Las Flores [Java Washed]"), "Tanat Finca Las Flores")
                == .init(roaster: "Tanat", coffee: "Finca Las Flores"))
    }

    @Test func givesALogoItsNameInTheApp() throws {
        let known = ["Wendelboe", "TANAT Coffee"]
        #expect(try draft(label("Tim Wendelboe Tatmara"), knownRoasters: known).roaster == "Wendelboe")
        #expect(try draft(label("Tanat Finca Las Flores"), knownRoasters: known).roaster == "TANAT Coffee")
        for name in ["Beans Beans", "Bean’s Beans Coffee"] {
            #expect(try draft(label("Bean's Beans AndCoffee Bombe, photo"), knownRoasters: [name]).roaster == name)
        }
        for name in ["Base Coat", "Base Coat Coffee Drops"] {
            #expect(try draft(label("Base Coat Eliza, photo"), knownRoasters: [name]).roaster == name)
        }
        let shouted = try draft(label("Tanat Finca Las Flores"), knownRoasters: ["TANAT"])
        #expect(shouted.roaster == "TANAT" && !shouted.isGuess(.roaster))
    }

    /// The back gives the roast date and weight, and changes nothing else.
    @Test func mergesBaseCoatsFrontAndBack() throws {
        for name in ["Base Coat Laguna, photo", "Base Coat Eliza, photo"] {
            let label = try label(name)
            let (front, back) = (draft(label), try draft(self.label("Base Coat back, photo")))
            let expected = label.expected.merging([.weight: "100", .roastDate: "2026-12-18"]) { $1 }
            for (bag, fill) in [front.filling(with: back), back.filling(with: front)] {
                for field in BagField.allCases {
                    #expect(bag.value(field) ?? "" == expected[field] ?? "", "\(name) \(field)")
                }
                #expect(fill.replaced.isEmpty && fill.differing.isEmpty)
            }
        }
    }

    /// The back's print is faint over the beans: punctuation goes missing.
    @Test func readsTheBackWithoutItsPunctuation() throws {
        var label = try label("Base Coat back, photo")
        for index in label.lines.indices {
            label.lines[index].text = label.lines[index].text.replacingOccurrences(of: "[:.,;]", with: "", options: .regularExpression)
        }
        let draft = draft(label)
        #expect([draft.roaster, draft.coffee, draft.roastDate] == ["Base Coat Coffee", "", "2026-12-18"])
        #expect(draft.weightGrams == 100)
    }

    @Test func keepsACompanyEndingTheAppHas() {
        let lines = [LabelPhotos.line("Thankfully Coffee LLC", left: 0.1, top: 0.2, width: 0.6, height: 0.05)]
        #expect(BagLabel.read(lines, knownRoasters: []).roaster == "Thankfully Coffee")
        #expect(BagLabel.read(lines, knownRoasters: ["Thankfully Coffee LLC"]).roaster == "Thankfully Coffee LLC")
    }

    /// What a model might make of a side that doesn't name the coffee.
    @Test func takesNoCoffeeFromTheAddress() throws {
        for coffee in ["Portland", "1105 SE Main St.", "Base Coat Coffee LLC", "roasted coffee"] {
            #expect(
                try checked(.init(roaster: "Base Coat Coffee LLC", coffee: coffee), "Base Coat back, photo")
                    == .init(roaster: "Base Coat Coffee", coffee: ""), "\(coffee)")
        }
    }

    /// The purple logo on Base Coat's pink label is hard to read.
    @Test func knowsBaseCoatWithoutItsLogo() throws {
        var label = try label("Base Coat Laguna, photo")
        label.lines.removeAll { ["BASE", "COAT"].contains($0.text) }
        #expect(draft(label).roaster == "Base Coat Coffee")
        #expect(draft(label).coffee == "Finca San Luis \"Laguna\"")
    }

    /// Two pictures of a coffee, in either order, fill each other in.
    @Test func mergesTwoPictures() throws {
        let front = try draft(label("H&S Bernie Uhe, website"))
        let back = try draft(label("H&S Lychee, Kiwi, Lily, website details"))
        for bag in [front.merging(back), back.merging(front)] {
            #expect([bag.coffee, bag.country, bag.variety] == ["Bernie Uhe", "Ecuador", "Green Tip Gesha"])
            #expect([bag.process, bag.notes] == ["Double Ferment Washed", "Lychee, Kiwi, Lily"])
        }
    }

    /// What's under a list of notes is more of it only when it reads on.
    @Test func continuesNotesOnlyWhenTheyWrap() {
        func read(_ texts: [String]) -> [String] {
            let lines = texts.enumerated().map {
                LabelPhotos.line($1, left: 0.1, top: 0.2 + Double($0) * 0.05, width: 0.5, height: 0.04)
            }
            let draft = BagLabel.details(in: lines, today: "2026-12-29", monthFirst: true)
            return [draft.notes, draft.process]
        }
        #expect(read(["plum, wildflower", "honey", "washed"]) == ["plum, wildflower honey", "Washed"])
        #expect(read(["Plum, Peach,", "Black Tea", "Washed"]) == ["Plum, Peach, Black Tea", "Washed"])
        #expect(read(["plum, peach, rose", "honey"]) == ["plum, peach, rose", "Honey"])
        #expect(read(["plum, peach, rose", "washed"]) == ["plum, peach, rose", "Washed"])
        #expect(read(["Plum, Peach, Rose", "Diego Baraona", "Washed"]) == ["Plum, Peach, Rose", "Washed"])
    }

    /// The phone's text recognition may give a table's row as one line.
    @Test func readsATableRowReadAsOneLine() {
        let lines = ["VARIETY Green Tip Gesha", "PROCESS natural", "ROAST ultralight"].enumerated().map {
            LabelPhotos.line($1, left: 0.1, top: 0.6 + Double($0) * 0.08, width: 0.5, height: 0.04)
        }
        let draft = BagLabel.details(in: lines, today: "2026-12-29", monthFirst: true)
        #expect([draft.variety, draft.process] == ["Green Tip Gesha", "Natural"])
        #expect(BagLabel.read(lines, knownRoasters: []) == .init(roaster: "", coffee: ""))
    }

    /// A photo is never square to the bag: lines tilted a couple of
    /// degrees read the same.
    @Test(arguments: RoasterLabel.all) func readsAPhotoTakenAtAnAngle(label: RoasterLabel) {
        for slope in [-0.03, 0.03] {
            var tilted = label.lines
            for index in tilted.indices { tilted[index].y += (tilted[index].x + tilted[index].width / 2) * slope }
            let draft = draft(RoasterLabel(label, lines: tilted.sorted { $0.top > $1.top }))
            for field in BagField.allCases {
                #expect(draft.value(field) ?? "" == label.expected[field] ?? "", "\(field) at \(slope)")
            }
        }
    }
}
