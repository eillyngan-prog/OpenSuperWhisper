import Foundation

/// A voice the AI cleanup writes in: Pro for work, Personal for friends, or one the user writes,
/// such as the tone a charity asks its volunteers to use (#160). The instructions go into the
/// cleanup prompt between the general instruction and the app's own rules, so per-app formatting
/// still applies inside a style.
public struct WritingStyle: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var instructions: String

    public init(id: String = UUID().uuidString, name: String, instructions: String) {
        self.id = id
        self.name = name
        self.instructions = instructions
    }

    public static let rawID = "raw"
    public static let proID = "pro"
    public static let personalID = "personal"
    public static let cantoneseWrittenID = "cantoneseWritten"
    public static let cantoneseSpokenID = "cantoneseSpoken"

    /// No instructions of its own: the cleanup does what the general instruction says, exactly as
    /// before styles existed, which is why it is the default.
    public static let raw = WritingStyle(id: rawID, name: "Raw", instructions: "")

    public static let pro = WritingStyle(id: proID, name: "Pro", instructions: """
        Style: professional. Write complete sentences with careful punctuation and \
        capitalization. Drop slang, filler words and repetitions, and prefer the precise word. \
        Keep the speaker's meaning and every fact, name and number exactly as said.
        """)

    /// Apple's model reads any "like a friend" wording as a text message and drops capitals and
    /// punctuation; the sentence asking to keep them helps the 7B model and costs nothing.
    public static let personal = WritingStyle(id: personalID, name: "Personal", instructions: """
        Style: personal, the way a friend would write a message: warm and relaxed, with \
        contractions and short sentences. Remove hesitations such as "um" and "uh". Sentences \
        still start with a capital letter and end with punctuation. Keep the speaker's meaning \
        and every fact, name and number exactly as said.
        """)

    /// Spoken Cantonese turned into the written Chinese a Hong Kong reader expects, in
    /// Traditional characters: 咗 becomes 了, 喺 becomes 在, 嘅 becomes 的, 咩 becomes 什麼,
    /// 點解 becomes 為什麼. The conversion is mostly one character for one, so the text comes
    /// out about the same length it went in — the length guard's 0.3x floor does not trip on
    /// it (see `WritingStyleTests.testCantoneseWrittenConversionPassesTheLengthGuard`).
    /// English words, names and code identifiers stay exactly as said, because they are the
    /// words the speaker chose.
    public static let cantoneseWritten = WritingStyle(id: cantoneseWrittenID, name: "Cantonese Written", instructions: """
        Style: written Traditional Chinese. Convert spoken Cantonese into the written Chinese \
        a Hong Kong reader expects: 咗 becomes 了, 喺 becomes 在, 嘅 becomes 的, 咩 becomes 什麼, \
        點解 becomes 為什麼, 尋日 becomes 昨天, 聽日 becomes 明天, 宜家 becomes 現在, and other \
        spoken forms become their written equivalents. Write in Traditional Chinese characters. \
        Keep English words, names, code identifiers and numbers exactly as said, and keep the \
        speaker's meaning and every fact exactly as said. Drop filler words such as 呃 and 嗯.
        """)

    /// The same Cantonese, kept as spoken: 咗 stays 咗, 喺 stays 喺, 嘅 stays 嘅. For chat
    /// messages, where the spoken form is the point. Pairs with `cantoneseWritten`: the two
    /// styles are the two halves of the "convert, or keep it as spoken" choice.
    public static let cantoneseSpoken = WritingStyle(id: cantoneseSpokenID, name: "Cantonese Spoken", instructions: """
        Style: spoken Cantonese, kept as spoken. Keep the Cantonese exactly as the speaker said \
        it — 咗 stays 咗, 喺 stays 喺, 嘅 stays 嘅, 咩 stays 咩 — in Traditional Chinese \
        characters. Fix punctuation and obvious mis-recognitions, and keep English words, names, \
        code identifiers and numbers exactly as said. Keep the speaker's meaning and every fact \
        exactly as said.
        """)

    public static let builtIns = [raw, pro, personal, cantoneseWritten, cantoneseSpoken]

    public var isBuiltIn: Bool { Self.builtIns.contains { $0.id == id } }

    /// The style after `id` in the order the Style page shows them, back to the first after the
    /// last, for the shortcut that steps through them.
    public static func next(after id: String?, custom: [WritingStyle]) -> WritingStyle {
        let all = builtIns + custom
        guard let index = all.firstIndex(where: { $0.id == id }) else { return all[0] }
        return all[(index + 1) % all.count]
    }

    /// The style `id` names among the built-ins and `custom`, Raw when it names none, such as a
    /// custom style deleted while an app rule still pointed at it.
    public static func resolve(_ id: String?, custom: [WritingStyle]) -> WritingStyle {
        (builtIns + custom).first { $0.id == id } ?? raw
    }
}
