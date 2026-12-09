import Foundation

// MARK: - Light · Tide · Chord Tactical Purification Combat Engine

struct SymCombatHero: Identifiable, Equatable {
    let id: String
    let name: String
    var hp: Int
    var maxHP: Int
    var atk: Int
    var def: Int
    var spd: Int
    var shield: Int = 0
    var floating: Bool = false

    var alive: Bool { hp > 0 }
}

struct SymCombatFoe: Identifiable, Equatable {
    let uid: String
    let specId: String
    let name: String
    let title: String
    var hp: Int
    var maxHP: Int
    var atk: Int
    var def: Int
    var spd: Int
    let weakDegree: Int
    let isBoss: Bool
    let sprite: String
    let phases: [String]
    var slowTurns: Int = 0
    var brokenArmor: Bool = false
    var spinGuard: Int = 0           // Ch.6 Spindle Boss & Ch.7 Phase 2 centrifugal shield (shattered by 7 Ti or Chord)

    var id: String { uid }
    var alive: Bool { hp > 0 }

    var phaseIndex: Int {
        guard isBoss, !phases.isEmpty else { return 0 }
        let ratio = Double(hp) / Double(max(1, maxHP))
        if phases.count >= 3 {
            return ratio > 0.66 ? 0 : (ratio > 0.33 ? 1 : 2)
        }
        return ratio > 0.5 ? 0 : min(1, phases.count - 1)
    }

    var activePhaseText: String? {
        guard isBoss, phases.indices.contains(phaseIndex) else { return nil }
        return phases[phaseIndex]
    }
}

enum SymCombatOutcome: Equatable {
    case ongoing
    case purified(xp: Int, shards: Int, chordsTriggered: [String])
    case exhausted
}

struct SymCombatState: Equatable {
    var party: [SymCombatHero]
    var foes: [SymCombatFoe]
    var unlockedBuddies: [Int]
    var light: Int = 4
    static let maxLight = 6
    var tide: Int = 1                // 0 = 潮尽(反击坚磐), 1 = 半潮(均衡), 2 = 满潮(回生共鸣)
    var isMinor: Bool = false        // 大调(+15%暖光直伤) vs 小调(无视50%护甲穿透)
    var chordStaff: [Int] = []       // 3-note active musical staff [1..7]
    var sealedDegree: Int? = nil     // Ch.4 Organ Boss: seals 1 non-weakness note for 1 round
    var bossMechanicBanner: String? = nil
    var activeHeroIdx: Int = 0
    var targetFoeIdx: Int = 0
    var round: Int = 1
    var lastChordBanner: String? = nil
    var logLines: [String] = []
    var triggeredChords: [String] = []
    var spireFloor: Int? = nil
    var outcome: SymCombatOutcome = .ongoing

    var currentHero: SymCombatHero? {
        guard party.indices.contains(activeHeroIdx) else { return party.first { $0.alive } }
        return party[activeHeroIdx]
    }

    var currentTarget: SymCombatFoe? {
        if foes.indices.contains(targetFoeIdx), foes[targetFoeIdx].alive {
            return foes[targetFoeIdx]
        }
        return foes.first { $0.alive }
    }
}

enum SymCombatEngine {
    static func start(
        heroIds: [String],
        foeIds: [String],
        buddies: [Int],
        save: SymSaveData,
        spireFloor: Int? = nil
    ) -> SymCombatState {
        let party: [SymCombatHero] = heroIds.map { hid in
            let st = save.stats(for: hid)
            let name = SymData.hero(hid)?.name ?? hid
            return SymCombatHero(id: hid, name: name, hp: st.maxHP, maxHP: st.maxHP, atk: st.atk, def: st.def, spd: st.spd)
        }

        let scaleMult: Double = spireFloor.map { 1.0 + Double($0 - 1) * 0.16 } ?? 1.0
        let foes: [SymCombatFoe] = foeIds.enumerated().compactMap { idx, fid in
            guard let sp = SymData.foe(fid) else { return nil }
            let scaledHP = Int(Double(sp.hp) * scaleMult)
            let scaledAtk = Int(Double(sp.atk) * (1.0 + (scaleMult - 1.0) * 0.65))
            return SymCombatFoe(
                uid: "\(fid)_\(idx)", specId: fid, name: sp.name, title: sp.title,
                hp: scaledHP, maxHP: scaledHP, atk: scaledAtk, def: sp.def, spd: sp.spd,
                weakDegree: sp.weakDegree, isBoss: sp.boss, sprite: sp.sprite, phases: sp.phases
            )
        }

        var state = SymCombatState(
            party: party,
            foes: foes,
            unlockedBuddies: buddies.isEmpty ? [1] : buddies,
            light: 4,
            tide: 1,
            isMinor: false,
            spireFloor: spireFloor
        )
        if let boss = foes.first(where: { $0.isBoss }), let pText = boss.activePhaseText {
            state.logLines.append(pText)
        } else {
            state.logLines.append("失律裂影浮现——集齐3枚音阶即可奏响调律和弦！")
        }
        return state
    }

    /// Matches 3 notes in the Chord Staff against our 8 real musical chords, or falls back to a pure Harmonic Cadence!
    static func matchChord(degrees: [Int], isMinor: Bool) -> SymChordSpec {
        let set = Set(degrees)
        for ch in SymData.shared.chords {
            if Set(ch.degrees) == set {
                if let req = ch.requireMinor {
                    if req == isMinor { return ch }
                } else {
                    return ch
                }
            }
        }
        let uniqueCount = set.count
        return SymChordSpec(
            id: "free_cadence",
            name: uniqueCount == 1 ? "纯音齐奏共鸣" : "即兴泛音三连音",
            degrees: degrees,
            requireMinor: nil,
            power: uniqueCount == 3 ? 2.05 : 1.85,
            heal: 14,
            lightGain: 2,
            desc: "三音交织化作清澈驻波，震散裂影并回复全队生命与2点灵光。"
        )
    }

    /// Hero basic resonance strike (costs 0 Light, restores +1 Light, applies hero trait).
    static func performHeroBasic(_ s: inout SymCombatState) {
        guard s.outcome == .ongoing, let actorIdx = activeIndex(in: s), let tIdx = targetIndex(in: s) else { return }
        let actor = s.party[actorIdx]
        var foe = s.foes[tIdx]

        s.light = min(SymCombatState.maxLight, s.light + 1)
        let effDef = s.isMinor ? foe.def / 2 : (foe.brokenArmor ? foe.def / 2 : foe.def)
        var dmg = max(4, Int(Double(actor.atk) * (s.isMinor ? 1.0 : 1.12)) - effDef / 2)
        if foe.spinGuard > 0 {
            dmg = max(3, Int(Double(dmg) * 0.6))
        }

        switch actor.id {
        case "otto":
            if let lowIdx = s.party.enumerated().filter({ $0.element.alive }).min(by: { $0.element.hp < $1.element.hp })?.offset {
                s.party[lowIdx].shield = min(30, s.party[lowIdx].shield + 8)
            }
            s.logLines = ["\(actor.name)举灯照影：净化 \(dmg) 点失律，并为同伴披上暖光护盾 (+1灵光)"]
        case "moss":
            foe.brokenArmor = true
            s.logLines = ["\(actor.name)飞石叩击：净化 \(dmg) 点失律，震松敌方外壳 (+1灵光)"]
        case "miemou":
            s.tide = (s.tide + 1) % 3
            let tideHeal = s.tide == 2 ? 10 : 5
            for i in s.party.indices where s.party[i].alive {
                s.party[i].hp = min(s.party[i].maxHP, s.party[i].hp + tideHeal)
            }
            s.logLines = ["\(actor.name)唤潮吐息：潮位转至\(tideName(s.tide))，净化 \(dmg) 点并温养全队 (+1灵光)"]
        case "mosto":
            dmg = Int(Double(dmg) * 1.22)
            s.light = min(SymCombatState.maxLight, s.light + 1)
            s.logLines = ["\(actor.name)掠影窃火：暴击净化 \(dmg) 点失律，额外窃回1点灵光！"]
        default:
            s.logLines = ["\(actor.name)调律攻击：造成 \(dmg) 点净化 (+1灵光)"]
        }

        foe.hp = max(0, foe.hp - dmg)
        s.foes[tIdx] = foe
        advanceTurn(&s)
    }

    /// Channel a Scale Buddy (1..7): costs 1 Light, deals resonance damage (+bonus on weakDegree), applies buddy effect, and slots degree into the 3-note Chord Staff!
    static func performBuddyNote(_ s: inout SymCombatState, degree: Int) {
        guard s.outcome == .ongoing,
              s.light >= 1,
              s.sealedDegree != degree,
              let actorIdx = activeIndex(in: s),
              let tIdx = targetIndex(in: s),
              let buddy = SymData.buddy(degree) else { return }

        let actor = s.party[actorIdx]
        s.light -= 1
        s.lastChordBanner = nil

        var effDef = s.foes[tIdx].brokenArmor ? s.foes[tIdx].def / 3 : s.foes[tIdx].def / 2
        if s.isMinor { effDef /= 2 }
        let hitWeak = (s.foes[tIdx].weakDegree == degree)
        var dmg = max(5, actor.atk - effDef) + (hitWeak ? 11 : 4)
        if !s.isMinor { dmg = Int(Double(dmg) * 1.12) }

        var guardBreakNote = ""
        if s.foes[tIdx].spinGuard > 0 {
            if degree == 7 {
                s.foes[tIdx].spinGuard = 0
                dmg += 14
                guardBreakNote = "（叮尖导音震碎离心护盾！）"
            } else {
                s.foes[tIdx].spinGuard = max(0, s.foes[tIdx].spinGuard - 1)
                dmg = max(4, Int(Double(dmg) * 0.72))
            }
        }

        switch degree {
        case 1:
            for i in s.party.indices where s.party[i].alive {
                s.party[i].shield = min(40, s.party[i].shield + 7)
                s.party[i].hp = min(s.party[i].maxHP, s.party[i].hp + 6)
            }
        case 2:
            dmg += 6
        case 3:
            s.isMinor.toggle()
        case 4:
            s.party[actorIdx].floating = true
            s.foes[tIdx].slowTurns = 2
        case 5:
            s.foes[tIdx].brokenArmor = true
            for i in s.foes.indices where i != tIdx && s.foes[i].alive {
                s.foes[i].hp = max(0, s.foes[i].hp - max(4, dmg / 2))
            }
        case 6:
            if !s.chordStaff.isEmpty {
                dmg += 5
                s.light = min(SymCombatState.maxLight, s.light + 1)
            }
        case 7:
            dmg = Int(Double(dmg) * 1.32)
        default:
            break
        }

        s.foes[tIdx].hp = max(0, s.foes[tIdx].hp - dmg)
        var msg = "\(actor.name)奏响【\(buddy.degree) \(buddy.solfege) · \(buddy.name)】：净化 \(dmg) 点\(hitWeak ? "（弱点共鸣！）" : "")\(guardBreakNote)"

        s.chordStaff.append(degree)
        if s.chordStaff.count >= 3 {
            let chord = matchChord(degrees: s.chordStaff, isMinor: s.isMinor)
            s.chordStaff.removeAll()
            s.lastChordBanner = "♪ \(chord.name) ♪"
            if !s.triggeredChords.contains(chord.id) && chord.id != "free_cadence" {
                s.triggeredChords.append(chord.id)
            }
            let chordDmg = Int(Double(actor.atk) * chord.power)
            for i in s.foes.indices where s.foes[i].alive {
                s.foes[i].spinGuard = 0
                s.foes[i].hp = max(0, s.foes[i].hp - chordDmg)
            }
            for i in s.party.indices where s.party[i].alive {
                s.party[i].hp = min(s.party[i].maxHP, s.party[i].hp + chord.heal)
            }
            s.light = min(SymCombatState.maxLight, s.light + chord.lightGain)
            msg += " → 触发【\(chord.name)】全场净化 \(chordDmg) 点，恢复 \(chord.heal) 生命！"
        }

        s.logLines = [msg]
        advanceTurn(&s)
    }

    /// Use a Kiln Consumable (Warm Kelp-Tea / Tidestone Dew / Amber Pitch Bead).
    static func useConsumable(_ s: inout SymCombatState, relicId: String) -> Bool {
        guard s.outcome == .ongoing, let spec = SymData.relic(relicId), spec.kind == "consumable" else { return false }
        for i in s.party.indices where s.party[i].alive {
            s.party[i].hp = min(s.party[i].maxHP, s.party[i].hp + spec.hp)
        }
        s.light = min(SymCombatState.maxLight, s.light + spec.light)
        s.logLines = ["饮用【\(spec.name)】：全队恢复 \(spec.hp) 点生命，灵光 +\(spec.light)！"]
        advanceTurn(&s)
        return true
    }

    // MARK: - Turn Progression & Enemy / 7-Boss Signature Mechanics

    private static func activeIndex(in s: SymCombatState) -> Int? {
        if s.party.indices.contains(s.activeHeroIdx), s.party[s.activeHeroIdx].alive {
            return s.activeHeroIdx
        }
        return s.party.firstIndex { $0.alive }
    }

    private static func targetIndex(in s: SymCombatState) -> Int? {
        if s.foes.indices.contains(s.targetFoeIdx), s.foes[s.targetFoeIdx].alive {
            return s.targetFoeIdx
        }
        return s.foes.firstIndex { $0.alive }
    }

    private static func checkVictory(_ s: inout SymCombatState) -> Bool {
        if s.foes.allSatisfy({ !$0.alive }) {
            let totalXP = s.foes.reduce(0) { acc, f in acc + (SymData.foe(f.specId)?.xp ?? 20) }
            let totalShards = s.foes.reduce(0) { acc, f in acc + (SymData.foe(f.specId)?.shards ?? 12) }
            s.outcome = .purified(xp: totalXP, shards: totalShards, chordsTriggered: s.triggeredChords)
            return true
        }
        return false
    }

    private static func advanceTurn(_ s: inout SymCombatState) {
        if checkVictory(&s) { return }

        if let nextT = s.foes.firstIndex(where: { $0.alive }),
           (!s.foes.indices.contains(s.targetFoeIdx) || !s.foes[s.targetFoeIdx].alive) {
            s.targetFoeIdx = nextT
        }

        var nextHero: Int? = nil
        if s.activeHeroIdx + 1 < s.party.count {
            for idx in (s.activeHeroIdx + 1)..<s.party.count where s.party[idx].alive {
                nextHero = idx
                break
            }
        }

        if let nh = nextHero {
            s.activeHeroIdx = nh
            return
        }

        // Clear previous round's organ note seal before enemies act
        s.sealedDegree = nil
        s.bossMechanicBanner = nil

        // All living heroes acted -> Foes act!
        executeEnemyPhase(&s)
        if checkVictory(&s) { return }

        if s.party.allSatisfy({ !$0.alive }) {
            s.outcome = .exhausted
            return
        }

        s.round += 1
        s.light = min(SymCombatState.maxLight, s.light + 1)
        if s.tide == 2 {
            for i in s.party.indices where s.party[i].alive {
                s.party[i].hp = min(s.party[i].maxHP, s.party[i].hp + 4)
            }
        }
        s.activeHeroIdx = s.party.firstIndex(where: { $0.alive }) ?? 0
    }

    /// Executes each of the 7 Chapter Bosses' distinct signature battlefield mechanics.
    @discardableResult
    static func applyBossSignatureMechanic(_ s: inout SymCombatState, foeIndex fi: Int) -> String? {
        let foe = s.foes[fi]
        guard foe.isBoss else { return nil }
        switch foe.specId {
        case "boss_ch1_foghorn":
            if s.light > 0 {
                s.light = max(0, s.light - 1)
                let note = "【雾号熄灯】锈蚀雾笛吹散了 1 点灯塔灵光！用奥托普攻聚光复燃！"
                s.bossMechanicBanner = note
                return note
            }
        case "boss_ch2_kilnwhale":
            s.tide = (s.tide + 1) % 3
            let note = "【窑鲸掀潮】深海巨尾强行将潮位推至\(tideName(s.tide))！"
            s.bossMechanicBanner = note
            return note
        case "boss_ch3_marionette":
            s.isMinor.toggle()
            let mode = s.isMinor ? "小调·骤雨" : "大调·骄阳"
            let note = "【假面切调】双面偶翻转悲喜，战场强制切入\(mode)！"
            s.bossMechanicBanner = note
            return note
        case "boss_ch4_organ":
            let sealCandidates = s.unlockedBuddies.filter { $0 != foe.weakDegree }
            if let pick = sealCandidates.isEmpty ? nil : sealCandidates[s.round % sealCandidates.count],
               let b = SymData.buddy(pick) {
                s.sealedDegree = pick
                let note = "【闭锁音管】岩灵震闭【\(b.degree) \(b.solfege)】音管一回合，请改奏他音破阵！"
                s.bossMechanicBanner = note
                return note
            }
        case "boss_ch5_conductor":
            if let popped = s.chordStaff.popLast(), let b = SymData.buddy(popped) {
                s.light = min(SymCombatState.maxLight, s.light + 1)
                let note = "【倒带休止】乐长挥棒将和弦槽末音【\(b.degree) \(b.solfege)】倒带回退并返还 1 点灵光！"
                s.bossMechanicBanner = note
                return note
            }
        case "boss_ch6_spindle":
            s.foes[fi].spinGuard = 2
            let note = "【超速离心盾】风旋陀螺张开离心护盾（2层）！用叮尖 [7 Ti] 或三音和弦击碎！"
            s.bossMechanicBanner = note
            return note
        case "boss_ch7_silence":
            switch foe.phaseIndex {
            case 0:
                s.tide = (s.tide + 1) % 3
                s.light = max(0, s.light - 1)
                let note = "【第一乐章·百夜寒潮】潮位翻涌且灯火摇曳（-1灵光），稳住阵脚！"
                s.bossMechanicBanner = note
                return note
            case 1:
                s.isMinor.toggle()
                s.foes[fi].spinGuard = 2
                let note = "【第二乐章·失律迷障】梦魇翻转大小调并凝结离心外壳！"
                s.bossMechanicBanner = note
                return note
            default:
                s.foes[fi].spinGuard = 0
                s.light = min(SymCombatState.maxLight, s.light + 1)
                let note = "【第三乐章·让太阳睡一觉】核心敞开怀抱并赠予 +1 晨曦灵光，奏响八度破晓吧！"
                s.bossMechanicBanner = note
                return note
            }
        default:
            break
        }
        return nil
    }

    private static func executeEnemyPhase(_ s: inout SymCombatState) {
        for fi in s.foes.indices where s.foes[fi].alive {
            let foe = s.foes[fi]
            if foe.slowTurns > 0 {
                s.foes[fi].slowTurns -= 1
                if s.round % 2 == 0 {
                    s.logLines.append("\(foe.name)受挂留陶笛影响，节拍迟缓跳过一击！")
                    continue
                }
            }

            // Trigger Chapter Boss unique battlefield mechanic on even rounds & wave rounds
            if foe.isBoss && (s.round % 2 == 0 || s.round % 3 == 0) {
                if let mechLog = applyBossSignatureMechanic(&s, foeIndex: fi) {
                    s.logLines.append(mechLog)
                }
            }

            let aliveIndices = s.party.indices.filter { s.party[$0].alive }
            guard !aliveIndices.isEmpty else { break }

            let isWaveAttack = foe.isBoss && (s.round % 3 == 0)
            let ebbGuardBonus = (s.tide == 0) ? 3 : 0

            if isWaveAttack {
                var totalDealt = 0
                for pi in aliveIndices {
                    if s.party[pi].floating {
                        s.party[pi].floating = false
                        continue
                    }
                    var raw = max(4, Int(Double(foe.atk) * 0.85) - (s.party[pi].def + ebbGuardBonus))
                    let absorbed = min(s.party[pi].shield, raw)
                    s.party[pi].shield -= absorbed
                    raw -= absorbed
                    s.party[pi].hp = max(0, s.party[pi].hp - raw)
                    totalDealt += raw
                }
                s.logLines.append("【\(foe.name)】掀起失律驻波冲击（全队共受 \(totalDealt) 点震荡）")
                if let phaseBanner = foe.activePhaseText {
                    s.logLines.append(phaseBanner)
                }
            } else {
                let pick = aliveIndices[(s.round + fi) % aliveIndices.count]
                if s.party[pick].floating {
                    s.party[pick].floating = false
                    s.logLines.append("\(s.party[pick].name)借陶笛悬步浮空，轻盈避开了\(foe.name)的冲击！")
                } else {
                    var raw = max(4, foe.atk + (s.round % 3) - (s.party[pick].def + ebbGuardBonus))
                    let absorbed = min(s.party[pick].shield, raw)
                    s.party[pick].shield -= absorbed
                    raw -= absorbed
                    s.party[pick].hp = max(0, s.party[pick].hp - raw)
                    s.logLines.append("\(foe.name)冲撞\(s.party[pick].name)，造成 \(raw) 点失律伤害")
                }
            }
        }
    }

    static func tideName(_ tide: Int) -> String {
        switch tide {
        case 0: return "潮尽·三石（坚磐+3防）"
        case 2: return "满潮·一石（回生+4生命）"
        default: return "半潮·二石（均衡）"
        }
    }

    /// Smart AI move selector (used both for one-tap "自动合奏建议" accessibility & XCTest balance verification).
    static func stepAutoSuggest(_ s: inout SymCombatState, teaAvailable: inout Int) {
        guard s.outcome == .ongoing else { return }
        if let hero = s.currentHero, hero.hp < Int(Double(hero.maxHP) * 0.36), teaAvailable > 0 {
            if useConsumable(&s, relicId: "kelp_tea") {
                teaAvailable -= 1
                return
            }
        }
        let avail = s.unlockedBuddies.filter { $0 != s.sealedDegree }
        if s.light >= 1, !avail.isEmpty {
            var chosen = avail[s.round % avail.count]
            if let tgt = s.currentTarget, tgt.spinGuard > 0, avail.contains(7) {
                chosen = 7
            } else if let tgt = s.currentTarget, avail.contains(tgt.weakDegree), !s.chordStaff.contains(tgt.weakDegree) {
                chosen = tgt.weakDegree
            } else {
                for deg in avail where !s.chordStaff.contains(deg) {
                    chosen = deg; break
                }
            }
            performBuddyNote(&s, degree: chosen)
        } else {
            performHeroBasic(&s)
        }
    }
}
