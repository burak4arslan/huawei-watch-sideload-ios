import XCTest
@testable import HuaSideloadParsing

// L("English", "Turkish") with the Spanish and Catalan tables (Translations.swift)
final class LocalizationTests: XCTestCase {
    private var saved: String?

    override func setUp() {
        saved = UserDefaults.standard.string(forKey: AppLanguage.storageKey)
    }

    override func tearDown() {
        if let saved {
            UserDefaults.standard.set(saved, forKey: AppLanguage.storageKey)
        } else {
            UserDefaults.standard.removeObject(forKey: AppLanguage.storageKey)
        }
    }

    private func use(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: AppLanguage.storageKey)
    }

    func testEnglishAndTurkishUnchanged() {
        let n = 42
        use(.english)
        XCTAssertEqual(L("Pair", "Eşleştir"), "Pair")
        XCTAssertEqual(L("installing \(n)%", "yükleniyor %\(n)"), "installing 42%")
        use(.turkish)
        XCTAssertEqual(L("Pair", "Eşleştir"), "Eşleştir")
        XCTAssertEqual(L("installing \(n)%", "yükleniyor %\(n)"), "yükleniyor %42")
    }

    func testInterpolatedValuesAreKept() {
        let n = 42
        let route = "Speaker"
        use(.spanish)
        XCTAssertEqual(L("installing \(n)%", ""), "instalando 42%")
        XCTAssertEqual(L("The watch speaker is on (\(route))", ""), "El altavoz del reloj está activado (Speaker)")
        use(.catalan)
        XCTAssertEqual(L("installing \(n)%", ""), "instal·lant 42%")
        XCTAssertEqual(L("Pair", ""), "Vincular")
    }

    func testFormatSpecifiersStayForStringFormat() {
        use(.spanish)
        let text = L("Bad magic byte: 0x%02X (expected 0x5A)", "")
        XCTAssertEqual(String(format: text, 0x12), "Byte mágico incorrecto: 0x12 (se esperaba 0x5A)")
    }

    func testMissingTextFallsBackToEnglish() {
        let n = 7
        use(.catalan)
        XCTAssertEqual(L("A text nobody translated \(n)", "x"), "A text nobody translated 7")
        let variable = "Not in the table"
        XCTAssertEqual(L(LocalizedText(stringLiteral: variable), "x"), "Not in the table")
    }

    func testPositionalPlaceholders() {
        let text = LocalizedText(stringInterpolation: {
            var i = LocalizedText.Interpolation(literalCapacity: 0, interpolationCount: 2)
            i.appendInterpolation("a")
            i.appendLiteral(" → ")
            i.appendInterpolation("b")
            return i
        }())
        XCTAssertEqual(text.translated(["%@ → %@": "%2$@ ← %1$@"]), "b ← a")
    }

    func testPlaceholdersMatchEnglish() {
        let spec = try! NSRegularExpression(pattern: "%(?:\\d+\\$)?[-0-9]*[@dXx]")
        func specifiers(_ s: String) -> [String] {
            spec.matches(in: s, range: NSRange(s.startIndex..., in: s)).map { (s as NSString).substring(with: $0.range) }.sorted()
        }
        for (name, table) in [("spanish", Translations.spanish), ("catalan", Translations.catalan), ("german", Translations.german),
                              ("french", Translations.french), ("portuguese", Translations.portuguese),
                              ("russian", Translations.russian), ("chineseSimplified", Translations.chineseSimplified)] {
            for (english, translated) in table {
                XCTAssertEqual(specifiers(english), specifiers(translated), "\(name): \(english)")
            }
        }
    }

    // The log is English in every language, also for pieces built before the log line (labels, errors)
    func testLogLinesComeOutInEnglish() {
        use(.german)
        let n = 3
        XCTAssertEqual(AppLanguage.inEnglish { L("installing \(n)%", "") }, "installing 3%")
        let label = L("2/4 Security negotiation", "2/4 Güvenlik müzakeresi")
        XCTAssertEqual(label, "2/4 Sicherheitsaushandlung")
        XCTAssertEqual(AppLanguage.inEnglish { L("Sent to the watch: \"\(label)\"", "") },
                       "Sent to the watch: \"2/4 Security negotiation\"")
        use(.turkish)
        let step = L("Setup status", "Kurulum durumu")
        XCTAssertEqual(AppLanguage.inEnglish { "\(step) " + L(" (no answer)", " (cevapsız)") }, "Setup status  (no answer)")
        XCTAssertEqual(L("Pair", "Eşleştir"), "Eşleştir")
    }
}
