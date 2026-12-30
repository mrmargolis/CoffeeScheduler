@testable import CoffeeCore

/// More labels measured from photos of bags, from late 2026.
extension RoasterLabel {
    static let bags = [kathima, nemecioRamos, habtamuFekadu, raroBoda, karimikui, haloBeriti, gititu]

    static let kathima = RoasterLabel(
        "H&S Kathima, photo", size: (1500, 2000),
        [
            at(330, 620, 231, 30, "EMBU, KENYA"), at(331, 667, 296, 44, "KATHIMA"), at(331, 727, 455, 36, "Thambana Cooperative Society"),
            at(1024, 724, 120, 47, "H&S"), at(1024, 773, 69, 14, "COFFEE"), at(1023, 789, 94, 14, "ROASTERS"),
            at(331, 844, 615, 28, "MIXED-BERRY JELLO / POMEGRANATE / JASMINE"), at(331, 884, 566, 27, "SL-28 FIELD BLEND / WASHED / ULTRALIGHT"),
            at(332, 922, 704, 27, "WHOLE BEAN COFFEE ROASTED IN LARAMIE WY 82070"), at(343, 1846, 264, 28, "NET WT. 125G / 4.4OZ"),
            at(343, 1882, 404, 30, "ROASTED ON NOVEMBER 3 2026"),
        ],
        [
            .coffee: "Kathima", .roaster: "H&S Coffee Roasters", .notes: "Mixed-Berry Jello, Pomegranate, Jasmine", .country: "Kenya",
            .region: "Embu", .producer: "Thambana Cooperative Society", .variety: "SL28", .process: "Washed", .weight: "125",
            .roastDate: "2026-11-03",
        ])

    static let nemecioRamos = RoasterLabel(
        "H&S Nemecio Ramos, photo", size: (1500, 2000),
        [
            at(329, 619, 292, 30, "HUILA, COLOMBIA"), at(328, 660, 498, 47, "NEMECIO RAMOS"), at(323, 713, 187, 32, "Finca Galaxia"),
            at(960, 725, 128, 48, "H&S"), at(962, 775, 74, 15, "COFFEE"), at(962, 791, 100, 15, "ROASTERS"),
            at(320, 821, 641, 35, "SANTA ROSA PLUM / RANIER CHERRY / GRAPEFRUIT"), at(319, 859, 436, 31, "CATURRA / WASHED / ULTRALIGHT"),
            at(318, 897, 683, 36, "WHOLE BEAN COFFEE ROASTED IN LARAMIE WY 82070"), at(287, 1850, 272, 33, "NET WT. 125G / 4.4OZ"),
            at(287, 1888, 400, 38, "ROASTED ON OCTOBER 4 2026"),
        ],
        [
            .coffee: "Nemecio Ramos", .roaster: "H&S Coffee Roasters", .notes: "Santa Rosa Plum, Ranier Cherry, Grapefruit",
            .country: "Colombia", .region: "Huila", .producer: "Finca Galaxia", .variety: "Caturra", .process: "Washed", .weight: "125",
            .roastDate: "2026-10-04",
        ])

    /// A sentence under the name, for where it was processed.
    static let habtamuFekadu = RoasterLabel(
        "H&S Habtamu Fekadu, photo", size: (1500, 2000),
        [
            at(403, 708, 258, 30, "URAGA, ETHIOPIA"), at(402, 745, 500, 50, "HABTAMU FEKADU"),
            at(399, 795, 419, 36, "Processed at Goro washing station"), at(972, 811, 115, 45, "H&S"), at(972, 858, 66, 13, "COFFEE"),
            at(972, 872, 91, 14, "ROASTERS"), at(396, 892, 449, 33, "DANJOU PEAR / BERGAMOT / GARDENIA"),
            at(394, 927, 482, 32, "74112 FIELD BLEND / WASHED / ULTRALIGHT"), at(393, 960, 615, 38, "WHOLE BEAN COFFEE ROASTED IN LARAMIE WY 82070"),
            at(363, 1822, 245, 32, "NET WT. 125G / 4.4OZ"), at(361, 1859, 359, 37, "ROASTED ON OCTOBER 2 2026"),
        ],
        [
            .coffee: "Habtamu Fekadu", .roaster: "H&S Coffee Roasters", .notes: "Danjou Pear, Bergamot, Gardenia", .country: "Ethiopia",
            .region: "Uraga", .producer: "Goro Washing Station", .variety: "74112", .process: "Washed", .weight: "125",
            .roastDate: "2026-10-02",
        ])

    static let raroBoda = RoasterLabel(
        "September Raro Boda, photo", size: (1500, 2000),
        [
            at(456, 1025, 625, 55, "SEPTEMBER"), at(597, 1105, 341, 23, "COFFEE COMPANY"), at(678, 1525, 253, 43, "Raro Boda"),
            at(165, 1560, 30, 138, "Ethiopia"), at(242, 1552, 27, 153, "Landrace"), at(312, 1557, 29, 135, "Washed"),
            at(526, 1667, 408, 36, "Apricot, Peach, Blood Orange"),
        ],
        [
            .coffee: "Raro Boda", .roaster: "September Coffee Company", .notes: "Apricot, Peach, Blood Orange", .country: "Ethiopia",
            .variety: "Landrace", .process: "Washed",
        ])

    static let karimikui = RoasterLabel(
        "September Karimikui AA, photo", size: (1500, 2000),
        [
            at(506, 1107, 640, 53, "SEPTEMBER"), at(649, 1186, 349, 22, "COFFEE COMPANY"), at(636, 1618, 342, 46, "Karimikui AA"),
            at(181, 1676, 31, 107, "Kenya"), at(259, 1636, 28, 183, "Field Blend"), at(340, 1661, 30, 138, "Washed"),
            at(460, 1764, 521, 37, "Grapefruit, Red Currant, Strawberry"),
        ],
        [
            .coffee: "Karimikui AA", .roaster: "September Coffee Company", .notes: "Grapefruit, Red Currant, Strawberry", .country: "Kenya",
            .variety: "Field Blend", .process: "Washed",
        ])

    /// Notes that wrap, leaving a line that says only "honey".
    static let haloBeriti = RoasterLabel(
        "Delicate Halo Beriti, photo", size: (1500, 2000),
        [
            at(384, 468, 821, 54, "plumcot · muscat grape · wildflower"), at(1089, 532, 115, 42, "honey"),
            at(343, 592, 872, 92, "halo beriti - special prep"), at(605, 711, 608, 50, "gedeb, yirgacheffe, ethiopia"),
            at(845, 777, 368, 39, "landrace | washed"), at(715, 1665, 402, 105, "delicate"), at(800, 1785, 385, 48, "coffee roasters"),
        ],
        [
            .coffee: "Halo Beriti - Special Prep", .roaster: "Delicate Coffee Roasters",
            .notes: "plumcot, muscat grape, wildflower honey", .country: "Ethiopia", .region: "Yirgacheffe", .variety: "Landrace",
            .process: "Washed",
        ])

    /// A scale beside the bag, whose display is brighter and bigger.
    static let gititu = RoasterLabel(
        "gwo Gititu, photo", size: (2000, 1500),
        [
            at(261, 1004, 206, 32, "Gititu AB #007"), at(684, 1015, 122, 74, "gwo"), at(265, 1053, 72, 26, "Kenya"),
            at(746, 1072, 58, 16, "Coffee"), at(267, 1083, 410, 32, "Ruiru 11, SL28/34, Batian Washed"),
            at(270, 1126, 316, 30, "Rhubarb, cranberry, hibiscus"), at(1085, 1170, 140, 135, "0000"), at(1232, 1295, 150, 135, "248.9"),
        ],
        [
            .coffee: "Gititu AB #007", .roaster: "gwo Coffee", .notes: "Rhubarb, cranberry, hibiscus", .country: "Kenya",
            .variety: "Ruiru 11, SL28, SL34, Batian", .process: "Washed",
        ])
}
