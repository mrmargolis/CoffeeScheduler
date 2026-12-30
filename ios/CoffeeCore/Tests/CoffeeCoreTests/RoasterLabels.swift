import Testing

@testable import CoffeeCore

/// Labels as roasters print them in late 2026, transcribed from the pictures
/// on their product pages and from photos of bags: each line's text and where it sits, and
/// what the label says, checked against the page.
struct RoasterLabel: Sendable, CustomTestStringConvertible {
    let name: String
    var lines: [BagLabel.Line]
    /// What should be read, by field; a field not here should be blank.
    let expected: [BagField: String]

    var testDescription: String { name }

    /// Lines measured in the picture's pixels from its top left, given top
    /// to bottom as the app sorts them.
    init(_ name: String, size: (Double, Double), _ lines: [BagLabel.Line], _ expected: [BagField: String]) {
        self.name = name
        self.lines =
            lines
            .map { line in
                BagLabel.Line(
                    line.text, x: line.x / size.0, y: 1 - (line.y + line.height) / size.1, width: line.width / size.0,
                    height: line.height / size.1)
            }
            .sorted { $0.top > $1.top }
        self.expected = expected
    }
}

/// A line by its left, top, width and height in pixels.
func at(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ text: String) -> BagLabel.Line {
    BagLabel.Line(text, x: x, y: y, width: width, height: height)
}

extension RoasterLabel {
    /// The same label with its lines somewhere else.
    init(_ label: RoasterLabel, lines: [BagLabel.Line]) {
        self.name = label.name
        self.lines = lines
        self.expected = label.expected
    }

    static let all = baseCoat + bags + photos + september + hAndS + timWendelboe + tanat

    // MARK: September: the logo over a band, the origin, variety and process running up its side

    static let september = [
        september(
            "Jellybean", at(545, 685, 203, 45, "Jellybean"), notes: "Swedish Berries, Raspberry, Red Jellybean",
            side: [
                at(68, 700, 25, 135, "Colombia"), at(136, 716, 24, 104, "Castillo"), at(197, 708, 25, 124, "Thermal"),
                at(229, 722, 25, 90, "Shock"),
            ], ["Colombia", "Castillo", "Thermal Shock"]),
        september(
            "Finca Costa Rica", at(390, 685, 357, 45, "Finca Costa Rica"), notes: "Pink Lemonade, Grapefruit, Floral",
            side: [at(66, 705, 25, 135, "Colombia"), at(133, 678, 24, 190, "Pink Bourbon"), at(196, 714, 24, 116, "Washed")],
            ["Colombia", "Pink Bourbon", "Washed"]),
        september(
            "Pepe Jijón", at(540, 680, 212, 48, "Pepe Jijón"), notes: "Bergamot, Lemon-lime, Honeycomb",
            side: [at(85, 698, 24, 118, "Ecuador"), at(150, 712, 24, 92, "Geisha"), at(214, 676, 24, 160, "Honey Wave")],
            ["Ecuador", "Gesha", "Honey Wave"]),
        september(
            "Mango Smoothie", at(394, 688, 362, 45, "Mango Smoothie"), notes: "Mango Lassi, Pineapple, Tangerine",
            side: [
                at(71, 702, 25, 136, "Colombia"), at(138, 716, 24, 104, "Castillo"), at(201, 726, 25, 84, "Decaf"),
                at(232, 708, 25, 124, "Thermal"), at(263, 722, 25, 90, "Shock"), at(684, 755, 72, 26, "Decaf"),
            ], ["Colombia", "Castillo", "Decaf Thermal Shock"]),
        september(
            "Kerugoya AA", at(466, 685, 286, 45, "Kerugoya AA"), notes: "Yellow Currant, Blood Orange, Tropical",
            side: [at(76, 718, 24, 92, "Kenya"), at(142, 688, 24, 154, "Field Blend"), at(205, 704, 24, 118, "Washed")],
            ["Kenya", "Field Blend", "Washed"]),
        september(
            "Reinel Borbon", at(440, 687, 306, 45, "Reinel Borbon"), notes: "Pomegranate, Strawberry Ice Cream, Floral",
            side: [
                at(67, 708, 25, 135, "Colombia"), at(134, 720, 24, 110, "Caturra"), at(197, 734, 25, 80, "Yeast"),
                at(227, 696, 25, 154, "Inoculated"),
            ], ["Colombia", "Caturra", "Yeast Inoculated"]),
    ]

    private static func september(
        _ coffee: String, _ title: BagLabel.Line, notes: String, side: [BagLabel.Line], _ origin: [String]
    ) -> RoasterLabel {
        let printed = [at(210, 330, 410, 38, "SEPTEMBER"), at(310, 378, 210, 16, "COFFEE COMPANY"), title, at(292, 806, 456, 28, notes)]
        return RoasterLabel(
            "September \(coffee)", size: (826, 1000), printed + side,
            [
                .roaster: "September Coffee Company", .coffee: coffee, .notes: notes, .country: origin[0], .variety: origin[1],
                .process: origin[2],
            ])
    }

    // MARK: H&S: its website's two pictures of each coffee (its bag is in RoasterLabelPhotos)

    static let hAndS = [
        hAndSFront("Bernie Uhe", farm: "EL DORADO AUCTION LOT", ["BERNIE UHE"], place: "Loja, Ecuador", ["Loja", "Ecuador"]),
        hAndSFront("Kojafah", farm: "BAIT ALAL", ["KOJAFAH"], place: "Hayma Kharijiya, Yemen", ["Hayma Kharijiya", "Yemen"]),
        hAndSFront(
            "José Giraldo Rio Dulce", farm: "LAS MARIAS", ["JOSÉ GIRALDO", "RIO DULCE"], place: "Quindio, Colombia",
            ["Quindío", "Colombia"]),
        hAndSFront("Linarco Rodriguez", farm: "FINCA BETANIA", ["LINARCO RODRIGUEZ"], place: "Palestina, Colombia", ["Palestina", "Colombia"]),
        hAndSBack(["BOYSENBERRY", "RED LICORICE", "CHAMOMILE"], "Boysenberry, Red Licorice, Chamomile", "Catimor", "natural", "Natural"),
        hAndSBack(["LYCHEE", "KIWI", "LILY"], "Lychee, Kiwi, Lily", "Green Tip Gesha", "double ferment washed", "Double Ferment Washed"),
        hAndSBack(
            ["COTTON CANDY GRAPE", "ROSE", "CARDAMARO"], "Cotton Candy Grape, Rose, Cardamaro", "Green tip Gesha", "oxydator washed",
            "Oxydator Washed"),
        hAndSBack(
            ["DANJOU PEAR", "BERGAMOT", "GARDENIA"], "Danjou Pear, Bergamot, Gardenia", "74112 field blend", "washed", "Washed"),
    ]

    private static func hAndSFront(_ coffee: String, farm: String, _ title: [String], place: String, _ origin: [String]) -> RoasterLabel {
        // An accent makes its line taller
        let titles = title.enumerated().map { index, text in
            let height = text.contains("É") ? 27.0 : 17
            return at(70, 84 - height + Double(index) * 29, 150, height, text)
        }
        let printed = [at(60, 42, 170, 11, farm)] + titles + [at(75, 65 + Double(title.count) * 29, 140, 17, place)]
        return RoasterLabel(
            "H&S \(coffee), website", size: (290, 290), printed, [.coffee: coffee, .region: origin[0], .country: origin[1]])
    }

    private static func hAndSBack(_ notes: [String], _ list: String, _ variety: String, _ process: String, _ read: String) -> RoasterLabel {
        let stack = notes.enumerated().map { index, note in
            let width = Double(note.count) * 11
            return at(145 - width / 2, 40 + Double(index) * 35, width, 15, note)
        }
        let table = [("VARIETY", variety), ("PROCESS", process), ("ROAST", "ultralight")].enumerated().flatMap { index, row in
            // The italic values sit a little higher than their labels
            let top = 188 + Double(index) * 24
            return [at(40, top, 53, 11, row.0), at(113, top - 2, Double(row.1.count) * 7, 15, row.1)]
        }
        return RoasterLabel(
            "H&S \(list), website details", size: (290, 290), stack + table, [.notes: list, .variety: variety, .process: read])
    }

    // MARK: Tim Wendelboe: no name but the logo's, and details in lines of prose

    static let timWendelboe = [
        timWendelboe(
            "Los Pirineos", ["Los", "Pirineos"], ["Pacamara", "Produced by Diego Baraona", "Tecapa-Chinameca,", "Usulutan, El Salvador"],
            ["Tart red berries, stone fruit &", "dark chocolate"],
            [
                .process: "Washed", .variety: "Pacamara", .producer: "Diego Baraona", .region: "Usulután", .country: "El Salvador",
                .notes: "Tart red berries, stone fruit & dark chocolate",
            ]),
        timWendelboe(
            "Karinga", ["Karinga"],
            ["SL28, SL34, Batian & Ruiru 11", "Produced by several", "smallholder farmers", "Kiambu, Kenya"],
            ["Floral, hibiscus & rose hips"],
            [
                .process: "Washed", .variety: "SL28, SL34, Batian, Ruiru 11", .producer: "Several Smallholder Farmers", .region: "Kiambu",
                .country: "Kenya",
                .notes: "Floral, hibiscus & rose hips",
            ]),
        timWendelboe(
            "Finca El Puente", ["Finca", "El Puente"],
            ["Catuaí", "Produced by Marysabel", "Caballero & Moises Herrera", "Chinacla, la Paz, Honduras"],
            ["Herbal, dark chocolate &", "dried fruits"],
            [
                .process: "Washed", .variety: "Catuai", .producer: "Marysabel Caballero & Moises Herrera", .region: "La Paz", .country: "Honduras",
                .notes: "Herbal, dark chocolate & dried fruits",
            ]),
        timWendelboe(
            "Tatmara", ["Tatmara"], ["74110 & 74112", "Produced by Negussie Tadesse", "Dakiti, Kaffa, Ethiopia"],
            ["Citrus, floral & stone fruits"],
            [
                .process: "Washed", .variety: "74110, 74112", .producer: "Negussie Tadesse", .region: "Kaffa", .country: "Ethiopia",
                .notes: "Citrus, floral & stone fruits",
            ]),
        timWendelboe(
            "Nacimiento", ["Nacimiento"], ["Pacas", "Produced by Jobneel C. Dios", "El Cielito, Santa Barbara,", "Honduras"],
            ["Winey, stone fruits", "& cacao nibs"],
            [
                .process: "Honey", .variety: "Pacas", .producer: "Jobneel C. Dios", .region: "Santa Barbara", .country: "Honduras",
                .notes: "Winey, stone fruits & cacao nibs",
            ]),
    ]

    private static func timWendelboe(
        _ coffee: String, _ title: [String], _ details: [String], _ notes: [String], _ expected: [BagField: String]
    ) -> RoasterLabel {
        func width(_ text: String) -> Double { Double(text.count) * 11 }
        let titles = title.enumerated().map { at(60, 222 - Double(title.count - 1 - $0) * 51, width($1) * 2, 38, $1) }
        let body = (details + ["Process - \(expected[.process] ?? "")", "December 2025 harvest"]).enumerated().map {
            at(62, 308 + Double($0) * 36, width($1), 26, $1)
        }
        let tasting = notes.enumerated().map { at(64, 570 + Double($0) * 23, width($1), 24, $1) }
        let foot = [
            at(64, 543, 94, 16, "Flavour notes:"), at(64, 642, 212, 16, "Coffee roasted in Oslo, Norway"),
            at(64, 662, 212, 16, "11.12.2026   Batch 01   0,250 Kg"),
        ]
        return RoasterLabel(
            "Tim Wendelboe \(coffee)", size: (464, 740), titles + body + tasting + foot,
            expected.merging(
                [.roaster: "Tim Wendelboe", .coffee: coffee, .roastDate: "2026-12-11", .weight: "250"]
            ) { $1 })
    }

    // MARK: Tanat: only "TANAT" for a logo, the coffee in one line, and a table in French

    static let tanat = [
        tanat(
            "Finca Las Flores", "Colombie - Finca Las Flores [Java Washed]", "Citronelle, Sureau & Camille",
            [["PRODUCTEUR", "", "Johan & Diego Vergara"], ["Anaérobie Lavée"], ["Java/ Pitalito, Huila", "/1750m"]],
            [.producer: "Johan & Diego Vergara", .process: "Anaérobie Lavée", .variety: "Java", .region: "Huila"]),
        tanat(
            "Edinson Argote", "Colombie - Edinson Argote [Marageisha Washed]", "Citronelle, Thé Vert & Lavande",
            [["FERME", "Finca Quebraditas"], ["Lavée - Choc Thermique", "- Inoculation"], ["Marageisha/ Huila/", "1750-1800m"]],
            [
                .producer: "Finca Quebraditas", .process: "Lavée - Choc Thermique - Inoculation", .variety: "Marageisha",
                .region: "Huila",
            ]),
        tanat(
            "Henry Bonilla Flor Di Jamaica", "Colombie - Henry Bonilla [Flor Di Jamaica]", "Hibiscus, Cerise & Vanille",
            [["FERME", "El Arrayan"], ["Lavée - Co-Fermentation", "Hibiscus"], ["Bourbon Rose/ El Pital,", "Huila/ +1700m"]],
            [
                .producer: "El Arrayan", .process: "Lavée - Co-Fermentation Hibiscus", .variety: "Pink Bourbon", .region: "Huila",
            ]),
        tanat(
            "Finca Milan Spice Kaza Triple Process", "Colombie - Finca Milan [Spice Kaza Triple Process]",
            "Cardamome, Orange Sanguine & Noix de coco",
            [["PRODUCTEUR", "Julio Madrid"], ["Inoculation de levures -", "Co-fermentation"], ["Castillo, Caturra/", "Risaralda/ 1400-1600m"]],
            [
                .producer: "Julio Madrid", .process: "Inoculation de levures - Co-fermentation", .variety: "Castillo, Caturra",
                .region: "Risaralda",
            ]),
        RoasterLabel(
            "Tanat Finca Inmaculada, box", size: (800, 829),
            [
                at(315, 185, 260, 65, "TANAT®"), at(337, 573, 196, 16, "Finca Inmaculada [Eugenioides] Colombie"),
                at(337, 602, 43, 9, "PRODUCTEUR"), at(337, 618, 40, 9, "Famille Holguin"), at(337, 632, 27, 9, "RÉGION"),
                at(337, 646, 46, 9, "Valle del Cauca"), at(337, 655, 40, 9, "1700-2000m"), at(406, 600, 25, 9, "VARIÉTÉ"),
                at(406, 615, 35, 9, "Eugenioides"), at(406, 629, 29, 9, "PROCESS"), at(406, 643, 59, 9, "Anaérobie Naturelle"),
                at(484, 597, 26, 9, "RECETTE"), at(484, 609, 52, 6, "21 à 35 jours de dégazage"), at(484, 636, 55, 6, "[00:00] 60mL [00:45] 85mL"),
                at(440, 661, 11, 9, "50g"),
            ],
            [
                .roaster: "Tanat", .coffee: "Finca Inmaculada", .country: "Colombia", .region: "Valle del Cauca",
                .producer: "Famille Holguin", .variety: "Eugenioides", .process: "Anaérobie Naturelle", .weight: "50",
            ]),
    ]

    private static func tanat(
        _ coffee: String, _ title: String, _ notes: String, _ table: [[String]], _ expected: [BagField: String]
    ) -> RoasterLabel {
        // The farm's column has its label in it; the others' labels take two lines
        let farm = table[0].enumerated().map { at(220, 228 + Double($0) * 31, Double($1.count) * 9.5, 17, $1) }
            .filter { !$0.text.isEmpty }
        let columns = zip([458.0, 695], table.dropFirst()).flatMap { x, values in
            values.enumerated().map { at(x, 290 + Double($0) * 25, Double($1.count) * 9.5, 17, $1) }
        }
        let printed = [
            at(60, -350, 330, 75, "TANAT®"), at(70, 60, Double(title.count) * 15, 32, title), at(70, 110, 136, 24, "Torréfié filtre"),
            at(70, 145, Double(notes.count + 23) * 11, 26, "Notes de dégustation : \(notes)"), at(458, 228, 135, 17, "MÉTHODE DE"),
            at(458, 253, 98, 17, "SÉCHAGE"), at(695, 228, 203, 17, "VARIÉTÉ/ RÉGION/"), at(695, 253, 95, 17, "ALTITUDE"),
        ]
        let moved = (printed + farm + columns).map { at($0.x, $0.y + 500, $0.width, $0.height, $0.text) }
        return RoasterLabel(
            "Tanat \(coffee)", size: (940, 1000), moved,
            expected.merging([.roaster: "Tanat", .coffee: coffee, .country: "Colombia", .notes: notes]) { $1 })
    }
}
