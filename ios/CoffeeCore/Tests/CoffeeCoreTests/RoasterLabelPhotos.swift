@testable import CoffeeCore

/// Labels measured from photos of bags on a table, and Bean's Beans' others
/// from its product pages.
extension RoasterLabel {
    static let photos = [
        delicateBare, hAndSBag, beansBeansBag, gilberHuayllas, guteVillage, salomonEstela, yacuri, gaiaEstate, giorgioBressani, rexRaguni,
    ]

    static let delicateBare = RoasterLabel(
        "Delicate Bare, photo", size: (1500, 2000),
        [
            at(466, 685, 728, 38, "golden raspberry · lemon sugar · lilac"), at(635, 785, 562, 78, "bare - special prep"),
            at(672, 896, 526, 36, "bona zuria, sidama, ethiopia"), at(747, 948, 451, 36, "mixed JARC | white honey"),
            at(840, 1002, 358, 36, "ayele tulu & family"), at(790, 1725, 375, 92, "delicate"), at(865, 1828, 335, 40, "coffee roasters"),
        ],
        [
            .coffee: "Bare - Special Prep", .roaster: "Delicate Coffee Roasters", .notes: "golden raspberry, lemon sugar, lilac",
            .country: "Ethiopia", .region: "Sidama", .variety: "JARC", .process: "White Honey", .producer: "Ayele Tulu & Family",
        ])

    static let hAndSBag = RoasterLabel(
        "H&S Hamasho Borena, photo", size: (1500, 2000),
        [
            at(310, 536, 281, 29, "BENSA, ETHIOPIA"), at(312, 580, 580, 43, "HAMASHO BORENA"), at(311, 638, 158, 32, "Daye Bensa"),
            at(958, 636, 132, 52, "H&S"), at(960, 691, 76, 14, "COFFEE"), at(960, 708, 102, 14, "ROASTERS"),
            at(316, 751, 517, 26, "WHITE STRAWBERRY / PEACH / BERGAMOT"), at(316, 789, 587, 26, "LANDRACE / ANAEROBIC WASHED / ULTRALIGHT"),
            at(317, 827, 661, 26, "WHOLE BEAN COFFEE ROASTED IN LARAMIE WY 82070"), at(343, 1704, 238, 31, "NET WT. 125G / 4.4OZ"),
            at(343, 1738, 372, 36, "ROASTED ON NOVEMBER 4 2026"),
        ],
        [
            .coffee: "Hamasho Borena", .roaster: "H&S Coffee Roasters", .notes: "White Strawberry, Peach, Bergamot", .country: "Ethiopia",
            .region: "Bensa", .producer: "Daye Bensa", .variety: "Landrace", .process: "Anaerobic Washed", .weight: "125",
            .roastDate: "2026-11-04",
        ])

    // MARK: Bean's Beans: its name over notes one to a line, the origin in a second list, and the coffee at the foot

    static let beansBeansBag = RoasterLabel(
        "Bean's Beans AndCoffee Bombe, photo", size: (1500, 2000),
        [
            at(375, 800, 700, 125, "Bean’s Beans"), at(400, 1038, 483, 36, "BLUEBERRY COBBLER"), at(454, 1098, 277, 35, "MANGOSTEEN"),
            at(469, 1165, 212, 35, "GARDENIA"), at(490, 1230, 162, 28, "FONK = 1.5/5"), at(697, 1295, 344, 35, "BOMBE, ETHIOPIA"),
            at(818, 1356, 106, 34, "74158"), at(784, 1422, 169, 35, "NATURAL"), at(738, 1558, 337, 28, "(ROASTED COFFEE BEANS)"),
            at(972, 1620, 68, 24, "100G"), at(468, 1690, 497, 100, "AndCoffee"), at(555, 1790, 320, 78, "Bombe"),
        ],
        [
            .coffee: "AndCoffee Bombe", .roaster: "Bean's Beans", .notes: "Blueberry Cobbler, Mangosteen, Gardenia", .country: "Ethiopia",
            .region: "Bombe", .variety: "74158", .process: "Natural", .weight: "100",
        ])

    /// Five notes, the last beside the origin.
    static let gilberHuayllas = beansBeans(
        ["Gilber Huayllas"], ["BERGAMOT", "LEMONGRASS", "PEACH RINGS", "BLOOD ORANGE", "HONEYSUCKLE"],
        ["INKAWASI, PERU", "SL-09 (\"INCA GESHA\")", "WASHED"], weight: "50",
        [
            .notes: "Bergamot, Lemongrass, Peach Rings, Blood Orange, Honeysuckle", .country: "Peru", .region: "Inkawasi",
            .variety: "Gesha", .process: "Washed",
        ])

    /// A producer whose name ends as a roaster's does.
    static let guteVillage = beansBeans(
        ["Alo Coffee", "Gute Village"], ["GEORGIA FUZZY", "TAMARIND", "OSMANTHUS OOLONG"],
        ["BONA ZURIA, ETHIOPIA", "LANDRACE - MOSTLY 74158", "RED HONEY"], weight: "100",
        [
            .notes: "Georgia Fuzzy, Tamarind, Osmanthus Oolong", .country: "Ethiopia", .region: "Bona Zuria",
            .variety: "Landrace, 74158", .process: "Red Honey",
        ])

    /// A variety the app doesn't know, read from its place in the list.
    static let salomonEstela = beansBeans(
        ["Salomon", "Estela"], ["WATERMELON", "RASPBERRY", "KEY LIME"], ["CAJAMARCA, PERU", "MARSHELL", "NATURAL"], weight: "100",
        [.notes: "Watermelon, Raspberry, Key Lime", .country: "Peru", .region: "Cajamarca", .variety: "Marshell", .process: "Natural"])

    /// A note that ends as a process does.
    static let yacuri = beansBeans(
        ["Yacuri+", "Juan Peña"], ["GOJI", "SILVER NEEDLE", "WILDFLOWER HONEY"],
        ["ZAMORA-CHINCHIPE, ECUADOR", "SIDRA", "WASHED"], weight: "100",
        [
            .notes: "Goji, Silver Needle, Wildflower Honey", .country: "Ecuador", .region: "Zamora-Chinchipe", .variety: "Sidra",
            .process: "Washed",
        ])

    static let gaiaEstate = beansBeans(
        ["Gaia Estate"], ["PLUMCOT", "ROSE BUTTERCREAM", "CHERRY BLOSSOM"],
        ["KARATU, TANZANIA", "GESHA", "DOUBLE FERMENT WASHED"], weight: "100",
        [
            .notes: "Plumcot, Rose Buttercream, Cherry Blossom", .country: "Tanzania", .region: "Karatu", .variety: "Gesha",
            .process: "Double Ferment Washed",
        ])

    /// The origin on two lines, and the process and variety on one.
    static let giorgioBressani = beansBeans(
        ["Giorgio & Gina", "Bressani"], ["BERGAMOT", "FINGER LIME", "SENCHA", "APRICOT", "JASMINE"],
        ["VOLCÁN ATITLÁN,", "GUATEMALA", "WASHED GESHA"], weight: "100",
        [
            .notes: "Bergamot, Finger Lime, Sencha, Apricot, Jasmine", .country: "Guatemala", .region: "Volcán Atitlán",
            .variety: "Gesha", .process: "Washed",
        ])

    static let rexRaguni = beansBeans(
        ["Rex Raguni"], ["SATURN PEACH", "MILK OOLONG", "PEONY"],
        ["WESTERN HIGHLANDS, PAPUA NEW GUINEA", "BLUE MOUNTAIN, CATURRA, MUNDO NOVO", "SLOW DRY WASHED"], weight: "100",
        [
            .notes: "Saturn Peach, Milk Oolong, Peony", .country: "Papua New Guinea", .region: "Western Highlands",
            .variety: "Blue Mountain, Caturra, Mundo Novo", .process: "Slow Dry Washed",
        ])

    private static func beansBeans(
        _ title: [String], _ notes: [String], _ origin: [String], weight: String, _ expected: [BagField: String]
    ) -> RoasterLabel {
        let stack = notes.enumerated().map { at(330 - Double($1.count) * 14, 610 + Double($0) * 125, Double($1.count) * 28, 62, $1) }
        let list = origin.enumerated().map { index, text in
            let width = Double(text.count) * 25
            return at(1120 - width / 2, 1110 + Double(index) * 125, width, 62, text)
        }
        let titles = title.enumerated().map { at(400, 1950 + Double($0) * 135, Double($1.count) * 65, 120, $1) }
        let printed = [
            at(100, 170, 1400, 200, "Bean's Beans"), at(850, 1620, 670, 48, "(ROASTED COFFEE BEANS)"), at(1310, 1740, 130, 48, weight + "G"),
        ]
        let coffee = title.joined(separator: " ")
        return RoasterLabel(
            "Bean's Beans \(coffee)", size: (1600, 2286), printed + stack + list + titles,
            expected.merging([.coffee: coffee, .roaster: "Bean's Beans", .weight: weight]) { $1 })
    }
}
