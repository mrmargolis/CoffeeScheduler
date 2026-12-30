import Foundation

/// The names of a coffee's origin as labels print them, for picking them
/// out of a label's text. Each is how the app writes it, then any other
/// ways it's spelled, folded (lowercased, without accents).
extension BagLabel {
    typealias Name = (name: String, spellings: [String])

    static var countries: [Name] {
        [
            ("Ethiopia", ["ethiopie"]), ("Kenya", []), ("Colombia", ["colombie"]), ("Ecuador", ["equateur"]), ("Peru", ["perou"]),
            ("Bolivia", ["bolivie"]),
            ("Brazil", ["brasil", "bresil"]), ("Burundi", []), ("Rwanda", []), ("Uganda", ["ouganda"]), ("Tanzania", ["tanzanie"]),
            ("DR Congo", ["dr congo", "drc", "democratic republic of congo", "democratic republic of the congo", "congo"]),
            ("Yemen", []), ("Panama", []), ("Costa Rica", []), ("Guatemala", []), ("Honduras", []), ("Nicaragua", []),
            ("El Salvador", []), ("Mexico", ["mexique"]), ("Jamaica", []), ("Hawaii", []), ("Puerto Rico", []),
            ("Dominican Republic", []), ("Cuba", []), ("Haiti", []), ("Venezuela", []), ("Indonesia", ["indonesie"]),
            ("Timor-Leste", ["timor leste", "east timor"]), ("Papua New Guinea", ["png"]), ("India", []), ("China", []),
            ("Vietnam", []), ("Thailand", []), ("Laos", []), ("Myanmar", []), ("Philippines", []), ("Taiwan", []),
            ("Nepal", []), ("Malawi", []), ("Zambia", []), ("Zimbabwe", []), ("Cameroon", []),
        ]
    }

    static var regions: [Name] {
        [
            // Colombia
            ("Huila", []), ("Valle del Cauca", []), ("Cauca", []), ("Nariño", []), ("Tolima", []), ("Antioquia", []), ("Quindío", []),
            ("Santander", []), ("Risaralda", []), ("Caldas", []),
            // Ethiopia
            ("Sidama", ["sidamo"]), ("Yirgacheffe", ["yirgachefe"]), ("Guji", []), ("Jimma", []), ("Limu", []),
            ("Harrar", ["harar"]), ("Bensa", []), ("Gedeb", []), ("Kochere", []), ("Kaffa", []),
            // Kenya
            ("Nyeri", []), ("Kirinyaga", []), ("Embu", []), ("Murang'a", ["muranga"]), ("Kiambu", []), ("Meru", []),
            // Ecuador, Peru, Bolivia
            ("Pichincha", []), ("Loja", []), ("Zamora-Chinchipe", []), ("Zamora", []), ("Imbabura", []), ("Cajamarca", []), ("Cusco", []),
            ("Puno", []), ("Amazonas", []), ("Junín", []), ("San Martín", []), ("Caranavi", []),
            // Central America and Mexico
            ("Boquete", []), ("Chiriquí", []), ("Volcán Atitlán", []), ("Volcán", []), ("Antigua", []), ("Huehuetenango", []),
            ("Acatenango", []), ("Atitlán", []), ("Cobán", []), ("Tarrazú", []), ("West Valley", []),
            ("Central Valley", []), ("Naranjo", []), ("Santa Barbara", []), ("Marcala", []), ("Copán", []),
            ("Ocotepeque", []), ("La Paz", []), ("Intibucá", []), ("Comayagua", []), ("Jinotega", []),
            ("Nueva Segovia", []), ("Matagalpa", []), ("Chalatenango", []), ("Usulután", []), ("Santa Ana", []), ("Apaneca", []),
            ("Oaxaca", []), ("Chiapas", []), ("Veracruz", []),
            // Brazil
            ("Minas Gerais", []), ("Cerrado", []), ("Mogiana", []), ("Sul de Minas", []), ("Mantiqueira", []),
            // Burundi, Rwanda, Uganda, Tanzania
            ("Kayanza", []), ("Ngozi", []), ("Muramvya", []), ("Nyamasheke", []), ("Rulindo", []), ("Huye", []),
            ("Nyamagabe", []), ("Gakenke", []), ("Mount Elgon", []), ("Bugisu", []), ("Mbeya", []),
            ("Kilimanjaro", []),
            // Asia and the Pacific
            ("Aceh", []), ("Gayo", []), ("Kerinci", []), ("Toraja", []), ("Sumatra", []), ("Sulawesi", []),
            ("Yunnan", []), ("Kona", []),
        ]
    }

    static var varieties: [Name] {
        [
            ("Gesha", ["geisha"]), ("Green Tip Gesha", ["green tip geisha"]), ("Sudan Rume", ["rume sudan"]),
            ("Ombligon", []), ("Pache", []), ("Marageisha", ["maragesha"]), ("Pink Bourbon", ["bourbon rose"]), ("Red Bourbon", []),
            ("Yellow Bourbon", []),
            ("Bourbon Aji", ["aji"]),
            ("Bourbon", []), ("Typica", []), ("Typica Mejorado", []), ("Blue Mountain", []),
            ("Caturra", []), ("Red Caturra", []), ("Yellow Caturra", []), ("Catuai", []), ("Red Catuai", []), ("Yellow Catuai", []), ("Pacas", []),
            ("Pacamara", []), ("Maragogype", ["maragogipe"]), ("Mundo Novo", []), ("Villa Sarchi", []), ("Castillo", []),
            ("Catimor", []), ("Sarchimor", []), ("Tabi", []), ("Sidra", []), ("Mejorado", []), ("Wush Wush", []),
            ("Chiroso", []), ("Laurina", []), ("Eugenioides", []), ("Parainema", []), ("Lempira", []),
            ("Marsellesa", []), ("Obata", []), ("Java", []), ("Maracaturra", []), ("Bernardina", []), ("SL28", ["sl 28", "sl-28"]),
            ("SL34", ["sl 34", "sl-34"]), ("Ruiru 11", ["ruiru-11"]), ("Batian", []), ("K7", []), ("Landrace", []),
            ("Heirloom", []), ("74110", []), ("74112", []), ("74158", []), ("JARC", []), ("Kurume", []),
            ("Dega", []), ("Wolisho", []), ("Tena Biru", []), ("Welicho", []), ("Papayo", []), ("Yemenia", []),
        ]
    }

    /// Words that make a process on their own: "Washed", "Natural".
    static var processWords: Set<String> {
        [
            "washed", "natural", "honey", "anaerobic", "carbonic", "hulled", "pulped", "ferment", "fermented", "fermentation", "maceration",
            "inoculated", "shock",
        ]
    }

    /// Words that qualify a process: "White Honey", "Double Anaerobic".
    static var processQualifiers: Set<String> {
        [
            "semi", "fully", "double", "triple", "thermal", "black", "red", "yellow", "white", "golden", "wet",
            "dry", "sun", "dried", "extended", "aerobic", "lactic", "yeast", "infused", "cold", "slow",
            "experimental", "traditional", "traditionally",
        ]
    }
}
