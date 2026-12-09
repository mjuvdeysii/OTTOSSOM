import SwiftUI

// MARK: - OTTOSSOM v3.0 Real-Time One-Thumb Action Stage & Endless Survivor Arena Views

struct SymActionStageScreen: View {
    @ObservedObject var store: SymSaveStore
    let stageSpec: SymStageSpec
    var endlessSpire: Bool = false
    var forceOnboarding: Bool = false
    var onExit: () -> Void
    var onNextStage: ((String) -> Void)? = nil
    var onShowEpilogue: ((Bool) -> Void)? = nil

    @Environment(\.horizontalSizeClass) private var sizeClass
    @StateObject private var engine: SymActionEngine
    @State private var showPrologueSlides: Bool
    @State private var prologueIdx: Int = 0
    @State private var showFieldGuide: Bool = false
    @State private var talkQueue: [SymTalkLine] = []
    @State private var clearSummary: (stars: Int, shards: Int, relic: String?, stele: SymSteleSpec?)? = nil

    init(
        store: SymSaveStore,
        stageSpec: SymStageSpec,
        endlessSpire: Bool = false,
        forceOnboarding: Bool = false,
        onExit: @escaping () -> Void,
        onNextStage: ((String) -> Void)? = nil,
        onShowEpilogue: ((Bool) -> Void)? = nil
    ) {
        self.store = store
        self.stageSpec = stageSpec
        self.endlessSpire = endlessSpire
        self.forceOnboarding = forceOnboarding
        self.onExit = onExit
        self.onNextStage = onNextStage
        self.onShowEpilogue = onShowEpilogue

        let needsIntro = !endlessSpire && (forceOnboarding || (stageSpec.id == "c1_s1" && !store.data.completedActionOnboarding))
        _showPrologueSlides = State(initialValue: needsIntro)
        _engine = StateObject(wrappedValue: SymActionEngine(
            stageSpec: stageSpec,
            save: store.data,
            forceOnboarding: needsIntro,
            endlessSpire: endlessSpire
        ))
    }

    var body: some View {
        ZStack {
            SymActionArenaCanvasView(
                engine: engine,
                chapterPalette: SymData.chapter(stageSpec.chapter)?.paletteHex ?? ["0F172A", "1E293B", "F2C062"],
                paused: showPrologueSlides || showFieldGuide || !talkQueue.isEmpty || clearSummary != nil
            )
            .ignoresSafeArea()

            hudOverlayStack

            SymChordResonanceOverlay(burst: engine.activeChordBurst)

            modalOverlays
        }
        .sheet(isPresented: $showFieldGuide) {
            SymFieldGuideSheet()
        }
        .onAppear {
            beginAudioAndStory()
        }
        .onChange(of: engine.outcome) { _, newOutcome in
            handleOutcomeChange(newOutcome)
        }
    }

    private var hudOverlayStack: some View {
        VStack(spacing: 8) {
            actionTopBar
            if engine.onboardingPhase != .completed && !showPrologueSlides {
                onboardingSpotlightCard
            }
            if let boss = engine.bossAlive {
                bossHealthBanner(boss)
            }
            if let toast = engine.bannerToast {
                toastPill(toast)
            }
            if let stele = engine.rubbedStele {
                steleToastCard(stele)
            }
            Spacer(minLength: 0)
            actionBottomDeck
        }
        .padding(.horizontal, SymAdaptiveLayout.isRegular(sizeClass) ? 24 : 12)
        .padding(.vertical, 8)
        .frame(maxWidth: SymAdaptiveLayout.stageMaxWidth(sizeClass))
    }

    @ViewBuilder
    private var modalOverlays: some View {
        if showPrologueSlides {
            SymPrologueTheaterOverlay(
                slideIndex: $prologueIdx,
                onStart: {
                    withAnimation(.easeOut(duration: 0.25)) {
                        showPrologueSlides = false
                    }
                }
            )
        } else if let firstTalk = talkQueue.first {
            SymTalkDialogOverlay(line: firstTalk) {
                talkQueue.removeFirst()
            }
        } else if !engine.pendingBoons.isEmpty {
            SymBoonDraftModal(
                level: engine.runLevel,
                boons: engine.pendingBoons,
                isOnboarding: engine.onboardingPhase == .orbitalAndDash,
                onSelect: { chosen in engine.selectBoon(chosen) }
            )
        } else if let summary = clearSummary {
            actionClearModal(summary)
        } else if case .spireEnded(let wave, let purified, let shards) = engine.outcome {
            spireSummaryModal(wave: wave, purified: purified, shards: shards)
        }
    }

    private var actionTopBar: some View {
        let titleText = endlessSpire ? "无尽回响试炼场" : "第\(stageSpec.chapter)章 · \(stageSpec.name)"
        let xpRatio = Double(engine.runXP) / Double(max(1, engine.runXPNext))
        return HStack(spacing: 10) {
            Button(action: onExit) {
                Image(systemName: "chevron.left")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Color(0x0E1528, 0.88), in: Circle())
            }
            .accessibilityLabel("返回")

            VStack(alignment: .leading, spacing: 2) {
                Text(titleText)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(engine.objectiveSummaryText)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(0xFFD77A))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 3) {
                Text("窑火 Lv.\(engine.runLevel)")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(0x45E6BB))
                ProgressView(value: xpRatio)
                    .tint(Color(0x45E6BB))
                    .frame(width: 64)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(0x0E1528, 0.88), in: RoundedRectangle(cornerRadius: 12))

            Button {
                showFieldGuide = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "book.pages.fill")
                    Text("指南")
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Color(0xFFD77A))
                .padding(.horizontal, 11)
                .frame(height: 38)
                .background(Color(0x141E38, 0.92), in: Capsule())
                .overlay(Capsule().strokeBorder(Color(0xF2C062, 0.5), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("打开玩法与机关指南")
        }
    }

    private var onboardingSpotlightCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Label(engine.onboardingPhase.stepBadge, systemImage: "hand.point.up.left.fill")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(0x0A0F1E))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Color(0xFFD77A), in: Capsule())
                Spacer()
                Button("跳过引导") {
                    engine.onboardingPhase = .completed
                    store.data.completedActionOnboarding = true
                }
                .font(.caption2.bold())
                .foregroundStyle(Color(0x94A3B8))
            }
            Text(engine.onboardingPhase.instruction)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Color(0x0E162B, 0.94), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color(0xFFD77A, 0.8), lineWidth: 1.6))
        .allowsHitTesting(true)
    }

    private func bossHealthBanner(_ boss: SymActionFoe) -> some View {
        let ratio = max(0, min(1, boss.hp / max(1, boss.maxHP)))
        return VStack(spacing: 4) {
            HStack {
                Text("首领 · \(boss.name)")
                    .font(.system(size: 13, weight: .heavy, design: .serif))
                    .foregroundStyle(Color(0xFF7B88))
                Spacer()
                if boss.spinShield > 0 {
                    Text("离心护盾 ×\(boss.spinShield)")
                        .font(.caption2.bold())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color(0xFFDF5E), in: Capsule())
                }
                Text("\(Int(max(0, boss.hp))) / \(Int(boss.maxHP))")
                    .font(.caption2.bold().monospacedDigit())
                    .foregroundStyle(Color(0xE2E8F0))
            }
            ProgressView(value: ratio)
                .tint(Color(0xFF7B88))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(0x160E22, 0.90), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(0xFF7B88, 0.45), lineWidth: 1))
        .allowsHitTesting(false)
    }

    private func toastPill(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(Color(0xFFF3D6))
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(Color(0x16203B, 0.92), in: Capsule())
            .overlay(Capsule().strokeBorder(Color(0xF2C062, 0.55), lineWidth: 1))
            .allowsHitTesting(false)
    }

    private func steleToastCard(_ stele: SymSteleSpec) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("古谱碑拓印 · 《\(stele.title)》")
                .font(.caption.bold())
                .foregroundStyle(Color(0xBCA3FF))
            Text(stele.text)
                .font(.caption2)
                .foregroundStyle(Color(0xE2E8F0))
                .lineLimit(3)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(0x111930, 0.92), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(0xBCA3FF, 0.45), lineWidth: 1))
        .allowsHitTesting(false)
    }

    private var actionBottomDeck: some View {
        HStack(alignment: .bottom, spacing: 12) {
            partyAndStatusPanel
            Spacer(minLength: 4)
            rightSkillCluster
        }
    }

    private var partyAndStatusPanel: some View {
        let hpRatio = max(0, min(1, engine.hp / max(1, engine.maxHP)))
        let teaCount = store.data.consumables["kelp_tea", default: 0]
        let sortedDegrees = engine.buddyRanks.keys.sorted()

        return VStack(alignment: .leading, spacing: 7) {
            // Active Orbiting Scale Buddies mini pills
            if !sortedDegrees.isEmpty {
                HStack(spacing: 4) {
                    ForEach(sortedDegrees, id: \.self) { deg in
                        orbitalMiniBadge(deg)
                    }
                }
            }

            // Player HP + Shield + Quick Kelp-Tea Heal
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text("生命 \(Int(engine.hp.rounded()))/\(Int(engine.maxHP.rounded()))")
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                            .foregroundStyle(.white)
                        if engine.shield >= 1 {
                            Text("护盾 +\(Int(engine.shield.rounded()))")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(Color(0xFFD77A))
                        }
                    }
                    ProgressView(value: hpRatio)
                        .tint(hpRatio < 0.32 ? Color(0xFF7B88) : Color(0x45E6BB))
                        .frame(width: 132)
                }

                if teaCount > 0 {
                    Button {
                        _ = engine.drinkKelpTea(store: store)
                    } label: {
                        Text("暖茶×\(teaCount)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(Color(0x45E6BB), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color(0x0D1426, 0.88), in: RoundedRectangle(cornerRadius: 13))

            // 1-Tap Hero Tag-Switch Bar
            HStack(spacing: 7) {
                ForEach(Array(engine.heroIds.enumerated()), id: \.offset) { idx, hid in
                    heroSwitchChip(index: idx, heroId: hid)
                }
            }
        }
    }

    private func orbitalMiniBadge(_ deg: Int) -> some View {
        let b = SymData.buddy(deg)
        let rank = engine.buddyRanks[deg, default: 1]
        let bgCol = b?.bodyColor ?? Color(0x3B74A8)
        return Text("\(deg)\(b?.solfege ?? "")★\(rank)")
            .font(.system(size: 10, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(bgCol.opacity(0.9), in: Capsule())
    }

    private func heroSwitchChip(index idx: Int, heroId hid: String) -> some View {
        let selected = (idx == engine.activeHeroIdx)
        let roleTag = hid == "otto" ? "融冰" : (hid == "moss" ? "生藤" : (hid == "miemou" ? "弹反" : "飞渊"))
        return Button {
            engine.switchHero(to: idx)
        } label: {
            VStack(spacing: 2) {
                SymHeroAvatar(id: hid, size: 42, selected: selected)
                Text(roleTag)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(selected ? Color(0xFFD77A) : Color(0x94A3B8))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("切换领队 \(SymData.hero(hid)?.name ?? hid)，特长\(roleTag)")
    }

    private var rightSkillCluster: some View {
        let chordReady = engine.chordEnergy >= 100
        let dashReady = engine.dashCooldown <= 0.02
        let highlightDash = (engine.onboardingPhase == .orbitalAndDash)
        let highlightChord = (engine.onboardingPhase == .castChordAndPortal)
        let heroVerb = SymData.hero(engine.activeHeroId)?.fieldVerb ?? "冲刺特技"

        return VStack(alignment: .trailing, spacing: 10) {
            // Super-Chord Ultimate Button
            Button {
                engine.triggerSuperChord()
            } label: {
                VStack(spacing: 2) {
                    Image(systemName: chordReady ? "sparkles" : "music.quarternote.3")
                        .font(.system(size: 18, weight: .bold))
                    Text(chordReady ? "奏响和弦!" : "和弦 \(Int(engine.chordEnergy))%")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                }
                .foregroundStyle(chordReady ? .black : .white)
                .frame(width: 78, height: 56)
                .background(chordReady ? Color(0xFFD77A) : Color(0x16203A, 0.9), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(highlightChord || chordReady ? Color.white : Color(0xF2C062, 0.35), lineWidth: highlightChord ? 2.6 : 1.4)
                )
                .shadow(color: chordReady ? Color(0xFFD77A, 0.55) : .clear, radius: 10)
            }
            .buttonStyle(.plain)
            .disabled(!chordReady)
            .accessibilityLabel(chordReady ? "奏响和弦大招 \(engine.activeChordSpec.name)" : "和弦充能百分之\(Int(engine.chordEnergy))")

            // Hero Signature Dash & Parry Button
            Button {
                engine.triggerDashSkill()
            } label: {
                VStack(spacing: 3) {
                    Image(systemName: "bolt.shield.fill")
                        .font(.system(size: 22, weight: .bold))
                    Text(dashReady ? heroVerb : String(format: "%.1fs", engine.dashCooldown))
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                }
                .foregroundStyle(dashReady ? .black : Color(0x94A3B8))
                .frame(width: 82, height: 82)
                .background(dashReady ? Color(0xF2C062) : Color(0x151E35, 0.9), in: Circle())
                .overlay(
                    Circle()
                        .strokeBorder(highlightDash ? Color.white : Color(0xFFD77A, 0.6), lineWidth: highlightDash ? 3 : 1.5)
                )
                .shadow(color: dashReady ? Color(0xF2C062, 0.45) : .clear, radius: 10)
            }
            .buttonStyle(.plain)
            .disabled(!dashReady)
            .accessibilityLabel("冲刺特技：\(heroVerb)")
        }
    }

    // MARK: - Session Lifecycle & Victory Modals

    private func beginAudioAndStory() {
        let isBossStage = (stageSpec.bossId != nil)
        SymAudio.shared.playScore(chapter: stageSpec.chapter, isMinor: stageSpec.initMinor, isBoss: isBossStage)

        guard !endlessSpire else { return }
        var lines: [SymTalkLine] = []
        if stageSpec.index == 1 && stageSpec.chapter > 1 && !store.data.seenChapterIntros.contains(stageSpec.chapter) {
            store.data.seenChapterIntros.insert(stageSpec.chapter)
            lines.append(contentsOf: SymData.chapter(stageSpec.chapter)?.introLines ?? [])
        }
        if stageSpec.id != "c1_s1" && !store.data.clearedStages.contains(stageSpec.id) {
            lines.append(contentsOf: stageSpec.talk)
        }
        talkQueue = lines
    }

    private func handleOutcomeChange(_ newOutcome: SymActionRunOutcome) {
        switch newOutcome {
        case .playing:
            break
        case .cleared(let secs, let lv, _, let bonus):
            store.data.completedActionOnboarding = true
            if let rubbed = engine.rubbedStele {
                store.data.discoveredSteles.insert(rubbed.id)
            }
            // Translate fast/high-level action clear into 3-star par rating seamlessly
            let syntheticSteps = secs <= 95 ? stageSpec.par : (secs <= 165 ? stageSpec.par + 3 : stageSpec.par + 7)
            let res = store.recordStageClear(stageSpec, steps: syntheticSteps)
            store.data.shards += bonus
            store.data.partyXP += lv * 6
            store.data.discoveredChords.insert(engine.activeChordSpec.id)
            let steleObj = stageSpec.stele.flatMap { SymData.stele($0) }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                clearSummary = (res.starsEarned, res.shardsEarned + bonus, res.unlockedRelicName, steleObj)
            }
        case .spireEnded(let wave, _, let shards):
            store.data.highestSpireFloor = max(store.data.highestSpireFloor, wave)
            store.data.shards += shards
            store.data.partyXP += wave * 10
        }
    }

    private func actionClearModal(_ summary: (stars: Int, shards: Int, relic: String?, stele: SymSteleSpec?)) -> some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()
            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    ForEach(1...3, id: \.self) { idx in
                        let lit = (idx <= summary.stars)
                        Image(systemName: lit ? "star.fill" : "star")
                            .font(.system(size: 30))
                            .foregroundStyle(lit ? Color(0xF2C062) : Color.white.opacity(0.2))
                    }
                }
                Text("\(stageSpec.name) · 净化完成")
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text("场内窑火 Lv.\(engine.runLevel) · 击败裂影 \(engine.foesPurified) · 共鸣陶片 +\(summary.shards)")
                    .font(.footnote)
                    .foregroundStyle(Color(0x45E6BB))

                if let rel = summary.relic {
                    Label("获得窑藏：\(rel)", systemImage: "sparkles")
                        .font(.footnote.bold())
                        .foregroundStyle(Color(0xFFD77A))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(0xF2C062, 0.16), in: Capsule())
                }
                clearModalActionRow
            }
            .padding(22)
            .frame(maxWidth: 430)
            .background(Color(0x0E1528), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(0xF2C062, 0.5), lineWidth: 1.5))
            .padding(.horizontal, 20)
        }
    }

    private var clearModalActionRow: some View {
        HStack(spacing: 12) {
            Button("返回星图") {
                clearSummary = nil
                onExit()
            }
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .background(Color.white.opacity(0.12), in: Capsule())

            if stageSpec.id == "c7_s6", let showEnd = onShowEpilogue {
                Button("迎接破晓终章") {
                    let trueDawn = store.data.discoveredSteles.count >= 14
                    clearSummary = nil
                    showEnd(trueDawn)
                }
                .font(.subheadline.bold())
                .foregroundStyle(.black)
                .padding(.horizontal, 22)
                .padding(.vertical, 11)
                .background(Color(0xF2C062), in: Capsule())
            } else if let next = computedNextStageId, let goNext = onNextStage {
                Button("继续下一幕") {
                    clearSummary = nil
                    goNext(next)
                }
                .font(.subheadline.bold())
                .foregroundStyle(.black)
                .padding(.horizontal, 22)
                .padding(.vertical, 11)
                .background(Color(0xF2C062), in: Capsule())
            }
        }
        .padding(.top, 4)
    }

    private var computedNextStageId: String? {
        let chStages = SymData.stages(in: stageSpec.chapter)
        if let pos = chStages.firstIndex(where: { $0.id == stageSpec.id }), pos + 1 < chStages.count {
            let cand = chStages[pos + 1]
            if store.data.isStageUnlocked(cand) { return cand.id }
        }
        if stageSpec.chapter < 7 && store.data.isChapterUnlocked(stageSpec.chapter + 1) {
            return "c\(stageSpec.chapter + 1)_s1"
        }
        return nil
    }

    private func spireSummaryModal(wave: Int, purified: Int, shards: Int) -> some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("回响试炼 · 第 \(wave) 波达成")
                    .font(.system(size: 23, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text("累计净化 \(purified) 只失律裂影 · 收获共鸣陶片 +\(shards)")
                    .font(.footnote)
                    .foregroundStyle(Color(0x45E6BB))
                Button("返回灯塔标题", action: onExit)
                    .font(.subheadline.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color(0xF2C062), in: Capsule())
            }
            .padding(24)
            .background(Color(0x0E1528), in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color(0xBCA3FF, 0.5), lineWidth: 1.4))
        }
    }
}

// MARK: - 60fps Camera-Following Archipelago Action Canvas + One-Thumb Floating Stick

struct SymActionArenaCanvasView: View {
    @ObservedObject var engine: SymActionEngine
    let chapterPalette: [String]
    let paused: Bool

    @State private var lastTickDate: Date? = nil
    @State private var dragStartScreen: CGPoint? = nil
    @State private var dragCurrentScreen: CGPoint? = nil
    @State private var dragBeganAt: Date? = nil

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { tl in
                let now = tl.date
                let t = now.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    var c = ctx
                    drawWorldScene(in: &c, viewport: size, time: t)
                }
                .onChange(of: now) { oldDate, newDate in
                    guard !paused else { lastTickDate = newDate; return }
                    let base = lastTickDate ?? oldDate
                    lastTickDate = newDate
                    engine.tick(dt: newDate.timeIntervalSince(base))
                }
            }
            .contentShape(Rectangle())
            .gesture(oneThumbControlGesture(in: geo.size))
            .accessibilityLabel("实时探索群岛：按住屏幕任意位置滑动即可移动，右下角可冲刺弹反与释放和弦大招")
        }
    }

    private func oneThumbControlGesture(in viewSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { val in
                if dragStartScreen == nil {
                    dragStartScreen = val.startLocation
                    dragBeganAt = Date()
                }
                dragCurrentScreen = val.location
                let dx = val.location.x - val.startLocation.x
                let dy = val.location.y - val.startLocation.y
                let dist = hypot(dx, dy)
                let maxStick: CGFloat = 52
                if dist > 6 {
                    let clamped = min(1.0, dist / maxStick)
                    engine.moveInput = CGPoint(x: (dx / dist) * clamped, y: (dy / dist) * clamped)
                } else {
                    engine.moveInput = .zero
                }
            }
            .onEnded { val in
                let dx = val.location.x - val.startLocation.x
                let dy = val.location.y - val.startLocation.y
                let held = Date().timeIntervalSince(dragBeganAt ?? Date())
                // Quick tap anywhere triggers hero Dash/Parry toward the tapped world point!
                if hypot(dx, dy) < 14 && held < 0.24 && !paused {
                    let aim = CGPoint(x: val.location.x - viewSize.width * 0.5, y: val.location.y - viewSize.height * 0.5)
                    engine.triggerDashSkill(aimOverride: aim)
                }
                engine.moveInput = .zero
                dragStartScreen = nil
                dragCurrentScreen = nil
                dragBeganAt = nil
            }
    }

    private func cameraOrigin(viewport: CGSize) -> CGPoint {
        let targetX = engine.playerPos.x - viewport.width * 0.5
        let targetY = engine.playerPos.y - viewport.height * 0.5
        let maxX = max(0, engine.worldSize.width - viewport.width)
        let maxY = max(0, engine.worldSize.height - viewport.height)
        var cx = min(maxX, max(0, targetX))
        var cy = min(maxY, max(0, targetY))
        if engine.screenShake > 0.2 {
            cx += CGFloat.random(in: -engine.screenShake...engine.screenShake)
            cy += CGFloat.random(in: -engine.screenShake...engine.screenShake)
        }
        return CGPoint(x: cx, y: cy)
    }

    private func drawWorldScene(in ctx: inout GraphicsContext, viewport: CGSize, time t: Double) {
        let cam = cameraOrigin(viewport: viewport)
        let groundA = Color(SymHex.parse(chapterPalette.first ?? "0F172A"))
        let groundB = Color(SymHex.parse(chapterPalette.dropFirst().first ?? "1E293B"))

        // Deep archipelago ocean base
        ctx.fill(Path(CGRect(origin: .zero, size: viewport)), with: .color(Color(0x061020)))

        var world = ctx
        world.translateBy(x: -cam.x, y: -cam.y)

        // Island Meadow & Flagstone Road
        let islandRect = CGRect(x: 120, y: 80, width: engine.worldSize.width - 240, height: engine.worldSize.height - 160)
        world.fill(Path(roundedRect: islandRect, cornerRadius: 68), with: .linearGradient(Gradient(colors: [groundB, groundA]), startPoint: CGPoint(x: 480, y: 0), endPoint: CGPoint(x: 480, y: engine.worldSize.height)))
        world.stroke(Path(roundedRect: islandRect, cornerRadius: 68), with: .color(Color(0x38BDF8, 0.28)), lineWidth: 4)

        // Central guiding flagstone road so players always see the main path north
        let roadRect = CGRect(x: engine.worldSize.width * 0.5 - 66, y: 185, width: 132, height: engine.worldSize.height - 330)
        world.fill(Path(roundedRect: roadRect, cornerRadius: 42), with: .color(Color.white.opacity(0.055)))

        // Water channels & shore ripples
        for obs in engine.obstacles where obs.isWater {
            world.fill(Path(obs.rect), with: .color(Color(0x07152B)))
            let waveY = obs.rect.midY + CGFloat(sin(t * 2.0)) * 5
            var wPath = Path()
            wPath.move(to: CGPoint(x: obs.rect.minX + 16, y: waveY))
            wPath.addLine(to: CGPoint(x: obs.rect.maxX - 16, y: waveY))
            world.stroke(wPath, with: .color(Color(0x7DD3FC, 0.22)), style: StrokeStyle(lineWidth: 2, dash: [10, 8]))
        }

        // Boss Ground Telegraphs (Red/Amber Fair Warning Zones)
        drawTelegraphs(in: &world, time: t)

        // Interactive Landmarks & World Callout Labels
        for prop in engine.props {
            drawProp(prop, in: &world, time: t)
        }

        // Magnetic XP Gems & Expanding Harmonic Shockwaves
        for gem in engine.xpGems {
            let r: CGFloat = 6.5
            let gRect = CGRect(x: gem.pos.x - r, y: gem.pos.y - r, width: r * 2, height: r * 2)
            world.fill(Path(ellipseIn: gRect), with: .color(Color(gem.colorHex)))
            world.stroke(Path(ellipseIn: gRect.insetBy(dx: -2, dy: -2)), with: .color(Color.white.opacity(0.55)), lineWidth: 1)
        }

        for wf in engine.waveFX {
            let p = CGFloat(min(1, wf.age / max(0.05, wf.duration)))
            let curR = wf.maxRadius * (0.18 + 0.82 * p)
            let rect = CGRect(x: wf.pos.x - curR, y: wf.pos.y - curR, width: curR * 2, height: curR * 2)
            world.stroke(Path(ellipseIn: rect), with: .color(Color(wf.colorHex, Double(1 - p) * 0.85)), lineWidth: max(1.5, (1 - p) * 6))
        }

        // Golden Guiding Wind Waypoint Arrow underfoot
        drawGuidingCompass(in: &world, time: t)

        // Lead Hero + 7 Orbiting Kiln Ceramic Scale Buddies
        drawPlayerAndOrbitalRing(in: &world, time: t)

        // Enemies, Bosses & Projectiles
        for foe in engine.foes {
            drawFoe(foe, in: &world, time: t)
        }
        drawBullets(in: &world, time: t)

        // Floating Damage & Milestone Numbers
        for ft in engine.floatingTexts {
            let alpha = max(0, 1.0 - ft.age / ft.duration)
            let txt: Text = Text(ft.text)
                .font(.system(size: 13 * ft.scale, weight: .heavy, design: .rounded))
                .foregroundColor(Color(ft.colorHex, alpha))
            world.draw(txt, at: ft.pos)
        }

        // Screen-space Floating Thumb Joystick & Step-1 Animated Ghost Hand
        drawTouchOverlays(in: &ctx, viewport: viewport, time: t)
    }

    private func drawTelegraphs(in world: inout GraphicsContext, time t: Double) {
        for tg in engine.telegraphs {
            let progress = CGFloat(1.0 - max(0, tg.remaining / max(0.1, tg.duration)))
            if let endPt = tg.endPoint {
                var beam = Path()
                beam.move(to: tg.center)
                beam.addLine(to: endPt)
                world.stroke(beam, with: .color(Color(0xFF7B88, 0.28)), style: StrokeStyle(lineWidth: tg.radius * 2, lineCap: .round))
                world.stroke(beam, with: .color(Color(0xFFD77A, 0.85)), style: StrokeStyle(lineWidth: max(2, tg.radius * 2 * progress * 0.35), lineCap: .round, dash: [8, 6]))
            } else {
                let outer = CGRect(x: tg.center.x - tg.radius, y: tg.center.y - tg.radius, width: tg.radius * 2, height: tg.radius * 2)
                let fillR = tg.radius * progress
                let inner = CGRect(x: tg.center.x - fillR, y: tg.center.y - fillR, width: fillR * 2, height: fillR * 2)
                world.fill(Path(ellipseIn: inner), with: .color(Color(0xFF7B88, 0.32)))
                world.stroke(Path(ellipseIn: outer), with: .color(Color(0xFF7B88, 0.88)), style: StrokeStyle(lineWidth: 2.2, dash: [6, 4]))
            }
        }
    }

    private func drawProp(_ prop: SymActionProp, in world: inout GraphicsContext, time t: Double) {
        let p = prop.pos
        let r = prop.radius

        switch prop.kind {
        case .beaconLantern:
            if prop.activated {
                let glowR: CGFloat = 175
                world.fill(
                    Path(ellipseIn: CGRect(x: p.x - glowR, y: p.y - glowR, width: glowR * 2, height: glowR * 2)),
                    with: .radialGradient(Gradient(colors: [Color(0xFFD77A, 0.30), .clear]), center: p, startRadius: 0, endRadius: glowR)
                )
            }
            if let ui = Art.uiImage(prop.activated ? "lantern_on_w" : "lantern_off_n") {
                world.draw(Image(uiImage: ui), in: CGRect(x: p.x - 36, y: p.y - 48, width: 72, height: 84))
            } else {
                world.fill(Path(ellipseIn: CGRect(x: p.x - 20, y: p.y - 20, width: 40, height: 40)), with: .color(prop.activated ? Color(0xFFD77A) : Color(0x475569)))
            }

        case .frostBarrier:
            if !prop.activated {
                let ice = CGRect(x: p.x - r, y: p.y - 26, width: r * 2, height: 52)
                world.fill(Path(roundedRect: ice, cornerRadius: 16), with: .color(Color(0x38BDF8, 0.52)))
                world.stroke(Path(roundedRect: ice, cornerRadius: 16), with: .color(Color(0xE0F2FE)), lineWidth: 2.5)
            }

        case .vineChasm:
            let br = CGRect(x: p.x - r, y: p.y - 44, width: r * 2, height: 88)
            if prop.activated {
                world.fill(Path(roundedRect: br, cornerRadius: 18), with: .color(Color(0x4E9A6C, 0.88)))
                world.stroke(Path(roundedRect: br, cornerRadius: 18), with: .color(Color(0x8CCBA5)), lineWidth: 2.4)
            } else {
                world.stroke(Path(roundedRect: br, cornerRadius: 18), with: .color(Color(0x8CCBA5, 0.45)), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            }

        case .tidalCauseway:
            let br = CGRect(x: p.x - r, y: p.y - 44, width: r * 2, height: 88)
            if prop.activated {
                world.fill(Path(roundedRect: br, cornerRadius: 18), with: .color(Color(0x334155, 0.94)))
                world.stroke(Path(roundedRect: br, cornerRadius: 18), with: .color(Color(0x7DD3FC)), lineWidth: 2.4)
            } else {
                world.stroke(Path(roundedRect: br, cornerRadius: 18), with: .color(Color(0x38BDF8, 0.45)), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            }

        case .crystalCluster:
            if !prop.activated {
                var dia = Path()
                dia.move(to: CGPoint(x: p.x, y: p.y - r))
                dia.addLine(to: CGPoint(x: p.x + r * 0.85, y: p.y))
                dia.addLine(to: CGPoint(x: p.x, y: p.y + r))
                dia.addLine(to: CGPoint(x: p.x - r * 0.85, y: p.y))
                dia.closeSubpath()
                world.fill(dia, with: .color(Color(0xFF7AA9, 0.65)))
                world.stroke(dia, with: .color(Color(0xFBCFE8)), lineWidth: 2.2)
            }

        case .resonanceBoulder:
            if let ui = Art.uiImage("boulder_w") {
                world.draw(Image(uiImage: ui), in: CGRect(x: p.x - 32, y: p.y - 34, width: 64, height: 64))
            } else {
                world.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)), with: .color(Color(0x94A3B8)))
            }

        case .runeSocket:
            let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
            world.fill(Path(ellipseIn: rect), with: .color(prop.activated ? Color(0xFFD77A, 0.45) : Color(0x1E293B)))
            world.stroke(Path(ellipseIn: rect), with: .color(Color(0xFFD77A)), lineWidth: 2.4)

        case .echoPrism:
            let rect = CGRect(x: p.x - 24, y: p.y - 24, width: 48, height: 48)
            world.fill(Path(roundedRect: rect, cornerRadius: 12), with: .color(Color(0x162A46)))
            world.stroke(Path(roundedRect: rect, cornerRadius: 12), with: .color(Color(0x6BB9FF)), lineWidth: 2.4)
            var cross = Path()
            cross.move(to: CGPoint(x: p.x - 13, y: p.y - 13))
            cross.addLine(to: CGPoint(x: p.x + 13, y: p.y + 13))
            world.stroke(cross, with: .color(Color(0xE0F2FE)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))

        case .buddyCradle(let deg):
            if !prop.activated, let b = SymData.buddy(deg) {
                let bob = CGFloat(sin(t * 4.0)) * 4
                let rect = CGRect(x: p.x - 22, y: p.y - 22 + bob, width: 44, height: 44)
                world.fill(Path(ellipseIn: rect), with: .color(b.bodyColor))
                world.stroke(Path(ellipseIn: rect.insetBy(dx: -5, dy: -5)), with: .color(b.glowColor.opacity(0.85)), lineWidth: 2.5)
                let cradleTxt: Text = Text("\(b.degree)\(b.solfege)")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                world.draw(cradleTxt, at: CGPoint(x: p.x, y: p.y + bob))
            }

        case .treasureChest:
            let imgName = prop.activated ? "chest_open_w" : "chest_w"
            if let ui = Art.uiImage(imgName) {
                world.draw(Image(uiImage: ui), in: CGRect(x: p.x - 32, y: p.y - 32, width: 64, height: 64))
            } else {
                world.fill(Path(roundedRect: CGRect(x: p.x - 22, y: p.y - 18, width: 44, height: 36), cornerRadius: 8), with: .color(Color(0xF2C062)))
            }

        case .loreStele:
            let rect = CGRect(x: p.x - 18, y: p.y - 26, width: 36, height: 52)
            world.fill(Path(roundedRect: rect, cornerRadius: 10), with: .color(prop.activated ? Color(0x4C3B78) : Color(0x334155)))
            world.stroke(Path(roundedRect: rect, cornerRadius: 10), with: .color(Color(0xBCA3FF)), lineWidth: 2)

        case .healingHearth:
            let rect = CGRect(x: p.x - 22, y: p.y - 22, width: 44, height: 44)
            world.fill(Path(ellipseIn: rect), with: .color(Color(0x45E6BB, prop.activated ? 0.18 : 0.45)))
            world.stroke(Path(ellipseIn: rect), with: .color(Color(0x45E6BB)), lineWidth: 2)

        case .dawnPortal:
            let pulse = CGFloat(sin(t * 3.0)) * 5
            let arch = CGRect(x: p.x - r - pulse * 0.5, y: p.y - r - pulse * 0.5, width: (r + pulse * 0.5) * 2, height: (r + pulse * 0.5) * 2)
            world.fill(
                Path(ellipseIn: arch),
                with: .radialGradient(
                    Gradient(colors: [prop.activated ? Color(0xFFD77A, 0.65) : Color(0x475569, 0.25), .clear]),
                    center: p, startRadius: 4, endRadius: r + 18
                )
            )
            world.stroke(Path(ellipseIn: arch.insetBy(dx: 8, dy: 8)), with: .color(prop.activated ? Color(0xFFD77A) : Color(0x64748B)), lineWidth: 3.5)

        case .sealGate:
            if !prop.activated {
                let gate = CGRect(x: p.x - r, y: p.y - 20, width: r * 2, height: 40)
                world.fill(Path(roundedRect: gate, cornerRadius: 10), with: .color(Color(0x475569)))
            }
        }

        // Readable Plain-Chinese Landmark Label when player is within 340pt!
        if let label = prop.labelText, hypot(p.x - engine.playerPos.x, p.y - engine.playerPos.y) < 340 {
            let txt: Text = Text(label)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(Color(0xFFF5DC))
            world.draw(txt, at: CGPoint(x: p.x, y: p.y - r - 18))
        }
    }

    private func drawGuidingCompass(in world: inout GraphicsContext, time t: Double) {
        guard let target = engine.guidingWaypoint else { return }
        let dx = target.x - engine.playerPos.x
        let dy = target.y - engine.playerPos.y
        let dist = hypot(dx, dy)
        guard dist > 65 else { return }

        let ang = atan2(dy, dx)
        let tipDist: CGFloat = 52 + CGFloat(sin(t * 4.5)) * 4
        let tip = CGPoint(x: engine.playerPos.x + cos(ang) * tipDist, y: engine.playerPos.y + sin(ang) * tipDist)
        let left = CGPoint(x: tip.x - cos(ang - 0.55) * 14, y: tip.y - sin(ang - 0.55) * 14)
        let right = CGPoint(x: tip.x - cos(ang + 0.55) * 14, y: tip.y - sin(ang + 0.55) * 14)

        var chevron = Path()
        chevron.move(to: left)
        chevron.addLine(to: tip)
        chevron.addLine(to: right)
        world.stroke(chevron, with: .color(Color(0xFFD77A, 0.92)), style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
    }

    private func drawPlayerAndOrbitalRing(in world: inout GraphicsContext, time t: Double) {
        let p = engine.playerPos

        // Warm Lantern Aura
        let auraR: CGFloat = (engine.activeHeroId == "otto") ? 155 : 115
        world.fill(
            Path(ellipseIn: CGRect(x: p.x - auraR, y: p.y - auraR, width: auraR * 2, height: auraR * 2)),
            with: .radialGradient(Gradient(colors: [Color(0xFFD77A, 0.20), .clear]), center: p, startRadius: 0, endRadius: auraR)
        )

        // Subtle planetary orbit track
        let orbitRect = CGRect(x: p.x - 64, y: p.y - 64, width: 128, height: 128)
        world.stroke(Path(ellipseIn: orbitRect), with: .color(Color.white.opacity(0.14)), style: StrokeStyle(lineWidth: 1.2, dash: [5, 5]))

        // Lead Hero Official Directional Sprite (or Mie & Mou zero-blush cold porcelain painter)
        let heroRect = CGRect(x: p.x - 36, y: p.y - 46, width: 72, height: 78)
        if engine.activeHeroId == "miemou" {
            SymMieMouPainter.drawDuo(
                in: &world,
                rect: CGRect(x: p.x - 30, y: p.y - 32, width: 60, height: 58),
                time: t, singing: engine.invulnTimer > 0, tide: engine.tideLevel
            )
        } else if let spriteName = directionalHeroSpriteName(), let ui = Art.uiImage(spriteName) {
            world.draw(Image(uiImage: ui), in: heroRect)
        } else {
            world.fill(Path(ellipseIn: CGRect(x: p.x - 20, y: p.y - 20, width: 40, height: 40)), with: .color(Color(0xFFD77A)))
        }

        if engine.shield >= 1 {
            let shRect = CGRect(x: p.x - 30, y: p.y - 30, width: 60, height: 60)
            world.stroke(Path(ellipseIn: shRect), with: .color(Color(0xFFD77A, 0.72)), lineWidth: 2.2)
        }

        // 7 Orbiting Kiln Ceramic Scale Buddies!
        let activeDegrees = engine.buddyRanks.keys.sorted()
        for (idx, deg) in activeDegrees.enumerated() {
            let bPos = engine.orbitalPosition(for: deg, index: idx, total: activeDegrees.count)
            let bSpec = SymData.buddy(deg)
            let bodyCol = bSpec?.bodyColor ?? Color(0xC85042)
            let glowCol = bSpec?.glowColor ?? Color(0xFFD77A)
            let orbR: CGFloat = 13
            let oRect = CGRect(x: bPos.x - orbR, y: bPos.y - orbR, width: orbR * 2, height: orbR * 2)
            world.fill(Path(ellipseIn: oRect), with: .color(bodyCol))
            world.stroke(Path(ellipseIn: oRect.insetBy(dx: -2, dy: -2)), with: .color(glowCol), lineWidth: 2)
            let orbTxt: Text = Text("\(deg)")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            world.draw(orbTxt, at: bPos)
        }
    }

    private func directionalHeroSpriteName() -> String? {
        let fx = engine.facing.x
        let fy = engine.facing.y
        switch engine.activeHeroId {
        case "otto":
            if abs(fx) > abs(fy) {
                return fx >= 0 ? "otto_idle_E_w" : "otto_idle_W_w"
            }
            return fy < 0 ? "otto_idle_N_w" : "otto_idle_S_w"
        case "moss":
            if abs(fx) > abs(fy) {
                return fx >= 0 ? "moss_right_w" : "moss_left_w"
            }
            return fy < 0 ? "moss_up_w" : "moss_down_w"
        case "mosto":
            if fy < -0.55 { return "mosto_back_w" }
            return fx < -0.2 ? "mosto_left_w" : "mosto_right_w"
        default:
            return nil
        }
    }

    private func drawFoe(_ foe: SymActionFoe, in world: inout GraphicsContext, time t: Double) {
        let p = foe.pos
        let sz: CGFloat = foe.isBoss ? 118 : 58
        let rect = CGRect(x: p.x - sz * 0.5, y: p.y - sz * 0.55, width: sz, height: sz)
        if let ui = Art.uiImage("\(foe.sprite)_w") ?? Art.uiImage("\(foe.sprite)_n") {
            world.draw(Image(uiImage: ui), in: rect)
        } else {
            world.fill(Path(ellipseIn: CGRect(x: p.x - foe.radius, y: p.y - foe.radius, width: foe.radius * 2, height: foe.radius * 2)), with: .color(Color(0xFF7B88)))
        }
        if foe.hitFlash > 0 {
            world.fill(Path(ellipseIn: CGRect(x: p.x - foe.radius, y: p.y - foe.radius, width: foe.radius * 2, height: foe.radius * 2)), with: .color(Color.white.opacity(0.45)))
        }
        if !foe.isBoss {
            let barW: CGFloat = 42
            let ratio = CGFloat(max(0, min(1, foe.hp / max(1, foe.maxHP))))
            let bgBar = CGRect(x: p.x - barW * 0.5, y: p.y - foe.radius - 14, width: barW, height: 5)
            let fgBar = CGRect(x: bgBar.minX, y: bgBar.minY, width: barW * ratio, height: 5)
            world.fill(Path(roundedRect: bgBar, cornerRadius: 2.5), with: .color(Color.black.opacity(0.65)))
            world.fill(Path(roundedRect: fgBar, cornerRadius: 2.5), with: .color(Color(0xFF7B88)))
        }
    }

    private func drawBullets(in world: inout GraphicsContext, time t: Double) {
        for b in engine.bullets {
            let r = b.radius
            let rect = CGRect(x: b.pos.x - r, y: b.pos.y - r, width: r * 2, height: r * 2)
            if b.isEchoMine {
                let pulse = 0.45 + 0.35 * sin(t * 10)
                world.fill(Path(ellipseIn: rect), with: .color(Color(b.colorHex, pulse)))
                world.stroke(Path(ellipseIn: rect.insetBy(dx: -4, dy: -4)), with: .color(Color(0xBCA3FF)), lineWidth: 2)
            } else if b.parryableGold {
                world.fill(Path(ellipseIn: rect), with: .color(Color(0xFFD77A)))
                world.stroke(Path(ellipseIn: rect.insetBy(dx: -4, dy: -4)), with: .color(.white), lineWidth: 2.2)
            } else {
                world.fill(Path(ellipseIn: rect), with: .color(Color(b.colorHex)))
            }
        }
    }

    private func drawTouchOverlays(in ctx: inout GraphicsContext, viewport: CGSize, time t: Double) {
        // Floating Virtual Thumb-Stick Feedback
        if let start = dragStartScreen, let cur = dragCurrentScreen {
            let ringR: CGFloat = 48
            ctx.stroke(Path(ellipseIn: CGRect(x: start.x - ringR, y: start.y - ringR, width: ringR * 2, height: ringR * 2)), with: .color(Color.white.opacity(0.28)), lineWidth: 2)
            let dx = cur.x - start.x
            let dy = cur.y - start.y
            let d = hypot(dx, dy)
            let clamp = min(ringR, d)
            let nubX = d > 1 ? start.x + (dx / d) * clamp : start.x
            let nubY = d > 1 ? start.y + (dy / d) * clamp : start.y
            ctx.fill(Path(ellipseIn: CGRect(x: nubX - 18, y: nubY - 18, width: 36, height: 36)), with: .color(Color(0xFFD77A, 0.65)))
        } else if engine.onboardingPhase == .dragToBeacon && !paused {
            // Animated Glowing Ghost-Hand Demonstration for Step 1!
            let cycle = (t * 0.85).truncatingRemainder(dividingBy: 1.0)
            let cx = viewport.width * 0.5
            let startY = viewport.height * 0.70
            let curY = startY - CGFloat(cycle) * 86
            let alpha = sin(cycle * .pi)
            var trail = Path()
            trail.move(to: CGPoint(x: cx, y: startY))
            trail.addLine(to: CGPoint(x: cx, y: curY))
            ctx.stroke(trail, with: .color(Color(0xFFD77A, alpha * 0.65)), style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [8, 6]))
            ctx.fill(Path(ellipseIn: CGRect(x: cx - 22, y: curY - 22, width: 44, height: 44)), with: .color(Color(0xFFD77A, alpha * 0.85)))
            let handTxt: Text = Text("按住任意处向上滑动")
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundColor(Color(0xFFF3D6))
            ctx.draw(handTxt, at: CGPoint(x: cx, y: startY + 30))
        }
    }
}

// MARK: - Cold-Open Story Prologue, 3-Choice Roguelite Boon Modal & Visual Field Guide

struct SymPrologueTheaterOverlay: View {
    @Binding var slideIndex: Int
    var onStart: () -> Void

    var body: some View {
        let slides = SymPrologueSlide.openingSlides
        let safeIdx = max(0, min(slides.count - 1, slideIndex))
        let slide = slides[safeIdx]

        return ZStack {
            Color(0x060913).ignoresSafeArea()
            if let ui = Art.uiImage(slide.artName, ext: "jpg") {
                Image(uiImage: ui)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .ignoresSafeArea()
                    .overlay(
                        LinearGradient(
                            colors: [Color(0x060913, 0.55), Color(0x060913, 0.40), Color(0x060913, 0.94)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
            }

            VStack(spacing: 16) {
                HStack {
                    HStack(spacing: 6) {
                        ForEach(0..<slides.count, id: \.self) { idx in
                            Capsule()
                                .fill(idx == safeIdx ? Color(0xFFD77A) : Color.white.opacity(0.25))
                                .frame(width: idx == safeIdx ? 24 : 8, height: 5)
                        }
                    }
                    Spacer()
                    Button("跳过直接开玩", action: onStart)
                        .font(.caption.bold())
                        .foregroundStyle(Color(0xCBD5E1))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.14), in: Capsule())
                }
                .padding(.top, 16)

                Spacer()

                VStack(alignment: .leading, spacing: 10) {
                    Text(slide.eyebrow)
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(Color(0xFFD77A))
                    Text(slide.title)
                        .font(.system(size: 28, weight: .heavy, design: .serif))
                        .foregroundStyle(.white)
                    Text(slide.body)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color(0xE2E8F0))
                        .lineSpacing(5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    if safeIdx + 1 < slides.count {
                        withAnimation(.easeInOut(duration: 0.25)) { slideIndex = safeIdx + 1 }
                    } else {
                        onStart()
                    }
                } label: {
                    Text(slide.cta)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color(0xF2C062), in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: 540)
        }
    }
}

struct SymBoonDraftModal: View {
    let level: Int
    let boons: [SymHarmonicBoon]
    let isOnboarding: Bool
    var onSelect: (SymHarmonicBoon) -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("窑火共鸣升级 · Lv.\(level)")
                    .font(.system(size: 22, weight: .heavy, design: .serif))
                    .foregroundStyle(Color(0xFFD77A))
                Text(isOnboarding ? "新手引导：每次拾取星屑升级，都能从 3 项音律强化中任选 1 项！" : "选择一项窑火赐福强化本局环绕星轨与领队战技")
                    .font(.caption)
                    .foregroundStyle(Color(0xCBD5E1))
                    .multilineTextAlignment(.center)

                ForEach(boons) { boon in
                    boonCardButton(boon)
                }
            }
            .padding(20)
            .frame(maxWidth: 460)
            .background(Color(0x0D1426), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(0xF2C062, 0.55), lineWidth: 1.5))
            .padding(.horizontal, 16)
        }
    }

    private func boonCardButton(_ boon: SymHarmonicBoon) -> some View {
        let tint = Color(boon.category.tintHex)
        return Button {
            onSelect(boon)
        } label: {
            HStack(spacing: 12) {
                if let deg = boon.buddyDegree {
                    SymScaleBuddyFigure(degree: deg, isSinging: true)
                        .scaleEffect(0.76)
                        .frame(width: 44, height: 46)
                } else {
                    Image(systemName: boon.icon)
                        .font(.title3.bold())
                        .foregroundStyle(tint)
                        .frame(width: 44, height: 44)
                        .background(tint.opacity(0.16), in: Circle())
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(boon.category.rawValue)
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(tint, in: Capsule())
                        Text(boon.title)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Text(boon.subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Color(0xCBD5E1))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(13)
            .background(Color(0x141E38), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(tint.opacity(0.55), lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }
}

struct SymFieldGuideSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(SymFieldGuideTopic.all) { topic in
                        guideTopicCard(topic)
                    }
                }
                .padding(16)
            }
            .background(Color(0x090E1C))
            .navigationTitle("失律群岛 · 冒险指南")
            .toolbar {
                Button("继续冒险") { dismiss() }
                    .font(.subheadline.bold())
            }
        }
        .preferredColorScheme(.dark)
    }

    private func guideTopicCard(_ topic: SymFieldGuideTopic) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(topic.title, systemImage: topic.icon)
                .font(.system(size: 17, weight: .bold, design: .serif))
                .foregroundStyle(Color(0xFFD77A))
            Text(topic.summary)
                .font(.caption)
                .foregroundStyle(Color(0xCBD5E1))
            ForEach(topic.bullets, id: \.self) { item in
                HStack(alignment: .top, spacing: 6) {
                    Text("•").foregroundStyle(Color(0x45E6BB))
                    Text(item)
                        .font(.system(size: 13))
                        .foregroundStyle(Color(0xE2E8F0))
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(0x121A30), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
    }
}
