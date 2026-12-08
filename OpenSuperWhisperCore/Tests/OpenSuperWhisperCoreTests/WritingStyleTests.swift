import XCTest
@testable import OpenSuperWhisperCore

/// Writing styles in the cleanup prompt (#160): where a style's instructions go, when they are
/// left out, and which ones the echo guard knows as the app's own text.
final class WritingStyleTests: CoreTestCase {

    private let mail = AppContextProfile(bundleIdentifier: "com.apple.mail", appName: "Mail",
                                         instructions: "Mail rules.")

    private func prompt(general: Bool = true, style: String, profile: AppContextProfile? = nil) -> String? {
        LLMPostProcessor.assembleSystemPrompt(generalCleanup: general, generalPrompt: "Opening.",
                                              profile: profile, closingPrompt: "Closing.", style: style)
    }

    func testRawAddsNothing() {
        XCTAssertEqual(prompt(style: WritingStyle.raw.instructions), prompt(style: ""))
    }

    /// The style adjusts the general instruction, the app rules then the guardrail come after it.
    func testAStyleSitsBetweenTheOpeningAndTheAppRules() throws {
        let system = try XCTUnwrap(prompt(style: WritingStyle.pro.instructions, profile: mail))
        let opening = try XCTUnwrap(system.range(of: "Opening.")).lowerBound
        let style = try XCTUnwrap(system.range(of: WritingStyle.pro.instructions)).lowerBound
        let rules = try XCTUnwrap(system.range(of: "Mail rules.")).lowerBound
        let closing = try XCTUnwrap(system.range(of: "Closing.")).lowerBound
        XCTAssertLessThan(opening, style)
        XCTAssertLessThan(style, rules)
        XCTAssertLessThan(rules, closing)
    }

    /// A style is a way of cleaning up: with general cleanup off, app formatting alone runs and
    /// the style stays out.
    func testNoStyleWithoutGeneralCleanup() throws {
        let system = try XCTUnwrap(prompt(general: false, style: WritingStyle.pro.instructions, profile: mail))
        XCTAssertFalse(system.contains(WritingStyle.pro.instructions))
    }

    func testBuiltInStylesCountAsShippedTextAndCustomOnesDoNot() {
        func shipped(_ style: String) -> String {
            LLMPostProcessor.shippedInstructions(
                generalCleanup: true, generalPrompt: "", profile: nil, closingPrompt: "",
                translating: false, translationPrompt: "", style: style)
        }
        XCTAssertTrue(shipped(WritingStyle.personal.instructions).contains(WritingStyle.personal.instructions))
        XCTAssertFalse(shipped("Warm and encouraging.").contains("Warm and encouraging."))
    }

    /// The two Cantonese styles are built-ins, so they sit in the prompt like Pro and count
    /// as shipped text for the echo guard.
    func testCantoneseStylesAssembleIntoThePrompt() throws {
        let written = try XCTUnwrap(prompt(style: WritingStyle.cantoneseWritten.instructions, profile: mail))
        XCTAssertTrue(written.contains(WritingStyle.cantoneseWritten.instructions))
        XCTAssertTrue(written.contains("Traditional Chinese"))
        let spoken = try XCTUnwrap(prompt(style: WritingStyle.cantoneseSpoken.instructions, profile: mail))
        XCTAssertTrue(spoken.contains(WritingStyle.cantoneseSpoken.instructions))
        XCTAssertTrue(spoken.contains("exactly as the speaker said"))
    }

    func testCantoneseStylesCountAsShippedText() {
        func shipped(_ style: String) -> String {
            LLMPostProcessor.shippedInstructions(
                generalCleanup: true, generalPrompt: "", profile: nil, closingPrompt: "",
                translating: false, translationPrompt: "", style: style)
        }
        XCTAssertTrue(shipped(WritingStyle.cantoneseWritten.instructions)
            .contains(WritingStyle.cantoneseWritten.instructions))
        XCTAssertTrue(shipped(WritingStyle.cantoneseSpoken.instructions)
            .contains(WritingStyle.cantoneseSpoken.instructions))
    }

    func testNextStepsThroughTheCantoneseStylesToo() {
        XCTAssertEqual(WritingStyle.next(after: WritingStyle.personalID, custom: []), .cantoneseWritten)
        XCTAssertEqual(WritingStyle.next(after: WritingStyle.cantoneseWrittenID, custom: []), .cantoneseSpoken)
        XCTAssertEqual(WritingStyle.next(after: WritingStyle.cantoneseSpokenID, custom: []), .raw)
        XCTAssertEqual(WritingStyle.resolve(WritingStyle.cantoneseWrittenID, custom: []), .cantoneseWritten)
        XCTAssertEqual(WritingStyle.resolve(WritingStyle.cantoneseSpokenID, custom: []), .cantoneseSpoken)
    }

    /// The length guard, confirmed rather than changed: spoken-to-written conversion is
    /// mostly one character for one (咗 → 了, 喺 → 在, 嘅 → 的), so a realistic dictation
    /// comes out at 0.8x–1.0x, far above the 0.3x floor the small built-in model enforces.
    /// A filler-heavy dictation shrinks further and still clears it. (Each input here is
    /// over 20 characters, so the guard actually runs instead of skipping short inputs.)
    func testCantoneseWrittenConversionPassesTheLengthGuard() {
        let pairs = [
            ("我尋日去咗超市買咗啲嘢食，之後返屋企煮飯食", "我昨天去了超市買了些食物，之後回家煮飯吃"),
            ("呃，我尋日去咗超市買咗啲嘢食，嗯，之後返屋企煮飯",
             "我昨天去了超市買了些食物，之後回家煮飯"),
            ("點解你唔去？我想知邊度有得買，聽日我哋一齊去啦",
             "為什麼你不去？我想知道哪裡有得買，明天我們一起去吧"),
        ]
        for (input, output) in pairs {
            XCTAssertTrue(input.count >= 20, "test input too short to exercise the guard")
            XCTAssertTrue(LLMPostProcessor.passesLengthGuard(input: input, output: output),
                          "guard rejected \(input) -> \(output)")
        }
    }

    /// The order changed when the two Cantonese styles joined the built-ins: after Personal
    /// comes Cantonese Written, then Cantonese Spoken, then any custom styles, then back to Raw.
    func testNextStepsThroughEveryStyleAndWrapsAround() {
        let charity = WritingStyle(id: "c1", name: "Charity", instructions: "Warm.")
        XCTAssertEqual(WritingStyle.next(after: WritingStyle.rawID, custom: [charity]), .pro)
        XCTAssertEqual(WritingStyle.next(after: WritingStyle.personalID, custom: [charity]), .cantoneseWritten)
        XCTAssertEqual(WritingStyle.next(after: WritingStyle.cantoneseSpokenID, custom: [charity]), charity)
        XCTAssertEqual(WritingStyle.next(after: "c1", custom: [charity]), .raw)
        XCTAssertEqual(WritingStyle.next(after: "deleted", custom: []), .raw)
    }

    func testAnUnknownStyleFallsBackToRaw() {
        let charity = WritingStyle(id: "c1", name: "Charity", instructions: "Warm.")
        XCTAssertEqual(WritingStyle.resolve("c1", custom: [charity]), charity)
        XCTAssertEqual(WritingStyle.resolve("deleted", custom: [charity]), .raw)
        XCTAssertEqual(WritingStyle.resolve(nil, custom: []), .raw)
    }
}
