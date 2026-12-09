import Foundation
import SwiftUI

// MARK: - OTTOSSOM v3.0 60Hz Real-Time One-Thumb Action + Orbital Musical Scale Engine

enum SymActionRunOutcome: Equatable {
    case playing
    case cleared(elapsedSeconds: Int, levelReached: Int, foesPurified: Int, bonusShards: Int)
    case spireEnded(waveReached: Int, foesPurified: Int, shardsEarned: Int)
}

@MainActor
final class SymActionEngine: ObservableObject {
    // Stage & Mode Identity
    let stageSpec: SymStageSpec
    let isEndlessSpire: Bool
    let worldSize: CGSize

    // Player & Party State
    @Published var heroIds: [String]
    @Published var activeHeroIdx: Int = 0
    @Published var playerPos: CGPoint
    @Published var facing: CGPoint = CGPoint(x: 0, y: -1)
    @Published var moveInput: CGPoint = .zero
    @Published var hp: Double
    @Published var maxHP: Double
    @Published var shield: Double = 0
    @Published var baseAtk: Double
    @Published var baseMoveSpeed: CGFloat = 238

    // Dash, Tag-Switch & Chord Ultimate Cooldowns
    @Published var dashCooldown: Double = 0
    @Published var dashMaxCooldown: Double = 1.35
    @Published var invulnTimer: Double = 0
    @Published var tagCooldown: Double = 0
    @Published var chordEnergy: Double = 35       // 0..100
    @Published var isMinorMode: Bool = false
    @Published var tideLevel: Int = 1             // 0..2

    // 7 Orbital Scale Buddies (degree 1..7 -> Star Rank 1..3) & Drafted Boons
    @Published var buddyRanks: [Int: Int] = [:]
    @Published var passiveStacks: [String: Int] = [:]
    var orbitAngle: Double = 0
    private var buddyFireTimers: [Int: Double] = [:]
    private var prismOverloadTimer: Double = 2.8
    private var gemsCollectedCounter: Int = 0

    // In-Run Roguelite Leveling & 3-Choice Boon Drafting
    @Published var runLevel: Int = 1
    @Published var runXP: Int = 0
    @Published var runXPNext: Int = 24
    @Published var pendingBoons: [SymHarmonicBoon] = []

    // Interactive Onboarding & Non-Blocking Toast / Stele Banner
    @Published var onboardingPhase: SymOnboardingPhase = .completed
    @Published var bannerToast: String? = nil
    private var bannerTimer: Double = 0
    @Published var rubbedStele: SymSteleSpec? = nil
    private var steleTimer: Double = 0

    // World Objects, Enemies, Bullets, Telegraphs & Juice VFX
    @Published var obstacles: [SymActionObstacleRect] = []
    @Published var props: [SymActionProp] = []
    @Published var foes: [SymActionFoe] = []
    @Published var bullets: [SymActionBullet] = []
    @Published var telegraphs: [SymBossTelegraph] = []
    @Published var xpGems: [SymXPGem] = []
    @Published var floatingTexts: [SymFloatingText] = []
    @Published var waveFX: [SymActionWaveFX] = []
    @Published var activeChordBurst: SymChordWaveBurst? = nil
    @Published var screenShake: CGFloat = 0

    // Mission Progress & Endless Spire Waves
    @Published var elapsedTime: Double = 0
    @Published var foesPurified: Int = 0
    @Published var bonusShards: Int = 0
    @Published var spireWave: Int = 1
    private var spireSpawnTimer: Double = 1.0
    @Published var outcome: SymActionRunOutcome = .playing

    // Audio throttling so 60fps orbital shots sound musical rather than noisy
    private var lastNoteAudioTime: Double = -1.0

    var activeHeroId: String {
        guard heroIds.indices.contains(activeHeroIdx) else { return "otto" }
        return heroIds[activeHeroIdx]
    }

    var isPausedForChoice: Bool {
        !pendingBoons.isEmpty || outcome != .playing
    }

    var activeChordSpec: SymChordSpec {
        let activeDegrees = buddyRanks.keys.sorted()
        if activeDegrees.count >= 3 {
            let pick = Array(activeDegrees.suffix(3))
            return SymCombatEngine.matchChord(degrees: pick, isMinor: isMinorMode)
        }
        return SymData.shared.chords.first ?? SymChordSpec(
            id: "home_major", name: "归家大三和弦", degrees: [1, 3, 5],
            requireMinor: false, power: 2.35, heal: 24, lightGain: 2,
            desc: "温暖的灯塔主和弦，净化周围一切失律杂音并恢复生命。"
        )
    }

    init(stageSpec: SymStageSpec, save: SymSaveData, forceOnboarding: Bool = false, endlessSpire: Bool = false) {
        let computedSize: CGSize
        let resolvedHeroes: [String]
        if endlessSpire {
            computedSize = CGSize(width: 1180, height: 1180)
            resolvedHeroes = ["otto", "moss", "miemou", "mosto"]
        } else {
            let tall: CGFloat = (stageSpec.kind == "boss" || stageSpec.kind == "vault") ? 1900 : 1720
            computedSize = CGSize(width: 960, height: tall)
            resolvedHeroes = stageSpec.heroes.isEmpty ? ["otto"] : stageSpec.heroes
        }

        let firstHero = resolvedHeroes.first ?? "otto"
        let heroStats = save.stats(for: firstHero)
        let scaledMaxHP = Double(heroStats.maxHP * 2 + 44)
        let spawnPos = endlessSpire
            ? CGPoint(x: 590, y: 590)
            : CGPoint(x: 480, y: computedSize.height - 170)

        self.stageSpec = stageSpec
        self.isEndlessSpire = endlessSpire
        self.worldSize = computedSize
        self.heroIds = resolvedHeroes
        self.hp = scaledMaxHP
        self.maxHP = scaledMaxHP
        self.baseAtk = Double(heroStats.atk) + 7.0
        self.playerPos = spawnPos
        self.isMinorMode = stageSpec.initMinor
        self.tideLevel = stageSpec.initTide

        let runTutorial = !endlessSpire && (forceOnboarding || (stageSpec.id == "c1_s1" && !save.completedActionOnboarding))
        if runTutorial {
            self.onboardingPhase = .dragToBeacon
            self.chordEnergy = 25
        } else if endlessSpire {
            self.onboardingPhase = .completed
            self.buddyRanks = [1: 1, 2: 1, 3: 1]
            self.chordEnergy = 60
        } else {
            self.onboardingPhase = .completed
            var initialBuddies = stageSpec.buddies
            if initialBuddies.isEmpty && stageSpec.chapter == 1 && stageSpec.index >= 2 {
                initialBuddies = [1]
            }
            for deg in initialBuddies {
                self.buddyRanks[deg] = 1
            }
            self.chordEnergy = 45
        }

        if endlessSpire {
            buildEndlessArena()
        } else if runTutorial || stageSpec.id == "c1_s1" {
            buildPrologueStage(tutorialActive: runTutorial)
        } else {
            buildExpeditionStage()
        }
    }

    // MARK: - Handcrafted Prologue & Multi-Zone Island Builders

    private func buildPrologueStage(tutorialActive: Bool) {
        let w = worldSize.width
        // Water borders along left & right shores of the lighthouse pier
        obstacles = [
            SymActionObstacleRect(id: "shore_l", rect: CGRect(x: 0, y: 0, width: 170, height: worldSize.height), isWater: true),
            SymActionObstacleRect(id: "shore_r", rect: CGRect(x: w - 170, y: 0, width: 170, height: worldSize.height), isWater: true)
        ]

        // Step 1: First dimmed Beacon Lantern + Frost Barrier right ahead
        props.append(SymActionProp(id: "beacon_1", kind: .beaconLantern, pos: CGPoint(x: 480, y: 1290), radius: 34))
        props.append(SymActionProp(id: "frost_1", kind: .frostBarrier, pos: CGPoint(x: 480, y: 1130), radius: 58))

        // Step 2: Shivering Red Ceramic Bell [1 Do Taono] waiting behind the frost barrier
        props.append(SymActionProp(id: "cradle_do", kind: .buddyCradle(1), pos: CGPoint(x: 480, y: 960), radius: 36))

        // Step 3: Second Beacon + Lore Stele + Healing Kelp-Tea Hearth + Treasure Chest in mid-plaza
        props.append(SymActionProp(id: "beacon_2", kind: .beaconLantern, pos: CGPoint(x: 310, y: 720), radius: 34))
        if let steleId = stageSpec.stele {
            props.append(SymActionProp(id: "stele_main", kind: .loreStele(steleId), pos: CGPoint(x: 650, y: 720), radius: 34))
        }
        props.append(SymActionProp(id: "chest_main", kind: .treasureChest(stageSpec.chestRelic), pos: CGPoint(x: 640, y: 470), radius: 32))

        // Step 4: Dawn Portal at the northern lighthouse crest
        props.append(SymActionProp(id: "portal_exit", kind: .dawnPortal, pos: CGPoint(x: 480, y: 210), radius: 52))

        // Gentle onboarding noise spirits in mid & north plazas
        spawnFoe(specId: "static_mote", at: CGPoint(x: 410, y: 740), hpScale: 0.72)
        spawnFoe(specId: "static_mote", at: CGPoint(x: 555, y: 710), hpScale: 0.72)
        spawnFoe(specId: "static_mote", at: CGPoint(x: 480, y: 640), hpScale: 0.75)
        spawnFoe(specId: "frost_husk", at: CGPoint(x: 480, y: 390), hpScale: 0.80)

        if !tutorialActive {
            buddyRanks[1] = 1
        }
    }

    private func buildExpeditionStage() {
        let w = worldSize.width
        let h = worldSize.height
        let ch = stageSpec.chapter
        let idx = stageSpec.index

        // Scenic island shoreline & alternating river/chasm narrows
        obstacles = [
            SymActionObstacleRect(id: "shore_l", rect: CGRect(x: 0, y: 0, width: 120, height: h), isWater: true),
            SymActionObstacleRect(id: "shore_r", rect: CGRect(x: w - 120, y: 0, width: 120, height: h), isWater: true),
            SymActionObstacleRect(id: "river_l1", rect: CGRect(x: 120, y: h - 560, width: 250, height: 84), isWater: true),
            SymActionObstacleRect(id: "river_r1", rect: CGRect(x: w - 370, y: h - 560, width: 250, height: 84), isWater: true)
        ]

        // Bridge mechanism across the first narrows (tailored to chapter mechanics & unlocked heroes)
        let bridgePos = CGPoint(x: w * 0.5, y: h - 518)
        if stageSpec.heroes.contains("moss") && idx % 2 == 0 {
            props.append(SymActionProp(id: "bridge_1", kind: .vineChasm, pos: bridgePos, radius: 54))
        } else if stageSpec.heroes.contains("miemou") && ch >= 2 {
            props.append(SymActionProp(id: "bridge_1", kind: .tidalCauseway, pos: bridgePos, radius: 54))
        } else {
            props.append(SymActionProp(id: "bridge_1", kind: .frostBarrier, pos: bridgePos, radius: 54))
        }

        // Three Beacon Lanterns across South, Mid, and North Plazas
        let beaconCoords = [
            CGPoint(x: 290, y: h - 340),
            CGPoint(x: w - 280, y: h * 0.52),
            CGPoint(x: 300, y: 520)
        ]
        for (bi, pt) in beaconCoords.enumerated() {
            props.append(SymActionProp(id: "beacon_\(bi)", kind: .beaconLantern, pos: pt, radius: 34))
        }

        // Chapter-signature interactive playground objects!
        if ch >= 4 || stageSpec.kind == "vault" {
            // Crystal Echo Prisms that split player shots into 4-way laser crosses!
            props.append(SymActionProp(id: "prism_a", kind: .echoPrism, pos: CGPoint(x: 300, y: h * 0.48), radius: 30))
            props.append(SymActionProp(id: "prism_b", kind: .echoPrism, pos: CGPoint(x: w - 300, y: 420), radius: 30))
        }

        if stageSpec.heroes.contains("moss") && idx % 3 == 1 {
            // Pushable Resonance Boulder + Golden Rune Socket
            props.append(SymActionProp(id: "socket_1", kind: .runeSocket, pos: CGPoint(x: 480, y: h * 0.46), radius: 34))
            props.append(SymActionProp(id: "boulder_1", kind: .resonanceBoulder, pos: CGPoint(x: 480, y: h * 0.46 + 115), radius: 28))
        }

        // Shatterable Crystal Clusters loaded with XP Gems & Chord Energy
        props.append(SymActionProp(id: "crys_1", kind: .crystalCluster, pos: CGPoint(x: w - 270, y: h - 350), radius: 30))
        props.append(SymActionProp(id: "crys_2", kind: .crystalCluster, pos: CGPoint(x: 260, y: h * 0.57), radius: 30))

        // Wild Buddy Cradle if a chapter-newly-featured buddy can be awakened mid-stage for extra hype
        let chapterUnlocked = SymData.chapter(ch)?.unlockedBuddies ?? [1]
        if let newestDeg = chapterUnlocked.last, !buddyRanks.keys.contains(newestDeg) {
            props.append(SymActionProp(id: "cradle_\(newestDeg)", kind: .buddyCradle(newestDeg), pos: CGPoint(x: 480, y: h - 410), radius: 36))
        }

        // Lore Stele, Treasure Chest & Warm Kelp-Tea Hearth
        if let steleId = stageSpec.stele {
            props.append(SymActionProp(id: "stele_stage", kind: .loreStele(steleId), pos: CGPoint(x: 245, y: h * 0.40), radius: 34))
        }
        props.append(SymActionProp(id: "chest_stage", kind: .treasureChest(stageSpec.chestRelic), pos: CGPoint(x: w - 245, y: h * 0.37), radius: 32))
        props.append(SymActionProp(id: "hearth_1", kind: .healingHearth, pos: CGPoint(x: 480, y: 630), radius: 32))

        // Northern Dawn Portal
        props.append(SymActionProp(id: "portal_exit", kind: .dawnPortal, pos: CGPoint(x: w * 0.5, y: 195), radius: 54))

        // Enemy Packs & Chapter Boss
        let pool = ["static_mote", "frost_husk", "offbeat_moth", "mirror_fang", "echo_wraith", "gale_shard"]
        let tierMax = min(pool.count, ch + 1)
        let chapterScale = 0.85 + Double(ch - 1) * 0.22 + (stageSpec.kind == "vault" ? 0.25 : 0.0)

        let packCenters = [
            CGPoint(x: 480, y: h - 350),
            CGPoint(x: 370, y: h * 0.54),
            CGPoint(x: 590, y: h * 0.49),
            CGPoint(x: 480, y: 470)
        ]
        for (pi, center) in packCenters.enumerated() {
            let count = (stageSpec.kind == "vault") ? 3 : 2
            for k in 0..<count {
                let fid = pool[(pi + k + idx) % tierMax]
                let ang = Double(k) * (2.0 * .pi / Double(count))
                let spawnPt = CGPoint(x: center.x + CGFloat(cos(ang)) * 68, y: center.y + CGFloat(sin(ang)) * 52)
                spawnFoe(specId: fid, at: spawnPt, hpScale: chapterScale)
            }
        }

        if let bossId = stageSpec.bossId {
            spawnFoe(specId: bossId, at: CGPoint(x: w * 0.5, y: 340), hpScale: 1.0)
        }
    }

    private func buildEndlessArena() {
        let w = worldSize.width
        let h = worldSize.height
        // Four corner Echo Prisms + central Warm Hearth for high-skill bullet-heaven play
        let corners = [
            CGPoint(x: 270, y: 270),
            CGPoint(x: w - 270, y: 270),
            CGPoint(x: 270, y: h - 270),
            CGPoint(x: w - 270, y: h - 270)
        ]
        for (i, pt) in corners.enumerated() {
            props.append(SymActionProp(id: "spire_prism_\(i)", kind: .echoPrism, pos: pt, radius: 30))
        }
        props.append(SymActionProp(id: "spire_hearth", kind: .healingHearth, pos: CGPoint(x: w * 0.5, y: h * 0.5 - 180), radius: 34))
        spawnSpireWave(1)
    }

    func spawnFoe(specId: String, at pt: CGPoint, hpScale: Double = 1.0) {
        let spec = SymData.foe(specId)
        let isBoss = spec?.boss ?? specId.hasPrefix("boss_")
        let baseHP = Double(spec?.hp ?? 46) * (isBoss ? 1.35 : 0.92) * hpScale
        let baseAtk = Double(spec?.atk ?? 10) * (isBoss ? 0.95 : 0.80)
        let speed: CGFloat = isBoss ? 86 : CGFloat(68 + (spec?.spd ?? 6) * 6)
        let foe = SymActionFoe(
            id: "\(specId)_\(UUID().uuidString.prefix(6))",
            specId: specId,
            name: spec?.name ?? "失律裂影",
            sprite: spec?.sprite ?? "foe_shade",
            isBoss: isBoss,
            weakDegree: spec?.weakDegree ?? 1,
            pos: pt,
            radius: isBoss ? 52 : 24,
            hp: max(18, baseHP),
            maxHP: max(18, baseHP),
            atk: max(6, baseAtk),
            moveSpeed: speed,
            attackCooldown: isBoss ? 1.8 : 2.3,
            spinShield: (specId == "boss_ch6_spindle") ? 2 : 0
        )
        foes.append(foe)
    }

    private func spawnSpireWave(_ wave: Int) {
        let pool = ["static_mote", "frost_husk", "offbeat_moth", "mirror_fang", "echo_wraith", "gale_shard"]
        let bossPool = ["boss_ch1_foghorn", "boss_ch2_kilnwhale", "boss_ch3_marionette", "boss_ch4_organ", "boss_ch5_conductor", "boss_ch6_spindle", "boss_ch7_silence"]
        let scale = 0.85 + Double(wave - 1) * 0.18
        let count = min(10, 4 + wave)
        for i in 0..<count {
            let ang = Double(i) * (2.0 * .pi / Double(count)) + Double(wave) * 0.4
            let dist: CGFloat = 340
            let rawX = min(worldSize.width - 90, max(90, playerPos.x + CGFloat(cos(ang)) * dist))
            let rawY = min(worldSize.height - 90, max(90, playerPos.y + CGFloat(sin(ang)) * dist))
            let fid = pool[(wave + i) % pool.count]
            spawnFoe(specId: fid, at: CGPoint(x: rawX, y: rawY), hpScale: scale)
        }
        if wave % 5 == 0 {
            let bId = bossPool[((wave / 5) - 1) % bossPool.count]
            spawnFoe(specId: bId, at: CGPoint(x: worldSize.width * 0.5, y: 240), hpScale: 0.85 + Double(wave) * 0.1)
            showBanner("回响试炼第 \(wave) 波 · 首领降临！")
            SymHaptics.shared.playBossMechanic()
        } else {
            showBanner("第 \(wave) 波失律潮涌来袭")
        }
    }

    // MARK: - Objective Guidance & Golden Guiding Wind Waypoint

    var beaconsProgress: (lit: Int, total: Int) {
        let all = props.filter { $0.kind == .beaconLantern }
        let lit = all.filter(\.activated).count
        return (lit, all.count)
    }

    var bossAlive: SymActionFoe? {
        foes.first { $0.isBoss && $0.hp > 0 }
    }

    var isPortalReady: Bool {
        if isEndlessSpire { return false }
        let bp = beaconsProgress
        let beaconsDone = (bp.total == 0) || (bp.lit >= bp.total)
        let bossDone = (bossAlive == nil)
        if onboardingPhase != .completed && onboardingPhase != .castChordAndPortal {
            return false
        }
        return beaconsDone && bossDone
    }

    var objectiveSummaryText: String {
        if isEndlessSpire {
            return "无尽回响 · 第 \(spireWave) 波 · 已净化 \(foesPurified)"
        }
        if onboardingPhase != .completed {
            return onboardingPhase.stepBadge
        }
        let bp = beaconsProgress
        if bp.lit < bp.total {
            return "目标：走近点亮引航音灯 \(bp.lit)/\(bp.total)"
        }
        if let boss = bossAlive {
            return "首领战：净化「\(boss.name)」"
        }
        return "目标已达成：顺金色风标走入北侧「破晓拱门」！"
    }

    /// Exact world target for the player's underfoot Golden Guiding Wind chevron (impossible to get lost!).
    var guidingWaypoint: CGPoint? {
        if isEndlessSpire {
            return foes.min(by: { hypot($0.pos.x - playerPos.x, $0.pos.y - playerPos.y) < hypot($1.pos.x - playerPos.x, $1.pos.y - playerPos.y) })?.pos
        }
        switch onboardingPhase {
        case .dragToBeacon:
            return props.first { $0.id == "beacon_1" }?.pos
        case .wakeTaonoBuddy:
            return props.first { if case .buddyCradle = $0.kind { return !$0.activated }; return false }?.pos
        case .orbitalAndDash:
            if let f = foes.first { return f.pos }
            if let g = xpGems.first { return g.pos }
            return props.first { $0.id == "beacon_2" }?.pos
        case .castChordAndPortal, .completed:
            break
        }
        if let unlit = props.filter({ $0.kind == .beaconLantern && !$0.activated })
            .min(by: { hypot($0.pos.x - playerPos.x, $0.pos.y - playerPos.y) < hypot($1.pos.x - playerPos.x, $1.pos.y - playerPos.y) }) {
            return unlit.pos
        }
        if let boss = bossAlive {
            return boss.pos
        }
        return props.first { $0.kind == .dawnPortal }?.pos
    }

    // MARK: - 60Hz Deterministic Simulation Loop

    func tick(dt rawDt: Double) {
        guard !isPausedForChoice else { return }
        let dt = min(0.05, max(0.001, rawDt))
        elapsedTime += dt

        // Cooldowns & timers
        if dashCooldown > 0 { dashCooldown = max(0, dashCooldown - dt) }
        if invulnTimer > 0 { invulnTimer = max(0, invulnTimer - dt) }
        if tagCooldown > 0 { tagCooldown = max(0, tagCooldown - dt) }
        if screenShake > 0 { screenShake = max(0, screenShake - CGFloat(dt * 28)) }
        if bannerTimer > 0 {
            bannerTimer -= dt
            if bannerTimer <= 0 { bannerToast = nil }
        }
        if steleTimer > 0 {
            steleTimer -= dt
            if steleTimer <= 0 { rubbedStele = nil }
        }

        // Passive Kelp Vitality regeneration
        if let regenStacks = passiveStacks["boon_kelp_vitality"], regenStacks > 0, hp < maxHP {
            hp = min(maxHP, hp + Double(regenStacks) * 3.2 * dt)
        }

        updatePlayerMovement(dt: dt)
        updateInteractiveProps(dt: dt)
        updateOrbitalBuddies(dt: dt)
        updateBullets(dt: dt)
        updateFoesAndTelegraphs(dt: dt)
        updateXPGemsAndVFX(dt: dt)

        if isEndlessSpire {
            spireSpawnTimer -= dt
            if foes.count <= 2 && spireSpawnTimer <= 0 {
                spireWave += 1
                spireSpawnTimer = 4.0
                spawnSpireWave(spireWave)
            }
        }
    }

    // MARK: - Player Movement, Hero Tag-Switch, Dash Parry & Super-Chord Ultimate

    private func updatePlayerMovement(dt: Double) {
        let mag = hypot(moveInput.x, moveInput.y)
        guard mag > 0.04 else { return }
        let dir = CGPoint(x: moveInput.x / mag, y: moveInput.y / mag)
        facing = dir
        let speedMult: CGFloat = (activeHeroId == "mosto") ? 1.18 : 1.0
        let step = baseMoveSpeed * speedMult * min(1.0, mag) * CGFloat(dt)

        let candX = CGPoint(x: playerPos.x + dir.x * step, y: playerPos.y)
        if canStand(at: candX) { playerPos.x = candX.x }

        let candY = CGPoint(x: playerPos.x, y: playerPos.y + dir.y * step)
        if canStand(at: candY) { playerPos.y = candY.y }
    }

    private func canStand(at pt: CGPoint) -> Bool {
        let pad: CGFloat = 24
        guard pt.x >= pad, pt.y >= pad, pt.x <= worldSize.width - pad, pt.y <= worldSize.height - pad else {
            return false
        }
        // Check active bridge pads first (bridges override water obstacles beneath them!)
        let onOpenBridge = props.contains { p in
            (p.kind == .vineChasm || p.kind == .tidalCauseway || p.kind == .frostBarrier) &&
            p.activated &&
            hypot(p.pos.x - pt.x, p.pos.y - pt.y) < p.radius + 16
        }
        if !onOpenBridge && activeHeroId != "mosto" && invulnTimer <= 0.05 {
            for obs in obstacles {
                if obs.rect.insetBy(dx: -12, dy: -12).contains(pt) {
                    return false
                }
            }
        }
        for p in props where p.blocksMovement {
            if hypot(p.pos.x - pt.x, p.pos.y - pt.y) < p.radius + 12 {
                return false
            }
        }
        return true
    }

    func switchHero(to index: Int) {
        guard heroIds.indices.contains(index), index != activeHeroIdx, tagCooldown <= 0 else { return }
        activeHeroIdx = index
        tagCooldown = 1.6
        invulnTimer = max(invulnTimer, 0.35)
        let hid = activeHeroId
        let hName = SymData.hero(hid)?.name ?? hid
        waveFX.append(SymActionWaveFX(pos: playerPos, maxRadius: 125, colorHex: 0xF2C062))
        spawnFloatingText("切换 \(hName)!", at: playerPos, colorHex: 0xFFD77A, scale: 1.1)
        SymHaptics.shared.playHeroAction(hid)
        // Tag-in shockwave knocks back nearby enemies
        for i in foes.indices {
            let d = hypot(foes[i].pos.x - playerPos.x, foes[i].pos.y - playerPos.y)
            if d < 125 {
                damageFoe(index: i, amount: baseAtk * 1.1, colorHex: 0xF2C062, knockback: 38)
            }
        }
    }

    func triggerDashSkill(aimOverride: CGPoint? = nil) {
        guard dashCooldown <= 0, !isPausedForChoice else { return }
        let novaRanks = passiveStacks["boon_lantern_nova", default: 0]
        let cdScale = pow(0.78, Double(novaRanks))
        dashCooldown = max(0.55, dashMaxCooldown * cdScale)
        invulnTimer = 0.45

        if let aim = aimOverride, hypot(aim.x, aim.y) > 0.1 {
            let m = hypot(aim.x, aim.y)
            facing = CGPoint(x: aim.x / m, y: aim.y / m)
        } else if hypot(moveInput.x, moveInput.y) < 0.1,
                  let nearest = foes.min(by: { hypot($0.pos.x - playerPos.x, $0.pos.y - playerPos.y) < hypot($1.pos.x - playerPos.x, $1.pos.y - playerPos.y) }) {
            let dx = nearest.pos.x - playerPos.x
            let dy = nearest.pos.y - playerPos.y
            let m = max(1, hypot(dx, dy))
            facing = CGPoint(x: dx / m, y: dy / m)
        }

        let startPos = playerPos
        let dashDist: CGFloat = (activeHeroId == "mosto") ? 148 : 112
        for stepIdx in 1...6 {
            let frac = CGFloat(stepIdx) / 6.0
            let cand = CGPoint(x: startPos.x + facing.x * dashDist * frac, y: startPos.y + facing.y * dashDist * frac)
            if canStand(at: cand) {
                playerPos = cand
            }
        }

        if novaRanks > 0 {
            shield = min(maxHP * 0.6, shield + Double(12 * novaRanks))
        }
        if passiveStacks["boon_echo_mine", default: 0] > 0 {
            spawnEchoMine(at: startPos)
            spawnEchoMine(at: playerPos)
        }

        let blastR: CGFloat = 155 * (1.0 + CGFloat(novaRanks) * 0.28)
        let heroCol: UInt32
        switch activeHeroId {
        case "otto":
            heroCol = 0xFFD77A
            shield = min(maxHP * 0.6, shield + 10)
        case "moss":
            heroCol = 0x8CCBA5
        case "miemou":
            heroCol = 0x7DD3FC
            tideLevel = (tideLevel + 1) % 3
            hp = min(maxHP, hp + 8)
        default: // mosto
            heroCol = 0xBCA3FF
            // Fire 3 homing violet crown-sparks!
            for k in -1...1 {
                let ang = atan2(facing.y, facing.x) + CGFloat(k) * 0.32
                bullets.append(SymActionBullet(
                    fromPlayer: true,
                    pos: playerPos,
                    vel: CGPoint(x: cos(ang) * 420, y: sin(ang) * 420),
                    radius: 9,
                    damage: baseAtk * 1.45,
                    colorHex: 0xBCA3FF,
                    ttl: 1.8,
                    homing: true
                ))
            }
        }

        waveFX.append(SymActionWaveFX(pos: playerPos, maxRadius: blastR, colorHex: heroCol))
        screenShake = 6
        SymHaptics.shared.playHeroAction(activeHeroId)
        SymAudio.shared.playTideShift(level: tideLevel)

        // Shatter nearby crystals, melt frost barriers & damage/stun enemies
        for i in props.indices {
            let d = hypot(props[i].pos.x - playerPos.x, props[i].pos.y - playerPos.y)
            guard d <= blastR + props[i].radius else { continue }
            if props[i].kind == .crystalCluster && !props[i].activated {
                shatterCrystal(at: i)
            } else if props[i].kind == .frostBarrier && !props[i].activated && (activeHeroId == "otto" || activeHeroId == "mosto") {
                props[i].activated = true
                spawnFloatingText("寒霜融化!", at: props[i].pos, colorHex: 0xFFD77A)
            }
        }

        for fi in foes.indices {
            let d = hypot(foes[fi].pos.x - playerPos.x, foes[fi].pos.y - playerPos.y)
            if d <= blastR + foes[fi].radius {
                if activeHeroId == "moss" { foes[fi].stunTimer = 1.4 }
                damageFoe(index: fi, amount: baseAtk * 1.65, colorHex: heroCol, knockback: 54)
            }
        }

        // Parry / Vaporize enemy projectiles (3x reflect on Golden Orbs, Mie & Mou, or Parry Mirror boon!)
        let canReflectAll = (activeHeroId == "miemou") || (passiveStacks["boon_parry_reflect", default: 0] > 0)
        var parriedCount = 0
        for bi in bullets.indices.reversed() where !bullets[bi].fromPlayer {
            let d = hypot(bullets[bi].pos.x - playerPos.x, bullets[bi].pos.y - playerPos.y)
            if d <= blastR + 18 {
                if bullets[bi].parryableGold || canReflectAll {
                    bullets[bi].fromPlayer = true
                    bullets[bi].vel = CGPoint(x: -bullets[bi].vel.x * 1.7, y: -bullets[bi].vel.y * 1.7)
                    bullets[bi].damage = max(baseAtk * 3.2, bullets[bi].damage * 3.0)
                    bullets[bi].colorHex = 0xFFD77A
                    bullets[bi].homing = true
                    bullets[bi].ttl = 2.2
                    parriedCount += 1
                } else {
                    bullets.remove(at: bi)
                }
            }
        }
        if parriedCount > 0 {
            gainChordEnergy(18)
            spawnFloatingText("完美弹反 ×\(parriedCount)!", at: playerPos, colorHex: 0xFFD77A, scale: 1.25)
            SymAudio.shared.playSuccess()
        }
    }

    func triggerSuperChord() {
        guard chordEnergy >= 100, !isPausedForChoice else { return }
        let chord = activeChordSpec
        let hasteRanks = passiveStacks["boon_chord_haste", default: 0]
        chordEnergy = hasteRanks > 0 ? 30 : 0
        if hasteRanks > 0 { dashCooldown = 0 }

        activeChordBurst = SymChordWaveBurst(
            chordName: chord.name,
            degrees: chord.degrees,
            isMinor: isMinorMode,
            at: Date()
        )
        SymAudio.shared.playChord(chord.degrees, isMinor: isMinorMode)
        SymHaptics.shared.playChordCrescendo(isMinor: isMinorMode, chordId: chord.id)
        screenShake = 12

        let healAmt = Double(chord.heal) + maxHP * 0.18
        hp = min(maxHP, hp + healAmt)
        shield = min(maxHP * 0.6, shield + 18)
        waveFX.append(SymActionWaveFX(pos: playerPos, maxRadius: 420, colorHex: 0xFFD77A, duration: 0.65))
        spawnFloatingText("♪ \(chord.name)!", at: CGPoint(x: playerPos.x, y: playerPos.y - 36), colorHex: 0xFFD77A, scale: 1.35)

        // Clear enemy bullets & unleash screen-wide harmonic purification
        bullets.removeAll { !$0.fromPlayer }
        let ultDamage = baseAtk * chord.power * 2.35
        for fi in foes.indices.reversed() {
            let d = hypot(foes[fi].pos.x - playerPos.x, foes[fi].pos.y - playerPos.y)
            if d < 560 {
                foes[fi].spinShield = 0
                foes[fi].stunTimer = max(foes[fi].stunTimer, 1.5)
                damageFoe(index: fi, amount: ultDamage, colorHex: 0xFFD77A, knockback: 65)
            }
        }
        for pi in props.indices where props[pi].kind == .crystalCluster && !props[pi].activated {
            if hypot(props[pi].pos.x - playerPos.x, props[pi].pos.y - playerPos.y) < 460 {
                shatterCrystal(at: pi)
            }
        }
    }

    func drinkKelpTea(store: SymSaveStore) -> Bool {
        let count = store.data.consumables["kelp_tea", default: 0]
        guard count > 0, hp < maxHP || chordEnergy < 100 else { return false }
        store.data.consumables["kelp_tea"] = count - 1
        hp = min(maxHP, hp + maxHP * 0.55)
        gainChordEnergy(35)
        waveFX.append(SymActionWaveFX(pos: playerPos, maxRadius: 110, colorHex: 0x45E6BB))
        spawnFloatingText("海带暖茶 +生命!", at: playerPos, colorHex: 0x45E6BB, scale: 1.15)
        SymAudio.shared.playSuccess()
        return true
    }

    // MARK: - Automatic Proximity Landmarks & Onboarding Progression

    private func updateInteractiveProps(dt: Double) {
        let portalUnlocked = isPortalReady
        for i in props.indices {
            let d = hypot(props[i].pos.x - playerPos.x, props[i].pos.y - playerPos.y)

            switch props[i].kind {
            case .beaconLantern:
                guard !props[i].activated else { continue }
                let reach: CGFloat = (activeHeroId == "otto") ? 130 : 92
                if d <= reach {
                    props[i].progress = min(1.0, props[i].progress + dt * 2.8)
                    if props[i].progress >= 1.0 {
                        props[i].activated = true
                        gainChordEnergy(22)
                        waveFX.append(SymActionWaveFX(pos: props[i].pos, maxRadius: 165, colorHex: 0xFFD77A))
                        let bp = beaconsProgress
                        spawnFloatingText("点亮引航灯 \(bp.lit)/\(bp.total)!", at: props[i].pos, colorHex: 0xFFD77A, scale: 1.2)
                        SymAudio.shared.playDegree(1, isMinor: isMinorMode)
                        SymHaptics.shared.playBuddy(1)
                        // Lighting beacon_1 melts nearby frost_1 in the Prologue automatically!
                        if props[i].id == "beacon_1" {
                            for fi in props.indices where props[fi].id == "frost_1" {
                                props[fi].activated = true
                            }
                            if onboardingPhase == .dragToBeacon {
                                onboardingPhase = .wakeTaonoBuddy
                            }
                        }
                    }
                }

            case .frostBarrier:
                guard !props[i].activated else { continue }
                if activeHeroId == "otto" && d <= props[i].radius + 95 {
                    props[i].progress = min(1.0, props[i].progress + dt * 2.2)
                    if props[i].progress >= 1.0 {
                        props[i].activated = true
                        waveFX.append(SymActionWaveFX(pos: props[i].pos, maxRadius: 120, colorHex: 0xFFD77A))
                        spawnFloatingText("暖光融开寒霜!", at: props[i].pos, colorHex: 0xFFD77A)
                        SymAudio.shared.playSuccess()
                    }
                }

            case .vineChasm:
                guard !props[i].activated else { continue }
                if d <= props[i].radius + 78 {
                    let rate = (activeHeroId == "moss") ? 3.2 : 1.5
                    props[i].progress = min(1.0, props[i].progress + dt * rate)
                    if props[i].progress >= 1.0 {
                        props[i].activated = true
                        waveFX.append(SymActionWaveFX(pos: props[i].pos, maxRadius: 110, colorHex: 0x8CCBA5))
                        spawnFloatingText("薄荷藤桥生长!", at: props[i].pos, colorHex: 0x8CCBA5)
                        SymAudio.shared.playDegree(4, isMinor: false)
                    }
                }

            case .tidalCauseway:
                guard !props[i].activated else { continue }
                if d <= props[i].radius + 82 {
                    let rate = (activeHeroId == "miemou") ? 3.2 : 1.5
                    props[i].progress = min(1.0, props[i].progress + dt * rate)
                    if props[i].progress >= 1.0 {
                        props[i].activated = true
                        waveFX.append(SymActionWaveFX(pos: props[i].pos, maxRadius: 120, colorHex: 0x38BDF8))
                        spawnFloatingText("三石潮退·古桥浮现!", at: props[i].pos, colorHex: 0x7DD3FC)
                        SymAudio.shared.playTideShift(level: 0)
                    }
                }

            case .resonanceBoulder:
                guard !props[i].activated else { continue }
                if d <= props[i].radius + 26 {
                    let pushDir = facing
                    props[i].pos.x += pushDir.x * CGFloat(dt) * 165
                    props[i].pos.y += pushDir.y * CGFloat(dt) * 165
                    if let sockIdx = props.firstIndex(where: { $0.kind == .runeSocket && !$0.activated }),
                       hypot(props[sockIdx].pos.x - props[i].pos.x, props[sockIdx].pos.y - props[i].pos.y) < 42 {
                        props[i].pos = props[sockIdx].pos
                        props[i].activated = true
                        props[sockIdx].activated = true
                        gainChordEnergy(30)
                        spawnFloatingText("共鸣圆石归位!", at: props[i].pos, colorHex: 0xFFD77A, scale: 1.2)
                        SymAudio.shared.playSuccess()
                        for gi in props.indices where props[gi].kind == .sealGate {
                            props[gi].activated = true
                        }
                    }
                }

            case .buddyCradle(let deg):
                guard !props[i].activated else { continue }
                if d <= props[i].radius + 36 {
                    props[i].activated = true
                    buddyRanks[deg] = max(1, buddyRanks[deg, default: 0] + 1)
                    let bName = SymData.buddy(deg)?.name ?? "音符伙伴"
                    waveFX.append(SymActionWaveFX(pos: props[i].pos, maxRadius: 150, colorHex: 0xFF7B88))
                    spawnFloatingText("【\(deg) \(bName)】加入环绕星轨!", at: props[i].pos, colorHex: 0xFFD77A, scale: 1.25)
                    SymAudio.shared.playDegree(deg, isMinor: isMinorMode)
                    SymHaptics.shared.playBuddy(deg)
                    if onboardingPhase == .wakeTaonoBuddy {
                        onboardingPhase = .orbitalAndDash
                    }
                }

            case .treasureChest:
                guard !props[i].activated else { continue }
                if d <= props[i].radius + 32 {
                    props[i].activated = true
                    bonusShards += 15
                    waveFX.append(SymActionWaveFX(pos: props[i].pos, maxRadius: 130, colorHex: 0xF2C062))
                    spawnFloatingText("开启窑藏 +15陶片!", at: props[i].pos, colorHex: 0xF2C062, scale: 1.2)
                    SymAudio.shared.playSuccess()
                    presentThreeBoons()
                }

            case .loreStele(let steleId):
                guard !props[i].activated else { continue }
                if d <= props[i].radius + 36 {
                    props[i].activated = true
                    bonusShards += 8
                    if let st = SymData.stele(steleId) {
                        rubbedStele = st
                        steleTimer = 5.5
                    }
                    spawnFloatingText("拓印古谱碑 +8陶片", at: props[i].pos, colorHex: 0xBCA3FF)
                    SymAudio.shared.playDegree(6, isMinor: false)
                }

            case .healingHearth:
                guard !props[i].activated else { continue }
                if d <= props[i].radius + 32 {
                    props[i].activated = true
                    hp = min(maxHP, hp + maxHP * 0.5)
                    gainChordEnergy(25)
                    waveFX.append(SymActionWaveFX(pos: props[i].pos, maxRadius: 120, colorHex: 0x45E6BB))
                    spawnFloatingText("暖茶恢复生命!", at: props[i].pos, colorHex: 0x45E6BB)
                    SymAudio.shared.playSuccess()
                }

            case .dawnPortal:
                props[i].activated = portalUnlocked
                if portalUnlocked && d <= props[i].radius + 14 {
                    onboardingPhase = .completed
                    SymAudio.shared.playSuccess()
                    Haptic.success()
                    outcome = .cleared(
                        elapsedSeconds: max(1, Int(elapsedTime)),
                        levelReached: runLevel,
                        foesPurified: foesPurified,
                        bonusShards: bonusShards
                    )
                }

            default:
                break
            }
        }
    }

    // MARK: - 7 Orbital Scale Buddies Real-Time Weapons

    func orbitalPosition(for degree: Int, index: Int, total: Int) -> CGPoint {
        guard total > 0 else { return playerPos }
        let angle = orbitAngle + (Double(index) * 2.0 * .pi / Double(total))
        let r: CGFloat = 64
        return CGPoint(
            x: playerPos.x + CGFloat(cos(angle)) * r,
            y: playerPos.y + CGFloat(sin(angle)) * r
        )
    }

    private func updateOrbitalBuddies(dt: Double) {
        let hasteStacks = passiveStacks["boon_orbit_speed", default: 0]
        let speedMult = 1.0 + Double(hasteStacks) * 0.35
        orbitAngle += dt * 2.25 * speedMult

        let activeDegrees = buddyRanks.keys.sorted()
        for (idx, deg) in activeDegrees.enumerated() {
            let rank = buddyRanks[deg, default: 1]
            let orbPos = orbitalPosition(for: deg, index: idx, total: activeDegrees.count)

            // Contact collision when boon_orbit_speed is active
            if hasteStacks > 0 {
                for fi in foes.indices {
                    if hypot(foes[fi].pos.x - orbPos.x, foes[fi].pos.y - orbPos.y) < foes[fi].radius + 18 {
                        damageFoe(index: fi, amount: baseAtk * 0.35 * dt * 15, colorHex: 0xFFD77A, knockback: 6, silent: true)
                    }
                }
            }

            let baseInterval: Double
            switch deg {
            case 1: baseInterval = 1.55
            case 2: baseInterval = 0.68
            case 3: baseInterval = 0.95
            case 4: baseInterval = 1.45
            case 5: baseInterval = 1.65
            case 6: baseInterval = 1.25
            default: baseInterval = 1.15
            }
            let interval = max(0.30, baseInterval / (speedMult * (1.0 + Double(rank - 1) * 0.22)))
            let nextTimer = buddyFireTimers[deg, default: Double(idx) * 0.2] - dt
            if nextTimer <= 0 {
                if fireBuddyWeapon(degree: deg, rank: rank, from: orbPos) {
                    buddyFireTimers[deg] = interval
                } else {
                    buddyFireTimers[deg] = 0.22
                }
            } else {
                buddyFireTimers[deg] = nextTimer
            }
        }

        // Conch Prism Overload passive laser
        if let overloadRanks = passiveStacks["boon_prism_beam"], overloadRanks > 0 {
            prismOverloadTimer -= dt
            if prismOverloadTimer <= 0 {
                prismOverloadTimer = max(1.5, 3.2 - Double(overloadRanks - 1) * 0.5)
                _ = fireBuddyWeapon(degree: 5, rank: overloadRanks + 1, from: playerPos)
            }
        }
    }

    private func fireBuddyWeapon(degree: Int, rank: Int, from origin: CGPoint) -> Bool {
        let nearestIdx = foes.enumerated()
            .filter { $0.element.hp > 0 && hypot($0.element.pos.x - origin.x, $0.element.pos.y - origin.y) < 470 }
            .min(by: {
                hypot($0.element.pos.x - origin.x, $0.element.pos.y - origin.y) <
                hypot($1.element.pos.x - origin.x, $1.element.pos.y - origin.y)
            })?.offset

        // Bomo [6 La] drops Violet Echo Mines while moving even if enemies are trailing behind
        if degree == 6 && hypot(moveInput.x, moveInput.y) > 0.15 {
            spawnEchoMine(at: origin, rank: rank)
            playThrottledBuddyNote(degree)
            return true
        }

        guard let targetIdx = nearestIdx else { return false }
        let targetPos = foes[targetIdx].pos
        let dx = targetPos.x - origin.x
        let dy = targetPos.y - origin.y
        let dist = max(1, hypot(dx, dy))
        let aim = CGPoint(x: dx / dist, y: dy / dist)
        let dmgMult = 1.0 + Double(rank - 1) * 0.45
        let extraBounces = passiveStacks["boon_ricochet", default: 0] * 2
        let glowHex = SymHex.parse(SymData.buddy(degree)?.nightGlowHex ?? "FFD77A")

        switch degree {
        case 1: // 陶诺 Do: Red Bell AoE Pulse + Warm Shield
            let pulseR: CGFloat = 135 + CGFloat(rank - 1) * 26
            waveFX.append(SymActionWaveFX(pos: playerPos, maxRadius: pulseR, colorHex: glowHex))
            shield = min(maxHP * 0.6, shield + Double(3 + rank * 2))
            for fi in foes.indices {
                if hypot(foes[fi].pos.x - playerPos.x, foes[fi].pos.y - playerPos.y) <= pulseR + foes[fi].radius {
                    damageFoe(index: fi, amount: baseAtk * 1.25 * dmgMult, colorHex: glowHex, knockback: 34, degree: 1)
                }
            }

        case 2: // 豆叩 Re: Rapid Ricochet Apricot Beans
            let shots = min(3, rank)
            for s in 0..<shots {
                let spread = CGFloat(s - (shots - 1) / 2) * 0.18
                let ang = atan2(aim.y, aim.x) + spread
                bullets.append(SymActionBullet(
                    fromPlayer: true, pos: origin,
                    vel: CGPoint(x: cos(ang) * 450, y: sin(ang) * 450),
                    radius: 8, damage: baseAtk * 0.92 * dmgMult,
                    colorHex: glowHex, degree: 2, ttl: 1.6,
                    bouncesLeft: 1 + rank + extraBounces
                ))
            }

        case 3: // 拍咯 Mi: Bimodal Sun-Petal / Rain-Needle Fan
            isMinorMode.toggle()
            let fanCount = 2 + rank
            for k in 0..<fanCount {
                let offset = (CGFloat(k) - CGFloat(fanCount - 1) * 0.5) * 0.22
                let ang = atan2(aim.y, aim.x) + offset
                bullets.append(SymActionBullet(
                    fromPlayer: true, pos: origin,
                    vel: CGPoint(x: cos(ang) * 390, y: sin(ang) * 390),
                    radius: 8, damage: baseAtk * 0.95 * dmgMult,
                    colorHex: isMinorMode ? 0xFF7AA9 : 0xFFD77A,
                    degree: 3, ttl: 1.4, piercing: isMinorMode ? 2 : 0,
                    bouncesLeft: extraBounces
                ))
            }
            if !isMinorMode { hp = min(maxHP, hp + Double(1 + rank)) }

        case 4: // 呜嘟 Fa: Celadon Vortex Slow-Bubble
            bullets.append(SymActionBullet(
                fromPlayer: true, pos: origin,
                vel: CGPoint(x: aim.x * 240, y: aim.y * 240),
                radius: 20 + CGFloat(rank) * 4,
                damage: baseAtk * 1.05 * dmgMult,
                colorHex: glowHex, degree: 4, ttl: 2.0, piercing: 4
            ))

        case 5: // 壳咯 Sol: Piercing Spiral Conch Beam (splits on Echo Prisms!)
            bullets.append(SymActionBullet(
                fromPlayer: true, pos: origin,
                vel: CGPoint(x: aim.x * 560, y: aim.y * 560),
                radius: 11,
                damage: baseAtk * 1.45 * dmgMult,
                colorHex: glowHex, degree: 5, ttl: 1.3, piercing: 8,
                bouncesLeft: extraBounces
            ))

        case 6: // 钵莫 La: Violet Handpan Echo Mine
            spawnEchoMine(at: origin, rank: rank)

        default: // 7 叮尖 Ti: Homing Golden Boomerang Top targeting highest-HP enemy
            let vipPos = foes.max(by: { $0.hp < $1.hp })?.pos ?? targetPos
            let vx = vipPos.x - origin.x
            let vy = vipPos.y - origin.y
            let vm = max(1, hypot(vx, vy))
            bullets.append(SymActionBullet(
                fromPlayer: true, pos: origin,
                vel: CGPoint(x: (vx / vm) * 470, y: (vy / vm) * 470),
                radius: 11,
                damage: baseAtk * 1.55 * dmgMult,
                colorHex: glowHex, degree: 7, ttl: 1.9,
                piercing: 2, bouncesLeft: 1 + extraBounces, homing: true
            ))
        }

        playThrottledBuddyNote(degree)
        return true
    }

    private func spawnEchoMine(at pt: CGPoint, rank: Int = 1) {
        bullets.append(SymActionBullet(
            fromPlayer: true, pos: pt, vel: .zero,
            radius: 16, damage: baseAtk * (1.35 + Double(rank - 1) * 0.4),
            colorHex: 0xBCA3FF, degree: 6, ttl: 0.72, isEchoMine: true
        ))
    }

    private func playThrottledBuddyNote(_ degree: Int) {
        guard elapsedTime - lastNoteAudioTime >= 0.36 else { return }
        lastNoteAudioTime = elapsedTime
        SymAudio.shared.playDegree(degree, isMinor: isMinorMode)
    }

    // MARK: - Projectiles, Echo Prism Splitting, Enemy Bullet-Hell AI & Collisions

    private func updateBullets(dt: Double) {
        let slowAuraActive = passiveStacks["boon_slow_field", default: 0] > 0
        var spawnedSplits: [SymActionBullet] = []

        for i in bullets.indices.reversed() {
            bullets[i].ttl -= dt
            if bullets[i].ttl <= 0 {
                if bullets[i].isEchoMine {
                    let minePos = bullets[i].pos
                    let mineDmg = bullets[i].damage
                    waveFX.append(SymActionWaveFX(pos: minePos, maxRadius: 105, colorHex: 0xBCA3FF))
                    for fi in foes.indices where hypot(foes[fi].pos.x - minePos.x, foes[fi].pos.y - minePos.y) <= 105 + foes[fi].radius {
                        damageFoe(index: fi, amount: mineDmg, colorHex: 0xBCA3FF, knockback: 26, degree: 6)
                    }
                }
                bullets.remove(at: i)
                continue
            }

            if bullets[i].isEchoMine { continue }

            // Homing steering for player bolts
            if bullets[i].fromPlayer && bullets[i].homing,
               let tgt = foes.min(by: { hypot($0.pos.x - bullets[i].pos.x, $0.pos.y - bullets[i].pos.y) < hypot($1.pos.x - bullets[i].pos.x, $1.pos.y - bullets[i].pos.y) }) {
                let speed = max(280, hypot(bullets[i].vel.x, bullets[i].vel.y))
                let dx = tgt.pos.x - bullets[i].pos.x
                let dy = tgt.pos.y - bullets[i].pos.y
                let d = max(1, hypot(dx, dy))
                let desired = CGPoint(x: (dx / d) * speed, y: (dy / d) * speed)
                bullets[i].vel.x += (desired.x - bullets[i].vel.x) * CGFloat(min(1, dt * 7))
                bullets[i].vel.y += (desired.y - bullets[i].vel.y) * CGFloat(min(1, dt * 7))
            }

            var stepScale: CGFloat = 1.0
            if !bullets[i].fromPlayer && slowAuraActive && hypot(bullets[i].pos.x - playerPos.x, bullets[i].pos.y - playerPos.y) < 180 {
                stepScale = 0.60
            }
            bullets[i].pos.x += bullets[i].vel.x * CGFloat(dt) * stepScale
            bullets[i].pos.y += bullets[i].vel.y * CGFloat(dt) * stepScale

            // Bounds check
            if bullets[i].pos.x < 0 || bullets[i].pos.y < 0 || bullets[i].pos.x > worldSize.width || bullets[i].pos.y > worldSize.height {
                bullets.remove(at: i)
                continue
            }

            if bullets[i].fromPlayer {
                // Check Crystal Clusters & Echo Prisms!
                var consumed = false
                for pi in props.indices {
                    let pd = hypot(props[pi].pos.x - bullets[i].pos.x, props[pi].pos.y - bullets[i].pos.y)
                    if props[pi].kind == .crystalCluster && !props[pi].activated && pd < props[pi].radius + bullets[i].radius {
                        shatterCrystal(at: pi)
                        consumed = true
                        break
                    } else if props[pi].kind == .echoPrism && bullets[i].degree != 99 && pd < props[pi].radius + bullets[i].radius {
                        // Split into 4 orthogonal piercing prism beams!
                        let pCenter = props[pi].pos
                        let splitDmg = bullets[i].damage * 0.85
                        for dir in [CGPoint(x: 1, y: 0), CGPoint(x: -1, y: 0), CGPoint(x: 0, y: 1), CGPoint(x: 0, y: -1)] {
                            spawnedSplits.append(SymActionBullet(
                                fromPlayer: true,
                                pos: CGPoint(x: pCenter.x + dir.x * 34, y: pCenter.y + dir.y * 34),
                                vel: CGPoint(x: dir.x * 540, y: dir.y * 540),
                                radius: 8, damage: splitDmg, colorHex: 0x6BB9FF,
                                degree: 99, ttl: 0.95, piercing: 5
                            ))
                        }
                        waveFX.append(SymActionWaveFX(pos: pCenter, maxRadius: 75, colorHex: 0x6BB9FF, duration: 0.25))
                        consumed = true
                        break
                    }
                }
                if consumed {
                    bullets.remove(at: i)
                    continue
                }

                // Hit enemies
                for fi in foes.indices {
                    let fd = hypot(foes[fi].pos.x - bullets[i].pos.x, foes[fi].pos.y - bullets[i].pos.y)
                    if fd <= foes[fi].radius + bullets[i].radius {
                        if bullets[i].degree == 4 { foes[fi].slowTimer = 2.5 }
                        damageFoe(index: fi, amount: bullets[i].damage, colorHex: bullets[i].colorHex, knockback: 18, degree: bullets[i].degree)

                        if bullets[i].bouncesLeft > 0,
                           let nextFoe = foes.enumerated().first(where: { $0.offset != fi && $0.element.hp > 0 && hypot($0.element.pos.x - bullets[i].pos.x, $0.element.pos.y - bullets[i].pos.y) < 280 })?.element {
                            bullets[i].bouncesLeft -= 1
                            bullets[i].damage *= 1.18
                            let bx = nextFoe.pos.x - bullets[i].pos.x
                            let by = nextFoe.pos.y - bullets[i].pos.y
                            let bm = max(1, hypot(bx, by))
                            let spd = max(380, hypot(bullets[i].vel.x, bullets[i].vel.y))
                            bullets[i].vel = CGPoint(x: (bx / bm) * spd, y: (by / bm) * spd)
                            bullets[i].pos.x += (bx / bm) * (foes[fi].radius + 10)
                            bullets[i].pos.y += (by / bm) * (foes[fi].radius + 10)
                        } else if bullets[i].piercing > 0 {
                            bullets[i].piercing -= 1
                        } else {
                            bullets.remove(at: i)
                        }
                        break
                    }
                }
            } else {
                // Enemy projectile vs Player
                let pd = hypot(bullets[i].pos.x - playerPos.x, bullets[i].pos.y - playerPos.y)
                if pd <= 18 + bullets[i].radius {
                    let dmg = bullets[i].damage
                    bullets.remove(at: i)
                    applyDamageToPlayer(dmg)
                }
            }
        }

        if !spawnedSplits.isEmpty && bullets.count < 140 {
            bullets.append(contentsOf: spawnedSplits.prefix(140 - bullets.count))
        }
    }

    private func updateFoesAndTelegraphs(dt: Double) {
        // Resolve Boss ground telegraphs
        for ti in telegraphs.indices.reversed() {
            telegraphs[ti].remaining -= dt
            if telegraphs[ti].remaining <= 0 {
                let tg = telegraphs.remove(at: ti)
                waveFX.append(SymActionWaveFX(pos: tg.center, maxRadius: tg.radius, colorHex: 0xFF7B88))
                if let endPt = tg.endPoint {
                    // Line laser / charge corridor check
                    let d = distanceFromPoint(playerPos, toSegmentStart: tg.center, end: endPt)
                    if d <= tg.radius { applyDamageToPlayer(tg.damage) }
                } else {
                    if hypot(playerPos.x - tg.center.x, playerPos.y - tg.center.y) <= tg.radius {
                        applyDamageToPlayer(tg.damage)
                    }
                }
            }
        }

        let slowAura = passiveStacks["boon_slow_field", default: 0] > 0

        for i in foes.indices.reversed() {
            if foes[i].hp <= 0 {
                handleFoeDefeated(foes.remove(at: i))
                continue
            }
            if foes[i].hitFlash > 0 { foes[i].hitFlash = max(0, foes[i].hitFlash - dt) }
            if foes[i].slowTimer > 0 { foes[i].slowTimer = max(0, foes[i].slowTimer - dt) }
            if foes[i].stunTimer > 0 {
                foes[i].stunTimer = max(0, foes[i].stunTimer - dt)
                continue
            }

            let dx = playerPos.x - foes[i].pos.x
            let dy = playerPos.y - foes[i].pos.y
            let dist = max(1, hypot(dx, dy))

            // Only engage enemies once player enters their island zone (~560pt)
            guard dist < 620 || isEndlessSpire else { continue }

            var spd = foes[i].moveSpeed
            if foes[i].slowTimer > 0 || (slowAura && dist < 180) { spd *= 0.58 }

            let stopRange: CGFloat = foes[i].isBoss ? 145 : 26
            if dist > stopRange {
                foes[i].pos.x += (dx / dist) * spd * CGFloat(dt)
                foes[i].pos.y += (dy / dist) * spd * CGFloat(dt)
            }

            // Contact bump damage
            if dist < foes[i].radius + 18 {
                applyDamageToPlayer(foes[i].atk * 0.65)
            }

            // Ranged / Boss Signature Bullet-Hell Patterns
            foes[i].attackCooldown -= dt
            if foes[i].attackCooldown <= 0 {
                if foes[i].isBoss {
                    executeBossPattern(index: i, toPlayer: CGPoint(x: dx / dist, y: dy / dist))
                    foes[i].attackCooldown = max(1.35, 2.25 - Double(foes[i].bossPhase) * 0.25)
                } else if foes[i].specId != "static_mote" && dist < 370 {
                    // Elite ranged mote fires 1 clear dodgeable purple sound-orb
                    bullets.append(SymActionBullet(
                        fromPlayer: false,
                        pos: foes[i].pos,
                        vel: CGPoint(x: (dx / dist) * 195, y: (dy / dist) * 195),
                        radius: 8, damage: foes[i].atk * 0.75,
                        colorHex: 0xFF7B88, ttl: 2.6,
                        parryableGold: (foes[i].specId == "mirror_fang")
                    ))
                    foes[i].attackCooldown = 2.6
                } else {
                    foes[i].attackCooldown = 1.5
                }
            }
        }
    }

    private func executeBossPattern(index fi: Int, toPlayer dir: CGPoint) {
        let bPos = foes[fi].pos
        let ratio = foes[fi].hp / max(1, foes[fi].maxHP)
        foes[fi].bossPhase = ratio < 0.35 ? 2 : (ratio < 0.70 ? 1 : 0)
        let baseAng = atan2(dir.y, dir.x)

        switch foes[fi].specId {
        case "boss_ch1_foghorn":
            // Fan of 5 foghorn sonic waves + ground shockwave telegraph
            for k in -2...2 {
                let a = baseAng + CGFloat(k) * 0.26
                bullets.append(SymActionBullet(
                    fromPlayer: false, pos: bPos,
                    vel: CGPoint(x: cos(a) * 205, y: sin(a) * 205),
                    radius: 10, damage: foes[fi].atk * 0.8,
                    colorHex: k == 0 ? 0xFFD77A : 0xFF7B88,
                    ttl: 3.0, parryableGold: (k == 0)
                ))
            }
            telegraphs.append(SymBossTelegraph(center: playerPos, radius: 74, remaining: 1.15, duration: 1.15, damage: foes[fi].atk, kind: "nova"))

        case "boss_ch2_kilnwhale":
            // Ring of tidal bubbles + Giant Golden Echo Orb ("冲刺弹反!")
            for k in 0..<8 {
                let a = CGFloat(k) * (.pi / 4.0) + baseAng
                bullets.append(SymActionBullet(
                    fromPlayer: false, pos: bPos,
                    vel: CGPoint(x: cos(a) * 175, y: sin(a) * 175),
                    radius: 9, damage: foes[fi].atk * 0.75, colorHex: 0x38BDF8, ttl: 3.2
                ))
            }
            bullets.append(SymActionBullet(
                fromPlayer: false, pos: bPos,
                vel: CGPoint(x: dir.x * 165, y: dir.y * 165),
                radius: 15, damage: foes[fi].atk * 1.1,
                colorHex: 0xFFD77A, ttl: 3.6, parryableGold: true
            ))
            showBanner("窑鲸吐出金色声波球——冲刺可三倍弹反！")

        case "boss_ch3_marionette":
            // Dual-spiral Major/Minor bullets
            for k in 0..<6 {
                let a = baseAng + CGFloat(k) * (.pi / 3.0)
                let gold = (k % 2 == 0)
                bullets.append(SymActionBullet(
                    fromPlayer: false, pos: bPos,
                    vel: CGPoint(x: cos(a) * 215, y: sin(a) * 215),
                    radius: 9, damage: foes[fi].atk * 0.8,
                    colorHex: gold ? 0xFFD77A : 0xFF7AA9, ttl: 3.0, parryableGold: gold
                ))
            }

        case "boss_ch4_organ":
            // Cross-corridor organ laser telegraphs!
            let reach: CGFloat = 460
            for a in [baseAng, baseAng + .pi * 0.5] {
                let endPt = CGPoint(x: bPos.x + cos(a) * reach, y: bPos.y + sin(a) * reach)
                telegraphs.append(SymBossTelegraph(center: bPos, endPoint: endPt, radius: 34, remaining: 1.1, duration: 1.1, damage: foes[fi].atk * 1.05, kind: "laser"))
            }

        case "boss_ch5_conductor":
            // 3 delayed musical-staff blast circles around player
            for k in 0..<3 {
                let ang = Double(k) * (2.0 * .pi / 3.0)
                let pt = CGPoint(x: playerPos.x + CGFloat(cos(ang)) * 72, y: playerPos.y + CGFloat(sin(ang)) * 72)
                telegraphs.append(SymBossTelegraph(center: pt, radius: 66, remaining: 1.1, duration: 1.1, damage: foes[fi].atk * 0.95, kind: "staff_note"))
            }

        case "boss_ch6_spindle":
            // Refresh centrifugal shield + 10-way spiral + charge telegraph
            foes[fi].spinShield = 2
            for k in 0..<10 {
                let a = CGFloat(k) * (.pi / 5.0) + CGFloat(elapsedTime)
                bullets.append(SymActionBullet(
                    fromPlayer: false, pos: bPos,
                    vel: CGPoint(x: cos(a) * 220, y: sin(a) * 220),
                    radius: 8, damage: foes[fi].atk * 0.8,
                    colorHex: k % 3 == 0 ? 0xFFD77A : 0xFFDF5E, ttl: 2.8, parryableGold: (k % 3 == 0)
                ))
            }

        default: // boss_ch7_silence: 3-Movement Grand Finale
            let count = 8 + foes[fi].bossPhase * 2
            for k in 0..<count {
                let a = CGFloat(k) * (2.0 * .pi / CGFloat(count)) + baseAng
                let gold = (k % 3 == 0)
                bullets.append(SymActionBullet(
                    fromPlayer: false, pos: bPos,
                    vel: CGPoint(x: cos(a) * 200, y: sin(a) * 200),
                    radius: gold ? 13 : 9, damage: foes[fi].atk * 0.82,
                    colorHex: gold ? 0xFFD77A : 0xBCA3FF, ttl: 3.4, parryableGold: gold
                ))
            }
            telegraphs.append(SymBossTelegraph(center: playerPos, radius: 78, remaining: 1.1, duration: 1.1, damage: foes[fi].atk, kind: "nova"))
        }
    }

    // MARK: - Damage, Crits, Drops & Roguelite Level-Up Boon Drafting

    private func damageFoe(index fi: Int, amount rawAmt: Double, colorHex: UInt32, knockback: CGFloat, degree: Int? = nil, silent: Bool = false) {
        guard foes.indices.contains(fi), foes[fi].hp > 0 else { return }
        var dmg = rawAmt
        if let deg = degree, deg == foes[fi].weakDegree {
            dmg *= 1.38
        }
        let critRanks = passiveStacks["boon_crit_crown", default: 0]
        let critChance = 0.10 + Double(critRanks) * 0.25
        let isCrit = Double.random(in: 0...1) < critChance
        if isCrit { dmg *= 1.65 }

        if foes[fi].spinShield > 0 {
            if degree == 7 {
                foes[fi].spinShield = 0
                spawnFloatingText("破盾!", at: foes[fi].pos, colorHex: 0xFFDF5E, scale: 1.2)
            } else {
                foes[fi].spinShield -= 1
                dmg *= 0.55
            }
        }

        foes[fi].hp -= dmg
        foes[fi].hitFlash = 0.14
        gainChordEnergy(foes[fi].isBoss ? 3.8 : 4.5)

        if knockback > 0 && !foes[fi].isBoss {
            let dx = foes[fi].pos.x - playerPos.x
            let dy = foes[fi].pos.y - playerPos.y
            let d = max(1, hypot(dx, dy))
            foes[fi].pos.x = min(worldSize.width - 60, max(60, foes[fi].pos.x + (dx / d) * knockback))
            foes[fi].pos.y = min(worldSize.height - 60, max(60, foes[fi].pos.y + (dy / d) * knockback))
        }

        if !silent {
            let shown = max(1, Int(dmg.rounded()))
            spawnFloatingText(isCrit ? "暴击 \(shown)!" : "\(shown)", at: CGPoint(x: foes[fi].pos.x, y: foes[fi].pos.y - 20), colorHex: isCrit ? 0xFFD77A : colorHex, scale: isCrit ? 1.2 : 0.95)
        }
    }

    private func handleFoeDefeated(_ foe: SymActionFoe) {
        foesPurified += 1
        gainChordEnergy(foe.isBoss ? 50 : 12)
        waveFX.append(SymActionWaveFX(pos: foe.pos, maxRadius: foe.isBoss ? 190 : 68, colorHex: foe.isBoss ? 0xFFD77A : 0x6BB9FF))
        if foe.isBoss {
            bonusShards += 35
            screenShake = 14
            spawnFloatingText("净化首领 · \(foe.name)!", at: foe.pos, colorHex: 0xFFD77A, scale: 1.4)
            SymAudio.shared.playSuccess()
            Haptic.success()
        }

        // Drop glittering magnetic XP Gems
        let gemCount = foe.isBoss ? 10 : 3
        for k in 0..<gemCount {
            let ang = Double(k) * (2.0 * .pi / Double(gemCount))
            let pt = CGPoint(x: foe.pos.x + CGFloat(cos(ang)) * 22, y: foe.pos.y + CGFloat(sin(ang)) * 22)
            if xpGems.count < 95 {
                xpGems.append(SymXPGem(pos: pt, value: foe.isBoss ? 14 : 9, colorHex: foe.isBoss ? 0xFFD77A : 0x45E6BB))
            }
        }
    }

    private func shatterCrystal(at pi: Int) {
        props[pi].activated = true
        gainChordEnergy(20)
        waveFX.append(SymActionWaveFX(pos: props[pi].pos, maxRadius: 85, colorHex: 0xFF7AA9))
        spawnFloatingText("晶簇共鸣!", at: props[pi].pos, colorHex: 0xFF7AA9)
        for k in 0..<3 where xpGems.count < 95 {
            xpGems.append(SymXPGem(
                pos: CGPoint(x: props[pi].pos.x + CGFloat(k * 14 - 14), y: props[pi].pos.y),
                value: 10, colorHex: 0x6BB9FF
            ))
        }
    }

    private func applyDamageToPlayer(_ rawAmount: Double) {
        guard invulnTimer <= 0, outcome == .playing else { return }
        invulnTimer = 0.65
        var dmg = max(3, rawAmount)
        if shield > 0 {
            let absorbed = min(shield, dmg)
            shield -= absorbed
            dmg -= absorbed
        }
        hp = max(0, hp - dmg)
        screenShake = 7
        if dmg > 0 {
            spawnFloatingText("-\(Int(dmg.rounded()))", at: CGPoint(x: playerPos.x, y: playerPos.y - 26), colorHex: 0xFF7B88, scale: 1.1)
            Haptic.light()
        }

        if hp <= 0 {
            if isEndlessSpire {
                outcome = .spireEnded(waveReached: spireWave, foesPurified: foesPurified, shardsEarned: max(10, spireWave * 12))
            } else {
                // Warm Second-Wind Revival so players never hit a frustrating game-over wall!
                hp = maxHP * 0.65
                shield = 25
                invulnTimer = 1.8
                waveFX.append(SymActionWaveFX(pos: playerPos, maxRadius: 180, colorHex: 0xFFD77A))
                showBanner("灯塔余温护佑：奥托重燃灯芯恢复了体力！")
                SymAudio.shared.playSuccess()
            }
        }
    }

    private func updateXPGemsAndVFX(dt: Double) {
        let magnetBonus = passiveStacks["boon_magnet_bolt", default: 0]
        let pickupRadius: CGFloat = (activeHeroId == "mosto" ? 215 : 155) * (magnetBonus > 0 ? 1.85 : 1.0)

        for gi in xpGems.indices.reversed() {
            let dx = playerPos.x - xpGems[gi].pos.x
            let dy = playerPos.y - xpGems[gi].pos.y
            let d = hypot(dx, dy)
            if d < pickupRadius { xpGems[gi].magnetized = true }
            if xpGems[gi].magnetized {
                let step = min(d, CGFloat(dt) * 560)
                if d > 1 {
                    xpGems[gi].pos.x += (dx / d) * step
                    xpGems[gi].pos.y += (dy / d) * step
                }
            }
            if d < 24 {
                let gem = xpGems.remove(at: gi)
                collectXPGem(gem)
            }
        }

        for ti in floatingTexts.indices.reversed() {
            floatingTexts[ti].age += dt
            floatingTexts[ti].pos.y -= CGFloat(dt * 34)
            if floatingTexts[ti].age >= floatingTexts[ti].duration {
                floatingTexts.remove(at: ti)
            }
        }

        for wi in waveFX.indices.reversed() {
            waveFX[wi].age += dt
            if waveFX[wi].age >= waveFX[wi].duration {
                waveFX.remove(at: wi)
            }
        }
    }

    private func collectXPGem(_ gem: SymXPGem) {
        runXP += gem.value
        gemsCollectedCounter += 1
        gainChordEnergy(3.5)

        if passiveStacks["boon_magnet_bolt", default: 0] > 0 && gemsCollectedCounter % 4 == 0,
           let fi = foes.indices.min(by: { hypot(foes[$0].pos.x - playerPos.x, foes[$0].pos.y - playerPos.y) < hypot(foes[$1].pos.x - playerPos.x, foes[$1].pos.y - playerPos.y) }) {
            waveFX.append(SymActionWaveFX(pos: foes[fi].pos, maxRadius: 64, colorHex: 0xFFDF5E, duration: 0.25))
            damageFoe(index: fi, amount: baseAtk * 1.5, colorHex: 0xFFDF5E, knockback: 16, degree: 7)
        }

        if runXP >= runXPNext {
            runXP -= runXPNext
            runLevel += 1
            runXPNext = Int(Double(runXPNext) * 1.38) + 10
            SymAudio.shared.playChord([1, 3, 5], isMinor: false)
            Haptic.success()
            presentThreeBoons()
        }
    }

    func presentThreeBoons() {
        var candidates: [SymHarmonicBoon] = []
        let chapterPool = isEndlessSpire
            ? [1, 2, 3, 4, 5, 6, 7]
            : Array(1...min(7, max(2, stageSpec.chapter + 1)))

        for deg in chapterPool.shuffled() {
            let cur = buddyRanks[deg, default: 0]
            if cur < 3, let bBoon = SymHarmonicBoon.buddyBoon(degree: deg, currentRank: cur) {
                candidates.append(bBoon)
                if candidates.count >= 2 { break }
            }
        }
        let passives = SymHarmonicBoon.passivePool.shuffled()
        for p in passives where candidates.count < 3 {
            candidates.append(p)
        }
        pendingBoons = Array(candidates.prefix(3))
    }

    func selectBoon(_ boon: SymHarmonicBoon) {
        if let deg = boon.buddyDegree {
            buddyRanks[deg] = min(3, buddyRanks[deg, default: 0] + 1)
            SymAudio.shared.playDegree(deg, isMinor: isMinorMode)
            SymHaptics.shared.playBuddy(deg)
        } else {
            passiveStacks[boon.id, default: 0] += 1
            if boon.id == "boon_kelp_vitality" {
                maxHP += 35
                hp = min(maxHP, hp + maxHP * 0.6)
            }
            SymAudio.shared.playSuccess()
            Haptic.light()
        }
        pendingBoons.removeAll()

        // In Prologue Step 3, drafting the first boon fills Super-Chord energy to teach Step 4 smoothly!
        if onboardingPhase == .orbitalAndDash {
            chordEnergy = 100
            onboardingPhase = .castChordAndPortal
        } else {
            gainChordEnergy(25)
        }
    }

    private func gainChordEnergy(_ delta: Double) {
        let haste = 1.0 + Double(passiveStacks["boon_chord_haste", default: 0]) * 0.45
        chordEnergy = min(100, chordEnergy + delta * haste)
    }

    private func showBanner(_ text: String) {
        bannerToast = text
        bannerTimer = 3.6
    }

    private func spawnFloatingText(_ text: String, at pos: CGPoint, colorHex: UInt32, scale: CGFloat = 1.0) {
        if floatingTexts.count >= 24 { floatingTexts.removeFirst() }
        floatingTexts.append(SymFloatingText(pos: pos, text: text, colorHex: colorHex, scale: scale))
    }

    private func distanceFromPoint(_ p: CGPoint, toSegmentStart a: CGPoint, end b: CGPoint) -> CGFloat {
        let abx = b.x - a.x
        let aby = b.y - a.y
        let len2 = abx * abx + aby * aby
        if len2 < 1 { return hypot(p.x - a.x, p.y - a.y) }
        let t = max(0, min(1, ((p.x - a.x) * abx + (p.y - a.y) * aby) / len2))
        let proj = CGPoint(x: a.x + t * abx, y: a.y + t * aby)
        return hypot(p.x - proj.x, p.y - proj.y)
    }
}
