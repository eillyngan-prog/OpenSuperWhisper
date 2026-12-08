import XCTest
@testable import OpenSuperWhisperCore

/// The deterministic Simplified → Traditional converter (Task 2): the common pairs, the
/// ambiguous words where the word decides the form, and the characters it deliberately
/// leaves alone. Plus where it sits in the pipeline — before the dictionary rewrite — and
/// when it runs at all.
final class TraditionalChineseConverterTests: CoreTestCase {

    // MARK: - Single characters

    func testCommonPairsConvert() {
        XCTAssertEqual(TraditionalChineseConverter.convert("说"), "說")
        XCTAssertEqual(TraditionalChineseConverter.convert("国"), "國")
        XCTAssertEqual(TraditionalChineseConverter.convert("会"), "會")
        XCTAssertEqual(TraditionalChineseConverter.convert("这"), "這")
        XCTAssertEqual(TraditionalChineseConverter.convert("学"), "學")
        XCTAssertEqual(TraditionalChineseConverter.convert("来"), "來")
        XCTAssertEqual(TraditionalChineseConverter.convert("发"), "發")
        XCTAssertEqual(TraditionalChineseConverter.convert("对"), "對")
        XCTAssertEqual(TraditionalChineseConverter.convert("听"), "聽")
        XCTAssertEqual(TraditionalChineseConverter.convert("机"), "機")
        XCTAssertEqual(TraditionalChineseConverter.convert("几"), "幾")
        XCTAssertEqual(TraditionalChineseConverter.convert("场"), "場")
        XCTAssertEqual(TraditionalChineseConverter.convert("钱"), "錢")
        XCTAssertEqual(TraditionalChineseConverter.convert("难"), "難")
        XCTAssertEqual(TraditionalChineseConverter.convert("国庆"), "國慶")
        XCTAssertEqual(TraditionalChineseConverter.convert("广东话"), "廣東話")
    }

    func testAWholeSentenceConverts() {
        XCTAssertEqual(
            TraditionalChineseConverter.convert("我昨天去中国买东西，听说国庆放假七天"),
            "我昨天去中國買東西，聽說國慶放假七天")
    }

    // MARK: - Ambiguous words: the word decides the form

    func testHairAgainstDevelop() {
        XCTAssertEqual(TraditionalChineseConverter.convert("头发"), "頭髮")
        XCTAssertEqual(TraditionalChineseConverter.convert("理发"), "理髮")
        XCTAssertEqual(TraditionalChineseConverter.convert("出发"), "出發")
        XCTAssertEqual(TraditionalChineseConverter.convert("发现"), "發現")
    }

    func testDryAgainstWork() {
        XCTAssertEqual(TraditionalChineseConverter.convert("干净"), "乾淨")
        XCTAssertEqual(TraditionalChineseConverter.convert("干杯"), "乾杯")
        XCTAssertEqual(TraditionalChineseConverter.convert("干部"), "幹部")
        XCTAssertEqual(TraditionalChineseConverter.convert("干什么"), "幹什麼")
        XCTAssertEqual(TraditionalChineseConverter.convert("干干净净"), "乾乾淨淨")
    }

    func testQueenAgainstAfter() {
        XCTAssertEqual(TraditionalChineseConverter.convert("皇后"), "皇后")
        XCTAssertEqual(TraditionalChineseConverter.convert("后面"), "後面")
        XCTAssertEqual(TraditionalChineseConverter.convert("然后"), "然後")
    }

    func testNoodleAgainstFace() {
        XCTAssertEqual(TraditionalChineseConverter.convert("面包"), "麵包")
        XCTAssertEqual(TraditionalChineseConverter.convert("拉面"), "拉麵")
        XCTAssertEqual(TraditionalChineseConverter.convert("面对"), "面對")
    }

    func testLikeAgainstClock() {
        XCTAssertEqual(TraditionalChineseConverter.convert("钟意"), "鍾意")
        XCTAssertEqual(TraditionalChineseConverter.convert("分钟"), "分鐘")
        XCTAssertEqual(TraditionalChineseConverter.convert("时钟"), "時鐘")
    }

    func testInsideAgainstKilometre() {
        XCTAssertEqual(TraditionalChineseConverter.convert("这里"), "這裏")
        XCTAssertEqual(TraditionalChineseConverter.convert("里面"), "裏面")
        XCTAssertEqual(TraditionalChineseConverter.convert("一公里"), "一公里")
    }

    func testRepeatRecoverAndReply() {
        XCTAssertEqual(TraditionalChineseConverter.convert("复杂"), "複雜")
        XCTAssertEqual(TraditionalChineseConverter.convert("重复"), "重複")
        XCTAssertEqual(TraditionalChineseConverter.convert("恢复"), "恢復")
        XCTAssertEqual(TraditionalChineseConverter.convert("答复"), "答覆")
    }

    func testAsMuchAsAgainstExhaust() {
        XCTAssertEqual(TraditionalChineseConverter.convert("尽量"), "儘量")
        XCTAssertEqual(TraditionalChineseConverter.convert("尽力"), "盡力")
    }

    func testCalendarAgainstExperience() {
        XCTAssertEqual(TraditionalChineseConverter.convert("历史"), "歷史")
        XCTAssertEqual(TraditionalChineseConverter.convert("日历"), "日曆")
    }

    func testTaiwanAgainstStage() {
        XCTAssertEqual(TraditionalChineseConverter.convert("台湾"), "臺灣")
        XCTAssertEqual(TraditionalChineseConverter.convert("柜台"), "櫃檯")
        XCTAssertEqual(TraditionalChineseConverter.convert("舞台"), "舞台")
    }

    func testRinseAgainstRush() {
        XCTAssertEqual(TraditionalChineseConverter.convert("冲凉"), "沖涼")
        XCTAssertEqual(TraditionalChineseConverter.convert("冲动"), "衝動")
    }

    func testLevyAgainstExpedition() {
        XCTAssertEqual(TraditionalChineseConverter.convert("征求"), "徵求")
        XCTAssertEqual(TraditionalChineseConverter.convert("象征"), "象徵")
    }

    // MARK: - Left alone on purpose

    /// A character the table does not know stays as it is: a miss, never a wrong conversion.
    /// 干, 只 and 面 on their own have no single Traditional form.
    func testAmbiguousCharactersAloneStayAsTheyAre() {
        XCTAssertEqual(TraditionalChineseConverter.convert("干"), "干")
        XCTAssertEqual(TraditionalChineseConverter.convert("只"), "只")
        XCTAssertEqual(TraditionalChineseConverter.convert("面"), "面")
        XCTAssertEqual(TraditionalChineseConverter.convert("钟"), "钟")
        XCTAssertEqual(TraditionalChineseConverter.convert("里"), "里")
    }

    /// The Cantonese particles are already Traditional characters, so they pass through
    /// unchanged — the converter never rewrites what is already written.
    func testCantoneseParticlesPassThrough() {
        XCTAssertEqual(TraditionalChineseConverter.convert("我尋日去咗超市買餸"), "我尋日去咗超市買餸")
        XCTAssertEqual(TraditionalChineseConverter.convert("喺邊度？做咩嘢？"), "喺邊度？做咩嘢？")
    }

    func testEnglishDigitsAndPunctuationPassThrough() {
        XCTAssertEqual(TraditionalChineseConverter.convert("GitHub上面有个PR要review"),
                       "GitHub上面有個PR要review")
        XCTAssertEqual(TraditionalChineseConverter.convert("2026年12月8号，3点开会"),
                       "2026年12月8號，3點開會")
        XCTAssertEqual(TraditionalChineseConverter.convert("Hello, world!"), "Hello, world!")
        XCTAssertEqual(TraditionalChineseConverter.convert(""), "")
    }

    // MARK: - Where it sits in the pipeline

    private func settings(language: String, convert: Bool) -> TranscriptionSettings {
        var settings = Fixtures.pinnedSettings()
        settings.selectedLanguage = language
        settings.convertToTraditionalChinese = convert
        return settings
    }

    /// Conversion runs before the dictionary rewrite, so a dictionary pair written in
    /// Traditional characters matches against Traditional text: the Simplified input never
    /// contains the trigger, only the converted text does.
    ///
    /// Note the trigger sits at the start of the string here on purpose. `CustomDictionary`
    /// matches literal rules with `\b` word boundaries, and ICU reports no word boundary
    /// between two Han ideographs, so a CJK trigger mid-sentence does not match at all
    /// (verified against ICU directly). That is a pre-existing limit of the dictionary path,
    /// not of the converter — and it is why Task 3's spoken-to-written pairs need a CJK-aware
    /// path of their own instead of relying on dictionary rules alone.
    func testConversionRunsBeforeTheDictionaryRewrite() {
        var settings = settings(language: "yue", convert: true)
        settings.customDictionaryEnabled = true
        settings.customDictionaryEntries = [
            CustomDictionaryEntry(original: "買東西", replacement: "購物"),
        ]
        XCTAssertEqual(
            TranscriptionPostProcessing.finish("买东西", settings: settings,
                                              formatText: { $0 }),
            "購物")
    }

    /// Off by default, and off for a language it must not touch: Japanese kanji share code
    /// points with Simplified characters, so converting Japanese would rewrite it.
    func testConversionIsOffByDefaultAndOffForJapanese() {
        XCTAssertEqual(
            TranscriptionPostProcessing.finish("去超市买东西",
                                              settings: settings(language: "yue", convert: false),
                                              formatText: { $0 }),
            "去超市买东西")
        XCTAssertEqual(
            TranscriptionPostProcessing.finish("日本国",
                                              settings: settings(language: "ja", convert: true),
                                              formatText: { $0 }),
            "日本国")
    }

    /// With "auto" the language is unknown, so conversion stays off rather than guessing.
    func testConversionStaysOffWhenTheLanguageIsUnknown() {
        XCTAssertEqual(
            TranscriptionPostProcessing.finish("去超市买东西",
                                              settings: settings(language: "auto", convert: true),
                                              formatText: { $0 }),
            "去超市买东西")
        XCTAssertEqual(
            TranscriptionPostProcessing.finish("去超市买东西",
                                              settings: settings(language: "zh", convert: true),
                                              formatText: { $0 }),
            "去超市買東西")
    }

    // MARK: - Spoken Cantonese → written (Task 3)

    func testSpokenParticlesBecomeWrittenOnes() {
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("我去咗"), "我去了")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("喺邊度"), "在哪裡")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("做咩嘢"), "做什麼嘢")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("佢嘅書"), "佢的書")
    }

    func testSpokenPhrasesBecomeWrittenOnes() {
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("點解你唔去"), "為什麼你唔去")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("我尋日去咗超市"), "我昨天去了超市")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("聽日返工"), "明天上班")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("一齊食飯"), "一齊吃飯")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("呢度同嗰度"), "這裡同那裡")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("宜家去"), "現在去")
    }

    /// Only whole phrases are mapped: a lone 返 is never rewritten, because 返屋企
    /// (go home) is not 上班 (go to work). The LLM pass covers that one.
    func testALoneCharacterIsNeverRewritten() {
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("返屋企"), "返屋企")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("返工返屋企"), "上班返屋企")
    }

    func testSpokenConversionKeepsEnglishAndEmptyInput() {
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten("用GitHub開咗個PR"),
                       "用GitHub開了個PR")
        XCTAssertEqual(TraditionalChineseConverter.convertSpokenToWritten(""), "")
    }

    /// Spoken-to-written runs under the same gate as script conversion — the toggle, and
    /// only for Chinese — and before the dictionary, so a dictionary pair naming the
    /// written form matches what this step produced.
    func testSpokenConversionRunsBeforeTheDictionaryWhenConversionIsOn() {
        var settings = settings(language: "yue", convert: true)
        settings.customDictionaryEnabled = true
        settings.customDictionaryEntries = [
            CustomDictionaryEntry(original: "上班", replacement: "去上班"),
        ]
        XCTAssertEqual(
            TranscriptionPostProcessing.finish("我返工", settings: settings, formatText: { $0 }),
            "我去上班")
    }

    func testSpokenConversionDoesNotRunWhenConversionIsOff() {
        var settings = settings(language: "yue", convert: false)
        settings.customDictionaryEnabled = true
        settings.customDictionaryEntries = [
            CustomDictionaryEntry(original: "上班", replacement: "去上班"),
        ]
        XCTAssertEqual(
            TranscriptionPostProcessing.finish("我返工", settings: settings, formatText: { $0 }),
            "我返工")
    }
}
