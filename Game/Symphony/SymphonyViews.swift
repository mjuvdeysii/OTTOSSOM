import SwiftUI

// MARK: - Top-Level Navigation & Experience Orchestrator

enum SymRoute: Equatable {
    case title
    case tutorial
    case atlas(Int)
    case stage(String)
    case haven(Int)        // 0 = 室内乐房, 1 = 窑变釉器坊, 2 = 古谱石碑录, 3 = 群岛委托
    case spire
    case epilogue(Bool)    // true = 八度破晓真结局, false = 静夜安眠结局
}

struct SymphonyRootView: View {
    @StateObject private var store = SymSaveStore.shared
    @State private var route: SymRoute = .title
    @State private var showSettings = false
    @State private var showGuide = false
    let probe: String?

    init(probe: String? = nil) {
        self.probe = probe
    }

    var body: some View {
        ZStack {
            Color(0x070B16).ignoresSafeArea()
            activeRouteContent
        }
        .dynamicTypeSize(.small ... .accessibility2)
        .sheet(isPresented: $showSettings) {
            SymSettingsSheet(store: store)
        }
        .sheet(isPresented: $showGuide) {
            SymFieldGuideSheet()
        }
        .onAppear {
            applyProbeIfNeeded()
        }
    }

    @ViewBuilder
    private var activeRouteContent: some View {
        switch route {
        case .title:
            SymTitleScreen(
                store: store,
                onContinue: {
                    if !store.data.completedActionOnboarding {
                        store.data.lastStageId = "c1_s1"
                        route = .tutorial
                    } else {
                        route = .stage(store.data.lastStageId)
                    }
                },
                onReplayTutorial: {
                    store.data.lastStageId = "c1_s1"
                    route = .tutorial
                },
                onOpenGuide: { showGuide = true },
                onOpenAtlas: { ch in route = .atlas(ch) },
                onOpenHaven: { tab in route = .haven(tab) },
                onOpenSpire: { route = .spire },
                onOpenSettings: { showSettings = true }
            )
        case .tutorial:
            if let spec = SymData.stage("c1_s1") {
                SymActionStageScreen(
                    store: store,
                    stageSpec: spec,
                    forceOnboarding: true,
                    onExit: { route = .atlas(1) },
                    onNextStage: { nextId in
                        store.data.lastStageId = nextId
                        route = .stage(nextId)
                    },
                    onShowEpilogue: { trueDawn in route = .epilogue(trueDawn) }
                )
                .id("tutorial_c1_s1")
            }
        case .atlas(let chapterId):
            SymAtlasScreen(
                store: store,
                initialChapter: chapterId,
                onBack: { route = .title },
                onSelectStage: { stgId in
                    store.data.lastStageId = stgId
                    route = .stage(stgId)
                },
                onOpenHaven: { tab in route = .haven(tab) }
            )
        case .stage(let stageId):
            if let spec = SymData.stage(stageId) {
                SymActionStageScreen(
                    store: store,
                    stageSpec: spec,
                    forceOnboarding: probe == nil && stageId == "c1_s1" && !store.data.completedActionOnboarding,
                    onExit: { route = .atlas(spec.chapter) },
                    onNextStage: { nextId in
                        store.data.lastStageId = nextId
                        route = .stage(nextId)
                    },
                    onShowEpilogue: { trueDawn in route = .epilogue(trueDawn) }
                )
                .id(stageId)
            } else {
                Text("未找到关卡 \(stageId)").foregroundStyle(.white)
            }
        case .haven(let tab):
            SymHavenScreen(store: store, initialTab: tab, onBack: { route = .title })
        case .spire:
            SymSpireScreen(store: store, onBack: { route = .title })
        case .epilogue(let trueDawn):
            SymEpilogueScreen(trueDawn: trueDawn, onFinish: { route = .title })
        }
    }

    private func applyProbeIfNeeded() {
        guard let p = probe else { return }
        switch p {
        case "title":
            route = .title
        case "atlas":
            route = .atlas(3)
        case "stage1":
            route = .stage("c1_s3")
        case "stage_tide":
            route = .stage("c2_s3")
        case "stage_mirror":
            route = .stage("c3_s4")
        case "battle":
            route = .stage("c3_s3")
        case "boss":
            route = .stage("c7_s6")
        case "haven":
            route = .haven(0)
        case "forge":
            route = .haven(1)
        case "spire":
            route = .spire
        default:
            route = .title
        }
    }
}

// MARK: - 1. Dynamic Tidestone Title Screen (全12位IP角色群岛聚首标题画面)

struct SymTitleScreen: View {
    @ObservedObject var store: SymSaveStore
    var onContinue: () -> Void
    var onReplayTutorial: () -> Void = {}
    var onOpenGuide: () -> Void = {}
    var onOpenAtlas: (Int) -> Void
    var onOpenHaven: (Int) -> Void
    var onOpenSpire: () -> Void
    var onOpenSettings: () -> Void

    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false
    @State private var activeBuddy: Int? = nil

    var body: some View {
        ZStack {
            titleBackdrop

            VStack(spacing: 14) {
                titleTopBar
                titleLockupHeader
                Spacer(minLength: 8)
                titleCharacterShowcase
                titleActionMenu
            }
            .frame(maxWidth: SymAdaptiveLayout.titleMaxWidth(sizeClass))
        }
        .onAppear {
            SymAudio.shared.playScore(chapter: 0, isMinor: false)
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) {
                    breathe = true
                }
            }
        }
    }

    private var titleBackdrop: some View {
        GeometryReader { geo in
            if let ui = Art.uiImage("v_title", ext: "jpg") {
                Image(uiImage: ui)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .scaleEffect(breathe ? 1.04 : 1.0)
                    .clipped()
                    .overlay(
                        LinearGradient(
                            colors: [Color(0x060914, 0.72), Color(0x060914, 0.35), Color(0x060914, 0.92)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
            } else {
                LinearGradient(colors: [Color(0x0B132B), Color(0x1C2541), Color(0x070A14)], startPoint: .top, endPoint: .bottom)
            }
        }
        .ignoresSafeArea()
    }

    private var titleTopBar: some View {
        HStack(spacing: 8) {
            Button(action: onReplayTutorial) {
                Label("新手序章", systemImage: "hand.draw.fill")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(0xFFD77A))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(Color(0x141E38, 0.9), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color(0xF2C062, 0.45), lineWidth: 1))
            }
            .buttonStyle(.plain)

            Button(action: onOpenGuide) {
                Label("玩法指南", systemImage: "book.pages.fill")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(0xE2E8F0))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(Color.white.opacity(0.1), in: Capsule())
            }
            .buttonStyle(.plain)

            Spacer()

            Button(action: onOpenSettings) {
                Image(systemName: "slider.horizontal.3")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.1), in: Circle())
            }
            .accessibilityLabel("设置")
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
    }

    private var titleLockupHeader: some View {
        VStack(spacing: 6) {
            Text("灯台索魔")
                .font(.system(size: 44, weight: .heavy, design: .serif))
                .tracking(10)
                .foregroundStyle(
                    LinearGradient(colors: [Color(0xFFF5DC), Color(0xF2C062)], startPoint: .top, endPoint: .bottom)
                )
                .shadow(color: Color(0xFFB04A, 0.45), radius: 14)
            Text("失律群岛 · OTTOSSOM")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .tracking(5)
                .foregroundStyle(Color(0xCBD5E1))
        }
        .padding(.top, 6)
        .onTapGesture(count: 5) {
            store.unlockAllForShowcase()
            SymAudio.shared.playSuccess()
            Haptic.success()
        }
    }

    private var titleCharacterShowcase: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    ForEach(["otto", "moss", "miemou", "mosto"], id: \.self) { hid in
                        VStack(spacing: 4) {
                            SymHeroAvatar(id: hid, size: 56, selected: true, time: t)
                            Text(SymData.hero(hid)?.name ?? "")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color(0xE2E8F0))
                        }
                    }
                }
                titleScaleBuddyChoir(time: t)
            }
        }
    }

    private func titleScaleBuddyChoir(time t: Double) -> some View {
        HStack(spacing: 4) {
            ForEach(1...7, id: \.self) { deg in
                let labelText = SymData.buddy(deg).map { "\($0.degree) \($0.solfege) \($0.name)，轻点试听窑陶音色" } ?? "音符伙伴"
                Button {
                    activeBuddy = deg
                    SymAudio.shared.playDegree(deg, isMinor: false)
                    SymHaptics.shared.playBuddy(deg)
                } label: {
                    SymScaleBuddyFigure(
                        degree: deg,
                        isSinging: activeBuddy == deg,
                        isMinor: false,
                        focusedDegree: activeBuddy,
                        time: t
                    )
                    .scaleEffect(0.82)
                    .frame(width: 44, height: 48)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(labelText)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(0x0E1528, 0.78), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
    }

    private var titleActionMenu: some View {
        let needsOnboarding = !store.data.completedActionOnboarding
        let primaryTitle = needsOnboarding ? "启航 · 手把手新手序章" : "继续群岛即时远征"
        let curName = SymData.stage(store.data.lastStageId)?.name ?? "海带茶与熄灭的栈桥"
        let subLine = needsOnboarding
            ? "60秒单指走位 · 唤醒环绕音符 · 三选一窑火构筑"
            : "\(curName) · 队伍 Lv\(store.data.partyLevel) · ★ \(store.data.totalStars)/\(store.data.maxPossibleStars)"
        let spireSub = store.data.highestSpireFloor > 0
            ? "最高幸存至第 \(store.data.highestSpireFloor) 波潮涌"
            : "全员出战 · 单指走位音律割草幸存试炼"

        return VStack(spacing: 10) {
            Button(action: onContinue) {
                HStack(spacing: 12) {
                    Image(systemName: "play.fill")
                        .font(.headline.bold())
                        .foregroundStyle(.black)
                        .frame(width: 38, height: 38)
                        .background(Color(0xF2C062), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(primaryTitle)
                            .font(.system(size: 18, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                        Text(subLine)
                            .font(.caption)
                            .foregroundStyle(Color(0xCBD5E1))
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(Color(0xF2C062))
                }
                .padding(14)
                .background(Color(0x131B33, 0.92), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color(0xF2C062, 0.55), lineWidth: 1.5))
            }
            .buttonStyle(.plain)

            HStack(spacing: 10) {
                titleTileButton(
                    title: "七章群岛星图",
                    sub: "单指动作探索与首领战",
                    icon: "map.fill",
                    tint: Color(0x6BB9FF)
                ) {
                    let curCh = SymData.stage(store.data.lastStageId)?.chapter ?? 1
                    onOpenAtlas(curCh)
                }

                titleTileButton(
                    title: "石候灯塔港",
                    sub: "室内乐 · 釉器 · 委托",
                    icon: "music.quarternote.3",
                    tint: Color(0xFF7B88)
                ) {
                    onOpenHaven(0)
                }
            }

            titleTileButton(
                title: "无尽回响幸存试炼",
                sub: spireSub,
                icon: "sparkles",
                tint: Color(0xBCA3FF)
            ) {
                onOpenSpire()
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 16)
    }

    private func titleTileButton(title: String, sub: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline.bold())
                    .foregroundStyle(tint)
                    .frame(width: 34, height: 34)
                    .background(tint.opacity(0.16), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(sub)
                        .font(.system(size: 11))
                        .foregroundStyle(Color(0x94A3B8))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(Color(0x11182E, 0.88), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 2. Seven-Chapter Archipelago Atlas Screen (失律群岛七章星图)

struct SymAtlasScreen: View {
    @ObservedObject var store: SymSaveStore
    let initialChapter: Int
    var onBack: () -> Void
    var onSelectStage: (String) -> Void
    var onOpenHaven: (Int) -> Void

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var selectedChapter: Int = 1

    var body: some View {
        let chapter = SymData.chapter(selectedChapter) ?? SymData.shared.chapters.first
        let stages = SymData.stages(in: selectedChapter)
        let unlocked = store.data.isChapterUnlocked(selectedChapter)
        let mainStages = stages.filter { $0.kind != "vault" }
        let vaultStages = stages.filter { $0.kind == "vault" }

        return VStack(spacing: 0) {
            atlasTopBar
            atlasChapterPills

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let ch = chapter {
                        atlasChapterBanner(ch)
                    }

                    Text("主线航程（6幕）")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(0xF2C062))
                        .padding(.top, 4)

                    ForEach(mainStages) { stg in
                        stageRow(stg, chapterUnlocked: unlocked)
                    }

                    Text("大师调律秘匣（3间 · 推进至第3幕解锁）")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(0xBCA3FF))
                        .padding(.top, 8)

                    ForEach(vaultStages) { stg in
                        stageRow(stg, chapterUnlocked: unlocked)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
        }
        .frame(maxWidth: SymAdaptiveLayout.atlasMaxWidth(sizeClass))
        .onAppear {
            selectedChapter = max(1, min(7, initialChapter))
        }
    }

    private var atlasTopBar: some View {
        HStack {
            Button(action: onBack) {
                Label("标题", systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.1), in: Capsule())
            }
            Spacer()
            HStack(spacing: 12) {
                Label("\(store.data.shards)", systemImage: "hexagon.fill")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(Color(0x45E6BB))
                Label("\(store.data.totalStars)/\(store.data.maxPossibleStars)", systemImage: "star.fill")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(Color(0xF2C062))
            }
            Button { onOpenHaven(1) } label: {
                Text("釉器坊")
                    .font(.caption.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(0xF2C062), in: Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var atlasChapterPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SymData.shared.chapters) { ch in
                    atlasChapterPillButton(ch)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
    }

    private func atlasChapterPillButton(_ ch: SymChapterSpec) -> some View {
        let open = store.data.isChapterUnlocked(ch.id)
        let active = (ch.id == selectedChapter)
        let fgCol: Color = active ? .black : (open ? .white : Color(0x64748B))
        let bgCol: Color = active ? Color(0xF2C062) : Color(0x131B33)
        let borderAlpha: Double = active ? 0 : 0.12

        return Button {
            selectedChapter = ch.id
            Haptic.light()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: open ? "sparkle" : "lock.fill")
                    .font(.caption2)
                Text("第\(ch.id)章 · \(ch.title)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
            }
            .foregroundStyle(fgCol)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(bgCol, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(borderAlpha), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func atlasChapterBanner(_ ch: SymChapterSpec) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("CHAPTER 0\(ch.id) · \(ch.enTitle.uppercased())")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(2)
                    .foregroundStyle(Color(0xF2C062))
                Spacer()
                Text("预计时长 \(ch.estMinutes) 分钟")
                    .font(.caption2)
                    .foregroundStyle(Color(0x94A3B8))
            }
            Text(ch.title)
                .font(.system(size: 26, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            Text(ch.subtitle)
                .font(.footnote)
                .foregroundStyle(Color(0xCBD5E1))

            HStack(spacing: 8) {
                ForEach(ch.unlockedHeroes, id: \.self) { hid in
                    SymHeroAvatar(id: hid, size: 34, selected: true)
                }
                Divider().frame(height: 22).overlay(Color.white.opacity(0.2))
                ForEach(ch.unlockedBuddies, id: \.self) { deg in
                    if let b = SymData.buddy(deg) {
                        Text("\(b.degree)\(b.solfege)")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(b.bodyColor, in: Capsule())
                    }
                }
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(Color(0x121A30), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
    }

    private func stageRow(_ stg: SymStageSpec, chapterUnlocked: Bool) -> some View {
        let open = chapterUnlocked && store.data.isStageUnlocked(stg)
        let cleared = store.data.clearedStages.contains(stg.id)
        let stars = store.data.stars(for: stg)
        let isBoss = stg.kind == "boss"
        let isVault = stg.kind == "vault"

        let circleCol: Color = isBoss ? Color(0xC85042, 0.28) : (isVault ? Color(0x7A5EC2, 0.28) : Color(0x1E293B))
        let iconName: String = !open ? "lock.fill" : (isBoss ? "crown.fill" : (isVault ? "cube.transparent.fill" : (cleared ? "checkmark.seal.fill" : "play.fill")))
        let iconCol: Color = !open ? Color(0x64748B) : (isBoss ? Color(0xFF7B88) : (isVault ? Color(0xBCA3FF) : Color(0xF2C062)))
        let titleCol: Color = open ? .white : Color(0x64748B)
        let bgCol: Color = Color(0x11182C, open ? 0.95 : 0.55)
        let borderCol: Color = (isBoss && open) ? Color(0xFF7B88, 0.45) : Color.white.opacity(open ? 0.12 : 0.05)

        return Button {
            if open {
                Haptic.light()
                onSelectStage(stg.id)
            } else {
                Sound.shared.no()
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(circleCol)
                        .frame(width: 44, height: 44)
                    Image(systemName: iconName)
                        .font(.subheadline.bold())
                        .foregroundStyle(iconCol)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(stg.name)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(titleCol)
                        if isBoss {
                            Text("首领乐章")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color(0xC85042), in: Capsule())
                        }
                    }
                    HStack(spacing: 10) {
                        Text(isBoss ? "弹幕机制首领战" : (isVault ? "高密肉鸽试炼场" : "实时探索 · 音轨构筑"))
                            .font(.caption2)
                            .foregroundStyle(Color(0x94A3B8))
                        if cleared {
                            Text("已净化")
                                .font(.caption2.bold())
                                .foregroundStyle(Color(0x45E6BB))
                        }
                        if stg.stele != nil {
                            Label("古谱碑", systemImage: "doc.text.fill")
                                .font(.caption2)
                                .foregroundStyle(Color(0xCBD5E1))
                        }
                    }
                }

                Spacer()

                HStack(spacing: 2) {
                    ForEach(1...3, id: \.self) { idx in
                        let earned = (idx <= stars)
                        Image(systemName: earned ? "star.fill" : "star")
                            .font(.caption)
                            .foregroundStyle(earned ? Color(0xF2C062) : Color.white.opacity(0.18))
                    }
                }
            }
            .padding(13)
            .background(bgCol, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(borderCol, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 3. Diorama Stage Exploration, Puzzle & Chord Combat Screen

struct SymStagePlayScreen: View {
    @ObservedObject var store: SymSaveStore
    let stageSpec: SymStageSpec
    var autoBattleProbe: Bool = false
    var onExitToAtlas: () -> Void
    var onNextStage: (String) -> Void
    var onShowEpilogue: (Bool) -> Void

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var parsed: SymParsedStage
    @State private var board: SymBoardState
    @State private var history: [SymBoardState] = []
    @State private var talkQueue: [SymTalkLine] = []
    @State private var pathPreview: [SymPt] = []
    @State private var hintBanner: String? = nil
    @State private var hintTarget: SymPt? = nil
    @State private var singingBuddy: Int? = nil
    @State private var beamFlash: SymBeamFlash? = nil
    @State private var movePulse: SymMovePulse? = nil
    @State private var bursts: [SymBoardBurst] = []
    @State private var walkTask: Task<Void, Never>? = nil

    // Encounter & Victory states
    @State private var combat: SymCombatState? = nil
    @State private var pendingClearAfterCombat = false
    @State private var encounterClearedInRun = false
    @State private var clearSummary: (stars: Int, shards: Int, relic: String?, stele: SymSteleSpec?)? = nil

    init(
        store: SymSaveStore,
        stageSpec: SymStageSpec,
        autoBattleProbe: Bool = false,
        onExitToAtlas: @escaping () -> Void,
        onNextStage: @escaping (String) -> Void,
        onShowEpilogue: @escaping (Bool) -> Void
    ) {
        self.store = store
        self.stageSpec = stageSpec
        self.autoBattleProbe = autoBattleProbe
        self.onExitToAtlas = onExitToAtlas
        self.onNextStage = onNextStage
        self.onShowEpilogue = onShowEpilogue

        let p = SymParsedStage(stageSpec)
        _parsed = State(initialValue: p)
        _board = State(initialValue: p.initialState)
    }

    private var chapterSpec: SymChapterSpec? {
        SymData.chapter(stageSpec.chapter)
    }

    var body: some View {
        ZStack {
            VStack(spacing: 8) {
                topHUD
                objectiveBar

                // Main Diorama Canvas
                SymDioramaBoardView(
                    parsed: parsed,
                    state: board,
                    chapterPalette: chapterSpec?.paletteHex ?? ["0F172A", "1E293B", "F2C062"],
                    pathPreview: pathPreview,
                    hintTarget: hintTarget,
                    beamFlash: beamFlash,
                    chapterId: stageSpec.chapter,
                    movePulse: movePulse,
                    bursts: bursts,
                    onTapTile: { pt in handleTileTap(pt) }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if let hb = hintBanner {
                    Text(hb)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(0xFFD77A))
                        .padding(.horizontal, 14).padding(.vertical, 6)
                        .background(Color(0x141D36), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color(0xF2C062, 0.45), lineWidth: 1))
                }

                controlDeck
            }
            .padding(.horizontal, SymAdaptiveLayout.isRegular(sizeClass) ? 24 : 12)
            .padding(.vertical, 8)
            .frame(maxWidth: SymAdaptiveLayout.stageMaxWidth(sizeClass))

            // Narrative Dialogue Box
            if let firstLine = talkQueue.first {
                SymTalkDialogOverlay(line: firstLine) {
                    talkQueue.removeFirst()
                }
            }

            // Tactical Light-Tide-Chord Purification Combat Overlay
            if combat != nil {
                SymCombatTheaterView(
                    store: store,
                    combat: Binding(
                        get: { combat! },
                        set: { newVal in
                            combat = newVal
                            handleCombatOutcomeIfFinished(newVal)
                        }
                    )
                )
                .transition(.opacity)
            }

            // Stage Clear Celebration Overlay
            if let summary = clearSummary {
                stageClearModal(summary)
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
            }
        }
        .onAppear {
            startStageSession()
        }
        .onChange(of: board.minor) { _, minorNow in
            SymAudio.shared.playScore(chapter: stageSpec.chapter, isMinor: minorNow)
        }
    }

    // MARK: - HUD & Tactile Controls

    private var topHUD: some View {
        HStack(spacing: 10) {
            Button(action: {
                walkTask?.cancel()
                onExitToAtlas()
            }) {
                Image(systemName: "chevron.left")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.1), in: Circle())
            }
            .accessibilityLabel("返回星图")

            VStack(alignment: .leading, spacing: 2) {
                Text("第\(stageSpec.chapter)章 · \(stageSpec.name)")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(goalDescriptionText)
                    .font(.system(size: 11))
                    .foregroundStyle(Color(0x94A3B8))
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "shoeprints.fill").font(.caption2)
                Text("\(board.steps)/\(stageSpec.par)")
                    .font(.caption.bold().monospacedDigit())
            }
            .foregroundStyle(board.steps <= stageSpec.par ? Color(0xF2C062) : .white)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Color(0x131B33), in: Capsule())

            Button(action: requestSmartHint) {
                Image(systemName: "lightbulb.sparkles.fill")
                    .font(.subheadline)
                    .foregroundStyle(Color(0xFFD77A))
                    .frame(width: 36, height: 36)
                    .background(Color(0xF2C062, 0.16), in: Circle())
            }
            .accessibilityLabel("灵光提示")
        }
    }

    private var objectiveBar: some View {
        HStack(spacing: 8) {
            SymTidestoneBadge(tide: board.tide)

            HStack(spacing: 4) {
                Image(systemName: board.minor ? "cloud.moon.rain.fill" : "sun.max.fill")
                    .font(.caption2)
                Text(board.minor ? "小调·雨夜" : "大调·晴昼")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(board.minor ? Color(0xFF7AA9) : Color(0xFFD77A))
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(Color(0x11182E), in: Capsule())

            if !parsed.lanterns.isEmpty {
                let litCount = (0..<parsed.lanterns.count).filter { (board.litMask & (1 << $0)) != 0 }.count
                Label("\(litCount)/\(parsed.lanterns.count)", systemImage: "lamp.floor.fill")
                    .font(.caption2.bold().monospacedDigit())
                    .foregroundStyle(Color(0xFFD77A))
            }

            if !parsed.chimes.isEmpty {
                let chimeCount = (0..<parsed.chimes.count).filter { (board.chimeMask & (1 << $0)) != 0 }.count
                Label("\(chimeCount)/\(parsed.chimes.count)", systemImage: "bell.and.waves.left.and.right.fill")
                    .font(.caption2.bold().monospacedDigit())
                    .foregroundStyle(Color(0x6BB9FF))
            }

            if board.floatSteps > 0 {
                Text("悬步 \(board.floatSteps)")
                    .font(.caption2.bold())
                    .foregroundStyle(Color(0x45E6BB))
            }

            Spacer(minLength: 0)

            // Optional skirmish trigger if stage has roaming noise spirits not yet purified
            if !stageSpec.foeEncounter.isEmpty && !encounterClearedInRun {
                Button {
                    triggerEncounter(foeIds: stageSpec.foeEncounter, afterClearStage: false)
                } label: {
                    Label("净化裂影", systemImage: "waveform.path.ecg")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color(0x45E6BB), in: Capsule())
                }
            }
        }
    }

    private var controlDeck: some View {
        VStack(spacing: 10) {
            controlHeroActionRow
            controlTuningAndDPadRow
        }
        .padding(12)
        .background(Color(0x0E1528, 0.95), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
    }

    private var controlHeroActionRow: some View {
        HStack(spacing: 8) {
            ForEach(Array(stageSpec.heroes.enumerated()), id: \.offset) { idx, hid in
                let active = (board.heroIdx == idx)
                Button {
                    applyVerb("H\(idx)")
                } label: {
                    SymHeroAvatar(id: hid, size: 46, selected: active)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(SymData.hero(hid)?.name ?? hid)
            }

            Spacer(minLength: 4)

            Button {
                applyVerb("ACT")
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: activeHeroActionIcon)
                    Text(activeHeroActionTitle)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.black)
                .minimumScaleFactor(0.78)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(Color(0xF2C062), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("领队技能：\(activeHeroActionTitle)")
            .accessibilityHint("发动当前领队的专属场地动作")

            Button(action: undoStep) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Color(0x16203A), in: Circle())
            }
            .disabled(history.isEmpty)
            .opacity(history.isEmpty ? 0.4 : 1)
            .accessibilityLabel("撤回")

            Button(action: resetStage) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Color(0x16203A), in: Circle())
            }
            .disabled(history.isEmpty)
            .opacity(history.isEmpty ? 0.4 : 1)
            .accessibilityLabel("重置")
        }
    }

    private var controlTuningAndDPadRow: some View {
        HStack(spacing: 8) {
            if !stageSpec.buddies.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(stageSpec.buddies, id: \.self) { deg in
                            if let b = SymData.buddy(deg) {
                                fieldBuddyDialButton(b)
                            }
                        }
                    }
                }
            } else {
                Text("轻点地图任意石阶即可自动寻路前进")
                    .font(.caption)
                    .foregroundStyle(Color(0x94A3B8))
                Spacer()
            }

            HStack(spacing: 4) {
                stepArrow("L", icon: "chevron.left")
                VStack(spacing: 4) {
                    stepArrow("U", icon: "chevron.up")
                    stepArrow("D", icon: "chevron.down")
                }
                stepArrow("R", icon: "chevron.right")
            }
        }
    }

    private func fieldBuddyDialButton(_ b: SymBuddySpec) -> some View {
        let deg = b.degree
        return Button {
            singingBuddy = deg
            SymAudio.shared.playDegree(deg, isMinor: board.minor)
            if deg == 5 {
                let origin = SymPt(board.x, board.y)
                beamFlash = SymBeamFlash(
                    origin: origin,
                    polylines: parsed.traceCorlloBeams(from: origin, state: board),
                    at: Date()
                )
            }
            applyVerb("B\(deg)")
        } label: {
            HStack(spacing: 4) {
                SymScaleBuddyFigure(degree: deg, isSinging: singingBuddy == deg, isMinor: board.minor)
                    .scaleEffect(0.58)
                    .frame(width: 30, height: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(b.degree) \(b.solfege)")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text(b.fieldSkill)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.82))
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(b.bodyColor.opacity(0.88), in: Capsule())
            .overlay(Capsule().strokeBorder(b.glowColor.opacity(0.6), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SymAccessibility.buddyButtonSummary(b, isSealed: false, isWeak: false, inCombat: false))
    }

    private func stepArrow(_ verb: String, icon: String) -> some View {
        let dirLabel = verb == "U" ? "向上移动一格" : verb == "D" ? "向下移动一格" : verb == "L" ? "向左移动一格" : "向右移动一格"
        return Button {
            applyVerb(verb)
        } label: {
            Image(systemName: icon)
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 30, height: 26)
                .background(Color(0x1C2747), in: RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(dirLabel)
    }

    // MARK: - Stage Logic & Smooth Auto-Walk

    private var goalDescriptionText: String {
        switch stageSpec.goal {
        case "all_lit": return "点亮全部音灯并抵达破晓拱门"
        case "all_chimes": return "唤醒全部远望音棱并抵达拱门"
        case "full_harmony": return "点亮所有音灯、唤醒音棱并抵达拱门"
        default: return "解开机关抵达破晓拱门"
        }
    }

    private var activeHeroActionTitle: String {
        switch parsed.activeHeroId(board) {
        case "otto": return "点灯/灯珠"
        case "moss": return "催生藤桥"
        case "miemou": return "唤潮碎晶"
        case "mosto": return board.carry ? "注入火种" : "窃取火种"
        default: return "行动"
        }
    }

    private var activeHeroActionIcon: String {
        switch parsed.activeHeroId(board) {
        case "otto": return board.bulb ? "lightbulb.max.fill" : "lightbulb"
        case "moss": return "leaf.fill"
        case "miemou": return "water.waves"
        case "mosto": return board.carry ? "flame.fill" : "sparkles"
        default: return "hand.tap.fill"
        }
    }

    private func startStageSession() {
        SymAudio.shared.playScore(chapter: stageSpec.chapter, isMinor: board.minor)

        if autoBattleProbe {
            if let bid = stageSpec.bossId {
                triggerEncounter(foeIds: [bid], afterClearStage: false)
            } else if !stageSpec.foeEncounter.isEmpty {
                triggerEncounter(foeIds: stageSpec.foeEncounter, afterClearStage: false)
            }
            return
        }

        var lines: [SymTalkLine] = []
        if stageSpec.index == 1 && !store.data.seenChapterIntros.contains(stageSpec.chapter) {
            store.data.seenChapterIntros.insert(stageSpec.chapter)
            lines.append(contentsOf: chapterSpec?.introLines ?? [])
        }
        if !store.data.clearedStages.contains(stageSpec.id) {
            lines.append(contentsOf: stageSpec.talk)
        }
        talkQueue = lines
    }

    private func handleTileTap(_ target: SymPt) {
        guard talkQueue.isEmpty, combat == nil, clearSummary == nil else { return }
        walkTask?.cancel()
        hintBanner = nil
        hintTarget = nil

        let me = SymPt(board.x, board.y)
        // Tapping adjacent lantern/gap triggers hero ACT directly for effortless one-thumb UX!
        if me.manhattan(target) == 1 {
            let ch = parsed.grid[target.y][target.x]
            if (ch == "L" && (parsed.activeHeroId(board) == "otto" || parsed.activeHeroId(board) == "mosto")) ||
               (ch == "G" && parsed.activeHeroId(board) == "moss") ||
               ((ch == "C" || ch == "K") && parsed.activeHeroId(board) == "miemou") {
                if applyVerb("ACT") { return }
            }
        }

        guard let route = parsed.shortestWalk(from: board, to: target), !route.isEmpty else {
            Sound.shared.no()
            return
        }

        // Build dot preview
        var pts: [SymPt] = []
        var cursor = me
        for vb in route {
            if let d = SymParsedStage.dirs.first(where: { $0.verb == vb }) {
                cursor = SymPt(cursor.x + d.dx, cursor.y + d.dy)
                pts.append(cursor)
            }
        }
        pathPreview = pts

        walkTask = Task { @MainActor in
            for vb in route {
                if Task.isCancelled { break }
                guard applyVerb(vb) else { break }
                if !pathPreview.isEmpty { pathPreview.removeFirst() }
                if clearSummary != nil || combat != nil { break }
                try? await Task.sleep(for: .milliseconds(95))
            }
            pathPreview = []
        }
    }

    @discardableResult
    private func applyVerb(_ verb: String) -> Bool {
        guard talkQueue.isEmpty, combat == nil, clearSummary == nil else { return false }
        guard let next = parsed.step(board, verb: verb) else {
            Sound.shared.no()
            return false
        }
        let now = Date()
        let prevPt = SymPt(board.x, board.y)
        let prevTide = board.tide
        let prevMinor = board.minor
        let prevHero = board.heroIdx
        history.append(board)
        board = next
        hintBanner = nil
        hintTarget = nil

        let newPt = SymPt(board.x, board.y)
        if newPt != prevPt {
            movePulse = SymMovePulse(from: prevPt, to: newPt, at: now)
            bursts.append(SymBoardBurst(pt: newPt, colorHex: 0xCBD5E1, kind: .stepDust, at: now))
        }
        var firedCustomHaptic = false
        if board.tide != prevTide {
            SymAudio.shared.playTideShift(level: board.tide)
            SymHaptics.shared.playTideWave(level: board.tide)
            firedCustomHaptic = true
            bursts.append(SymBoardBurst(pt: newPt, colorHex: 0x38BDF8, kind: .tideWave, at: now))
        } else if verb.count == 1 {
            SymAudio.shared.playStep()
        }
        if verb == "ACT" {
            SymHaptics.shared.playHeroAction(parsed.activeHeroId(board))
            firedCustomHaptic = true
        }
        if board.minor != prevMinor {
            bursts.append(SymBoardBurst(pt: newPt, colorHex: board.minor ? 0xFF7AA9 : 0xFFD77A, kind: .modeShift, at: now))
        }
        if board.heroIdx != prevHero {
            bursts.append(SymBoardBurst(pt: newPt, colorHex: 0xF2C062, kind: .heroSwap, at: now))
        }
        if verb.hasPrefix("B"), let deg = Int(verb.dropFirst()), let b = SymData.buddy(deg) {
            SymHaptics.shared.playBuddy(deg)
            firedCustomHaptic = true
            bursts.append(SymBoardBurst(pt: newPt, colorHex: SymHex.parse(b.nightGlowHex), kind: .resonanceRing, at: now))
        }
        if bursts.count > 10 { bursts.removeFirst(bursts.count - 10) }
        if !firedCustomHaptic { Haptic.light() }

        checkGoalReached()
        return true
    }

    private func undoStep() {
        walkTask?.cancel()
        pathPreview = []
        guard let prev = history.popLast() else { return }
        board = prev
        Haptic.light()
    }

    private func resetStage() {
        walkTask?.cancel()
        pathPreview = []
        history.removeAll()
        board = parsed.initialState
        hintBanner = nil
        hintTarget = nil
        Haptic.light()
    }

    private func requestSmartHint() {
        guard let sol = parsed.solve(from: board), let nextVerb = sol.path.first else {
            let msg = "当前局面陷入死结，建议点击「撤回」或「重置」再试"
            hintBanner = msg
            SymAccessibility.announce(msg)
            return
        }
        let msg = describeVerb(nextVerb, remaining: sol.path.count)
        hintBanner = msg
        SymAccessibility.announce(msg)
        if let d = SymParsedStage.dirs.first(where: { $0.verb == nextVerb }) {
            hintTarget = SymPt(board.x + d.dx, board.y + d.dy)
        } else {
            hintTarget = SymPt(board.x, board.y)
        }
        Haptic.light()
    }

    private func describeVerb(_ verb: String, remaining: Int) -> String {
        if let d = SymParsedStage.dirs.first(where: { $0.verb == verb }) {
            let dirName = d.verb == "U" ? "向上" : d.verb == "D" ? "向下" : d.verb == "L" ? "向左" : "向右"
            return "灵光指引：\(dirName)移动一格（距最优通关还需 \(remaining) 步）"
        }
        if verb == "ACT" {
            return "灵光指引：发动当前领队技能「\(activeHeroActionTitle)」"
        }
        if verb.hasPrefix("H"), let hi = Int(verb.dropFirst()), stageSpec.heroes.indices.contains(hi) {
            let hName = SymData.hero(stageSpec.heroes[hi])?.name ?? ""
            return "灵光指引：切换领队角色为「\(hName)」"
        }
        if verb.hasPrefix("B"), let deg = Int(verb.dropFirst()), let b = SymData.buddy(deg) {
            return "灵光指引：轻点音盘伙伴【\(b.degree) \(b.solfege) · \(b.name)】发动\(b.fieldSkill)"
        }
        return "灵光指引：执行 \(verb)"
    }

    private func checkGoalReached() {
        guard parsed.goalMet(board) else { return }
        walkTask?.cancel()
        pathPreview = []

        // If this is a Chapter Boss stage, launch the Multi-Phase Musical Boss Duel!
        if let bossId = stageSpec.bossId {
            triggerEncounter(foeIds: [bossId], afterClearStage: true)
            return
        }

        // If stage has unpurified noise spirits, purify them on the threshold!
        if !stageSpec.foeEncounter.isEmpty && !encounterClearedInRun {
            triggerEncounter(foeIds: stageSpec.foeEncounter, afterClearStage: true)
            return
        }

        finalizeStageVictory()
    }

    private func triggerEncounter(foeIds: [String], afterClearStage: Bool) {
        pendingClearAfterCombat = afterClearStage
        let unlockedBuds = Array(Set(store.data.unlockedBuddies + stageSpec.buddies)).sorted()
        if foeIds.contains(where: { $0.hasPrefix("boss_") }) {
            SymAudio.shared.playScore(chapter: stageSpec.chapter, isMinor: board.minor, isBoss: true)
        }
        combat = SymCombatEngine.start(
            heroIds: stageSpec.heroes,
            foeIds: foeIds,
            buddies: unlockedBuds,
            save: store.data
        )
    }

    private func handleCombatOutcomeIfFinished(_ state: SymCombatState) {
        switch state.outcome {
        case .ongoing:
            break
        case .purified(let xp, let shards, let chords):
            store.data.partyXP += xp
            store.data.shards += shards
            for cid in chords { store.data.discoveredChords.insert(cid) }
            encounterClearedInRun = true
            SymAudio.shared.playSuccess()
            SymAudio.shared.playScore(chapter: stageSpec.chapter, isMinor: board.minor, isBoss: false)
            SymHaptics.shared.playChordCrescendo(isMinor: false)
            let shouldFinish = pendingClearAfterCombat
            pendingClearAfterCombat = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                combat = nil
                if shouldFinish { finalizeStageVictory() }
            }
        case .exhausted:
            pendingClearAfterCombat = false
            SymAudio.shared.playScore(chapter: stageSpec.chapter, isMinor: board.minor, isBoss: false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                combat = nil
                // Gentle recovery back to stage start without harsh penalty
                board = parsed.initialState
                history.removeAll()
                hintBanner = "灯火暂歇，伙伴们已回到起点重整呼吸"
            }
        }
    }

    private func finalizeStageVictory() {
        let res = store.recordStageClear(stageSpec, steps: board.steps)
        let steleObj = stageSpec.stele.flatMap { SymData.stele($0) }
        SymAudio.shared.playSuccess()
        Haptic.success()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
            clearSummary = (res.starsEarned, res.shardsEarned, res.unlockedRelicName, steleObj)
        }
    }

    private func stageClearModal(_ summary: (stars: Int, shards: Int, relic: String?, stele: SymSteleSpec?)) -> some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()
            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    ForEach(1...3, id: \.self) { idx in
                        Image(systemName: idx <= summary.stars ? "star.fill" : "star")
                            .font(.system(size: 30))
                            .foregroundStyle(idx <= summary.stars ? Color(0xF2C062) : Color.white.opacity(0.2))
                    }
                }

                Text("\(stageSpec.name) · 调律完成")
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(.white)

                Text("步数 \(board.steps)（基准 \(stageSpec.par) 步） · 获得共鸣陶片 +\(summary.shards)")
                    .font(.footnote)
                    .foregroundStyle(Color(0x45E6BB))

                if let rel = summary.relic {
                    Label("解锁窑藏：\(rel)", systemImage: "sparkles")
                        .font(.footnote.bold())
                        .foregroundStyle(Color(0xFFD77A))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color(0xF2C062, 0.16), in: Capsule())
                }

                if let st = summary.stele {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("石碑拓印 · 《\(st.title)》")
                            .font(.caption.bold())
                            .foregroundStyle(Color(0xBCA3FF))
                        Text(st.text)
                            .font(.caption)
                            .foregroundStyle(Color(0xCBD5E1))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(0x161F38), in: RoundedRectangle(cornerRadius: 14))
                }

                HStack(spacing: 12) {
                    Button("返回星图") {
                        clearSummary = nil
                        onExitToAtlas()
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18).padding(.vertical, 11)
                    .background(Color.white.opacity(0.12), in: Capsule())

                    if stageSpec.id == "c7_s6" {
                        Button("迎接破晓终章") {
                            let trueDawn = store.data.discoveredSteles.count >= 14
                            clearSummary = nil
                            onShowEpilogue(trueDawn)
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 22).padding(.vertical, 11)
                        .background(Color(0xF2C062), in: Capsule())
                    } else if let next = nextStageId {
                        Button("下一幕") {
                            clearSummary = nil
                            onNextStage(next)
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 22).padding(.vertical, 11)
                        .background(Color(0xF2C062), in: Capsule())
                    }
                }
                .padding(.top, 4)
            }
            .padding(22)
            .frame(maxWidth: 440)
            .background(Color(0x0E1528), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(0xF2C062, 0.45), lineWidth: 1.4))
            .padding(.horizontal, 20)
        }
    }

    private var nextStageId: String? {
        let chStages = SymData.stages(in: stageSpec.chapter)
        if let pos = chStages.firstIndex(where: { $0.id == stageSpec.id }), pos + 1 < chStages.count {
            let candidate = chStages[pos + 1]
            if store.data.isStageUnlocked(candidate) { return candidate.id }
        }
        if stageSpec.chapter < 7 && store.data.isChapterUnlocked(stageSpec.chapter + 1) {
            return "c\(stageSpec.chapter + 1)_s1"
        }
        return nil
    }
}

// MARK: - 4. Tactical Light · Tide · Chord Combat Theater View (光潮和弦共鸣剧场)

struct SymCombatTheaterView: View {
    @ObservedObject var store: SymSaveStore
    @Binding var combat: SymCombatState
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showPouch = false
    @State private var chordWave: SymChordWaveBurst? = nil
    @State private var foeHitRecoil = false

    var body: some View {
        ZStack {
            combatBackdrop

            VStack(spacing: 10) {
                combatHeaderBar
                combatFoesRow
                chordStaffPanel
                combatLogBox
                Spacer(minLength: 2)
                combatPartyStrip
                combatCommandDeck
            }
            .padding(SymAdaptiveLayout.isRegular(sizeClass) ? 22 : 14)
            .frame(maxWidth: SymAdaptiveLayout.combatMaxWidth(sizeClass))

            // Full-screen concentric standing-wave harmonic halo on 3-note Chord release
            SymChordResonanceOverlay(burst: chordWave)
        }
        .sheet(isPresented: $showPouch) {
            consumableSheet
        }
        .onChange(of: combat.bossMechanicBanner) { _, banner in
            if let msg = banner {
                SymHaptics.shared.playBossMechanic()
                SymAccessibility.announce(msg)
            }
        }
        .onChange(of: combat.lastChordBanner) { _, banner in
            if let msg = banner {
                SymAccessibility.announce("奏响和弦：\(msg)")
            }
        }
    }

    private var combatBackdrop: some View {
        let topCol: Color = combat.isMinor ? Color(0x160F29) : Color(0x0D182E)
        return LinearGradient(
            colors: [topCol, Color(0x070B16)],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var combatHeaderBar: some View {
        let modeTitle = combat.isMinor ? "小调·穿透场" : "大调·暖光场"
        let modeColor: Color = combat.isMinor ? Color(0xFF7AA9) : Color(0xFFD77A)
        return HStack {
            SymTidestoneBadge(tide: combat.tide)
            Text(modeTitle)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(modeColor)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.08), in: Capsule())
            Spacer()
            if let fl = combat.spireFloor {
                Text("回响塔 · 第 \(fl) 层")
                    .font(.caption.bold())
                    .foregroundStyle(Color(0xBCA3FF))
            } else {
                Text("第 \(combat.round) 小节")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(Color(0x94A3B8))
            }
        }
    }

    private var combatFoesRow: some View {
        HStack(spacing: 12) {
            ForEach(Array(combat.foes.enumerated()), id: \.element.uid) { idx, foe in
                foeCard(foe, selected: combat.targetFoeIdx == idx) {
                    if foe.alive { combat.targetFoeIdx = idx }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var chordStaffPanel: some View {
        VStack(spacing: 6) {
            if let bossNote = combat.bossMechanicBanner {
                Text(bossNote)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(0xFDE68A))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Color(0x8F1D28, 0.72), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color(0xFF7B88, 0.65), lineWidth: 1))
                    .transition(.opacity)
            }
            if let banner = combat.lastChordBanner {
                Text(banner)
                    .font(.system(size: 16, weight: .heavy, design: .serif))
                    .foregroundStyle(Color(0xFFD77A))
                    .transition(.scale.combined(with: .opacity))
            }
            HStack(spacing: 14) {
                Text("和弦谱")
                    .font(.caption2.bold())
                    .foregroundStyle(Color(0x94A3B8))
                ForEach(0..<3, id: \.self) { slot in
                    chordSlotBubble(slot)
                }
                Spacer()
                combatLightBadge
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color(0x11192E), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func chordSlotBubble(_ slot: Int) -> some View {
        let deg: Int? = slot < combat.chordStaff.count ? combat.chordStaff[slot] : nil
        let buddy: SymBuddySpec? = deg.flatMap { SymData.buddy($0) }
        let fillCol: Color = buddy?.bodyColor ?? Color(0x162038)
        let strokeCol: Color = buddy?.glowColor ?? Color.white.opacity(0.18)
        return ZStack {
            Circle()
                .fill(fillCol)
                .frame(width: 40, height: 40)
            Circle()
                .strokeBorder(strokeCol, lineWidth: 1.6)
                .frame(width: 40, height: 40)
            if let b = buddy {
                Text("\(b.degree)\(b.solfege)")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            } else {
                Text("♪")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.28))
            }
        }
    }

    private var combatLightBadge: some View {
        HStack(spacing: 3) {
            Image(systemName: "sparkle")
                .font(.caption2)
                .foregroundStyle(Color(0xFFD77A))
            Text("\(combat.light)/\(SymCombatState.maxLight)")
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(Color(0xFFD77A))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(0xF2C062, 0.15), in: Capsule())
    }

    private var combatLogBox: some View {
        let recentLogs = Array(combat.logLines.suffix(2))
        return VStack(alignment: .leading, spacing: 3) {
            ForEach(recentLogs, id: \.self) { ln in
                Text(ln)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(0xE2E8F0))
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(0x0D1324), in: RoundedRectangle(cornerRadius: 12))
    }

    private var combatPartyStrip: some View {
        HStack(spacing: 8) {
            ForEach(Array(combat.party.enumerated()), id: \.element.id) { idx, hero in
                partyHeroCard(idx: idx, hero: hero)
            }
        }
    }

    private func partyHeroCard(idx: Int, hero: SymCombatHero) -> some View {
        let isTurn = (idx == combat.activeHeroIdx && hero.alive)
        let nameCol: Color = hero.alive ? .white : Color(0x64748B)
        let barCol: Color = hero.hp < hero.maxHP / 3 ? Color(0xFF7B88) : Color(0x45E6BB)
        let bgCol: Color = isTurn ? Color(0x1E2B4D) : Color(0x11182C)
        let borderCol: Color = isTurn ? Color(0xF2C062) : Color.white.opacity(0.08)
        let borderWidth: CGFloat = isTurn ? 1.8 : 1.0

        return VStack(spacing: 4) {
            SymHeroAvatar(id: hero.id, size: 44, selected: isTurn)
            Text(hero.name)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(nameCol)
            ProgressView(value: Double(hero.hp), total: Double(max(1, hero.maxHP)))
                .tint(barCol)
            HStack(spacing: 3) {
                Text("\(hero.hp)")
                    .font(.system(size: 10, weight: .bold).monospacedDigit())
                    .foregroundStyle(Color(0xCBD5E1))
                if hero.shield > 0 {
                    Text("+\(hero.shield)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(0xFFD77A))
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(bgCol, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(borderCol, lineWidth: borderWidth))
    }

    private var combatCommandDeck: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(combat.unlockedBuddies, id: \.self) { deg in
                        if let b = SymData.buddy(deg) {
                            combatBuddyButton(b)
                        }
                    }
                }
            }
            combatActionRow
        }
    }

    private func combatBuddyButton(_ b: SymBuddySpec) -> some View {
        let deg = b.degree
        let isWeak = (combat.currentTarget?.weakDegree == deg)
        let isSealed = (combat.sealedDegree == deg)
        let canCast = (combat.light >= 1 && !isSealed && combat.outcome == .ongoing)
        let titleColor: Color = isSealed ? Color(0x94A3B8) : .white
        let subText: String = isSealed ? "音管闭锁" : (isWeak ? "★ 弱点共鸣" : b.combatSkill)
        let subColor: Color = isSealed ? Color(0xFF7B88) : (isWeak ? Color(0xFFD77A) : Color.white.opacity(0.8))
        let bgOpacity: Double = (combat.light >= 1 && !isSealed) ? 0.92 : 0.28
        let strokeCol: Color = isSealed ? Color(0xFF7B88, 0.7) : (isWeak ? Color(0xFFD77A) : b.glowColor.opacity(0.5))
        let strokeW: CGFloat = isWeak ? 2.0 : 1.0

        return Button {
            fireCombatBuddyNote(deg)
        } label: {
            VStack(spacing: 2) {
                Text("\(b.degree) \(b.solfege) · \(b.name)")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(titleColor)
                Text(subText)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(subColor)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(b.bodyColor.opacity(bgOpacity), in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(strokeCol, lineWidth: strokeW))
        }
        .buttonStyle(.plain)
        .disabled(!canCast)
        .accessibilityLabel(SymAccessibility.buddyButtonSummary(b, isSealed: isSealed, isWeak: isWeak, inCombat: true))
    }

    private func fireCombatBuddyNote(_ deg: Int) {
        SymAudio.shared.playDegree(deg, isMinor: combat.isMinor)
        let preStaff = combat.chordStaff
        SymCombatEngine.performBuddyNote(&combat, degree: deg)
        triggerFoeRecoil()
        if preStaff.count == 2 {
            let trio = preStaff + [deg]
            SymAudio.shared.playChord(trio, isMinor: combat.isMinor)
            SymHaptics.shared.playChordCrescendo(isMinor: combat.isMinor)
            chordWave = SymChordWaveBurst(
                chordName: combat.lastChordBanner ?? "和弦共鸣",
                degrees: trio,
                isMinor: combat.isMinor,
                at: Date()
            )
        } else {
            SymHaptics.shared.playBuddy(deg)
        }
    }

    private var combatActionRow: some View {
        HStack(spacing: 8) {
            Button {
                let actorId = combat.currentHero?.id ?? "otto"
                SymCombatEngine.performHeroBasic(&combat)
                Sound.shared.touch()
                SymHaptics.shared.playHeroAction(actorId)
            } label: {
                Label("普攻聚光 (+1灵光)", systemImage: "sun.min.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .background(Color(0x1E293B), in: Capsule())
            }
            .buttonStyle(.plain)

            Button {
                showPouch.toggle()
            } label: {
                Label("茶点袋", systemImage: "cup.and.saucer.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(0x45E6BB))
                    .padding(.horizontal, 14)
                    .frame(height: 42)
                    .background(Color(0x162238), in: Capsule())
            }
            .buttonStyle(.plain)

            Button {
                var virtualTea = 0
                SymCombatEngine.stepAutoSuggest(&combat, teaAvailable: &virtualTea)
                Haptic.light()
            } label: {
                Label("合奏建议", systemImage: "wand.and.stars")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .frame(height: 42)
                    .background(Color(0xF2C062), in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private func foeCard(_ foe: SymCombatFoe, selected: Bool, onTap: @escaping () -> Void) -> some View {
        let weakBud = SymData.buddy(foe.weakDegree)
        return Button(action: onTap) {
            VStack(spacing: 6) {
                if let ui = Art.uiImage("\(foe.sprite)_w") ?? Art.uiImage("\(foe.sprite)_n") {
                    Image(uiImage: ui)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: foe.isBoss ? 86 : 64)
                        .opacity(foe.alive ? 1 : 0.25)
                } else {
                    Image(systemName: "waveform.circle.fill")
                        .font(.system(size: foe.isBoss ? 52 : 38))
                        .foregroundStyle(Color(0xFF7B88))
                }

                Text(foe.name)
                    .font(.system(size: foe.isBoss ? 15 : 13, weight: .bold, design: .serif))
                    .foregroundStyle(foe.alive ? .white : Color(0x64748B))

                ProgressView(value: Double(foe.hp), total: Double(max(1, foe.maxHP)))
                    .tint(Color(0xFF7B88))

                HStack(spacing: 6) {
                    Text("\(foe.hp)/\(foe.maxHP)")
                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                        .foregroundStyle(Color(0xCBD5E1))
                    if let wb = weakBud {
                        Text("弱 \(wb.degree)\(wb.solfege)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(wb.bodyColor, in: Capsule())
                    }
                    if foe.spinGuard > 0 {
                        Text("离心盾×\(foe.spinGuard)")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color(0xFFDF5E), in: Capsule())
                    }
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(Color(0x131B31, foe.alive ? 0.95 : 0.4), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected && foe.alive ? Color(0xF2C062) : Color.white.opacity(0.1), lineWidth: selected ? 2 : 1))
            .scaleEffect(!reduceMotion && foeHitRecoil && selected && foe.alive ? 0.94 : 1.0)
            .animation(reduceMotion ? nil : .spring(response: 0.16, dampingFraction: 0.45), value: foeHitRecoil)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SymAccessibility.combatFoeSummary(foe))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func triggerFoeRecoil() {
        guard !reduceMotion else { return }
        foeHitRecoil = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            foeHitRecoil = false
        }
    }

    private var consumableSheet: some View {
        NavigationStack {
            List {
                ForEach(SymData.shared.relics.filter { $0.kind == "consumable" }) { item in
                    let count = store.data.consumables[item.id] ?? 0
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(item.name) ×\(count)").font(.headline)
                            Text(item.desc).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("使用") {
                            guard count > 0 else { return }
                            if SymCombatEngine.useConsumable(&combat, relicId: item.id) {
                                store.data.consumables[item.id] = count - 1
                                SymAudio.shared.playSuccess()
                                showPouch = false
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(0xF2C062))
                        .foregroundStyle(.black)
                        .disabled(count <= 0)
                    }
                }
            }
            .navigationTitle("灯塔茶点袋")
            .toolbar { Button("关闭") { showPouch = false } }
        }
        .presentationDetents([.medium])
        .preferredColorScheme(.dark)
    }
}

// MARK: - 5. Tidestone Haven Sanctuary (石候灯塔港：室内乐房 · 窑变釉器坊 · 二十八碑古谱录)

struct SymHavenScreen: View {
    @ObservedObject var store: SymSaveStore
    let initialTab: Int
    var onBack: () -> Void

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var tab: Int = 0
    @State private var singingDegree: Int? = nil
    @State private var chamberMinor = false
    @State private var manualStaff: [Int] = []
    @State private var lastPlayedChord: SymChordSpec? = nil
    @State private var chordWave: SymChordWaveBurst? = nil
    @State private var questTalkQueue: [SymTalkLine] = []

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                HStack {
                    Button(action: onBack) {
                        Label("返回标题", systemImage: "chevron.left")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Color.white.opacity(0.1), in: Capsule())
                    }
                    Spacer()
                    Text("石候灯塔港")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                    Spacer()
                    Label("\(store.data.shards)", systemImage: "hexagon.fill")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(Color(0x45E6BB))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Color(0x131C33), in: Capsule())
                }
                .padding(.horizontal, 16).padding(.vertical, 10)

                Picker("工坊分页", selection: $tab) {
                    Text("室内乐房").tag(0)
                    Text("釉器坊").tag(1)
                    Text("古谱录").tag(2)
                    Text("群岛委托").tag(3)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)

                switch tab {
                case 0: chamberRoomView
                case 1: kilnForgeView
                case 2: codexArchiveView
                default: havenQuestsView
                }
            }
            .frame(maxWidth: SymAdaptiveLayout.havenMaxWidth(sizeClass))

            SymChordResonanceOverlay(burst: chordWave)

            if let line = questTalkQueue.first {
                SymTalkDialogOverlay(line: line) {
                    questTalkQueue.removeFirst()
                }
            }
        }
        .onAppear {
            tab = initialTab
            SymAudio.shared.playScore(chapter: 0, isMinor: chamberMinor)
        }
    }

    // Tab 0: Freeform 7-Note Chamber Room with all 12 IP companions
    private var chamberRoomView: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("声波山谷 · 十二伙伴合奏室")
                            .font(.system(size: 17, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                        Spacer()
                        Button {
                            chamberMinor.toggle()
                            SymAudio.shared.playScore(chapter: 0, isMinor: chamberMinor)
                            Haptic.light()
                        } label: {
                            Text(chamberMinor ? "小调·夜雨" : "大调·晴昼")
                                .font(.caption.bold())
                                .foregroundStyle(.black)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(chamberMinor ? Color(0xFF7AA9) : Color(0xFFD77A), in: Capsule())
                        }
                    }
                    Text("轻点任意音符伙伴试听毛毡琴与窑陶泛音；连续点选3枚音符即可实验并收录8大和弦共鸣。")
                        .font(.caption)
                        .foregroundStyle(Color(0x94A3B8))

                    if let ch = lastPlayedChord {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("♪ 刚刚奏响：\(ch.name)")
                                .font(.caption.bold())
                                .foregroundStyle(Color(0xFFD77A))
                            Text(ch.desc)
                                .font(.caption2)
                                .foregroundStyle(Color(0xCBD5E1))
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(0x1A2442), in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(14)
                .background(Color(0x11192E), in: RoundedRectangle(cornerRadius: 18))

                TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { tl in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    let cols = Array(repeating: GridItem(.flexible()), count: SymAdaptiveLayout.havenChamberColumnCount(sizeClass))
                    LazyVGrid(columns: cols, spacing: 10) {
                        ForEach(SymData.shared.scaleBuddies) { b in
                            Button {
                                singingDegree = b.degree
                                SymAudio.shared.playDegree(b.degree, isMinor: chamberMinor)
                                SymHaptics.shared.playBuddy(b.degree)
                                manualStaff.append(b.degree)
                                if manualStaff.count >= 3 {
                                    let chord = SymCombatEngine.matchChord(degrees: manualStaff, isMinor: chamberMinor)
                                    lastPlayedChord = chord
                                    if chord.id != "free_cadence" {
                                        store.data.discoveredChords.insert(chord.id)
                                    }
                                    let notes = manualStaff
                                    manualStaff.removeAll()
                                    chordWave = SymChordWaveBurst(chordName: chord.name, degrees: notes, isMinor: chamberMinor, at: Date())
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                        SymAudio.shared.playChord(notes, isMinor: chamberMinor)
                                        SymHaptics.shared.playChordCrescendo(isMinor: chamberMinor, chordId: chord.id)
                                    }
                                }
                            } label: {
                                VStack(spacing: 6) {
                                    SymScaleBuddyFigure(
                                        degree: b.degree,
                                        isSinging: singingDegree == b.degree,
                                        isMinor: chamberMinor,
                                        focusedDegree: singingDegree,
                                        time: t
                                    )
                                    Text("\(b.degree) \(b.solfege) · \(b.name)")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text("\(b.ceramicForm) · \(b.role)")
                                        .font(.caption2)
                                        .foregroundStyle(Color(0x94A3B8))
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity)
                                .background(Color(0x121A30), in: RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(singingDegree == b.degree ? b.glowColor : Color.white.opacity(0.08), lineWidth: 1.4))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    // Tab 1: Kiln Glaze Relic Forge & Equipment
    private var kilnForgeView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // Party Equipment Summary
                VStack(alignment: .leading, spacing: 8) {
                    Text("队伍釉器佩戴（Lv\(store.data.partyLevel)）")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color(0xF2C062))
                    ForEach(SymData.shared.heroes) { h in
                        let st = store.data.stats(for: h.id)
                        let eqName = store.data.equippedRelic[h.id].flatMap { SymData.relic($0)?.name } ?? "未佩戴釉器"
                        HStack(spacing: 10) {
                            SymHeroAvatar(id: h.id, size: 38, selected: true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(h.name) · \(h.title)").font(.caption.bold()).foregroundStyle(.white)
                                Text("生命 \(st.maxHP) · 共鸣 \(st.atk) · 护御 \(st.def) · 迅捷 \(st.spd)")
                                    .font(.caption2.monospacedDigit()).foregroundStyle(Color(0x94A3B8))
                            }
                            Spacer()
                            Text(eqName)
                                .font(.caption2.bold())
                                .foregroundStyle(Color(0xFFD77A))
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Color.white.opacity(0.08), in: Capsule())
                        }
                    }
                }
                .padding(14)
                .background(Color(0x11192E), in: RoundedRectangle(cornerRadius: 18))

                Text("窑变工坊图谱（16件）")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)

                ForEach(SymData.shared.relics) { rel in
                    let owned = store.data.ownedRelics.contains(rel.id)
                    let count = store.data.consumables[rel.id] ?? 0
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(rel.name).font(.subheadline.bold()).foregroundStyle(.white)
                                if rel.kind == "consumable" {
                                    Text("持有 ×\(count)").font(.caption2.bold()).foregroundStyle(Color(0x45E6BB))
                                } else if rel.slot != "any" {
                                    Text("\(SymData.hero(rel.slot)?.name ?? "")专属").font(.caption2).foregroundStyle(Color(0xFFD77A))
                                }
                            }
                            Text(rel.desc).font(.caption2).foregroundStyle(Color(0x94A3B8))
                        }
                        Spacer()
                        if rel.kind == "consumable" || !owned {
                            Button {
                                guard store.data.shards >= rel.cost else { Sound.shared.no(); return }
                                store.data.shards -= rel.cost
                                if rel.kind == "consumable" {
                                    store.data.consumables[rel.id, default: 0] += 1
                                } else {
                                    store.data.ownedRelics.insert(rel.id)
                                    equipRelic(rel)
                                }
                                SymAudio.shared.playSuccess()
                                Haptic.success()
                            } label: {
                                Text("烧制 \(rel.cost)")
                                    .font(.caption.bold())
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(store.data.shards >= rel.cost ? Color(0xF2C062) : Color.gray.opacity(0.4), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        } else {
                            Menu {
                                ForEach(SymData.shared.heroes.filter { rel.slot == "any" || rel.slot == $0.id }) { h in
                                    Button("佩戴给 \(h.name)") {
                                        store.data.equippedRelic[h.id] = rel.id
                                        Haptic.light()
                                    }
                                }
                            } label: {
                                Text("调配佩戴")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color(0x45E6BB))
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(Color(0x45E6BB, 0.15), in: Capsule())
                            }
                        }
                    }
                    .padding(12)
                    .background(Color(0x121A30), in: RoundedRectangle(cornerRadius: 15))
                }
            }
            .padding(16)
        }
    }

    private func equipRelic(_ rel: SymRelicSpec) {
        let target = rel.slot == "any" ? "otto" : rel.slot
        store.data.equippedRelic[target] = rel.id
    }

    // Tab 2: 28 Lore Steles & 8 Chords Codex
    private var codexArchiveView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("八大调律和弦谱（已收录 \(store.data.discoveredChords.count)/\(SymData.shared.chords.count)）")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(0xF2C062))

                ForEach(SymData.shared.chords) { ch in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(ch.name).font(.subheadline.bold()).foregroundStyle(.white)
                            Spacer()
                            Text(ch.degrees.map(String.init).joined(separator: " - "))
                                .font(.caption.bold().monospacedDigit())
                                .foregroundStyle(Color(0xFFD77A))
                        }
                        Text(ch.desc).font(.caption2).foregroundStyle(Color(0x94A3B8))
                    }
                    .padding(11)
                    .background(Color(0x121A30), in: RoundedRectangle(cornerRadius: 14))
                }

                Text("古谱石碑纪事（已拓印 \(store.data.discoveredSteles.count)/\(SymData.shared.steles.count) · 满14块解锁真结局）")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(0xBCA3FF))
                    .padding(.top, 6)

                ForEach(SymData.shared.steles) { st in
                    let found = store.data.discoveredSteles.contains(st.id)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("第\(st.chapter)章 · \(found ? st.title : "？？？")")
                            .font(.caption.bold())
                            .foregroundStyle(found ? Color(0xE2E8F0) : Color(0x64748B))
                        Text(found ? st.text : "尚未在该章航程中摸读此块青苔石碑。")
                            .font(.caption2)
                            .foregroundStyle(found ? Color(0x94A3B8) : Color(0x475569))
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(0x11182C), in: RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(16)
        }
    }

    // Tab 3: Archipelago Side-Quest Commissions & Companion Theater (群岛委托剧场)
    private var havenQuestsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                let claimedCount = store.data.claimedQuests.count
                VStack(alignment: .leading, spacing: 4) {
                    Text("灯塔港委托板（已完成 \(claimedCount)/\(SymHavenQuest.catalog.count)）")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundStyle(Color(0xF2C062))
                    Text("完成伙伴们的港口心愿可获得共鸣陶片与茶点补给，并解锁可随时回看的十二伙伴港湾短剧。")
                        .font(.caption)
                        .foregroundStyle(Color(0x94A3B8))
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(0x11192E), in: RoundedRectangle(cornerRadius: 16))

                ForEach(SymHavenQuest.catalog) { q in
                    let prog = q.progress(for: store.data)
                    let ready = q.isReady(for: store.data)
                    let claimed = store.data.claimedQuests.contains(q.id)
                    HStack(alignment: .top, spacing: 12) {
                        SymHeroAvatar(id: q.giverId, size: 44, selected: ready || claimed)
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(q.title)
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("\(prog.current)/\(prog.target)")
                                    .font(.caption2.bold().monospacedDigit())
                                    .foregroundStyle(ready ? Color(0x45E6BB) : Color(0x94A3B8))
                            }
                            Text(q.subtitle)
                                .font(.caption)
                                .foregroundStyle(Color(0xCBD5E1))
                            ProgressView(value: Double(prog.current), total: Double(max(1, prog.target)))
                                .tint(claimed ? Color(0x45E6BB) : Color(0xF2C062))
                            HStack(spacing: 8) {
                                Label("+\(q.rewardShards) 陶片", systemImage: "hexagon.fill")
                                    .font(.caption2.bold())
                                    .foregroundStyle(Color(0x45E6BB))
                                if let itemId = q.rewardItemId, let item = SymData.relic(itemId) {
                                    Text("· \(item.name)×\(q.rewardItemCount)")
                                        .font(.caption2)
                                        .foregroundStyle(Color(0xFFD77A))
                                }
                                Spacer()
                                if claimed {
                                    Button("回看短剧") {
                                        questTalkQueue = q.epilogueLines
                                        Haptic.light()
                                    }
                                    .font(.caption.bold())
                                    .foregroundStyle(Color(0xBCA3FF))
                                    .padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(Color(0x7A5EC2, 0.22), in: Capsule())
                                } else if ready {
                                    Button("领取并看剧") {
                                        store.data.claimedQuests.insert(q.id)
                                        store.data.shards += q.rewardShards
                                        if let itemId = q.rewardItemId, q.rewardItemCount > 0 {
                                            store.data.consumables[itemId, default: 0] += q.rewardItemCount
                                        }
                                        SymAudio.shared.playSuccess()
                                        Haptic.success()
                                        questTalkQueue = q.epilogueLines
                                    }
                                    .font(.caption.bold())
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(Color(0xF2C062), in: Capsule())
                                } else {
                                    Text("航程进行中")
                                        .font(.caption2)
                                        .foregroundStyle(Color(0x64748B))
                                }
                            }
                            .padding(.top, 2)
                        }
                    }
                    .padding(13)
                    .background(Color(0x121A30), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(ready && !claimed ? Color(0xF2C062, 0.55) : Color.white.opacity(0.08), lineWidth: 1.2))
                }
            }
            .padding(16)
        }
    }
}

// MARK: - 6. Endless Resonance Spire (无尽回响塔 · 终局大师试炼)

struct SymSpireScreen: View {
    @ObservedObject var store: SymSaveStore
    var onBack: () -> Void

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var inArena: Bool = false

    var body: some View {
        if inArena, let baseSpec = SymData.stage("c7_s6") ?? SymData.shared.stages.first {
            SymActionStageScreen(
                store: store,
                stageSpec: baseSpec,
                endlessSpire: true,
                onExit: { inArena = false }
            )
        } else {
            spireLobbyView
        }
    }

    private var spireLobbyView: some View {
        VStack(spacing: 18) {
            HStack {
                Button(action: onBack) {
                    Label("返回标题", systemImage: "chevron.left")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.1), in: Capsule())
                }
                Spacer()
            }

            Spacer()

            Image(systemName: "sparkles")
                .font(.system(size: 46))
                .foregroundStyle(Color(0xBCA3FF))
            Text("无尽回响幸存试炼")
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundStyle(.white)
            Text("四位领队自由无缝切换，七只音高伙伴环绕飞旋！单指走位穿梭弹幕潮涌、碰撞水晶回音棱镜、无限叠加三选一窑火赐福。")
                .font(.footnote)
                .foregroundStyle(Color(0xCBD5E1))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Text("历史最高幸存纪录：第 \(store.data.highestSpireFloor) 波潮涌")
                .font(.caption.bold())
                .foregroundStyle(Color(0xFFD77A))

            Button {
                inArena = true
            } label: {
                Text("进入实时幸存竞技场")
                    .font(.headline.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(Color(0xF2C062), in: Capsule())
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .padding(16)
        .frame(maxWidth: SymAdaptiveLayout.spireMaxWidth(sizeClass))
    }
}

// MARK: - 7. Dual-Ending Epilogue, Talk Dialog & Settings

struct SymEpilogueScreen: View {
    let trueDawn: Bool
    var onFinish: () -> Void

    var body: some View {
        ZStack {
            if let ui = Art.uiImage("v_dawn", ext: "jpg") {
                Image(uiImage: ui).resizable().aspectRatio(contentMode: .fill).ignoresSafeArea()
                    .overlay(Color.black.opacity(0.55))
            } else {
                LinearGradient(colors: [Color(0x1E1B4B), Color(0x7C2D12), Color(0xF59E0B)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            }

            VStack(spacing: 18) {
                Text(trueDawn ? "真结局 · 八度破晓与十五分钟午睡" : "第一结局 · 百夜安眠")
                    .font(.system(size: 28, weight: .heavy, design: .serif))
                    .foregroundStyle(Color(0xFFF3D6))
                    .multilineTextAlignment(.center)

                Text(
                    trueDawn
                    ? "陶诺、豆叩、拍咯、呜嘟、壳咯、钵莫与叮尖围成完整的八度光环。咩与哞守着三石潮汐，莫斯托把歪王冠端正了一点点，替盖着薄荷叶的奥托挡住第一缕晨光。太阳安心睡了一整晚，第一百零一天的黎明准时升起。"
                    : "失律的外壳终于散去，疲惫的太阳合上眼皮沉入温柔的梦乡。群岛的海潮恢复了呼吸——若在七章航程中集齐14块以上古谱石碑，还能唤醒完整的「八度破晓」真结局。"
                )
                .font(.body)
                .foregroundStyle(.white.opacity(0.92))
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .padding(.horizontal, 26)

                Button("回到石候灯塔港", action: onFinish)
                    .font(.headline.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 26).padding(.vertical, 13)
                    .background(Color(0xF2C062), in: Capsule())
                    .padding(.top, 8)
            }
            .frame(maxWidth: 500)
        }
        .onAppear {
            SymAudio.shared.playChord([1, 3, 5], isMinor: false)
        }
    }
}

struct SymTalkDialogOverlay: View {
    let line: SymTalkLine
    var onNext: () -> Void

    var body: some View {
        VStack {
            Spacer()
            Button(action: onNext) {
                HStack(alignment: .top, spacing: 12) {
                    SymHeroAvatar(id: line.who, size: 50, selected: true)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(SymData.speakerName(line.who))
                            .font(.caption.bold())
                            .foregroundStyle(Color(0xF2C062))
                        Text(line.text)
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("轻点继续 ▸")
                            .font(.caption2)
                            .foregroundStyle(Color(0x94A3B8))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .padding(14)
                .frame(maxWidth: 560)
                .background(Color(0x0E1528, 0.96), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color(0xF2C062, 0.4), lineWidth: 1.2))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14)
            .padding(.bottom, 20)
        }
        .background(Color.black.opacity(0.32).ignoresSafeArea().onTapGesture(perform: onNext))
    }
}

struct SymSettingsSheet: View {
    @ObservedObject var store: SymSaveStore
    @Environment(\.dismiss) private var dismiss
    @State private var soundOn = SymAudio.shared.soundOn
    @State private var musicOn = SymAudio.shared.musicOn
    @State private var hapticOn = Haptic.on
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("声学与触感") {
                    Toggle("窑陶与环境音效", isOn: $soundOn)
                        .onChange(of: soundOn) { _, v in SymAudio.shared.soundOn = v }
                    Toggle("群岛室内乐配乐", isOn: $musicOn)
                        .onChange(of: musicOn) { _, v in SymAudio.shared.musicOn = v }
                    Toggle("触觉共鸣反馈", isOn: $hapticOn)
                        .onChange(of: hapticOn) { _, v in Haptic.on = v }
                }
                Section("航程档案") {
                    LabeledContent("已净化关卡", value: "\(store.data.clearedStages.count) / \(SymData.shared.stages.count)")
                    LabeledContent("总星章", value: "★ \(store.data.totalStars) / \(store.data.maxPossibleStars)")
                    LabeledContent("古谱石碑", value: "\(store.data.discoveredSteles.count) / \(SymData.shared.steles.count)")
                    Button("解锁全章节审阅模式") {
                        store.unlockAllForShowcase()
                        Haptic.success()
                        dismiss()
                    }
                    Button("重置全部群岛进度", role: .destructive) {
                        confirmReset = true
                    }
                }
                Section("关于《灯台索魔 · 失律群岛》") {
                    Text("奥托、莫斯、莫斯托、咩与哞以及七位音高窑陶伙伴的群岛调律史诗。100% 本地离线运行，零数据收集。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .toolbar { Button("完成") { dismiss() } }
            .confirmationDialog("确认清除全部存档进度？", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("确认重置", role: .destructive) {
                    store.resetAll()
                    dismiss()
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
