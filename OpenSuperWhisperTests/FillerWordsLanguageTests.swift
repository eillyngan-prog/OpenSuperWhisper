import XCTest
@testable import OpenSuperWhisper

/// The filler list follows the dictation's language: "um" is a hesitation in English and a
/// word in German ("um 10 Uhr"), so one English list for everything ate real words (#338).
final class FillerWordsLanguageTests: XCTestCase {

    private var scratch: ScratchPreferences!

    override func setUp() {
        scratch = ScratchPreferences()
        AppPreferences.shared.removeFillerWords = true
    }

    override func tearDown() {
        scratch.restore()
    }

    private func cleaned(_ text: String, _ language: String?) -> String {
        AppPreferences.shared.cleanTranscription(text, language: language)
    }

    func testGermanKeepsUm() {
        let text = "Ich habe morgen um 10 Uhr einen Termin beim Finanzamt."
        XCTAssertEqual(cleaned(text, "de"), text)
        XCTAssertEqual(cleaned("Er kommt, um zu helfen.", "de"), "Er kommt, um zu helfen.")
    }

    func testGermanRemovesItsHesitations() {
        XCTAssertEqual(cleaned("Ich äh glaube, ähm, das stimmt.", "de"), "Ich glaube, das stimmt.")
        XCTAssertEqual(cleaned("Ähm ja", "de"), "ja")
    }

    func testBoundaryHandlesNonASCIILetters() {
        XCTAssertEqual(cleaned("Das ist ähmlich wie vorher.", "de"), "Das ist ähmlich wie vorher.")
        XCTAssertEqual(cleaned("Eine Mähne", "de"), "Eine Mähne")
    }

    func testFrenchRemovesEuhAndKeepsUm() {
        XCTAssertEqual(cleaned("Je euh pense que um reste.", "fr"), "Je pense que um reste.")
    }

    // MARK: - Cantonese (Task 3)

    /// The yue list is 呃 and 嗯 only, and it follows the declared language: a Cantonese
    /// dictation loses its leading filler, a trailing one, and nothing else.
    func testCantoneseRemovesLeadingAndTrailingFillers() {
        XCTAssertEqual(cleaned("呃 我尋日去咗超市", "yue"), "我尋日去咗超市")
        XCTAssertEqual(cleaned("我尋日去咗超市 嗯", "yue"), "我尋日去咗超市")
        XCTAssertEqual(cleaned("嗯 呃 我尋日去咗超市", "yue"), "我尋日去咗超市")
    }

    /// The list is language-gated: the same words in another language's dictation are
    /// left alone (the unknown-language fallback only removes hums).
    func testCantoneseFillersAreNotRemovedForOtherLanguages() {
        XCTAssertEqual(cleaned("呃 我尋日去咗超市", "en"), "呃 我尋日去咗超市")
        XCTAssertEqual(cleaned("呃 我尋日去咗超市", "xx"), "呃 我尋日去咗超市")
    }

    /// Known limit, pinned so a future fix knows this test to update: the pattern wraps
    /// the words in `\b`, and ICU reports no word boundary between two Han ideographs,
    /// so a filler wedged between two Cantonese words is not removed.
    func testCantoneseFillerBetweenTwoWordsIsNotRemoved() {
        XCTAssertEqual(cleaned("我呃尋日去咗超市", "yue"), "我呃尋日去咗超市")
    }

    /// Same limit, other side: after a leading filler, a full-width comma is not the
    /// ASCII comma the pattern eats, so it stays behind.
    func testCantoneseFillerBeforeAFullWidthCommaLeavesTheComma() {
        XCTAssertEqual(cleaned("呃，我尋日去咗超市", "yue"), "，我尋日去咗超市")
    }

    func testYuePatternIsItsOwnList() {
        let stock = AppPreferences.defaultFillerPattern
        let pattern = AppPreferences.fillerPattern(forLanguage: "yue", customPattern: stock)
        XCTAssertTrue(pattern.contains("呃|嗯"))
        XCTAssertFalse(pattern.contains("um"))
    }

    func testEnglishListIsUnchanged() {
        XCTAssertEqual(cleaned("So um I uh think, er, yes", "en"), "So I think, yes")
        XCTAssertEqual(cleaned("So um I think", "en-US"), "So I think")
    }

    func testUnknownLanguageRemovesOnlyHums() {
        XCTAssertEqual(cleaned("um hmm uh mm ok", "xx"), "um uh ok")
        XCTAssertEqual(cleaned("um hmm uh ok", nil).contains("hmm"), false)
    }

    func testCustomPatternAppliesToEveryLanguage() {
        AppPreferences.shared.fillerWordsPattern = "\\b(um)\\b\\s*"
        XCTAssertEqual(cleaned("um zehn Uhr", "de"), "zehn Uhr")
        XCTAssertEqual(cleaned("so um ok", "fr"), "so ok")
    }

    func testPatternChoiceIsPure() {
        let stock = AppPreferences.defaultFillerPattern
        XCTAssertEqual(AppPreferences.fillerPattern(forLanguage: "en", customPattern: stock), stock)
        XCTAssertEqual(AppPreferences.fillerPattern(forLanguage: "de", customPattern: "x"), "x")
        XCTAssertFalse(AppPreferences.fillerPattern(forLanguage: "de", customPattern: stock).contains("um"))
        XCTAssertFalse(AppPreferences.fillerPattern(forLanguage: nil, customPattern: stock).contains("um"))
    }

    func testAutoDetectsLanguageFromText() {
        let german = "Ich habe morgen um 10 Uhr einen Termin beim Finanzamt."
        XCTAssertEqual(AppPreferences.fillerLanguage(declared: "auto", text: german), "de")
        XCTAssertEqual(cleaned(german, "auto"), german)
        XCTAssertEqual(AppPreferences.fillerLanguage(declared: nil, text: german), "de")
    }

    func testDeclaredLanguageWinsOverDetection() {
        XCTAssertEqual(AppPreferences.fillerLanguage(declared: "fr", text: "Ich habe einen Termin."), "fr")
    }

    func testUndetectableTextFallsBackToUnknown() {
        XCTAssertNil(AppPreferences.fillerLanguage(declared: "auto", text: ""))
        XCTAssertNil(AppPreferences.fillerLanguage(declared: KeyboardLanguage.selectionCode, text: "12 34"))
    }
}
