import XCTest

@testable import OpenSuperWhisperCore

/// Cantonese-first (Task 1): Chinese resolves to Cantonese (`"yue"`) when the preference is
/// on, SenseVoice is told the language instead of always auto-detecting, and Cantonese counts
/// as an Asian language for autocorrect. These are pure mappings, so they are pinned directly
/// rather than only through a dictation.
final class CantoneseFirstTests: CoreTestCase {

    // MARK: - The zh -> yue mapping

    func testChineseMapsToCantoneseWhenCantoneseFirstIsOn() {
        XCTAssertEqual(LanguageUtil.applyingCantoneseFirst(to: "zh", enabled: true), "yue")
    }

    func testChineseStaysChineseWhenCantoneseFirstIsOff() {
        XCTAssertEqual(LanguageUtil.applyingCantoneseFirst(to: "zh", enabled: false), "zh")
    }

    /// Only `"zh"` maps. Auto-detect still means auto-detect, and a language already chosen
    /// as Cantonese is left alone.
    func testOnlyChineseMaps() {
        for code in ["auto", "en", "ja", "ko", "yue", "fr"] {
            XCTAssertEqual(LanguageUtil.applyingCantoneseFirst(to: code, enabled: true), code,
                           "\(code) must pass through unchanged")
        }
    }

    // MARK: - The picker name

    func testCantoneseHasADisplayName() {
        XCTAssertEqual(LanguageUtil.displayName(for: "yue"), "Cantonese")
        XCTAssertEqual(LanguageUtil.languageNames["yue"], "Cantonese")
    }

    // MARK: - Asian-language treatment

    /// Without this, Cantonese loses the Asian autocorrect (`isAsianLanguage` gates it) and
    /// the UI gates that treat `yue` as non-Asian.
    func testCantoneseCountsAsAnAsianLanguage() {
        XCTAssertTrue(TranscriptionSettings.asianLanguages.contains("yue"))
        var settings = Fixtures.pinnedSettings()
        settings.selectedLanguage = "yue"
        XCTAssertTrue(settings.isAsianLanguage)
        XCTAssertTrue(settings.shouldApplyAsianAutocorrect)
    }

    func testMandarinStillCountsAsAnAsianLanguage() {
        var settings = Fixtures.pinnedSettings()
        settings.selectedLanguage = "zh"
        XCTAssertTrue(settings.isAsianLanguage)
    }

#if os(macOS) && arch(arm64)
    // MARK: - SenseVoice language

    func testSenseVoiceLanguageMapping() {
        XCTAssertEqual(SenseVoiceEngine.senseVoiceLanguage(for: "auto"), "")
        XCTAssertEqual(SenseVoiceEngine.senseVoiceLanguage(for: "yue"), "yue")
        XCTAssertEqual(SenseVoiceEngine.senseVoiceLanguage(for: "zh"), "zh")
        XCTAssertEqual(SenseVoiceEngine.senseVoiceLanguage(for: "en"), "en")
        XCTAssertEqual(SenseVoiceEngine.senseVoiceLanguage(for: "ja"), "ja")
        XCTAssertEqual(SenseVoiceEngine.senseVoiceLanguage(for: "ko"), "ko")
    }

    /// SenseVoice only knows five languages; anything else must fall back to auto-detect
    /// rather than handing sherpa a value it cannot use.
    func testSenseVoiceFallsBackToAutoDetectForOtherLanguages() {
        for code in ["fr", "de", "keyboard", ""] {
            XCTAssertEqual(SenseVoiceEngine.senseVoiceLanguage(for: code), "",
                           "\(code) must fall back to auto-detect")
        }
    }
#endif
}
