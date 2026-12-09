import Foundation
import SwiftUI

// MARK: - Core Data Schemas (Decoded 1:1 from Game/Resources/symphony.json)

struct SymHeroSpec: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let enName: String
    let title: String
    let colorHex: String
    let accentHex: String
    let hp: Int
    let atk: Int
    let def: Int
    let spd: Int
    let fieldVerb: String
    let fieldDesc: String
    let bio: String

    var color: Color { Color(SymHex.parse(colorHex)) }
    var accent: Color { Color(SymHex.parse(accentHex)) }
}

struct SymBuddySpec: Codable, Identifiable, Equatable {
    let degree: Int
    let id: String
    let solfege: String
    let name: String
    let enName: String
    let role: String
    let ceramicForm: String
    let bodyHex: String
    let accentHex: String
    let nightGlowHex: String
    let midi: Int
    let unlockChapter: Int
    let fieldSkill: String
    let fieldDesc: String
    let combatSkill: String
    let combatDesc: String

    var bodyColor: Color { Color(SymHex.parse(bodyHex)) }
    var accentColor: Color { Color(SymHex.parse(accentHex)) }
    var glowColor: Color { Color(SymHex.parse(nightGlowHex)) }
}

struct SymChordSpec: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let degrees: [Int]
    let requireMinor: Bool?
    let power: Double
    let heal: Int
    let lightGain: Int
    let desc: String
}

struct SymRelicSpec: Codable, Identifiable, Equatable {
    let id: String
    let kind: String      // "consumable" | "relic"
    let slot: String      // "bag" | "any" | "otto" | "moss" | "miemou" | "mosto"
    let name: String
    let cost: Int
    let hp: Int
    let light: Int
    let hpBonus: Int
    let atkBonus: Int
    let defBonus: Int
    let spdBonus: Int
    let desc: String
}

struct SymSteleSpec: Codable, Identifiable, Equatable {
    let id: String
    let chapter: Int
    let title: String
    let text: String
}

struct SymFoeSpec: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let title: String
    let hp: Int
    let atk: Int
    let def: Int
    let spd: Int
    let weakDegree: Int
    let xp: Int
    let shards: Int
    let boss: Bool
    let sprite: String
    let phases: [String]
    let desc: String
}

struct SymTalkLine: Codable, Equatable, Identifiable {
    var id: String { "\(who):\(text)" }
    let who: String
    let text: String
}

struct SymChapterSpec: Codable, Identifiable, Equatable {
    let id: Int
    let title: String
    let enTitle: String
    let subtitle: String
    let themeBg: String
    let paletteHex: [String]
    let musicTheme: Int
    let unlockedHeroes: [String]
    let unlockedBuddies: [Int]
    let estMinutes: Int
    let introLines: [SymTalkLine]
}

struct SymStageSpec: Codable, Identifiable, Equatable {
    let id: String
    let chapter: Int
    let index: Int
    let kind: String       // "story" | "boss" | "vault"
    let name: String
    let heroes: [String]
    let buddies: [Int]
    let initTide: Int
    let initMinor: Bool
    let initBulb: Bool
    let goal: String       // "reach_exit" | "all_lit" | "all_chimes" | "full_harmony"
    let stele: String?
    let chestRelic: String?
    let foeEncounter: [String]
    let bossId: String?
    let talk: [SymTalkLine]
    let map: [String]
    let par: Int
    let solution: [String]
    let exploredStates: Int
}

struct SymBundle: Codable {
    let version: String
    let title: String
    let subtitle: String
    let heroes: [SymHeroSpec]
    let scaleBuddies: [SymBuddySpec]
    let chords: [SymChordSpec]
    let relics: [SymRelicSpec]
    let steles: [SymSteleSpec]
    let foes: [SymFoeSpec]
    let chapters: [SymChapterSpec]
    let stages: [SymStageSpec]
}

enum SymHex {
    static func parse(_ hex: String) -> UInt32 {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        return UInt32(clean, radix: 16) ?? 0xF2C062
    }
}

// MARK: - Singleton Bundle Repository

enum SymData {
    static let shared: SymBundle = {
        guard let url = Bundle.main.url(forResource: "symphony", withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(SymBundle.self, from: raw) else {
            return SymBundle(
                version: "2.0.0", title: "灯台索魔 · 失律群岛", subtitle: "OTTOSSOM",
                heroes: [], scaleBuddies: [], chords: [], relics: [], steles: [], foes: [], chapters: [], stages: []
            )
        }
        return decoded
    }()

    static func hero(_ id: String) -> SymHeroSpec? {
        shared.heroes.first { $0.id == id }
    }

    static func buddy(_ degree: Int) -> SymBuddySpec? {
        shared.scaleBuddies.first { $0.degree == degree }
    }

    static func buddyById(_ id: String) -> SymBuddySpec? {
        shared.scaleBuddies.first { $0.id == id }
    }

    static func chapter(_ id: Int) -> SymChapterSpec? {
        shared.chapters.first { $0.id == id }
    }

    static func stages(in chapterId: Int) -> [SymStageSpec] {
        shared.stages.filter { $0.chapter == chapterId }.sorted { $0.index < $1.index }
    }

    static func stage(_ id: String) -> SymStageSpec? {
        shared.stages.first { $0.id == id }
    }

    static func foe(_ id: String) -> SymFoeSpec? {
        shared.foes.first { $0.id == id }
    }

    static func relic(_ id: String) -> SymRelicSpec? {
        shared.relics.first { $0.id == id }
    }

    static func stele(_ id: String) -> SymSteleSpec? {
        shared.steles.first { $0.id == id }
    }

    static func speakerName(_ who: String) -> String {
        if let h = hero(who) { return h.name }
        if let b = buddyById(who) { return "\(b.name) (\(b.solfege))" }
        return who
    }
}

// MARK: - Persistent Save State & Progression (3.5h - 6h+ Full Campaign & Endgame)

struct SymHavenQuest: Identifiable, Equatable {
    let id: String
    let giverId: String
    let title: String
    let subtitle: String
    let rewardShards: Int
    let rewardItemId: String?
    let rewardItemCount: Int
    let epilogueLines: [SymTalkLine]

    func progress(for save: SymSaveData) -> (current: Int, target: Int) {
        switch id {
        case "q_otto_tea":
            return (min(3, save.clearedStages.count), 3)
        case "q_moss_steles":
            return (min(6, save.discoveredSteles.count), 6)
        case "q_miemou_tide":
            return (save.clearedStages.contains("c2_s6") ? 1 : 0, 1)
        case "q_mosto_crown":
            return (min(3, save.discoveredChords.count), 3)
        case "q_corllo_vaults":
            let vaults = save.clearedStages.filter { $0.contains("_v") }.count
            return (min(5, vaults), 5)
        case "q_bomo_tinki":
            let ok = save.highestSpireFloor >= 3 || save.totalStars >= 45
            return (ok ? 3 : min(2, save.highestSpireFloor), 3)
        case "q_octave_dawn":
            let score = (save.clearedStages.contains("c7_s6") ? 1 : 0) + (save.discoveredSteles.count >= 14 ? 1 : 0)
            return (score, 2)
        default:
            return (0, 1)
        }
    }

    func isReady(for save: SymSaveData) -> Bool {
        let p = progress(for: save)
        return p.current >= p.target
    }

    static let catalog: [SymHavenQuest] = [
        SymHavenQuest(
            id: "q_otto_tea", giverId: "otto",
            title: "第八遍苦海带茶", subtitle: "净化任意 3 幕群岛关卡",
            rewardShards: 35, rewardItemId: "kelp_tea", rewardItemCount: 2,
            epilogueLines: [
                SymTalkLine(who: "otto", text: "壶底最后一点海带味也散开了……谢谢你陪我熬过这三站。"),
                SymTalkLine(who: "moss", text: "（偷偷往奥托茶杯边放了一片刚冒尖的薄荷叶）这样就不苦啦！")
            ]
        ),
        SymHavenQuest(
            id: "q_moss_steles", giverId: "moss",
            title: "石头里的旧潮声", subtitle: "在航程中拓印 6 块古谱石碑",
            rewardShards: 45, rewardItemId: nil, rewardItemCount: 0,
            epilogueLines: [
                SymTalkLine(who: "moss", text: "每块石头都记得一百年前的调子！我把它们按音高排在灯塔台阶上了。"),
                SymTalkLine(who: "taono", text: "♪ Do ——（陶诺轻晃双耳，替六块石碑定下了归家主音）")
            ]
        ),
        SymHavenQuest(
            id: "q_miemou_tide", giverId: "miemou",
            title: "三石潮汐校准", subtitle: "净化第 2 章首领「暗涌窑鲸」",
            rewardShards: 55, rewardItemId: "echo_dew", rewardItemCount: 2,
            epilogueLines: [
                SymTalkLine(who: "miemou", text: "（冷白瓷小羊「咩」摇响金角，「哞」长长呼出一口平缓海息，港口三石重新齐平）"),
                SymTalkLine(who: "otto", text: "潮声终于不再乱拍了……今晚海面真安静。")
            ]
        ),
        SymHavenQuest(
            id: "q_mosto_crown", giverId: "mosto",
            title: "十四度倾角特训", subtitle: "在战斗或合奏室收录 3 首不同调律和弦",
            rewardShards: 60, rewardItemId: nil, rewardItemCount: 0,
            epilogueLines: [
                SymTalkLine(who: "mosto", text: "哼，三首和弦而已，本魔王闭着眼睛都能用尾巴打拍子！"),
                SymTalkLine(who: "plokko", text: "（拍咯晃动莓粉双翼，悄悄把莫斯托快滑落的金冠顶回十四度倾角）")
            ]
        ),
        SymHavenQuest(
            id: "q_corllo_vaults", giverId: "corllo",
            title: "棱镜回廊协奏", subtitle: "通关任意 5 间大师调律秘匣",
            rewardShards: 75, rewardItemId: nil, rewardItemCount: 0,
            epilogueLines: [
                SymTalkLine(who: "corllo", text: "螺旋声束在五座秘匣之间折射出一整道蓝色音桥，连三岛外都听得见！"),
                SymTalkLine(who: "doko", text: "叩叩！下次把旋转棱镜再转快半拍，一定更好玩！")
            ]
        ),
        SymHavenQuest(
            id: "q_bomo_tinki", giverId: "bomo",
            title: "半音之外的炉火", subtitle: "无尽回响塔达第 3 层或累计获得 45 颗星章",
            rewardShards: 90, rewardItemId: "chord_spark", rewardItemCount: 2,
            epilogueLines: [
                SymTalkLine(who: "bomo", text: "过去的回声不会困住任何人，它只是在提醒我们曾经并肩走过。"),
                SymTalkLine(who: "tinki", text: "叮！7 离 8 只有半音啦，明天我们一定能触到黎明！")
            ]
        ),
        SymHavenQuest(
            id: "q_octave_dawn", giverId: "otto",
            title: "第一百零一天的午睡", subtitle: "通关终章「天穹日巢」并拓印 14 块古谱石碑",
            rewardShards: 150, rewardItemId: "echo_dew", rewardItemCount: 3,
            epilogueLines: [
                SymTalkLine(who: "moss", text: "嘘——奥托终于在躺椅上睡着啦，我把薄荷叶盖在他眼罩上。"),
                SymTalkLine(who: "mosto", text: "本魔王勉为其难替他守十五分钟灯塔。……好了，三十分钟也行啦！")
            ]
        )
    ]
}

struct SymSaveData: Codable, Equatable {
    var schemaVersion: Int = 2
    var clearedStages: Set<String> = []
    var bestSteps: [String: Int] = [:]          // stageId -> lowest step count
    var seenChapterIntros: Set<Int> = []
    var discoveredSteles: Set<String> = []
    var discoveredChords: Set<String> = []
    var claimedQuests: Set<String> = []         // Sprint 04: Haven side-quest commissions
    var ownedRelics: Set<String> = []
    var equippedRelic: [String: String] = [:]   // heroId -> relicId
    var consumables: [String: Int] = ["kelp_tea": 3, "echo_dew": 1]
    var shards: Int = 30                        // 共鸣陶片 currency
    var partyXP: Int = 0
    var highestSpireFloor: Int = 0
    var totalPlaySeconds: Int = 0
    var unlockedTrueDawn: Bool = false
    var completedActionOnboarding: Bool = false
    var lastStageId: String = "c1_s1"

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 2
        clearedStages = try c.decodeIfPresent(Set<String>.self, forKey: .clearedStages) ?? []
        bestSteps = try c.decodeIfPresent([String: Int].self, forKey: .bestSteps) ?? [:]
        seenChapterIntros = try c.decodeIfPresent(Set<Int>.self, forKey: .seenChapterIntros) ?? []
        discoveredSteles = try c.decodeIfPresent(Set<String>.self, forKey: .discoveredSteles) ?? []
        discoveredChords = try c.decodeIfPresent(Set<String>.self, forKey: .discoveredChords) ?? []
        claimedQuests = try c.decodeIfPresent(Set<String>.self, forKey: .claimedQuests) ?? []
        ownedRelics = try c.decodeIfPresent(Set<String>.self, forKey: .ownedRelics) ?? []
        equippedRelic = try c.decodeIfPresent([String: String].self, forKey: .equippedRelic) ?? [:]
        consumables = try c.decodeIfPresent([String: Int].self, forKey: .consumables) ?? ["kelp_tea": 3, "echo_dew": 1]
        shards = try c.decodeIfPresent(Int.self, forKey: .shards) ?? 30
        partyXP = try c.decodeIfPresent(Int.self, forKey: .partyXP) ?? 0
        highestSpireFloor = try c.decodeIfPresent(Int.self, forKey: .highestSpireFloor) ?? 0
        totalPlaySeconds = try c.decodeIfPresent(Int.self, forKey: .totalPlaySeconds) ?? 0
        unlockedTrueDawn = try c.decodeIfPresent(Bool.self, forKey: .unlockedTrueDawn) ?? false
        completedActionOnboarding = try c.decodeIfPresent(Bool.self, forKey: .completedActionOnboarding) ?? false
        lastStageId = try c.decodeIfPresent(String.self, forKey: .lastStageId) ?? "c1_s1"
        sanitize()
    }

    /// Ensures migrated or recovered save data never carries negative counters or dead stage pointers.
    mutating func sanitize() {
        schemaVersion = max(2, schemaVersion)
        shards = max(0, shards)
        partyXP = max(0, partyXP)
        highestSpireFloor = max(0, highestSpireFloor)
        totalPlaySeconds = max(0, totalPlaySeconds)
        if !SymData.shared.stages.isEmpty && SymData.stage(lastStageId) == nil {
            lastStageId = "c1_s1"
        }
    }

    static func decodeSafely(from raw: Data) -> SymSaveData? {
        guard var decoded = try? JSONDecoder().decode(SymSaveData.self, from: raw) else { return nil }
        decoded.sanitize()
        return decoded
    }

    var partyLevel: Int {
        // Smooth RPG growth from Lv 1 to Lv 16 across 7 chapters + vaults
        let thresholds = [0, 30, 75, 135, 210, 300, 410, 540, 690, 860, 1050, 1260, 1500, 1770, 2070, 2400]
        var lv = 1
        for (idx, req) in thresholds.enumerated() where partyXP >= req {
            lv = idx + 1
        }
        return lv
    }

    func isChapterUnlocked(_ chapterId: Int) -> Bool {
        if chapterId <= 1 { return true }
        let prevBoss = "c\(chapterId - 1)_s6"
        return clearedStages.contains(prevBoss)
    }

    func isStageUnlocked(_ stage: SymStageSpec) -> Bool {
        guard isChapterUnlocked(stage.chapter) else { return false }
        if stage.kind == "vault" {
            // Master vaults unlock as soon as stage 3 of that chapter is cleared
            return clearedStages.contains("c\(stage.chapter)_s3") || clearedStages.contains(stage.id)
        }
        if stage.index <= 1 { return true }
        let prevId = "c\(stage.chapter)_s\(stage.index - 1)"
        return clearedStages.contains(prevId) || clearedStages.contains(stage.id)
    }

    func stars(for stage: SymStageSpec) -> Int {
        guard let steps = bestSteps[stage.id] else { return 0 }
        if steps <= stage.par { return 3 }
        if steps <= stage.par + 5 { return 2 }
        return 1
    }

    var totalStars: Int {
        SymData.shared.stages.reduce(0) { $0 + stars(for: $1) }
    }

    var maxPossibleStars: Int {
        SymData.shared.stages.count * 3
    }

    var unlockedHeroes: [String] {
        var highestCh = 1
        for c in 1...7 where isChapterUnlocked(c) { highestCh = c }
        return SymData.chapter(highestCh)?.unlockedHeroes ?? ["otto"]
    }

    var unlockedBuddies: [Int] {
        var highestCh = 1
        for c in 1...7 where isChapterUnlocked(c) { highestCh = c }
        return SymData.chapter(highestCh)?.unlockedBuddies ?? [1]
    }

    func stats(for heroId: String, overrideLevel: Int? = nil) -> (maxHP: Int, atk: Int, def: Int, spd: Int) {
        guard let h = SymData.hero(heroId) else { return (50, 10, 5, 6) }
        let lv = overrideLevel ?? partyLevel
        var mhp = h.hp + (lv - 1) * 9
        var atk = h.atk + (lv - 1) * 3
        var def = h.def + Int(Double(lv - 1) * 1.4)
        var spd = h.spd + (lv - 1) / 2
        if let rid = equippedRelic[heroId], let rel = SymData.relic(rid) {
            mhp += rel.hpBonus
            atk += rel.atkBonus
            def += rel.defBonus
            spd += rel.spdBonus
        }
        return (mhp, atk, def, spd)
    }
}

@MainActor
final class SymSaveStore: ObservableObject {
    static let shared = SymSaveStore()
    static let storageKey = "ottossom.symphony.save.v2"
    static let backupKey = "ottossom.symphony.save.v2.backup"

    @Published var data: SymSaveData {
        didSet { persist() }
    }

    init(fresh: Bool = false) {
        if !fresh {
            if let raw = UserDefaults.standard.data(forKey: Self.storageKey),
               let decoded = SymSaveData.decodeSafely(from: raw) {
                self.data = decoded
            } else if let bak = UserDefaults.standard.data(forKey: Self.backupKey),
                      let recovered = SymSaveData.decodeSafely(from: bak) {
                self.data = recovered
            } else {
                self.data = SymSaveData()
            }
        } else {
            self.data = SymSaveData()
        }
    }

    func persist() {
        if let raw = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(raw, forKey: Self.storageKey)
            UserDefaults.standard.set(raw, forKey: Self.backupKey)
        }
    }

    func resetAll() {
        data = SymSaveData()
        UserDefaults.standard.removeObject(forKey: Self.storageKey)
        UserDefaults.standard.removeObject(forKey: Self.backupKey)
    }

    func unlockAllForShowcase() {
        for stg in SymData.shared.stages {
            data.clearedStages.insert(stg.id)
            if data.bestSteps[stg.id] == nil {
                data.bestSteps[stg.id] = stg.par
            }
        }
        for st in SymData.shared.steles { data.discoveredSteles.insert(st.id) }
        for ch in SymData.shared.chords { data.discoveredChords.insert(ch.id) }
        data.partyXP = max(data.partyXP, 1500)
        data.shards = max(data.shards, 360)
    }

    func recordStageClear(_ stage: SymStageSpec, steps: Int) -> (firstClear: Bool, starsEarned: Int, shardsEarned: Int, unlockedRelicName: String?) {
        let first = !data.clearedStages.contains(stage.id)
        data.clearedStages.insert(stage.id)
        if let old = data.bestSteps[stage.id] {
            data.bestSteps[stage.id] = min(old, steps)
        } else {
            data.bestSteps[stage.id] = steps
        }
        if let st = stage.stele {
            data.discoveredSteles.insert(st)
        }
        var relicName: String? = nil
        if let rid = stage.chestRelic, let rSpec = SymData.relic(rid) {
            if rSpec.kind == "consumable" {
                if first {
                    data.consumables[rid, default: 0] += 2
                    relicName = "\(rSpec.name) ×2"
                }
            } else if !data.ownedRelics.contains(rid) {
                data.ownedRelics.insert(rid)
                relicName = rSpec.name
                // Auto-equip if slot is empty
                let targetHero = (rSpec.slot == "any") ? stage.heroes.first : rSpec.slot
                if let th = targetHero, data.equippedRelic[th] == nil {
                    data.equippedRelic[th] = rid
                }
            }
        }
        let stars = data.stars(for: stage)
        let shardGain = first ? (stage.kind == "boss" ? 50 : stage.kind == "vault" ? 35 : 22) + stars * 5 : 6
        let xpGain = first ? (stage.kind == "boss" ? 65 : stage.kind == "vault" ? 40 : 28) : 8
        data.shards += shardGain
        data.partyXP += xpGain

        if stage.id == "c7_s6" && data.discoveredSteles.count >= 14 {
            data.unlockedTrueDawn = true
        }
        return (first, stars, shardGain, relicName)
    }
}

// MARK: - Sprint 06 Adaptive Layout (iPhone SE -> iPad Pro) & VoiceOver Semantics

enum SymAdaptiveLayout {
    static func isRegular(_ sizeClass: UserInterfaceSizeClass?) -> Bool {
        sizeClass == .regular
    }

    static func titleMaxWidth(_ sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        isRegular(sizeClass) ? 740 : 540
    }

    static func atlasMaxWidth(_ sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        isRegular(sizeClass) ? 860 : 580
    }

    static func stageMaxWidth(_ sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        isRegular(sizeClass) ? 980 : 600
    }

    static func combatMaxWidth(_ sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        isRegular(sizeClass) ? 820 : 580
    }

    static func havenMaxWidth(_ sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        isRegular(sizeClass) ? 860 : 580
    }

    static func havenChamberColumnCount(_ sizeClass: UserInterfaceSizeClass?) -> Int {
        isRegular(sizeClass) ? 4 : 2
    }

    static func spireMaxWidth(_ sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        isRegular(sizeClass) ? 720 : 520
    }
}

enum SymAccessibility {
    static func tideDescription(_ tide: Int) -> String {
        switch tide {
        case 0: return "潮尽，三石露"
        case 2: return "满潮，一石浮"
        default: return "半潮，二石显"
        }
    }

    static func boardSummary(parsed: SymParsedStage, state: SymBoardState) -> String {
        let heroId = parsed.activeHeroId(state)
        let heroName = SymData.hero(heroId)?.name ?? heroId
        let modeText = state.minor ? "小调雨夜" : "大调晴昼"
        let litCount = (0..<parsed.lanterns.count).filter { (state.litMask & (1 << $0)) != 0 }.count
        let chimeCount = (0..<parsed.chimes.count).filter { (state.chimeMask & (1 << $0)) != 0 }.count
        var parts: [String] = [
            "箱庭棋盘，领队\(heroName)，位于第\(state.x + 1)列第\(state.y + 1)行",
            tideDescription(state.tide),
            modeText,
            "已走\(state.steps)步"
        ]
        if !parsed.lanterns.isEmpty {
            parts.append("音灯已亮\(litCount)/\(parsed.lanterns.count)")
        }
        if !parsed.chimes.isEmpty {
            parts.append("音棱已唤醒\(chimeCount)/\(parsed.chimes.count)")
        }
        if state.floatSteps > 0 {
            parts.append("悬步剩余\(state.floatSteps)步")
        }
        return parts.joined(separator: "，")
    }

    static func combatFoeSummary(_ foe: SymCombatFoe) -> String {
        let weakText = SymData.buddy(foe.weakDegree).map { "弱点\($0.degree)\($0.solfege)\($0.name)" } ?? ""
        let shieldText = foe.spinGuard > 0 ? "，离心盾\(foe.spinGuard)层" : ""
        let stateText = foe.alive ? "生命\(foe.hp)/\(foe.maxHP)" : "已净化"
        return "\(foe.name)，\(stateText)，\(weakText)\(shieldText)"
    }

    static func buddyButtonSummary(_ buddy: SymBuddySpec, isSealed: Bool, isWeak: Bool, inCombat: Bool) -> String {
        if inCombat {
            if isSealed {
                return "\(buddy.degree) \(buddy.solfege) \(buddy.name)，本回合已被首领闭锁"
            }
            let weakTag = isWeak ? "，命中敌方弱点共鸣" : ""
            return "\(buddy.degree) \(buddy.solfege) \(buddy.name)，\(buddy.combatSkill)\(weakTag)"
        }
        return "\(buddy.degree) \(buddy.solfege) \(buddy.name)，\(buddy.fieldSkill)"
    }

    static func announce(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
