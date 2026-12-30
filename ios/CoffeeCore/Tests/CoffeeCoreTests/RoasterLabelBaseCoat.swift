@testable import CoffeeCore

/// Base Coat's labels: the logo on two lines beside a block that runs the
/// lot, process and variety together, and the farm, producer and place under
/// the notes. Two from photos of bags, two from a photo in its shop.
extension RoasterLabel {
    static let baseCoat = [laguna, eliza, baseCoatBack, aloFaficho, kimatu]

    static let laguna = RoasterLabel(
        "Base Coat Laguna, photo", size: (2000, 1757),
        [
            at(553, 378, 327, 64, "BASE"), at(553, 450, 327, 66, "COAT"), at(553, 526, 327, 30, "COFFEE DROPS"),
            at(1027, 364, 463, 42, "LOT \"LAGUNA\""), at(932, 410, 558, 44, "TRADITIONALLY"), at(1218, 454, 274, 38, "WASHED"),
            at(1062, 497, 430, 42, "SUDAN RUME"), at(558, 933, 934, 52, "GOOSEBERRY, RHUBARB, VIOLET, BITTERSWEET"),
            at(558, 1022, 372, 42, "FINCA SAN LUIS"), at(558, 1072, 330, 42, "OMAR ARANGO"),
            at(560, 1117, 642, 50, "LIBANO, TOLIMA, COLOMBIA"), at(560, 1172, 392, 44, "1700-1900 MASL"),
            at(562, 1272, 490, 42, "LIGHTLY TOASTED COFFEE"),
        ],
        [
            .coffee: "Finca San Luis \"Laguna\"", .roaster: "Base Coat Coffee", .notes: "Gooseberry, Rhubarb, Violet, Bittersweet",
            .country: "Colombia", .region: "Tolima", .producer: "Omar Arango", .variety: "Sudan Rume", .process: "Traditionally Washed",
        ])

    /// A block with no name in it: the farm is the coffee's.
    static let eliza = RoasterLabel(
        "Base Coat Eliza, photo", size: (1961, 1876),
        [
            at(178, 196, 433, 96, "BASE"), at(198, 302, 420, 92, "COAT"), at(212, 406, 414, 36, "COFFEE DROPS"),
            at(858, 168, 580, 68, "3X3 WASHED"), at(950, 234, 484, 62, "GREEN TIP"), at(1132, 298, 295, 56, "GESHA"),
            at(297, 862, 1067, 92, "RASPBERRY, HIBISCUS, JASMINE, PILLOWY"), at(316, 986, 326, 48, "FINCA ELIZA"),
            at(327, 1038, 298, 46, "BERNIE UHE"), at(337, 1086, 398, 52, "LOJA, ECUADOR"), at(345, 1132, 262, 48, "1730 MASL"),
            at(366, 1226, 506, 48, "LIGHTLY TOASTED COFFEE"),
        ],
        [
            .coffee: "Finca Eliza", .roaster: "Base Coat Coffee", .notes: "Raspberry, Hibiscus, Jasmine, Pillowy", .country: "Ecuador",
            .region: "Loja", .producer: "Bernie Uhe", .variety: "Green Tip Gesha", .process: "3x3 Washed",
        ])

    /// The back, the same on each bag but for its weight and date: an
    /// address, and no coffee.
    static let baseCoatBack = RoasterLabel(
        "Base Coat back, photo", size: (2000, 1757),
        [
            at(660, 564, 710, 58, "Base Coat Coffee LLC"), at(778, 662, 460, 38, "Roasted and packaged at:"),
            at(848, 704, 312, 34, "1105 SE Main St.,"), at(780, 742, 460, 36, "Portland, OR, 97214, USA"),
            at(694, 820, 636, 38, "100 grams (3.52oz) of roasted coffee"), at(741, 860, 536, 36, "Roasted: 12/18/2026, THCR06"),
        ],
        [.roaster: "Base Coat Coffee", .weight: "100", .roastDate: "2026-12-18"])

    static let aloFaficho = RoasterLabel(
        "Base Coat Alo Faficho, shop", size: (1500, 992),
        [
            at(88, 135, 213, 38, "BASE"), at(86, 180, 214, 38, "COAT"), at(82, 225, 218, 17, "COFFEE DROPS"),
            at(404, 131, 294, 24, "ALO FAFICHO"), at(449, 157, 248, 24, "ZERO HOUR"), at(518, 183, 180, 24, "WASHED"),
            at(564, 209, 135, 24, "74158"), at(88, 484, 605, 30, "MULBERRY, WHITE PEACH, ORANGE FLORALS, PLUSH"),
            at(93, 537, 211, 27, "ALO SAFO SITE"), at(93, 567, 259, 27, "FAFICHO VILLAGE"), at(93, 598, 375, 32, "BENSA, SIDAMA, ETHIOPIA"),
            at(93, 635, 264, 28, "2300 - 2390 MASL"), at(98, 700, 298, 28, "LIGHTLY TOASTED COFFEE"),
        ],
        [
            .coffee: "Alo Faficho", .roaster: "Base Coat Coffee", .notes: "Mulberry, White Peach, Orange Florals, Plush",
            .country: "Ethiopia", .region: "Sidama", .producer: "Alo Safo Site", .variety: "74158", .process: "Zero Hour Washed",
        ])

    static let kimatu = RoasterLabel(
        "Base Coat Kimatu, shop", size: (1500, 992),
        [
            at(790, 187, 206, 36, "BASE"), at(790, 230, 206, 36, "COAT"), at(790, 269, 208, 17, "COFFEE DROPS"),
            at(1132, 184, 206, 24, "KIMATU AB"), at(1182, 208, 157, 22, "WASHED"), at(1125, 231, 215, 24, "SL28 SL34"),
            at(820, 498, 520, 30, "STRAWBERRY, CUCUMBER, RHUBARB, ROSE"), at(820, 542, 343, 30, "KIMATU COFFEE FACTORY"),
            at(823, 571, 314, 28, "RWAMA FARMERS CO-OP"), at(825, 600, 359, 32, "KIRINYAGA COUNTY, KENYA"), at(827, 638, 136, 24, "1700 MASL"),
            at(833, 692, 270, 26, "LIGHTLY TOASTED COFFEE"),
        ],
        [
            .coffee: "Kimatu AB", .roaster: "Base Coat Coffee", .notes: "Strawberry, Cucumber, Rhubarb, Rose", .country: "Kenya",
            .region: "Kirinyaga", .producer: "Rwama Farmers Co-Op", .variety: "SL28, SL34", .process: "Washed",
        ])
}
