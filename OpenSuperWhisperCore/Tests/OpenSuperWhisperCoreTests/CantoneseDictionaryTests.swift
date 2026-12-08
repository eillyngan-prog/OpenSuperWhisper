import XCTest
@testable import OpenSuperWhisperCore

/// The Cantonese starter set and scenario presets (Task 3): the seeded vocabulary is
/// what the plan lists, and the new presets exist exactly once each.
final class CantoneseDictionaryTests: CoreTestCase {

    // MARK: - Starter dictionary

    func testStarterEntriesAreThePlanList() {
        let originals = CustomDictionary.cantoneseStarterEntries.map(\.original)
        XCTAssertEqual(originals, [
            "GitHub", "VS Code", "MacBook", "iPhone", "WhatsApp", "Muse", "Claude", "Cursor",
            "eillyngan", "PR", "repo", "deadline", "check-in", "standup", "TypeScript", "SwiftUI",
        ])
    }

    func testStarterEntriesAreIdentityWordsThatBoostRecognition() {
        for entry in CustomDictionary.cantoneseStarterEntries {
            XCTAssertFalse(entry.original.isEmpty, "empty original")
            XCTAssertFalse(entry.replacement.isEmpty, "empty replacement")
            XCTAssertTrue(entry.boostsRecognition, "\(entry.original) should steer recognition")
            XCTAssertFalse(entry.isRegex, "\(entry.original) must be a literal rule")
        }
        let originals = CustomDictionary.cantoneseStarterEntries.map { $0.original.lowercased() }
        XCTAssertEqual(originals.count, Set(originals).count, "duplicate starter entry")
    }

    func testStarterAlternatesAreTheCommonMisHearings() {
        func entry(_ original: String) -> CustomDictionaryEntry {
            CustomDictionary.cantoneseStarterEntries.first { $0.original == original }!
        }
        XCTAssertEqual(entry("GitHub").alternates, ["git hub", "get hub"])
        XCTAssertEqual(entry("VS Code").alternates, ["vs code", "v s code"])
        XCTAssertEqual(entry("check-in").alternates, ["check in"])
        XCTAssertEqual(entry("standup").alternates, ["stand up"])
        XCTAssertEqual(entry("TypeScript").alternates, ["type script"])
        XCTAssertEqual(entry("Muse").alternates, [])
    }

    /// The starter words actually fix what they are for, inside Cantonese text: the
    /// CJK-aware boundary (not `\b`) is what makes this pass.
    func testStarterEntriesApplyInsideCantoneseText() {
        let entries = CustomDictionary.cantoneseStarterEntries
        XCTAssertEqual(CustomDictionary.apply("我用git hub開咗個PR", entries: entries),
                       "我用GitHub開咗個PR")
        XCTAssertEqual(CustomDictionary.apply("用vs code寫野", entries: entries),
                       "用VS Code寫野")
        XCTAssertEqual(CustomDictionary.apply("聽日stand up講deadline", entries: entries),
                       "聽日standup講deadline")
    }

    // MARK: - Scenario presets

    func testDefaultPresetsHaveNoDuplicateBundleIdentifier() {
        let ids = AppContextProfile.defaultPresets.map { $0.bundleIdentifier.lowercased() }
        XCTAssertEqual(ids.count, Set(ids).count, "two profiles for one app")
    }

    func testCodingPresetsExistOnceEachWithTheRightBundleIdentifiers() {
        let presets = AppContextProfile.defaultPresets
        let vsCode = presets.filter { $0.bundleIdentifier == "com.microsoft.VSCode" }
        let cursor = presets.filter { $0.bundleIdentifier == "com.todesktop.230313mzl4w4u92" }
        XCTAssertEqual(vsCode.count, 1)
        XCTAssertEqual(cursor.count, 1)
        XCTAssertEqual(vsCode.first?.appName, "VS Code")
        XCTAssertEqual(cursor.first?.appName, "Cursor")
        // Appended at the end, after the presets that shipped before them.
        XCTAssertEqual(presets.last?.bundleIdentifier, "com.todesktop.230313mzl4w4u92")
        XCTAssertEqual(presets[presets.count - 2].bundleIdentifier, "com.microsoft.VSCode")
    }

    func testCodingPresetKeepsIdentifiersExactAndOutputsOnlyTheInstruction() {
        let instructions = AppContextProfile.vsCodePreset.instructions
        XCTAssertTrue(instructions.contains("Keep code identifiers, file paths, symbol names"))
        XCTAssertTrue(instructions.contains("Output only the instruction"))
        XCTAssertTrue(instructions.contains("no answering the question"))
        XCTAssertEqual(AppContextProfile.cursorPreset.instructions, instructions,
                       "VS Code and Cursor share one coding-prompt preset")
    }

    func testWhatsAppPresetKeepsSpokenCantoneseAsSpoken() {
        let whatsApp = AppContextProfile.defaultPresets
            .filter { $0.bundleIdentifier == "net.whatsapp.WhatsApp" }
        XCTAssertEqual(whatsApp.count, 1, "one profile per app, never two")
        let instructions = whatsApp.first!.instructions
        XCTAssertTrue(instructions.contains("Keep the Cantonese exactly as spoken"))
        XCTAssertTrue(instructions.contains("咗 stays 咗"))
        XCTAssertTrue(instructions.contains("Traditional Chinese characters"))
    }

    func testMailAndOutlookPresetsConvertToWrittenChinese() {
        for preset in [AppContextProfile.mailPreset, AppContextProfile.outlookPreset] {
            XCTAssertTrue(preset.instructions.contains("Convert the Cantonese to written Traditional Chinese"))
            XCTAssertTrue(preset.instructions.contains("咗 becomes 了"))
            XCTAssertTrue(preset.instructions.contains("keep English words, names and technical terms exactly as said"))
        }
    }

    /// Messages keeps the language-neutral chat rules; only WhatsApp got the Cantonese
    /// clause, so the two chat apps do not share one wording any more.
    func testMessagesPresetStaysLanguageNeutral() {
        XCTAssertFalse(AppContextProfile.messagesPreset.instructions.contains("Cantonese"))
        XCTAssertNotEqual(AppContextProfile.messagesPreset.instructions,
                          AppContextProfile.whatsAppPreset.instructions)
    }
}
