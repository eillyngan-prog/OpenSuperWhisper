import Foundation

/// Deterministic Simplified → Traditional Chinese conversion, applied to a transcription
/// before the dictionary rewrite when the user turns on spoken-Cantonese conversion.
///
/// Why a bundled table instead of OpenCC: OpenCC is the thorough answer — phrase-aware
/// dictionaries that resolve characters like 发 (發/髮) from context — but it is a C++
/// library with no Swift package, so adopting it means vendoring and building a new native
/// dependency for a feature that has to work on day one. A small mapping table covers the
/// characters that actually appear in everyday dictation, needs no new dependency, and is
/// easy to review character by character. Its limits are deliberate:
///
/// - A character it does not know stays as it is. A miss, never a wrong conversion — the
///   LLM cleanup pass (Cantonese Written style) can fix what is left.
/// - Characters with more than one Traditional form are never given a single-character
///   default when the forms are equally common (干, 只, 面, 复, 台, 里, 尽, 冲, 征, 余,
///   制). They are converted only inside the words listed in `phrases`, where the word
///   decides the form. Where one form clearly dominates (发 → 發, 后 → 後), the dominant
///   form is the default and the phrases override the exceptions (頭髮, 皇后).
/// - It is script-only: Latin letters, digits, punctuation and characters that are already
///   Traditional pass through untouched, so mixed Cantonese–English dictation keeps its
///   English terms byte-for-byte. The Cantonese particles (咗, 喺, 嘅, 咩, 呢, 嗰, 點) are
///   already Traditional characters, so they pass through unchanged.
///
/// It only runs for Chinese dictation (zh/yue — see
/// `TranscriptionSettings.shouldConvertToTraditionalChinese`). Japanese kanji share code
/// points with Simplified characters (国 is both), so running it on Japanese would rewrite
/// Japanese text.
public enum TraditionalChineseConverter {

    /// Words whose Traditional form depends on the word, checked longest-first before any
    /// single character is mapped. The keys are Simplified, the values Traditional.
    static let phrases: [String: String] = [
        // 发: 髮 (hair) against the default 發.
        "头发": "頭髮", "理发": "理髮", "染发": "染髮", "假发": "假髮", "发廊": "髮廊", "洗发": "洗髮",
        // 干: 乾 (dry) and 幹 (work) against no default — 干 alone is left as it is.
        "干净": "乾淨", "干杯": "乾杯", "干燥": "乾燥", "干脆": "乾脆", "晒干": "曬乾",
        "干扰": "干擾", "干涉": "干涉", "干活": "幹活", "干部": "幹部", "干什么": "幹什麼", "干嘛": "幹嘛",
        // 后: 后 (queen) against the default 後.
        "皇后": "皇后", "王后": "王后",
        // 面: 麵 (noodle) against no default — 面 alone is left as it is.
        "面包": "麵包", "面条": "麵條", "面粉": "麵粉", "拉面": "拉麵", "泡面": "泡麵",
        // 钟: 鍾 (to like, and the surname) against no default — 钟 alone is left as it is.
        "钟意": "鍾意", "分钟": "分鐘", "时钟": "時鐘", "闹钟": "鬧鐘", "钟表": "鐘錶",
        // 里: 裏 (inside) against no default — 里 alone (公里) stays 里.
        "这里": "這裏", "那里": "那裏", "哪里": "哪裏", "里面": "裏面",
        // 复: 複 (repeat/duplicate), 復 (recover), 覆 (reply) against no default.
        "复杂": "複雜", "复印": "複印", "复制": "複製", "重复": "重複", "复习": "複習",
        "恢复": "恢復", "复活": "復活", "复兴": "復興", "康复": "康復", "答复": "答覆",
        // 尽: 儘 (as much as) against 盡 (exhaust).
        "尽量": "儘量", "尽管": "儘管", "尽力": "盡力", "尽早": "儘早", "尽快": "儘快", "尽头": "盡頭",
        // 历: 曆 (calendar) against 歷 (experience).
        "历史": "歷史", "经历": "經歷", "日历": "日曆", "农历": "農曆", "历来": "歷來",
        // 台: 臺 (Taiwan) and 檯 (counter) against 台 (stage), which stays 台.
        "台湾": "臺灣", "台北": "臺北", "台风": "颱風", "柜台": "櫃檯",
        // 冲: 沖 (rinse/flush) against 衝 (rush/collide).
        "冲动": "衝動", "冲凉": "沖涼", "冲水": "沖水", "冲击": "衝擊", "冲突": "衝突", "冲锋": "衝鋒",
        // 征: 徵 (levy/request) against 征 (expedition), which stays 征.
        "征求": "徵求", "象征": "象徵", "特征": "特徵", "征税": "徵稅",
        // 余: 餘 (remainder) against 余 (the surname), which stays 余.
        "其余": "其餘", "业余": "業餘",
        // 制: 製 (make) against 制 (system), which stays 制.
        "制造": "製造", "制作": "製作",
        // 划: 劃 (plan) against 划 (row), which stays 划.
        "计划": "計劃", "规划": "規劃", "策划": "策劃",
        // 折: 摺 (fold) against 折 (discount), which stays 折.
        "折叠": "摺疊", "折纸": "摺紙",
        // 扎: 紮 (bind) against 扎 (firm), which stays 扎.
        "扎实": "扎實",
        // 沈: 瀋 (Shenyang) against 沈 (the surname), which stays 沈.
        "沈阳": "瀋陽",
        // 辟: 闢 (open up) against 辟 (restore), which stays 辟.
        "开辟": "開闢",
        // Reduplications, which the two-character words inside them would otherwise miss.
        "干干净净": "乾乾淨淨", "干干脆脆": "乾乾脆脆",
    ]

    /// Simplified characters with one Traditional form, or a most-common default the phrases
    /// above override. Anything not listed here passes through unchanged.
    static let characters: [Character: Character] = [
        "爱": "愛", "办": "辦", "报": "報", "备": "備", "边": "邊", "变": "變", "并": "並",
        "层": "層", "长": "長", "车": "車", "诚": "誠", "迟": "遲", "从": "從", "带": "帶",
        "单": "單", "当": "當", "点": "點", "电": "電", "东": "東", "动": "動", "读": "讀",
        "对": "對", "发": "發", "饭": "飯", "范": "範", "飞": "飛", "费": "費", "风": "風",
        "妇": "婦", "该": "該", "赶": "趕", "个": "個", "给": "給", "广": "廣", "过": "過",
        "还": "還", "汉": "漢", "号": "號", "红": "紅", "后": "後", "话": "話", "怀": "懷",
        "换": "換", "黄": "黃", "会": "會", "积": "積", "极": "極", "际": "際", "间": "間",
        "见": "見", "将": "將", "讲": "講", "杰": "傑", "进": "進", "开": "開", "乐": "樂",
        "离": "離", "两": "兩", "邻": "鄰", "龙": "龍", "乱": "亂", "罗": "羅", "妈": "媽",
        "马": "馬", "买": "買", "卖": "賣", "满": "滿", "么": "麼", "没": "沒", "门": "門",
        "们": "們", "宁": "寧", "农": "農", "盘": "盤", "庆": "慶", "穷": "窮", "让": "讓",
        "认": "認", "绕": "繞", "热": "熱", "识": "識", "时": "時", "实": "實", "试": "試",
        "书": "書", "输": "輸", "说": "說", "虽": "雖", "岁": "歲", "孙": "孫", "态": "態",
        "体": "體", "头": "頭", "团": "團", "图": "圖", "涂": "塗", "万": "萬", "为": "為",
        "问": "問", "无": "無", "务": "務", "习": "習", "现": "現", "线": "線", "乡": "鄉",
        "写": "寫", "谢": "謝", "兴": "興", "须": "須", "学": "學", "严": "嚴", "阳": "陽",
        "业": "業", "叶": "葉", "页": "頁", "义": "義", "亿": "億", "阴": "陰", "应": "應",
        "拥": "擁", "优": "優", "邮": "郵", "与": "與", "语": "語", "远": "遠", "约": "約",
        "运": "運", "员": "員", "圆": "圓", "园": "園", "愿": "願", "云": "雲", "杂": "雜",
        "赞": "贊", "泽": "澤", "这": "這", "针": "針", "争": "爭", "证": "證", "职": "職",
        "纸": "紙", "质": "質", "种": "種", "准": "準", "庄": "莊", "总": "總", "组": "組",
        "钻": "鑽", "够": "夠", "梦": "夢", "帮": "幫", "尘": "塵", "惊": "驚", "忧": "憂",
        "忆": "憶", "咸": "鹹", "盐": "鹽", "晒": "曬", "伞": "傘", "浆": "漿", "奖": "獎",
        "酱": "醬", "强": "強", "墙": "牆", "桥": "橋", "亲": "親", "轻": "輕", "扰": "擾",
        "软": "軟", "锐": "銳", "杀": "殺", "伤": "傷", "绳": "繩", "湿": "濕", "脱": "脫",
        "弯": "彎", "卫": "衛", "稳": "穩", "雾": "霧", "戏": "戲", "细": "細", "县": "縣",
        "晓": "曉", "协": "協", "携": "攜", "选": "選", "寻": "尋", "压": "壓", "亚": "亞",
        "艳": "豔", "摇": "搖", "药": "藥", "饮": "飲", "游": "遊", "韵": "韻", "灾": "災",
        "暂": "暫", "责": "責", "赠": "贈", "战": "戰", "涨": "漲", "赵": "趙", "阵": "陣",
        "着": "著", "资": "資", "咨": "諮", "纵": "縱", "轴": "軸", "节": "節", "洁": "潔",
        "郑": "鄭", "刘": "劉", "陈": "陳", "张": "張", "邓": "鄧", "冯": "馮", "苏": "蘇",
        "许": "許", "卢": "盧", "获": "獲", "荡": "蕩", "荣": "榮", "莹": "瑩", "营": "營",
        "萤": "螢", "萧": "蕭", "蒋": "蔣", "蓝": "藍", "虑": "慮", "虚": "虛", "蚁": "蟻",
        "衬": "襯", "袜": "襪", "装": "裝", "觅": "覓", "觉": "覺", "览": "覽", "观": "觀",
        "规": "規", "计": "計", "讨": "討", "记": "記", "译": "譯", "评": "評", "诗": "詩",
        "误": "誤", "谁": "誰", "谈": "談", "谦": "謙", "谨": "謹", "财": "財", "货": "貨",
        "贤": "賢", "账": "賬", "贩": "販", "贱": "賤", "贵": "貴", "贸": "貿", "贺": "賀",
        "贾": "賈", "赌": "賭", "购": "購", "辆": "輛", "辗": "輾", "轮": "輪", "辑": "輯",
        "转": "轉", "载": "載", "辈": "輩", "辉": "輝", "辅": "輔", "辞": "辭", "辩": "辯",
        "辽": "遼", "迈": "邁", "连": "連", "迹": "跡", "遥": "遙", "适": "適", "遗": "遺",
        "国": "國", "来": "來", "气": "氣", "关": "關", "欢": "歡", "净": "淨", "举": "舉",
        "誉": "譽", "艺": "藝", "奋": "奮", "确": "確", "仅": "僅", "紧": "緊", "围": "圍",
        "处": "處", "导": "導", "异": "異", "弃": "棄", "弥": "彌", "弹": "彈", "归": "歸",
        "录": "錄", "彻": "徹", "径": "徑", "恋": "戀", "恒": "恆", "恶": "惡", "懒": "懶",
        "执": "執", "扩": "擴", "扬": "揚", "扫": "掃", "抛": "拋", "拟": "擬", "拢": "攏",
        "拣": "揀", "拦": "攔", "拧": "擰", "拨": "撥", "择": "擇", "挂": "掛", "挣": "掙",
        "捞": "撈", "据": "據", "捡": "撿", "摄": "攝", "摆": "擺", "摊": "攤", "撑": "撐",
        "敌": "敵", "敛": "斂", "斋": "齋", "斗": "鬥", "斩": "斬", "断": "斷", "旷": "曠",
        "昼": "晝", "显": "顯", "晕": "暈", "晖": "暉", "术": "術", "权": "權", "杆": "桿",
        "条": "條", "杨": "楊", "标": "標", "桨": "槳", "检": "檢", "楼": "樓", "横": "橫",
        "樱": "櫻", "欧": "歐", "毕": "畢", "汤": "湯", "汹": "洶", "沟": "溝", "泪": "淚",
        "浅": "淺", "浇": "澆", "浓": "濃", "渊": "淵", "渐": "漸", "渔": "漁", "渗": "滲",
        "湾": "灣", "滨": "濱", "滩": "灘", "濒": "瀕", "灯": "燈", "灵": "靈", "灿": "燦",
        "烂": "爛", "烛": "燭", "烟": "煙", "烦": "煩", "烧": "燒", "烫": "燙", "爷": "爺",
        "牺": "犧", "状": "狀", "独": "獨", "狭": "狹", "狮": "獅", "狱": "獄", "猎": "獵",
        "猪": "豬", "猫": "貓", "玛": "瑪", "瑶": "瑤", "环": "環", "产": "產", "疯": "瘋",
        "皱": "皺", "矿": "礦", "码": "碼", "祷": "禱", "秃": "禿", "称": "稱", "竞": "競",
        "笔": "筆", "筛": "篩", "简": "簡", "类": "類", "粤": "粵", "终": "終", "结": "結",
        "绍": "紹", "络": "絡", "绝": "絕", "丝": "絲", "绵": "綿", "缘": "緣", "继": "繼",
        "绪": "緒", "绩": "績", "续": "續", "维": "維", "纲": "綱", "罚": "罰", "罢": "罷",
        "联": "聯", "声": "聲", "聋": "聾", "肃": "肅", "肠": "腸", "肾": "腎", "肿": "腫",
        "胆": "膽", "胜": "勝", "脸": "臉", "腊": "臘", "腾": "騰", "舆": "輿", "舰": "艦",
        "苹": "蘋", "荐": "薦", "衔": "銜", "补": "補", "触": "觸", "训": "訓", "讥": "譏",
        "讽": "諷", "讹": "訛", "讼": "訟", "设": "設", "访": "訪", "诀": "訣", "诈": "詐",
        "诉": "訴", "诊": "診", "词": "詞", "调": "調", "请": "請", "诸": "諸", "课": "課",
        "谅": "諒", "贝": "貝", "贞": "貞", "负": "負", "贡": "貢", "贫": "貧", "贪": "貪",
        "贯": "貫", "赔": "賠", "赖": "賴", "赚": "賺", "赛": "賽", "赢": "贏", "轨": "軌",
        "轩": "軒", "轿": "轎", "辕": "轅", "闪": "閃", "闭": "閉", "闲": "閒", "闷": "悶",
        "闹": "鬧", "闻": "聞", "闽": "閩", "阀": "閥", "阁": "閣", "阅": "閱", "阎": "閻",
        "阐": "闡", "阔": "闊", "队": "隊", "陆": "陸", "随": "隨", "隐": "隱", "雇": "僱",
        "静": "靜", "顶": "頂", "顷": "頃", "项": "項", "顺": "順", "预": "預", "顿": "頓",
        "颅": "顱", "领": "領", "颇": "頗", "颤": "顫", "颜": "顏", "题": "題", "额": "額",
        "颠": "顛", "飘": "飄", "饲": "飼", "饱": "飽", "饰": "飾", "饼": "餅", "饥": "飢",
        "饺": "餃", "饿": "餓", "馋": "饞", "馆": "館", "驰": "馳", "驾": "駕", "驻": "駐",
        "驶": "駛", "骂": "罵", "鲁": "魯", "鲜": "鮮", "鲍": "鮑", "鲤": "鯉", "鳞": "鱗",
        "鸡": "雞", "鸣": "鳴", "鸥": "鷗", "鸭": "鴨", "鸦": "鴉", "鹅": "鵝", "齐": "齊",
        "齿": "齒", "龄": "齡", "铜": "銅", "铁": "鐵", "铅": "鉛", "锡": "錫", "钢": "鋼",
        "铝": "鋁", "锌": "鋅", "镜": "鏡", "镇": "鎮", "锁": "鎖", "错": "錯", "键": "鍵",
        "链": "鏈", "铺": "鋪", "锦": "錦", "锋": "鋒", "铭": "銘", "锈": "鏽", "钓": "釣",
        "铃": "鈴", "铲": "鏟",
        "几": "幾", "听": "聽", "场": "場", "块": "塊", "机": "機", "议": "議", "论": "論",
        "验": "驗", "麦": "麥",
        "钱": "錢", "难": "難", "儿": "兒", "经": "經", "尔": "爾", "军": "軍", "众": "眾",
        "华": "華", "专": "專", "织": "織", "劳": "勞",
    ]

    /// Longest phrase in the table, so a four-character word is never split by a shorter one
    /// inside it.
    static let maxPhraseLength = 4

    /// Spoken Cantonese → written Traditional Chinese (Task 3). The plan's starter pairs:
    /// the particles and the common spoken words. Only whole phrases are mapped — a single
    /// 返 is never rewritten on its own, because 返屋企 (go home) is not 上班 (go to work).
    /// Applied by `convertSpokenToWritten`, only when conversion is on (see
    /// `TranscriptionSettings.shouldConvertToTraditionalChinese`): dictionary entries cannot
    /// be gated on the toggle — every entry in the dictionary rewrites whenever the
    /// dictionary is on — so these pairs live here, not in the dictionary seed, and the
    /// user turns them on and off with the one switch. The LLM pass (Cantonese Written
    /// style) covers the rest, including 返屋企 → 回家.
    static let spokenToWritten: [String: String] = [
        "咗": "了", "喺": "在", "嘅": "的", "咩": "什麼",
        "點解": "為什麼", "邊度": "哪裡", "呢度": "這裡", "嗰度": "那裡",
        "宜家": "現在", "尋日": "昨天", "聽日": "明天", "返工": "上班", "食飯": "吃飯",
    ]

    /// Longest spoken phrase in the table.
    static let maxSpokenPhraseLength = 2

    /// Converts spoken Cantonese forms to their written equivalents. Longest match first;
    /// text the table does not know passes through unchanged.
    public static func convertSpokenToWritten(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        let chars = Array(text)
        var result = ""
        result.reserveCapacity(text.count)
        var index = 0
        while index < chars.count {
            var matched = false
            var length = min(maxSpokenPhraseLength, chars.count - index)
            while length > 0 {
                let word = String(chars[index..<index + length])
                if let written = spokenToWritten[word] {
                    result += written
                    index += length
                    matched = true
                    break
                }
                length -= 1
            }
            if matched { continue }
            result.append(chars[index])
            index += 1
        }
        return result
    }

    /// Converts Simplified characters to Traditional. Characters and words the table does not
    /// know pass through unchanged, so the output is never worse than the input — at worst it
    /// still has a Simplified character in it.
    public static func convert(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        let chars = Array(text)
        var result = ""
        result.reserveCapacity(text.count)
        var index = 0
        while index < chars.count {
            var matched = false
            var length = min(maxPhraseLength, chars.count - index)
            while length > 1 {
                let word = String(chars[index..<index + length])
                if let traditional = phrases[word] {
                    result += traditional
                    index += length
                    matched = true
                    break
                }
                length -= 1
            }
            if matched { continue }
            let char = chars[index]
            result.append(characters[char] ?? char)
            index += 1
        }
        return result
    }
}
