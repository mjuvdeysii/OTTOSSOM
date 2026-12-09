import XCTest
@testable import OTTOSSOM

/// Comprehensive verification suite for 《灯台索魔 · 失律群岛》(OTTOSSOM v2.0 Symphony):
/// 1. Validates all 12 canonical IP characters (Otto, Moss, Mie & Mou, Mosto + 7 Scale Buddies), 7 chapters, 63 stages, 8 chords, 16 relics, and 28 steles.
/// 2. Replays every single reference solution across all 63 stages and asserts exact `par` victory.
/// 3. Verifies on-device Swift BFS solver parity against reference `par` across chapters.
/// 4. Simulates all 7 Multi-Phase Chapter Boss battles via `SymCombatEngine` and verifies win rates, round pacing, and Chord triggers.
final class SymphonyTests: XCTestCase {

    func testCanonicalIPAndBundleIntegrity() {
        let b = SymData.shared
        XCTAssertEqual(b.heroes.map(\.id), ["otto", "moss", "miemou", "mosto"])
        XCTAssertEqual(b.scaleBuddies.count, 7)
        XCTAssertEqual(b.scaleBuddies.map(\.solfege), ["Do", "Re", "Mi", "Fa", "Sol", "La", "Ti"])
        XCTAssertEqual(b.chapters.count, 7)
        XCTAssertEqual(b.stages.count, 63)
        XCTAssertEqual(b.chords.count, 8)
        XCTAssertEqual(b.relics.count, 16)
        XCTAssertEqual(b.steles.count, 28)

        let totalEstMinutes = b.chapters.reduce(0) { $0 + $1.estMinutes }
        XCTAssertGreaterThanOrEqual(totalEstMinutes, 240, "Campaign baseline playtime must exceed 4 hours (240+ min)")
    }

    func testAll63ReferenceSolutionsReplayToExactPar() {
        for spec in SymData.shared.stages {
            let parsed = SymParsedStage(spec)
            var state = parsed.initialState
            for (idx, verb) in spec.solution.enumerated() {
                guard let next = parsed.step(state, verb: verb) else {
                    XCTFail("Stage \(spec.id) (\(spec.name)) rejected reference move #\(idx) '\(verb)'")
                    return
                }
                state = next
            }
            XCTAssertTrue(parsed.goalMet(state), "Stage \(spec.id) did not reach goal after reference solution")
            XCTAssertEqual(state.steps, spec.par, "Stage \(spec.id) step count mismatch")
        }
    }

    func testOnDeviceBFSSolverMatchesReferencePar() {
        // Verify on-device Hint BFS solver across representative + Sprint 02 diorama stages from all 7 chapters
        let sampleIds = ["c1_s1", "c1_s6", "c2_s5", "c2_s6", "c3_s6", "c4_s2", "c4_s6", "c5_s6", "c6_s6", "c7_s6", "c7_v3"]
        for sid in sampleIds {
            guard let spec = SymData.stage(sid) else {
                XCTFail("Missing stage \(sid)"); continue
            }
            let parsed = SymParsedStage(spec)
            guard let solved = parsed.solve() else {
                XCTFail("Swift BFS failed to solve \(sid)"); continue
            }
            XCTAssertEqual(solved.path.count, spec.par, "Swift BFS par mismatch on \(sid)")
        }
    }

    func testSprint02DioramaElevationWaterwheelAndEchoPrisms() {
        // 1. Elevated Kiln Terrace (H) + Stone Stairs (S) in c1_s6
        if let c1Boss = SymData.stage("c1_s6") {
            let p = SymParsedStage(c1Boss)
            XCTAssertTrue(p.grid.joined().contains("H"), "c1_s6 must feature Elevated Kiln Terrace (H)")
            XCTAssertTrue(p.grid.joined().contains("S"), "c1_s6 must feature Stone Stairs (S)")
        } else { XCTFail("Missing c1_s6") }

        // 2. Mid-Tide Waterwheel Sluice (W) in c2_s5: solid ONLY at tide == 1
        if let c2Wheel = SymData.stage("c2_s5") {
            let p = SymParsedStage(c2Wheel)
            var st = p.initialState // initTide == 0
            XCTAssertFalse(p.isWalkable(st, x: 3, y: 3, forBoulder: false), "Waterwheel W must be submerged at Tide 0")
            st.tide = 1
            XCTAssertTrue(p.isWalkable(st, x: 3, y: 3, forBoulder: false), "Waterwheel W must be solid at Mid Tide 1")
            st.tide = 2
            XCTAssertFalse(p.isWalkable(st, x: 3, y: 3, forBoulder: false), "Waterwheel W must be submerged at Tide 2")
        } else { XCTFail("Missing c2_s5") }

        // 3. Echo Prisms (/ \ M) & Corllo [5 Sol] 90-degree beam ricochet in c4_s2 & c4_s6
        if let c4Prism = SymData.stage("c4_s2") {
            let p = SymParsedStage(c4Prism)
            let st0 = p.initialState
            let rays = p.traceCorlloBeams(from: SymPt(st0.x, st0.y), state: st0)
            XCTAssertTrue(rays.contains { $0.contains(SymPt(9, 3)) }, "Corllo beam must reflect off \\ prism at (9,1) to reach chime K at (9,3)")
            if let afterBeam = p.step(st0, verb: "B5") {
                XCTAssertNotEqual(afterBeam.chimeMask, 0, "Reflected Corllo beam must awaken hidden chime K")
            } else {
                XCTFail("B5 beam failed on c4_s2")
            }
        } else { XCTFail("Missing c4_s2") }

        if let c4Boss = SymData.stage("c4_s6") {
            let p = SymParsedStage(c4Boss)
            var st = p.initialState // beat == 0 -> M acts as /
            let raysBeat0 = p.traceCorlloBeams(from: SymPt(st.x, st.y), state: st)
            st.beat = 1 // M acts as \
            let raysBeat1 = p.traceCorlloBeams(from: SymPt(st.x, st.y), state: st)
            XCTAssertNotEqual(raysBeat0, raysBeat1, "Doko [2 Re] beat flip must rotate Clockwork Prism M reflection path")
        } else { XCTFail("Missing c4_s6") }
    }

    func testMusicalChordRecognitionAndMajorMinorModulation() {
        let majorHome = SymCombatEngine.matchChord(degrees: [1, 3, 5], isMinor: false)
        XCTAssertEqual(majorHome.id, "home_major")

        let minorRain = SymCombatEngine.matchChord(degrees: [1, 3, 5], isMinor: true)
        XCTAssertEqual(minorRain.id, "rain_minor")

        let octaveDawn = SymCombatEngine.matchChord(degrees: [7, 1, 5], isMinor: false)
        XCTAssertEqual(octaveDawn.id, "octave_dawn")

        XCTAssertEqual(SymAudio.degreeToMidi(3, isMinor: false), 64) // E4
        XCTAssertEqual(SymAudio.degreeToMidi(3, isMinor: true), 63)  // Eb4
    }

    func testAllSevenBossesTacticalBalance() {
        let bossPairs: [(Int, String)] = [
            (1, "boss_ch1_foghorn"),
            (2, "boss_ch2_kilnwhale"),
            (3, "boss_ch3_marionette"),
            (4, "boss_ch4_organ"),
            (5, "boss_ch5_conductor"),
            (6, "boss_ch6_spindle"),
            (7, "boss_ch7_silence")
        ]

        for (chId, bossId) in bossPairs {
            guard let ch = SymData.chapter(chId) else { XCTFail("Missing chapter \(chId)"); continue }
            var save = SymSaveData()
            // Set XP matching expected chapter progression level (Lv 2..14)
            let xpTable = [0, 30, 75, 135, 210, 300, 410, 540, 690, 860, 1050, 1260, 1500, 1770]
            let targetLv = min(xpTable.count, chId * 2)
            save.partyXP = xpTable[targetLv - 1]

            var combat = SymCombatEngine.start(
                heroIds: ch.unlockedHeroes,
                foeIds: [bossId],
                buddies: ch.unlockedBuddies,
                save: save
            )
            var tea = 2
            var safety = 0
            while combat.outcome == .ongoing && safety < 140 {
                SymCombatEngine.stepAutoSuggest(&combat, teaAvailable: &tea)
                safety += 1
            }

            if case .purified(let xp, let shards, _) = combat.outcome {
                XCTAssertGreaterThan(xp, 0)
                XCTAssertGreaterThan(shards, 0)
                XCTAssertGreaterThanOrEqual(combat.round, 2, "Boss \(bossId) fell too fast")
            } else {
                XCTFail("Smart ensemble play failed against Boss \(bossId) in Chapter \(chId)")
            }
        }
    }

    func testSprint03VFXPrimitivesAndChordResonanceColors() {
        let now = Date()
        let pulse = SymMovePulse(from: SymPt(1, 1), to: SymPt(2, 1), at: now)
        XCTAssertEqual(pulse.from.manhattan(pulse.to), 1)

        let burst = SymBoardBurst(pt: SymPt(2, 1), colorHex: 0x6BB9FF, kind: .resonanceRing, at: now)
        XCTAssertEqual(burst.kind, .resonanceRing)

        // Verify all 8 musical chords resolve to 3 canonical Scale Buddies with valid glow hex colors
        for chord in SymData.shared.chords {
            XCTAssertEqual(chord.degrees.count, 3)
            for deg in chord.degrees {
                XCTAssertNotNil(SymData.buddy(deg), "Chord \(chord.id) references missing buddy degree \(deg)")
            }
            let wave = SymChordWaveBurst(chordName: chord.name, degrees: chord.degrees, isMinor: chord.requireMinor ?? false, at: now)
            XCTAssertEqual(wave.degrees.count, 3)
        }
    }

    func testSprint04BossSignatureMechanicsAndHavenQuests() {
        var save = SymSaveData()
        save.partyXP = 1500

        // 1. Ch.1 Foghorn drains 1 Light
        var c1 = SymCombatEngine.start(heroIds: ["otto", "moss"], foeIds: ["boss_ch1_foghorn"], buddies: [1], save: save)
        let preLight = c1.light
        SymCombatEngine.applyBossSignatureMechanic(&c1, foeIndex: 0)
        XCTAssertEqual(c1.light, preLight - 1)

        // 2. Ch.2 KilnWhale shifts Tide
        var c2 = SymCombatEngine.start(heroIds: ["otto", "moss", "miemou"], foeIds: ["boss_ch2_kilnwhale"], buddies: [1, 2], save: save)
        let preTide = c2.tide
        SymCombatEngine.applyBossSignatureMechanic(&c2, foeIndex: 0)
        XCTAssertEqual(c2.tide, (preTide + 1) % 3)

        // 3. Ch.3 Marionette flips Major/Minor
        var c3 = SymCombatEngine.start(heroIds: ["otto", "moss", "miemou", "mosto"], foeIds: ["boss_ch3_marionette"], buddies: [1, 2, 3], save: save)
        let preMinor = c3.isMinor
        SymCombatEngine.applyBossSignatureMechanic(&c3, foeIndex: 0)
        XCTAssertNotEqual(c3.isMinor, preMinor)

        // 4. Ch.4 Organ seals 1 non-weakness note
        var c4 = SymCombatEngine.start(heroIds: ["otto", "moss", "miemou", "mosto"], foeIds: ["boss_ch4_organ"], buddies: [1, 2, 3, 4, 5], save: save)
        SymCombatEngine.applyBossSignatureMechanic(&c4, foeIndex: 0)
        XCTAssertNotNil(c4.sealedDegree)
        XCTAssertNotEqual(c4.sealedDegree, c4.foes[0].weakDegree)

        // 5. Ch.5 Conductor rewinds last chord note & refunds 1 Light
        var c5 = SymCombatEngine.start(heroIds: ["otto", "moss", "miemou", "mosto"], foeIds: ["boss_ch5_conductor"], buddies: [1, 2, 3, 4, 5, 6], save: save)
        c5.chordStaff = [1, 3]
        c5.light = 3
        SymCombatEngine.applyBossSignatureMechanic(&c5, foeIndex: 0)
        XCTAssertEqual(c5.chordStaff, [1])
        XCTAssertEqual(c5.light, 4)

        // 6. Ch.6 Spindle raises 2-layer SpinGuard, shattered immediately by Tinki [7 Ti]
        var c6 = SymCombatEngine.start(heroIds: ["otto", "moss", "miemou", "mosto"], foeIds: ["boss_ch6_spindle"], buddies: [1, 2, 3, 4, 5, 6, 7], save: save)
        SymCombatEngine.applyBossSignatureMechanic(&c6, foeIndex: 0)
        XCTAssertEqual(c6.foes[0].spinGuard, 2)
        SymCombatEngine.performBuddyNote(&c6, degree: 7)
        XCTAssertEqual(c6.foes[0].spinGuard, 0)

        // 7. Haven Quests catalog & backward-compatible Codable save decoding
        XCTAssertEqual(SymHavenQuest.catalog.count, 7)
        save.clearedStages = ["c1_s1", "c1_s2", "c1_s3"]
        XCTAssertTrue(SymHavenQuest.catalog[0].isReady(for: save))
        if let encoded = try? JSONEncoder().encode(save),
           let decoded = try? JSONDecoder().decode(SymSaveData.self, from: encoded) {
            XCTAssertEqual(decoded.clearedStages.count, 3)
        } else {
            XCTFail("SymSaveData round-trip Codable failed")
        }
    }

    func testSprint05AcousticDualVariationAndHapticSpecs() {
        // 1. 64-beat A/B dual-variation chamber loop & Boss tempo lift
        XCTAssertEqual(SymAudio.loopBeats, 64.0)
        for ch in 0...7 {
            let exploreBPM = SymAudio.chapterBPM(ch, isBoss: false)
            let bossBPM = SymAudio.chapterBPM(ch, isBoss: true)
            XCTAssertGreaterThan(bossBPM, exploreBPM, "Boss score BPM must lift above exploration BPM for chapter \(ch)")
        }

        // 2. All 7 Kiln Ceramic Scale Buddies have distinct, valid Core Haptics recipes
        var buddyRecipeIds = Set<String>()
        for deg in 1...7 {
            let r = SymHaptics.buddyRecipe(for: deg)
            XCTAssertFalse(r.atoms.isEmpty, "Buddy \(deg) haptic recipe must not be empty")
            buddyRecipeIds.insert(r.id)
            for atom in r.atoms {
                XCTAssertTrue((0.0...1.0).contains(atom.intensity), "Haptic intensity out of range for buddy \(deg)")
                XCTAssertTrue((0.0...1.0).contains(atom.sharpness), "Haptic sharpness out of range for buddy \(deg)")
            }
        }
        XCTAssertEqual(buddyRecipeIds.count, 7)

        // 3. All 4 Lead Heroes (Otto, Moss, Mie & Mou, Mosto) have distinct tactile signatures
        let heroIds = ["otto", "moss", "miemou", "mosto"]
        let heroRecipeIds = Set(heroIds.map { SymHaptics.heroRecipe(for: $0).id })
        XCTAssertEqual(heroRecipeIds.count, 4)
        XCTAssertEqual(SymHaptics.heroRecipe(for: "mosto").atoms.count, 2, "Mosto spark-theft heartbeat must be a double-beat")

        // 4. Chord crescendo, Tide wave (0/1/2), and Boss warning recipes
        XCTAssertEqual(SymHaptics.chordRecipe(isMinor: false, chordId: "octave_dawn").atoms.count, 4)
        XCTAssertEqual(SymHaptics.chordRecipe(isMinor: true, chordId: "rain_minor").atoms.count, 4)
        for lv in 0...2 {
            XCTAssertFalse(SymHaptics.tideRecipe(level: lv).atoms.isEmpty)
        }
        XCTAssertGreaterThanOrEqual(SymHaptics.bossWarningRecipe().atoms.count, 3)
    }

    func testSprint06AccessibilityAdaptiveLayoutAndSaveResilience() {
        // 1. iPhone (.compact) vs iPad (.regular) adaptive layout metrics
        XCTAssertGreaterThan(SymAdaptiveLayout.stageMaxWidth(.regular), SymAdaptiveLayout.stageMaxWidth(.compact))
        XCTAssertGreaterThan(SymAdaptiveLayout.combatMaxWidth(.regular), SymAdaptiveLayout.combatMaxWidth(.compact))
        XCTAssertEqual(SymAdaptiveLayout.havenChamberColumnCount(.compact), 2)
        XCTAssertEqual(SymAdaptiveLayout.havenChamberColumnCount(.regular), 4)

        // 2. Legacy v1 save migration (missing schemaVersion & claimedQuests) + self-healing sanitize()
        let legacyJSON = """
        {"clearedStages":["c1_s1"],"shards":-15,"partyXP":-5,"lastStageId":"nonexistent_stage_999"}
        """.data(using: .utf8)!
        guard let migrated = SymSaveData.decodeSafely(from: legacyJSON) else {
            XCTFail("Legacy save decodeSafely failed")
            return
        }
        XCTAssertEqual(migrated.schemaVersion, 2)
        XCTAssertEqual(migrated.shards, 0, "Negative shards must be clamped to 0")
        XCTAssertEqual(migrated.partyXP, 0, "Negative partyXP must be clamped to 0")
        XCTAssertTrue(migrated.claimedQuests.isEmpty)
        if !SymData.shared.stages.isEmpty {
            XCTAssertEqual(migrated.lastStageId, "c1_s1", "Dead lastStageId must self-heal to c1_s1")
        }
        XCTAssertNil(SymSaveData.decodeSafely(from: Data("not-json".utf8)))

        // 3. VoiceOver semantic summaries for Diorama Board, Boss Foe (with SpinGuard), and Sealed Buddy
        if let stg = SymData.stage("c1_s1") {
            let p = SymParsedStage(stg)
            let summary = SymAccessibility.boardSummary(parsed: p, state: p.initialState)
            XCTAssertTrue(summary.contains("箱庭棋盘"))
            XCTAssertTrue(summary.contains("已走0步"))
        }
        if let bud = SymData.buddy(4) {
            let sealedText = SymAccessibility.buddyButtonSummary(bud, isSealed: true, isWeak: false, inCombat: true)
            XCTAssertTrue(sealedText.contains("闭锁"))
            let weakText = SymAccessibility.buddyButtonSummary(bud, isSealed: false, isWeak: true, inCombat: true)
            XCTAssertTrue(weakText.contains("弱点共鸣"))
        }
        var save = SymSaveData()
        save.partyXP = 1500
        var c6 = SymCombatEngine.start(heroIds: ["otto", "moss", "miemou", "mosto"], foeIds: ["boss_ch6_spindle"], buddies: [1, 2, 3, 4, 5, 6, 7], save: save)
        SymCombatEngine.applyBossSignatureMechanic(&c6, foeIndex: 0)
        let foeSummary = SymAccessibility.combatFoeSummary(c6.foes[0])
        XCTAssertTrue(foeSummary.contains("离心盾2层"))
    }

    @MainActor
    func testDirectionAOnboardingFlowAndAutoBeacon() {
        guard let s1 = SymData.stage("c1_s1") else {
            XCTFail("Missing c1_s1")
            return
        }
        let freshSave = SymSaveData()
        XCTAssertFalse(freshSave.completedActionOnboarding)

        let engine = SymActionEngine(stageSpec: s1, save: freshSave, forceOnboarding: true)
        XCTAssertEqual(engine.onboardingPhase, .dragToBeacon)
        XCTAssertNotNil(engine.guidingWaypoint)

        // Step 1: Drag thumb north toward beacon_1 -> Otto walks smoothly and auto-lights beacon_1 + melts frost_1!
        engine.moveInput = CGPoint(x: 0, y: -1)
        var step1Ticks = 0
        while engine.onboardingPhase == .dragToBeacon && step1Ticks < 120 {
            engine.tick(dt: 1.0 / 30.0)
            step1Ticks += 1
        }
        XCTAssertEqual(engine.onboardingPhase, .wakeTaonoBuddy, "Lighting first beacon must advance onboarding to Step 2")

        // Step 2: Keep walking north to touch shivering red bell [1 Do Taono] -> recruits orbital buddy!
        var step2Ticks = 0
        while engine.onboardingPhase == .wakeTaonoBuddy && step2Ticks < 120 {
            engine.tick(dt: 1.0 / 30.0)
            step2Ticks += 1
        }
        engine.moveInput = .zero
        XCTAssertEqual(engine.buddyRanks[1], 1, "Touching Taono cradle must add 1 Do to orbital ring")
        XCTAssertEqual(engine.onboardingPhase, .orbitalAndDash)

        // Step 3: Draft first 3-choice Harmonic Boon -> charges Super-Chord to 100% and advances to Step 4!
        engine.presentThreeBoons()
        XCTAssertEqual(engine.pendingBoons.count, 3)
        engine.selectBoon(engine.pendingBoons[0])
        XCTAssertEqual(engine.onboardingPhase, .castChordAndPortal)
        XCTAssertEqual(engine.chordEnergy, 100)
    }

    @MainActor
    func testDirectionAOrbitalWeaponsDashParryAndBoonDrafting() {
        guard let bossStage = SymData.stage("c4_s6") else {
            XCTFail("Missing c4_s6")
            return
        }
        var save = SymSaveData()
        save.completedActionOnboarding = true
        save.partyXP = 600

        let engine = SymActionEngine(stageSpec: bossStage, save: save)
        XCTAssertEqual(engine.buddyRanks.keys.sorted(), [1, 2, 3, 4, 5])

        // Switch to Mie & Mou (index 2) and test Golden Orb 3x Dash-Parry reflection!
        engine.switchHero(to: 2)
        XCTAssertEqual(engine.activeHeroId, "miemou")

        engine.bullets.append(SymActionBullet(
            fromPlayer: false,
            pos: CGPoint(x: engine.playerPos.x + 25, y: engine.playerPos.y - 25),
            vel: CGPoint(x: -100, y: 100),
            radius: 14,
            damage: 20,
            colorHex: 0xFFD77A,
            ttl: 2.0,
            parryableGold: true
        ))
        engine.triggerDashSkill()
        XCTAssertTrue(engine.bullets.contains { $0.fromPlayer && $0.homing }, "Dash-parrying a golden orb must reflect it as a homing player bolt")

        // Simulate 60 frames of 60Hz real-time orbital combat & Endless Spire wave survival
        let spire = SymActionEngine(stageSpec: bossStage, save: save, endlessSpire: true)
        spire.chordEnergy = 100
        spire.triggerSuperChord()
        for _ in 0..<60 { spire.tick(dt: 1.0 / 60.0) }
        XCTAssertGreaterThanOrEqual(spire.spireWave, 1)
    }

    func testDirectionAZeroDeveloperCodeLettersInDialogue() {
        let forbiddenTags = ["(I)", "(L)", "(E)", "(B)", "(P)", "(G)", "(W)", "(K)", "(C)", "(M)", "(^)", "(+)", "(-)", "(:)", "(;)"]
        for stg in SymData.shared.stages {
            for line in stg.talk {
                for tag in forbiddenTags {
                    XCTAssertFalse(line.text.contains(tag), "Stage \(stg.id) dialogue still contains raw code tag \(tag)")
                }
            }
        }
        for h in SymData.shared.heroes {
            for tag in forbiddenTags {
                XCTAssertFalse(h.fieldDesc.contains(tag), "Hero \(h.id) fieldDesc contains raw code tag \(tag)")
            }
        }
    }
}
