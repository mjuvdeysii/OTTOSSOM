import SwiftUI

// MARK: - Canonical IP Character & Kiln Ceramic Views (Strict Red-Zone IP Fidelity)

/// Renders any of the 7 Kiln Ceramic Scale Buddies (1 Do Taono .. 7 Ti Tinki)
/// honoring the exact official silhouettes, hex glazes, staggered breathing/blinking, and singing arcs.
struct SymScaleBuddyFigure: View {
    let degree: Int
    var isSinging: Bool = false
    var isMinor: Bool = false
    var focusedDegree: Int? = nil
    var time: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var spec: SymBuddySpec {
        SymData.buddy(degree) ?? SymBuddySpec(
            degree: 1, id: "taono", solfege: "Do", name: "陶诺", enName: "Taono", role: "家",
            ceramicForm: "红陶钟", bodyHex: "C85042", accentHex: "8F1D28", nightGlowHex: "FF7B88",
            midi: 60, unlockChapter: 1, fieldSkill: "", fieldDesc: "", combatSkill: "", combatDesc: ""
        )
    }

    private var breathPhase: Double {
        if reduceMotion { return 0 }
        let period = 2.6 + Double(degree) * 0.16
        return sin((time * 2.0 * .pi / period) + Double(degree) * 1.1)
    }

    private var isBlinking: Bool {
        if reduceMotion || isSinging { return false }
        let cycle = 4.3 + Double((degree * 7) % 5) * 0.55
        let local = (time + Double(degree) * 1.37).truncatingRemainder(dividingBy: cycle)
        return local >= 0 && local < 0.13
    }

    private var gazeOffset: CGSize {
        if reduceMotion { return .zero }
        if isSinging { return CGSize(width: 0, height: -1.1) }
        if let target = focusedDegree {
            let delta = Double(target - degree)
            return CGSize(width: max(-1.5, min(1.5, delta * 0.55)), height: -0.6)
        }
        return CGSize(width: sin(time * 0.45 + Double(degree) * 2.1) * 0.65, height: 0)
    }

    private var contour: Color { Color(0xD8DFF4, 0.65) }

    var body: some View {
        let bounceY: CGFloat = reduceMotion ? 0 : (isSinging ? -5.5 : CGFloat(breathPhase) * -1.3)
        let tilt: Double = reduceMotion ? 0 : (degree == 7 ? (isSinging ? -13 : -8) : (degree == 2 ? 3.5 : 0)) + breathPhase * 1.4

        ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.42))
                .frame(width: isSinging ? 20 : 26, height: 5)
                .offset(y: 23)

            if isSinging {
                Circle()
                    .strokeBorder(spec.glowColor.opacity(0.7), lineWidth: 1.8)
                    .frame(width: 44, height: 44)
                    .offset(y: 2)
            }

            Group {
                switch degree {
                case 1: taonoShape
                case 2: dokoShape
                case 3: plokkoShape
                case 4: udoShape
                case 5: corlloShape
                case 6: bomoShape
                default: tinkiShape
                }
            }
            .offset(y: bounceY)
            .rotationEffect(.degrees(tilt), anchor: .bottom)
        }
        .frame(width: 52, height: 58)
        .accessibilityHidden(true)
    }

    private func eyes(spacing: CGFloat = 9, yOffset: CGFloat = 2, size: CGFloat = 4.5) -> some View {
        HStack(spacing: spacing) {
            eyeUnit(size: size)
            eyeUnit(size: size)
        }
        .offset(x: gazeOffset.width, y: yOffset + gazeOffset.height)
    }

    @ViewBuilder
    private func eyeUnit(size: CGFloat) -> some View {
        if isSinging {
            SymSmileArc()
                .stroke(Color(0x1C1D19), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
                .frame(width: size * 1.15, height: size * 0.72)
        } else if isBlinking {
            Capsule().fill(Color(0x1C1D19)).frame(width: size * 1.1, height: 1.5)
        } else {
            ZStack(alignment: .topLeading) {
                Circle().fill(Color(0x1C1D19)).frame(width: size, height: size)
                Circle().fill(Color.white.opacity(0.92))
                    .frame(width: size * 0.35, height: size * 0.35)
                    .offset(x: size * 0.18, y: size * 0.15)
            }
        }
    }

    // 1. 陶诺 Taono (珊瑚红陶倒钟)
    private var taonoShape: some View {
        ZStack {
            HStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { idx in
                    VStack(spacing: -2) {
                        Circle().fill(Color(0xF2E6D0)).overlay(Circle().stroke(contour, lineWidth: 1)).frame(width: 6.5, height: 6.5)
                        RoundedRectangle(cornerRadius: 3).fill(spec.bodyColor).overlay(RoundedRectangle(cornerRadius: 3).stroke(contour, lineWidth: 1.1)).frame(width: 6, height: 12)
                    }
                    .rotationEffect(.degrees(idx == 1 ? (isSinging ? -4 : -12) : 0))
                }
            }
            .offset(y: -17)
            HStack(spacing: 9) {
                Capsule().fill(spec.accentColor).frame(width: 8, height: 4.5)
                Capsule().fill(spec.accentColor).frame(width: 8, height: 4.5)
            }.offset(y: 20)
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(spec.bodyColor)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(contour, lineWidth: 1.4))
                .frame(width: 30, height: 30)
                .offset(y: 5)
            eyes(spacing: 9, yOffset: -1)
            ZStack {
                Circle().fill(Color(0xF2E6D0)).frame(width: 10.5, height: 10.5)
                Circle().fill(spec.glowColor).frame(width: 5.8, height: 5.8)
            }.offset(x: -2.5, y: 10)
        }
    }

    // 2. 豆叩 Doko (暖杏陶小木鱼)
    private var dokoShape: some View {
        ZStack {
            HStack(spacing: 9) {
                Capsule().fill(spec.accentColor).frame(width: 7.5, height: 4.5)
                Capsule().fill(spec.accentColor).frame(width: 7.5, height: 4.5)
            }.offset(y: 20)
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(spec.bodyColor)
                .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(contour, lineWidth: 1.4))
                .frame(width: 30, height: 25)
                .offset(y: 7)
            Capsule().fill(spec.glowColor.opacity(0.9)).frame(width: isSinging ? 16 : 13, height: 2.6).offset(y: -1)
            eyes(spacing: 8.5, yOffset: 7)
        }
    }

    // 3. 拍咯 Plokko (莓粉平衡不倒翁 · 大/小调晴雨表)
    private var plokkoShape: some View {
        let wingAngle: Double = isSinging ? 18 : (isMinor ? -15 : 10)
        return ZStack {
            Ellipse().fill(spec.accentColor).frame(width: 22, height: 6).offset(y: 20)
            HStack(spacing: 20) {
                Capsule().fill(spec.bodyColor).overlay(Capsule().stroke(spec.glowColor, lineWidth: 1.2)).frame(width: 12.5, height: 7).rotationEffect(.degrees(wingAngle))
                Capsule().fill(spec.bodyColor).overlay(Capsule().stroke(spec.glowColor, lineWidth: 1.2)).frame(width: 12.5, height: 7).rotationEffect(.degrees(-wingAngle))
            }.offset(y: 6)
            Circle().fill(spec.bodyColor).overlay(Circle().stroke(contour, lineWidth: 1.4)).frame(width: 28, height: 28).offset(y: 5)
            Circle().fill(spec.glowColor).frame(width: 5.2, height: 5.2).offset(y: -3.5)
            eyes(spacing: 8.5, yOffset: 5)
        }
    }

    // 4. 呜嘟 Udo (影青瓷小陶笛)
    private var udoShape: some View {
        ZStack {
            HStack(spacing: 8) {
                Capsule().fill(spec.accentColor).frame(width: 7.5, height: 4.5)
                Capsule().fill(spec.accentColor).frame(width: 7.5, height: 4.5)
            }.offset(y: 20)
            Ellipse().fill(spec.bodyColor).overlay(Ellipse().stroke(contour, lineWidth: 1.4)).frame(width: 26, height: 30).offset(y: 5)
            VStack(spacing: 2.8) {
                Circle().fill(spec.glowColor).frame(width: 4, height: 4)
                Circle().fill(spec.glowColor.opacity(0.8)).frame(width: 3, height: 3)
            }.offset(x: 8.5, y: -1)
            eyes(spacing: 7, yOffset: 5).offset(x: -2)
        }
    }

    // 5. 壳咯 Corllo (宣瓷螺旋号角贝)
    private var corlloShape: some View {
        ZStack {
            ZStack {
                Circle().fill(spec.accentColor).overlay(Circle().stroke(contour, lineWidth: 1.2)).frame(width: 18, height: 18)
                Circle().fill(spec.bodyColor).frame(width: 11, height: 11)
                Circle().fill(spec.glowColor).frame(width: 6, height: 6)
            }.offset(x: 12, y: -3)
            HStack(spacing: 8) {
                Capsule().fill(Color(0x8F685E)).frame(width: 7.5, height: 4.5)
                Capsule().fill(Color(0x8F685E)).frame(width: 7.5, height: 4.5)
            }.offset(y: 20)
            Ellipse().fill(spec.bodyColor).overlay(Ellipse().stroke(contour, lineWidth: 1.4)).frame(width: 25, height: 31).offset(x: -2, y: 5)
            eyes(spacing: 7, yOffset: 3).offset(x: -3.5)
        }
    }

    // 6. 钵莫 Bomo (鸢尾紫陶小手碟)
    private var bomoShape: some View {
        ZStack {
            HStack(spacing: 10) {
                Capsule().fill(Color(0x9C755F)).frame(width: 8, height: 4.5)
                Capsule().fill(Color(0x9C755F)).frame(width: 8, height: 4.5)
            }.offset(y: 20)
            Ellipse().fill(spec.bodyColor).overlay(Ellipse().stroke(contour, lineWidth: 1.4)).frame(width: 32, height: 23).offset(y: 7)
            Ellipse().fill(spec.glowColor).overlay(Ellipse().stroke(contour, lineWidth: 0.9)).frame(width: 17, height: 5.4).offset(y: -2)
            eyes(spacing: 9.5, yOffset: 8)
        }
    }

    // 7. 叮尖 Tinki (暖阳金踮脚小陀螺)
    private var tinkiShape: some View {
        ZStack {
            VStack(spacing: -1) {
                Circle().fill(spec.glowColor).overlay(Circle().stroke(contour, lineWidth: 1)).frame(width: 7, height: 7)
                RoundedRectangle(cornerRadius: 1).fill(contour).frame(width: 2, height: 5.5)
            }.offset(y: -15.5)
            Capsule().fill(spec.bodyColor).overlay(Capsule().stroke(contour, lineWidth: 1.4)).frame(width: 21, height: 30).offset(y: 5)
            eyes(spacing: 6.5, yOffset: 2, size: 4.1)
        }
    }
}

private struct SymSmileArc: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.minY - 1.5))
        return p
    }
}

// MARK: - Mie & Mou Canonical Cold-Porcelain & Slate-Glaze Ceramic Duo (Zero Blush Red-Line!)

enum SymMieMouPainter {
    /// Draws Mie (left, cold-white porcelain cloud sheep with amber curled horns) & Mou (right, deep slate-indigo ceramic cow with misty-silver crescent horns).
    static func drawDuo(in ctx: inout GraphicsContext, rect: CGRect, time: Double, singing: Bool, tide: Int) {
        let cowRect = CGRect(x: rect.minX + rect.width * 0.34, y: rect.minY + rect.height * 0.04, width: rect.width * 0.64, height: rect.height * 0.92)
        let sheepRect = CGRect(x: rect.minX + rect.width * 0.02, y: rect.minY + rect.height * 0.08, width: rect.width * 0.56, height: rect.height * 0.88)
        drawMouCow(in: &ctx, rect: cowRect, time: time, awake: tide != 0 || singing)
        drawMieSheep(in: &ctx, rect: sheepRect, time: time, singing: singing)
    }

    static func drawMieSheep(in ctx: inout GraphicsContext, rect: CGRect, time: Double, singing: Bool) {
        let s = min(rect.width, rect.height)
        let cx = rect.midX
        let bob = CGFloat(sin(time * 2.2)) * s * 0.025
        let cy = rect.midY + s * 0.04 - bob
        let contour = Color(0xCBD5E1, 0.72)
        let lw = max(1.0, s * 0.045)

        // Contact shadow
        ctx.fill(Path(ellipseIn: CGRect(x: cx - s * 0.26, y: cy + s * 0.32, width: s * 0.52, height: s * 0.10)), with: .color(.black.opacity(0.38)))

        // Matte white porcelain ears
        for side: CGFloat in [-1, 1] {
            let ex = cx + side * s * 0.33, ey = cy - s * 0.04
            let er = CGRect(x: ex - s * 0.09, y: ey - s * 0.05, width: s * 0.18, height: s * 0.10)
            let p = Path(ellipseIn: er)
            ctx.fill(p, with: .color(Color(0xCBD5E1)))
            ctx.stroke(p, with: .color(contour), lineWidth: lw * 0.7)
        }

        // Cold-white porcelain cloud puffs (Zero warm cream!)
        let puffs: [CGRect] = [
            CGRect(x: cx - s * 0.30, y: cy - s * 0.15, width: s * 0.36, height: s * 0.36),
            CGRect(x: cx - s * 0.06, y: cy - s * 0.15, width: s * 0.36, height: s * 0.36),
            CGRect(x: cx - s * 0.24, y: cy - s * 0.30, width: s * 0.48, height: s * 0.42),
            CGRect(x: cx - s * 0.28, y: cy - s * 0.07, width: s * 0.56, height: s * 0.42)
        ]
        for pf in puffs { ctx.stroke(Path(ellipseIn: pf), with: .color(contour), lineWidth: lw * 1.1) }
        for pf in puffs { ctx.fill(Path(ellipseIn: pf), with: .color(Color(0xE8EEF6))) }

        // Pale porcelain face oval (STRICT ZERO BLUSH)
        let faceRect = CGRect(x: cx - s * 0.18, y: cy - s * 0.15, width: s * 0.36, height: s * 0.29)
        ctx.fill(Path(ellipseIn: faceRect), with: .color(Color(0xD5DFEC)))

        // Curled amber-gold ram horns
        for side: CGFloat in [-1, 1] {
            var horn = Path()
            horn.move(to: CGPoint(x: cx + side * s * 0.08, y: cy - s * 0.24))
            horn.addCurve(
                to: CGPoint(x: cx + side * s * 0.29, y: cy - s * 0.23),
                control1: CGPoint(x: cx + side * s * 0.14, y: cy - s * 0.42),
                control2: CGPoint(x: cx + side * s * 0.33, y: cy - s * 0.38)
            )
            ctx.stroke(horn, with: .color(Color(0xFFB84D)), style: StrokeStyle(lineWidth: lw * 1.1, lineCap: .round))
        }

        // Glazed eyes
        let blink = !singing && time.truncatingRemainder(dividingBy: 4.7) < 0.13
        let eyeY = cy - s * 0.02
        for side: CGFloat in [-1, 1] {
            let ex = cx + side * s * 0.09
            if singing || blink {
                var line = Path()
                line.move(to: CGPoint(x: ex - s * 0.035, y: eyeY))
                line.addQuadCurve(to: CGPoint(x: ex + s * 0.035, y: eyeY), control: CGPoint(x: ex, y: eyeY - (singing ? s * 0.035 : 0)))
                ctx.stroke(line, with: .color(Color(0x1C1D19)), style: StrokeStyle(lineWidth: lw * 0.85, lineCap: .round))
            } else {
                let er = max(1.4, s * 0.04)
                ctx.fill(Path(ellipseIn: CGRect(x: ex - er, y: eyeY - er, width: er * 2, height: er * 2)), with: .color(Color(0x1C1D19)))
            }
        }

        // Slate hooves
        for side: CGFloat in [-1, 1] {
            let fx = cx + side * s * 0.11, fy = cy + s * 0.29
            ctx.fill(Path(ellipseIn: CGRect(x: fx - s * 0.05, y: fy - s * 0.03, width: s * 0.10, height: s * 0.06)), with: .color(Color(0x334155)))
        }
    }

    static func drawMouCow(in ctx: inout GraphicsContext, rect: CGRect, time: Double, awake: Bool) {
        let s = min(rect.width, rect.height)
        let cx = rect.midX
        let bob = CGFloat(sin(time * 1.65 + 1.1)) * s * 0.02
        let cy = rect.midY + s * 0.05 - bob
        let contour = Color(0xCBD5E1, 0.65)
        let bodyCol = Color(0x334155)
        let lw = max(1.0, s * 0.045)

        ctx.fill(Path(ellipseIn: CGRect(x: cx - s * 0.30, y: cy + s * 0.31, width: s * 0.60, height: s * 0.10)), with: .color(.black.opacity(0.4)))

        // Deep slate ceramic body
        let bodyRect = CGRect(x: cx - s * 0.32, y: cy - s * 0.24, width: s * 0.64, height: s * 0.55)
        let bodyPath = Path(roundedRect: bodyRect, cornerRadius: s * 0.26)
        ctx.fill(bodyPath, with: .color(bodyCol))
        ctx.stroke(bodyPath, with: .color(contour), lineWidth: lw * 0.75)

        // Misty-silver crescent horns
        for side: CGFloat in [-1, 1] {
            var horn = Path()
            horn.move(to: CGPoint(x: cx + side * s * 0.11, y: cy - s * 0.22))
            horn.addQuadCurve(to: CGPoint(x: cx + side * s * 0.27, y: cy - s * 0.38), control: CGPoint(x: cx + side * s * 0.24, y: cy - s * 0.25))
            horn.addQuadCurve(to: CGPoint(x: cx + side * s * 0.17, y: cy - s * 0.20), control: CGPoint(x: cx + side * s * 0.19, y: cy - s * 0.30))
            horn.closeSubpath()
            ctx.fill(horn, with: .color(Color(0xCBD5E1)))
        }

        // Porcelain snout oval + cocoa nostrils
        let snout = CGRect(x: cx - s * 0.21, y: cy + s * 0.01, width: s * 0.42, height: s * 0.22)
        ctx.fill(Path(ellipseIn: snout), with: .color(Color(0xCBD5E1)))
        for side: CGFloat in [-1, 1] {
            let nx = cx + side * s * 0.08, ny = cy + s * 0.11
            ctx.fill(Path(ellipseIn: CGRect(x: nx - s * 0.022, y: ny - s * 0.018, width: s * 0.044, height: s * 0.036)), with: .color(Color(0x5A3D34)))
        }

        // Eyes
        let blink = awake && (time + 2.1).truncatingRemainder(dividingBy: 5.4) < 0.13
        let eyeY = cy - s * 0.08
        for side: CGFloat in [-1, 1] {
            let ex = cx + side * s * 0.105
            if !awake || blink {
                var arc = Path()
                arc.move(to: CGPoint(x: ex - s * 0.035, y: eyeY))
                arc.addQuadCurve(to: CGPoint(x: ex + s * 0.035, y: eyeY), control: CGPoint(x: ex, y: eyeY + s * 0.028))
                ctx.stroke(arc, with: .color(Color(0xEFE7DC)), style: StrokeStyle(lineWidth: lw * 0.8, lineCap: .round))
            } else {
                let er = max(1.5, s * 0.04)
                ctx.fill(Path(ellipseIn: CGRect(x: ex - er, y: eyeY - er, width: er * 2, height: er * 2)), with: .color(Color(0xFFB84D)))
            }
        }
    }
}

// MARK: - Universal Hero Avatar Badge (Otto / Moss / Mie & Mou / Mosto + Scale Buddies)

struct SymHeroAvatar: View {
    let id: String
    var size: CGFloat = 48
    var selected: Bool = false
    var time: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [selected ? Color(0x3E4C7A) : Color(0x1B2238), Color(0x0E1322)],
                        center: .center, startRadius: 2, endRadius: size * 0.55
                    )
                )

            switch id {
            case "otto":
                if let ui = Art.uiImage("otto_idle_E_n") {
                    Image(uiImage: ui).resizable().aspectRatio(contentMode: .fit)
                        .frame(width: size * 1.55, height: size * 1.85)
                        .offset(y: size * 0.12)
                } else {
                    Text("O").font(.headline.bold()).foregroundStyle(Color(0xFFD77A))
                }
            case "moss":
                if let ui = Art.uiImage("moss_idle_n") {
                    Image(uiImage: ui).resizable().aspectRatio(contentMode: .fit)
                        .frame(width: size * 1.5, height: size * 1.75)
                        .offset(y: -size * 0.06)
                } else {
                    Text("M").font(.headline.bold()).foregroundStyle(Color(0x8CCBA5))
                }
            case "mosto":
                if let ui = Art.uiImage("mosto_idle_n") {
                    Image(uiImage: ui).resizable().aspectRatio(contentMode: .fit)
                        .frame(width: size * 1.5, height: size * 1.75)
                        .offset(y: -size * 0.05)
                } else {
                    Text("X").font(.headline.bold()).foregroundStyle(Color(0xBCA3FF))
                }
            case "miemou":
                Canvas { ctx, sz in
                    SymMieMouPainter.drawDuo(
                        in: &ctx,
                        rect: CGRect(x: sz.width * 0.06, y: sz.height * 0.08, width: sz.width * 0.88, height: sz.height * 0.84),
                        time: time,
                        singing: selected,
                        tide: 1
                    )
                }
                .frame(width: size, height: size)
            default:
                if let b = SymData.buddyById(id) {
                    SymScaleBuddyFigure(degree: b.degree, isSinging: selected, time: time)
                        .scaleEffect(size / 58.0)
                } else {
                    Image(systemName: "sparkles").foregroundStyle(gold)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(
            Circle().strokeBorder(
                selected ? Color(0xF2C062) : Color.white.opacity(0.16),
                lineWidth: selected ? 2.4 : 1.0
            )
        )
    }
}

// MARK: - Three-Stone Woodcut Tidestone Indicator (石候三石读潮章)

struct SymTidestoneBadge: View {
    let tide: Int // 0 = 潮尽(3 stones), 1 = 半潮(2 stones), 2 = 满潮(1 stone)
    private var visibleStones: Int { 3 - max(0, min(2, tide)) }
    private var label: String {
        switch tide {
        case 0: return "潮尽 · 三石露"
        case 2: return "满潮 · 一石浮"
        default: return "半潮 · 二石显"
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(0..<3, id: \.self) { idx in
                    let shown = idx < visibleStones
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(shown ? Color(0xE2E8F0) : Color(0x38BDF8).opacity(0.28))
                        .frame(width: idx == 0 ? 8 : (idx == 1 ? 7 : 6), height: idx == 0 ? 12 : (idx == 1 ? 9 : 7))
                }
            }
            Text(label)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(0xCBD5E1))
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color(0x0F172A).opacity(0.85), in: Capsule())
        .overlay(Capsule().strokeBorder(Color(0x38BDF8).opacity(0.32), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("潮汐状态：\(label)")
    }
}

// MARK: - Sprint 03 Cinematic Micro-Performance & Standing-Wave VFX Primitives

enum SymBurstKind: Equatable {
    case stepDust
    case resonanceRing
    case tideWave
    case modeShift
    case heroSwap
}

struct SymBoardBurst: Identifiable, Equatable {
    let id = UUID()
    let pt: SymPt
    let colorHex: UInt32
    let kind: SymBurstKind
    let at: Date
}

struct SymMovePulse: Equatable {
    let from: SymPt
    let to: SymPt
    let at: Date
}

struct SymChordWaveBurst: Equatable {
    let chordName: String
    let degrees: [Int]
    let isMinor: Bool
    let at: Date
}

/// Full-screen concentric standing-wave harmonic halo for 8-Chord releases in Combat & Haven.
struct SymChordResonanceOverlay: View {
    let burst: SymChordWaveBurst?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let b = burst {
            TimelineView(.animation(minimumInterval: reduceMotion ? 0.25 : 1.0 / 60.0)) { tl in
                let age = tl.date.timeIntervalSince(b.at)
                if age >= 0 && age < 0.95 {
                    Canvas { ctx, size in
                        let p = CGFloat(min(1.0, age / 0.95))
                        let fade = Double(1.0 - p)
                        let cx = size.width * 0.5
                        let cy = size.height * 0.44
                        let maxR = max(size.width, size.height) * 0.62

                        let ringColors: [Color] = b.degrees.prefix(3).map { deg in
                            SymData.buddy(deg)?.glowColor ?? Color(0xFFD77A)
                        }
                        let primaryCol = ringColors.first ?? Color(0xFFD77A)

                        let washR = maxR * (0.28 + 0.72 * p)
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: cx - washR, y: cy - washR, width: washR * 2, height: washR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [primaryCol.opacity(fade * 0.28), .clear]),
                                center: CGPoint(x: cx, y: cy),
                                startRadius: 0,
                                endRadius: washR
                            )
                        )

                        for (idx, col) in ringColors.enumerated() {
                            let localP = max(0, min(1, p * 1.25 - CGFloat(idx) * 0.14))
                            guard localP > 0 else { continue }
                            let eased = 1.0 - pow(1.0 - localP, 3)
                            let r = maxR * (0.08 + 0.88 * eased)
                            let alpha = Double(1.0 - localP) * 0.85
                            let lw = max(1.2, (1.0 - localP) * 7.5)
                            ctx.stroke(
                                Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                                with: .color(col.opacity(alpha)),
                                lineWidth: lw
                            )
                        }

                        if !reduceMotion {
                            let rayInner = maxR * (0.12 + 0.35 * p)
                            let rayOuter = maxR * (0.24 + 0.62 * p)
                            for i in 0..<12 {
                                let ang = Double(i) * (.pi / 6.0) + Double(p) * 0.25
                                var ray = Path()
                                ray.move(to: CGPoint(x: cx + CGFloat(cos(ang)) * rayInner, y: cy + CGFloat(sin(ang)) * rayInner))
                                ray.addLine(to: CGPoint(x: cx + CGFloat(cos(ang)) * rayOuter, y: cy + CGFloat(sin(ang)) * rayOuter))
                                let col = ringColors[i % max(1, ringColors.count)]
                                ctx.stroke(ray, with: .color(col.opacity(fade * 0.55)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
                            }
                        }
                    }
                    .allowsHitTesting(false)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Interactive Diorama Stage Canvas (60Hz SwiftUI Canvas + 7-Chapter Biome Atmosphere)

struct SymDioramaBoardView: View {
    let parsed: SymParsedStage
    let state: SymBoardState
    let chapterPalette: [String]
    let pathPreview: [SymPt]
    let hintTarget: SymPt?
    let beamFlash: SymBeamFlash?
    var chapterId: Int = 1
    var movePulse: SymMovePulse? = nil
    var bursts: [SymBoardBurst] = []
    var onTapTile: (SymPt) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let pad: CGFloat = 10
            let availW = max(120, geo.size.width - pad * 2)
            let availH = max(120, geo.size.height - pad * 2)
            let tile = floor(min(availW / CGFloat(max(1, parsed.w)), availH / CGFloat(max(1, parsed.h))))
            let boardW = tile * CGFloat(parsed.w)
            let boardH = tile * CGFloat(parsed.h)
            let ox = floor((geo.size.width - boardW) / 2)
            let oy = floor((geo.size.height - boardH) / 2)

            TimelineView(.animation(minimumInterval: reduceMotion ? 0.25 : 1.0 / 60.0)) { tl in
                let now = tl.date
                let t = now.timeIntervalSinceReferenceDate
                let breathScale: CGFloat = reduceMotion ? 1.0 : (1.0 + CGFloat(sin(t * 0.85)) * 0.008)
                Canvas { ctx, size in
                    var c = ctx
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                    if !reduceMotion {
                        c.translateBy(x: center.x, y: center.y)
                        c.scaleBy(x: breathScale, y: breathScale)
                        c.translateBy(x: -center.x, y: -center.y)
                    }
                    c.translateBy(x: ox, y: oy)
                    drawBoard(&c, tile: tile, time: t, now: now)
                    drawBiomeAtmosphere(&c, boardW: boardW, boardH: boardH, tile: tile, time: t)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture().onEnded { val in
                    let gx = Int(floor((val.location.x - ox) / tile))
                    let gy = Int(floor((val.location.y - oy) / tile))
                    if gx >= 0, gy >= 0, gx < parsed.w, gy < parsed.h {
                        onTapTile(SymPt(gx, gy))
                    }
                }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(SymAccessibility.boardSummary(parsed: parsed, state: state))
            .accessibilityHint("轻点棋盘石阶可自动寻路，或使用下方方向键、领队技能与音符伙伴进行解谜")
        }
    }

    private func drawBoard(_ ctx: inout GraphicsContext, tile T: CGFloat, time t: Double, now: Date) {
        let primaryBg = Color(SymHex.parse(chapterPalette.first ?? "0F172A"))
        let secondaryBg = Color(SymHex.parse(chapterPalette.dropFirst().first ?? "1E293B"))
        let accentCol = Color(SymHex.parse(chapterPalette.dropFirst(2).first ?? "F2C062"))

        // 1. Base tiles & dynamic mechanics
        for y in 0..<parsed.h {
            for x in 0..<parsed.w {
                let R = CGRect(x: CGFloat(x) * T, y: CGFloat(y) * T, width: T, height: T)
                let ch = parsed.grid[y][x]
                let pt = SymPt(x, y)
                drawTile(&ctx, rect: R, ch: ch, pt: pt, T: T, t: t, floorA: primaryBg, floorB: secondaryBg, accent: accentCol)
            }
        }

        // 2. Path preview dots
        for (idx, p) in pathPreview.enumerated() {
            let cx = (CGFloat(p.x) + 0.5) * T, cy = (CGFloat(p.y) + 0.5) * T
            let r = T * (idx == pathPreview.count - 1 ? 0.13 : 0.07)
            ctx.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(Color(0xFFD77A, 0.85)))
        }

        // 3. Placed Taono Home-Bell [1 Do] & Bomo Memory Echo [6 La] with harmonic wisps
        if let bell = state.bell {
            let R = CGRect(x: CGFloat(bell.x) * T, y: CGFloat(bell.y) * T, width: T, height: T)
            let pulse = 0.55 + 0.35 * sin(t * 4.2)
            ctx.fill(Path(ellipseIn: R.insetBy(dx: T * 0.18, dy: T * 0.18)), with: .color(Color(0xC85042)))
            ctx.stroke(Path(ellipseIn: R.insetBy(dx: T * 0.10, dy: T * 0.10)), with: .color(Color(0xFF7B88, pulse)), lineWidth: 2)
        }

        if let echo = state.echo {
            let R = CGRect(x: CGFloat(echo.x) * T, y: CGFloat(echo.y) * T, width: T, height: T)
            let pulse = 0.45 + 0.3 * sin(t * 3.4)
            ctx.fill(Path(ellipseIn: R.insetBy(dx: T * 0.16, dy: T * 0.16)), with: .color(Color(0x7A5EC2, 0.55)))
            ctx.stroke(Path(ellipseIn: R.insetBy(dx: T * 0.08, dy: T * 0.08)), with: .color(Color(0xBCA3FF, pulse)), lineWidth: 2)
            if !reduceMotion {
                for wisp in 0..<3 {
                    let ang = t * 1.9 + Double(wisp) * (2.0 * .pi / 3.0)
                    let wx = R.midX + CGFloat(cos(ang)) * T * 0.34
                    let wy = R.midY + CGFloat(sin(ang)) * T * 0.24 - CGFloat(sin(t * 3.0 + Double(wisp))) * T * 0.06
                    ctx.fill(Path(ellipseIn: CGRect(x: wx - 2.2, y: wy - 2.2, width: 4.4, height: 4.4)), with: .color(Color(0xBCA3FF, 0.72)))
                }
            }
        }

        // 4. Movable Kiln Monoliths (B)
        for b in state.boulders {
            let R = CGRect(x: CGFloat(b.x) * T, y: CGFloat(b.y) * T, width: T, height: T)
            if let ui = Art.uiImage("boulder_w") ?? Art.uiImage("boulder_n") {
                ctx.draw(Image(uiImage: ui), in: R.insetBy(dx: -T * 0.08, dy: -T * 0.12))
            } else {
                ctx.fill(Path(roundedRect: R.insetBy(dx: T * 0.12, dy: T * 0.14), cornerRadius: T * 0.22), with: .color(Color(0x78716C)))
            }
        }

        // 4.5. Transient Action Bursts (Step Dust, Scale Buddy Resonance Rings, Tide Waves)
        drawBursts(&ctx, tile: T, now: now)

        // 5. Corllo [5 Sol] 4-way reflected spiral acoustic beams across Echo Prisms
        if let bf = beamFlash {
            let age = now.timeIntervalSince(bf.at)
            if age >= 0 && age < 0.52 {
                let alpha = max(0, 1.0 - age / 0.52)
                for ray in bf.polylines where ray.count >= 2 {
                    var p = Path()
                    for (idx, pt) in ray.enumerated() {
                        let cg = CGPoint(x: (CGFloat(pt.x) + 0.5) * T, y: (CGFloat(pt.y) + 0.5) * T)
                        if idx == 0 { p.move(to: cg) } else { p.addLine(to: cg) }
                    }
                    ctx.stroke(p, with: .color(Color(0x6BB9FF, alpha * 0.55)), style: StrokeStyle(lineWidth: T * 0.24, lineCap: .round, lineJoin: .round))
                    ctx.stroke(p, with: .color(Color(0xE0F2FE, alpha * 0.95)), style: StrokeStyle(lineWidth: T * 0.08, lineCap: .round, lineJoin: .round))
                    for pt in ray.dropFirst().dropLast() {
                        let cx = (CGFloat(pt.x) + 0.5) * T, cy = (CGFloat(pt.y) + 0.5) * T
                        let sr = T * 0.14
                        ctx.fill(Path(ellipseIn: CGRect(x: cx - sr, y: cy - sr, width: sr * 2, height: sr * 2)), with: .color(Color(0xFFFFFF, alpha * 0.9)))
                    }
                }
            }
        }

        // 6. Active Lead Hero (Otto / Moss / Mie & Mou / Mosto) with Smooth Stride & Squash/Stretch
        drawActiveHero(&ctx, T: T, t: t, now: now)

        // 7. Live BFS Hint Ring
        if let ht = hintTarget {
            let R = CGRect(x: CGFloat(ht.x) * T + 3, y: CGFloat(ht.y) * T + 3, width: T - 6, height: T - 6)
            let pulse = 0.5 + 0.5 * sin(t * 6.0)
            ctx.stroke(Path(roundedRect: R, cornerRadius: T * 0.24), with: .color(Color(0xFFD77A, pulse)), lineWidth: 2.8)
        }
    }

    private func drawTile(
        _ ctx: inout GraphicsContext,
        rect R: CGRect,
        ch: Character,
        pt: SymPt,
        T: CGFloat,
        t: Double,
        floorA: Color,
        floorB: Color,
        accent: Color
    ) {
        let baseFloor = ((pt.x + pt.y) % 2 == 0) ? floorB : floorA
        if ch == "#" {
            ctx.fill(Path(R), with: .color(Color(0x090D18)))
            let cap = R.insetBy(dx: 1.5, dy: 1.5)
            ctx.fill(Path(roundedRect: cap, cornerRadius: T * 0.16), with: .color(Color(0x1E263D)))
            ctx.stroke(Path(roundedRect: cap, cornerRadius: T * 0.16), with: .color(Color.white.opacity(0.07)), lineWidth: 1)
            return
        }

        // Default stone floor underneath
        ctx.fill(Path(R), with: .color(baseFloor))
        ctx.stroke(Path(R.insetBy(dx: 0.5, dy: 0.5)), with: .color(Color.white.opacity(0.04)), lineWidth: 0.8)

        switch ch {
        case "~":
            drawWater(&ctx, rect: R, T: T, t: t, deep: true)

        case "1":
            // Walkable at Tide 0/1, submerged at Tide 2
            if state.tide == 2 {
                drawWater(&ctx, rect: R, T: T, t: t, deep: false)
            } else {
                let stone = R.insetBy(dx: T * 0.1, dy: T * 0.1)
                ctx.fill(Path(roundedRect: stone, cornerRadius: T * 0.2), with: .color(Color(0x334155)))
                ctx.stroke(Path(roundedRect: stone, cornerRadius: T * 0.2), with: .color(Color(0x38BDF8, 0.45)), lineWidth: 1.3)
            }

        case "2":
            // Walkable ONLY at Tide 0 (Ebb)
            if state.tide != 0 {
                drawWater(&ctx, rect: R, T: T, t: t, deep: false)
                ctx.stroke(Path(ellipseIn: R.insetBy(dx: T * 0.28, dy: T * 0.28)), with: .color(Color(0x7DD3FC, 0.28)), lineWidth: 1.2)
            } else {
                let stone = R.insetBy(dx: T * 0.08, dy: T * 0.08)
                ctx.fill(Path(roundedRect: stone, cornerRadius: T * 0.22), with: .color(Color(0x475569)))
                ctx.stroke(Path(roundedRect: stone, cornerRadius: T * 0.22), with: .color(Color(0x45E6BB, 0.6)), lineWidth: 1.5)
            }

        case "W":
            // Tidal Waterwheel Sluice: solid turning wheel bridge ONLY at Mid Tide (1)
            drawWater(&ctx, rect: R, T: T, t: t, deep: false)
            let active = (state.tide == 1)
            let wheelR = T * (active ? 0.36 : 0.24)
            let angle = active ? t * 2.2 : t * 0.35
            let deck = R.insetBy(dx: T * (active ? 0.08 : 0.24), dy: T * (active ? 0.12 : 0.28))
            ctx.fill(Path(roundedRect: deck, cornerRadius: T * 0.16), with: .color(active ? Color(0x1E607A, 0.85) : Color(0x1E293B, 0.55)))
            ctx.stroke(Path(roundedRect: deck, cornerRadius: T * 0.16), with: .color(active ? Color(0x45E6BB) : Color(0x38BDF8, 0.3)), lineWidth: active ? 2 : 1)
            for spoke in 0..<4 {
                let a = angle + Double(spoke) * (.pi / 2.0)
                var sp = Path()
                sp.move(to: CGPoint(x: R.midX - CGFloat(cos(a)) * wheelR, y: R.midY - CGFloat(sin(a)) * wheelR))
                sp.addLine(to: CGPoint(x: R.midX + CGFloat(cos(a)) * wheelR, y: R.midY + CGFloat(sin(a)) * wheelR))
                ctx.stroke(sp, with: .color(active ? Color(0xFFD77A, 0.9) : Color(0x94A3B8, 0.38)), style: StrokeStyle(lineWidth: active ? 2.2 : 1.2, lineCap: .round))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: R.midX - T * 0.09, y: R.midY - T * 0.09, width: T * 0.18, height: T * 0.18)), with: .color(active ? Color(0xFFD77A) : Color(0x475569)))

        case "H":
            // Elevated Kiln Terrace: 3D stone cliff lip + drop shadow (Monument Valley architectural depth)
            ctx.fill(Path(CGRect(x: R.minX + 1, y: R.maxY - T * 0.16, width: T - 2, height: T * 0.22)), with: .color(Color.black.opacity(0.45)))
            let plinth = CGRect(x: R.minX + 1, y: R.minY - T * 0.08, width: T - 2, height: T * 0.92)
            ctx.fill(Path(roundedRect: plinth, cornerRadius: T * 0.14), with: .color(Color(0x364362)))
            let topSlab = CGRect(x: R.minX + 2.5, y: R.minY - T * 0.10, width: T - 5, height: T * 0.78)
            ctx.fill(Path(roundedRect: topSlab, cornerRadius: T * 0.12), with: .color(Color(0x4D5E84)))
            ctx.stroke(Path(roundedRect: topSlab, cornerRadius: T * 0.12), with: .color(Color(0xE2E8F0, 0.48)), lineWidth: 1.3)

        case "S":
            // Carved Stone Stair Ramp connecting ground floor to Elevated Kiln Terrace (H)
            ctx.fill(Path(R.insetBy(dx: 1, dy: 1)), with: .color(Color(0x2A3652)))
            for stepIdx in 0..<4 {
                let sy = R.minY + T * (0.12 + CGFloat(stepIdx) * 0.20)
                let stepRect = CGRect(x: R.minX + T * 0.10, y: sy, width: T * 0.80, height: T * 0.13)
                let shade = 0.26 + Double(3 - stepIdx) * 0.07
                ctx.fill(Path(roundedRect: stepRect, cornerRadius: 2), with: .color(Color.white.opacity(shade)))
            }
            ctx.stroke(Path(R.insetBy(dx: 2, dy: 2)), with: .color(Color(0xF2C062, 0.45)), lineWidth: 1.2)

        case "/", "\\", "M":
            // Ceramic Echo Prism (/ \ fixed, M clockwork rotating prism toggled by Doko [2 Re])
            let isSlash = (ch == "/") || (ch == "M" && state.beat == 0)
            let ped = R.insetBy(dx: T * 0.14, dy: T * 0.14)
            ctx.fill(Path(roundedRect: ped, cornerRadius: T * 0.22), with: .color(ch == "M" ? Color(0x3B2A1A) : Color(0x16263E)))
            ctx.stroke(Path(roundedRect: ped, cornerRadius: T * 0.22), with: .color(ch == "M" ? Color(0xFFB066, 0.85) : Color(0x6BB9FF, 0.6)), lineWidth: ch == "M" ? 2.0 : 1.4)
            var mirror = Path()
            if isSlash {
                mirror.move(to: CGPoint(x: R.minX + T * 0.22, y: R.maxY - T * 0.22))
                mirror.addLine(to: CGPoint(x: R.maxX - T * 0.22, y: R.minY + T * 0.22))
            } else {
                mirror.move(to: CGPoint(x: R.minX + T * 0.22, y: R.minY + T * 0.22))
                mirror.addLine(to: CGPoint(x: R.maxX - T * 0.22, y: R.maxY - T * 0.22))
            }
            ctx.stroke(mirror, with: .color(Color(0x6BB9FF, 0.45)), style: StrokeStyle(lineWidth: T * 0.18, lineCap: .round))
            ctx.stroke(mirror, with: .color(Color(0xE0F2FE)), style: StrokeStyle(lineWidth: T * 0.08, lineCap: .round))

        case "=":
            // Floating Kiln Raft: docks ONLY at High Tide (2)
            drawWater(&ctx, rect: R, T: T, t: t, deep: true)
            let active = (state.tide == 2)
            let raft = R.insetBy(dx: T * (active ? 0.08 : 0.22), dy: T * (active ? 0.12 : 0.26))
            ctx.fill(Path(roundedRect: raft, cornerRadius: T * 0.15), with: .color(active ? Color(0xC97836) : Color(0x78350F, 0.55)))
            ctx.stroke(Path(roundedRect: raft, cornerRadius: T * 0.15), with: .color(active ? Color(0xFFD77A) : Color.white.opacity(0.2)), lineWidth: active ? 2 : 1)

        case "^":
            ctx.fill(Path(R), with: .color(Color(0x060812)))
            let frag = R.insetBy(dx: T * 0.18, dy: T * 0.18)
            ctx.stroke(Path(roundedRect: frag, cornerRadius: T * 0.14), with: .color(Color(0x45E6BB, state.floatSteps > 0 ? 0.9 : 0.35)), style: StrokeStyle(lineWidth: 1.6, dash: [4, 3]))

        case "+":
            let open = !state.minor
            ctx.fill(Path(R), with: .color(open ? baseFloor : Color(0x080B14)))
            let br = R.insetBy(dx: T * 0.1, dy: T * 0.14)
            ctx.fill(Path(roundedRect: br, cornerRadius: T * 0.18), with: .color(open ? Color(0xF59E0B, 0.36) : Color(0xF59E0B, 0.08)))
            ctx.stroke(Path(roundedRect: br, cornerRadius: T * 0.18), with: .color(open ? Color(0xFFD77A) : Color(0xF59E0B, 0.25)), style: StrokeStyle(lineWidth: 1.6, dash: open ? [] : [3, 3]))

        case "-":
            let open = state.minor
            ctx.fill(Path(R), with: .color(open ? baseFloor : Color(0x080B14)))
            let br = R.insetBy(dx: T * 0.1, dy: T * 0.14)
            ctx.fill(Path(roundedRect: br, cornerRadius: T * 0.18), with: .color(open ? Color(0xEC4899, 0.34) : Color(0xEC4899, 0.08)))
            ctx.stroke(Path(roundedRect: br, cornerRadius: T * 0.18), with: .color(open ? Color(0xFF7AA9) : Color(0xEC4899, 0.25)), style: StrokeStyle(lineWidth: 1.6, dash: open ? [] : [3, 3]))

        case ":", ";":
            let open = (ch == ":" && state.beat == 0) || (ch == ";" && state.beat == 1)
            ctx.fill(Path(R), with: .color(open ? baseFloor : Color(0x090C16)))
            let gear = R.insetBy(dx: T * 0.12, dy: T * 0.12)
            ctx.fill(Path(roundedRect: gear, cornerRadius: T * 0.16), with: .color(open ? Color(0xC97836, 0.42) : Color(0xC97836, 0.09)))
            ctx.stroke(Path(roundedRect: gear, cornerRadius: T * 0.16), with: .color(open ? Color(0xFFB066) : Color(0xC97836, 0.3)), lineWidth: 1.6)

        case "G":
            let gi = parsed.gaps.firstIndex(of: pt)
            let vined = gi.map { (state.vineMask & (1 << $0)) != 0 } ?? false
            ctx.fill(Path(R), with: .color(Color(0x070B12)))
            if vined {
                let vine = R.insetBy(dx: T * 0.08, dy: T * 0.16)
                ctx.fill(Path(roundedRect: vine, cornerRadius: T * 0.2), with: .color(Color(0x4E9A6C, 0.72)))
                ctx.stroke(Path(roundedRect: vine, cornerRadius: T * 0.2), with: .color(Color(0x8CCBA5)), lineWidth: 1.8)
            } else {
                ctx.stroke(Path(R.insetBy(dx: T * 0.2, dy: T * 0.2)), with: .color(Color(0x4E9A6C, 0.32)), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
            }

        case "I":
            let fi = parsed.frosts.firstIndex(of: pt)
            let melted = fi.map { (state.meltedMask & (1 << $0)) != 0 } ?? false
            if !melted {
                let ice = R.insetBy(dx: T * 0.1, dy: T * 0.1)
                ctx.fill(Path(roundedRect: ice, cornerRadius: T * 0.2), with: .color(Color(0x38BDF8, 0.45)))
                ctx.stroke(Path(roundedRect: ice, cornerRadius: T * 0.2), with: .color(Color(0xBAE6FD)), lineWidth: 2)
            }

        case "C":
            let ci = parsed.crystals.firstIndex(of: pt)
            let shattered = ci.map { (state.crystalMask & (1 << $0)) != 0 } ?? false
            if !shattered {
                var diamond = Path()
                diamond.move(to: CGPoint(x: R.midX, y: R.minY + T * 0.1))
                diamond.addLine(to: CGPoint(x: R.maxX - T * 0.12, y: R.midY))
                diamond.addLine(to: CGPoint(x: R.midX, y: R.maxY - T * 0.1))
                diamond.addLine(to: CGPoint(x: R.minX + T * 0.12, y: R.midY))
                diamond.closeSubpath()
                ctx.fill(diamond, with: .color(Color(0xF472B6, 0.55)))
                ctx.stroke(diamond, with: .color(Color(0xFBCFE8)), lineWidth: 1.8)
            }

        case "P":
            let me = SymPt(state.x, state.y)
            let down = (me == pt) || state.boulders.contains(pt) || state.bell == pt || state.echo == pt
            let pr = R.insetBy(dx: T * 0.16, dy: T * 0.16)
            ctx.fill(Path(roundedRect: pr, cornerRadius: T * 0.14), with: .color(down ? Color(0xF2C062, 0.4) : Color(0x334155)))
            ctx.stroke(Path(roundedRect: pr, cornerRadius: T * 0.14), with: .color(down ? Color(0xFFD77A) : Color(0x64748B)), lineWidth: 1.8)

        case "D":
            let open = parsed.allPlatesPressed(state)
            if !open {
                for i in 0..<3 {
                    let bx = R.minX + T * (0.2 + CGFloat(i) * 0.25)
                    ctx.fill(Path(roundedRect: CGRect(x: bx, y: R.minY + T * 0.1, width: T * 0.11, height: T * 0.8), cornerRadius: 2), with: .color(Color(0x94A3B8)))
                }
            } else {
                ctx.stroke(Path(R.insetBy(dx: 3, dy: 3)), with: .color(Color(0xFFD77A, 0.45)), lineWidth: 1.4)
            }

        case "L":
            let li = parsed.lanterns.firstIndex(of: pt)
            let lit = li.map { (state.litMask & (1 << $0)) != 0 } ?? false
            if lit {
                ctx.fill(
                    Path(ellipseIn: R.insetBy(dx: -T * 0.25, dy: -T * 0.25)),
                    with: .radialGradient(Gradient(colors: [Color(0xFFD77A, 0.45), .clear]), center: CGPoint(x: R.midX, y: R.midY), startRadius: 0, endRadius: T * 0.75)
                )
            }
            if let ui = Art.uiImage(lit ? "lantern_on_w" : "lantern_off_n") {
                ctx.draw(Image(uiImage: ui), in: R.insetBy(dx: -T * 0.08, dy: -T * 0.18))
            } else {
                ctx.fill(Path(ellipseIn: R.insetBy(dx: T * 0.22, dy: T * 0.22)), with: .color(lit ? Color(0xFFD77A) : Color(0x475569)))
            }

        case "K":
            let ki = parsed.chimes.firstIndex(of: pt)
            let tuned = ki.map { (state.chimeMask & (1 << $0)) != 0 } ?? false
            if tuned {
                ctx.fill(
                    Path(ellipseIn: R.insetBy(dx: -T * 0.2, dy: -T * 0.2)),
                    with: .radialGradient(Gradient(colors: [Color(0x6BB9FF, 0.5), .clear]), center: CGPoint(x: R.midX, y: R.midY), startRadius: 0, endRadius: T * 0.7)
                )
            }
            let bellRect = R.insetBy(dx: T * 0.2, dy: T * 0.16)
            ctx.fill(Path(ellipseIn: bellRect), with: .color(tuned ? Color(0x6BB9FF) : Color(0x3B74A8, 0.45)))
            ctx.stroke(Path(ellipseIn: bellRect), with: .color(tuned ? .white : Color(0x93C5FD, 0.5)), lineWidth: 1.8)

        case "E":
            let ready = parsed.objectiveReady(state)
            let arch = R.insetBy(dx: T * 0.14, dy: T * 0.1)
            let glow = 0.25 + 0.2 * sin(t * 2.6)
            ctx.fill(Path(roundedRect: arch, cornerRadius: T * 0.34), with: .color(ready ? accent.opacity(glow) : Color.white.opacity(0.05)))
            ctx.stroke(Path(roundedRect: arch, cornerRadius: T * 0.34), with: .color(ready ? Color(0xFFD77A) : Color(0x475569)), lineWidth: 2.4)

        default:
            break
        }
    }

    private func drawWater(_ ctx: inout GraphicsContext, rect R: CGRect, T: CGFloat, t: Double, deep: Bool) {
        ctx.fill(Path(R), with: .color(deep ? Color(0x08142C) : Color(0x0D2244)))
        let waveY = R.midY + CGFloat(sin(t * 1.8 + Double(R.minX) * 0.08)) * T * 0.08
        var wave = Path()
        wave.move(to: CGPoint(x: R.minX + T * 0.16, y: waveY))
        wave.addQuadCurve(to: CGPoint(x: R.maxX - T * 0.16, y: waveY), control: CGPoint(x: R.midX, y: waveY - T * 0.1))
        ctx.stroke(wave, with: .color(Color(0x7DD3FC, 0.24)), lineWidth: 1.2)
    }

    private func drawBursts(_ ctx: inout GraphicsContext, tile T: CGFloat, now: Date) {
        guard !bursts.isEmpty else { return }
        for b in bursts {
            let dur: Double = (b.kind == .stepDust) ? 0.34 : 0.62
            let age = now.timeIntervalSince(b.at)
            guard age >= 0 && age < dur else { continue }
            let p = CGFloat(age / dur)
            let fade = Double(1.0 - p)
            let cx = (CGFloat(b.pt.x) + 0.5) * T
            let cy = (CGFloat(b.pt.y) + 0.5) * T
            let col = Color(b.colorHex)

            switch b.kind {
            case .stepDust:
                for i in 0..<5 {
                    let ang = Double(i) * (2.0 * .pi / 5.0) + 0.4
                    let dist = T * (0.12 + 0.32 * p)
                    let px = cx + CGFloat(cos(ang)) * dist
                    let py = cy + T * 0.22 + CGFloat(sin(ang)) * dist * 0.45
                    let r = max(1.0, T * 0.07 * (1.0 - p))
                    ctx.fill(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)), with: .color(col.opacity(fade * 0.65)))
                }
            case .resonanceRing, .heroSwap:
                let r = T * (0.25 + 1.35 * (1.0 - pow(1.0 - p, 3)))
                ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(col.opacity(fade * 0.85)), lineWidth: max(1.0, (1.0 - p) * 3.8))
            case .tideWave, .modeShift:
                for ring in 0..<2 {
                    let lp = max(0, min(1, p * 1.2 - CGFloat(ring) * 0.18))
                    let r = T * (0.3 + 2.2 * lp)
                    ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(col.opacity(Double(1.0 - lp) * 0.7)), lineWidth: max(1.0, (1.0 - lp) * 3.0))
                }
            }
        }
    }

    private func drawActiveHero(_ ctx: inout GraphicsContext, T: CGFloat, t: Double, now: Date) {
        let heroId = parsed.activeHeroId(state)

        // Smooth stride interpolation + arc hop + Squash & Stretch
        var gx = CGFloat(state.x)
        var gy = CGFloat(state.y)
        var hopY: CGFloat = 0
        var sx: CGFloat = 1.0
        var sy: CGFloat = 1.0

        if !reduceMotion, let mp = movePulse, mp.to == SymPt(state.x, state.y) {
            let age = now.timeIntervalSince(mp.at)
            let dur = 0.13
            if age >= 0 && age < dur {
                let p = CGFloat(age / dur)
                let eased = 1.0 - pow(1.0 - p, 2)
                gx = CGFloat(mp.from.x) + (CGFloat(mp.to.x) - CGFloat(mp.from.x)) * eased
                gy = CGFloat(mp.from.y) + (CGFloat(mp.to.y) - CGFloat(mp.from.y)) * eased
                hopY = CGFloat(sin(Double(p) * .pi)) * T * 0.16
                let stretch = sin(Double(p) * .pi) * 0.10
                sx = CGFloat(1.0 - stretch * 0.65)
                sy = CGFloat(1.0 + stretch)
            } else if age >= dur && age < dur + 0.08 {
                let lp = CGFloat((age - dur) / 0.08)
                let squash = sin(Double(lp) * .pi) * 0.08
                sx = CGFloat(1.0 + squash)
                sy = CGFloat(1.0 - squash * 0.8)
            }
        }

        let R = CGRect(x: gx * T, y: gy * T, width: T, height: T)
        let bob: CGFloat = reduceMotion ? 0 : CGFloat(sin(t * 3.6)) * T * 0.04
        let isElevated = (parsed.grid[state.y][state.x] == "H")
        let elevLift: CGFloat = isElevated ? T * 0.10 : 0

        // Float aura when Udo [4 Fa] suspension is active
        if state.floatSteps > 0 {
            ctx.stroke(Path(ellipseIn: R.insetBy(dx: T * 0.08, dy: T * 0.08)), with: .color(Color(0x45E6BB, 0.85)), lineWidth: 2.2)
        }

        // Otto's warm 2-tile lantern reach aura
        if heroId == "otto" && state.bulb {
            let glowR = T * (2.05 + (reduceMotion ? 0 : CGFloat(sin(t * 2.4)) * 0.08))
            ctx.fill(
                Path(ellipseIn: CGRect(x: R.midX - glowR, y: R.midY - glowR, width: glowR * 2, height: glowR * 2)),
                with: .radialGradient(Gradient(colors: [Color(0xFFD77A, 0.24), .clear]), center: CGPoint(x: R.midX, y: R.midY), startRadius: 0, endRadius: glowR)
            )
        }

        // Selection ring under feet
        ctx.stroke(
            Path(ellipseIn: CGRect(x: R.minX + T * 0.16, y: R.maxY - T * 0.26 - elevLift, width: T * 0.68, height: T * 0.20)),
            with: .color(Color(0xFFD77A, 0.9)), lineWidth: 2
        )

        let drawRect = R.insetBy(dx: -T * 0.16, dy: -T * 0.24).offsetBy(dx: 0, dy: -T * 0.08 - bob - hopY - elevLift)
        ctx.drawLayer { layerCtx in
            let anchor = CGPoint(x: drawRect.midX, y: drawRect.maxY)
            layerCtx.translateBy(x: anchor.x, y: anchor.y)
            layerCtx.scaleBy(x: sx, y: sy)
            layerCtx.translateBy(x: -anchor.x, y: -anchor.y)

            switch heroId {
            case "otto":
                let blink = (t + 0.4).truncatingRemainder(dividingBy: 4.2) < 0.13
                if let ui = Art.uiImage(blink ? "otto_blink_E_w" : "otto_idle_E_w") ?? Art.uiImage("otto_idle_E_n") {
                    layerCtx.draw(Image(uiImage: ui), in: drawRect)
                } else {
                    layerCtx.fill(Path(ellipseIn: R.insetBy(dx: T * 0.18, dy: T * 0.12)), with: .color(Color(0x2F5AA8)))
                }
            case "moss":
                let blink = (t + 1.3).truncatingRemainder(dividingBy: 3.7) < 0.13
                if let ui = Art.uiImage(blink ? "moss_blink_w" : "moss_idle_w") ?? Art.uiImage("moss_idle_n") {
                    layerCtx.draw(Image(uiImage: ui), in: drawRect)
                } else {
                    layerCtx.fill(Path(ellipseIn: R.insetBy(dx: T * 0.18, dy: T * 0.22)), with: .color(Color(0x55704A)))
                }
            case "mosto":
                let blink = (t + 2.1).truncatingRemainder(dividingBy: 4.4) < 0.13
                if let ui = Art.uiImage(blink ? "mosto_blink_w" : "mosto_idle_w") ?? Art.uiImage("mosto_idle_n") {
                    layerCtx.draw(Image(uiImage: ui), in: drawRect)
                } else {
                    layerCtx.fill(Path(ellipseIn: R.insetBy(dx: T * 0.18, dy: T * 0.18)), with: .color(Color(0x633EBF)))
                }
                if state.carry {
                    let spCenter = CGPoint(x: drawRect.maxX - T * 0.25, y: drawRect.minY + T * 0.32)
                    layerCtx.fill(Path(ellipseIn: CGRect(x: spCenter.x - T * 0.14, y: spCenter.y - T * 0.14, width: T * 0.28, height: T * 0.28)), with: .color(Color(0xFFD77A)))
                }
            case "miemou":
                SymMieMouPainter.drawDuo(in: &layerCtx, rect: R.insetBy(dx: T * 0.02, dy: T * 0.04).offsetBy(dx: 0, dy: -bob - hopY - elevLift), time: t, singing: false, tide: state.tide)
            default:
                break
            }
        }
    }

    /// 7-Chapter Biome Atmospheric Particles & Environmental Lighting Layer
    private func drawBiomeAtmosphere(_ ctx: inout GraphicsContext, boardW: CGFloat, boardH: CGFloat, tile T: CGFloat, time t: Double) {
        let animT = reduceMotion ? 0.0 : t
        let count = reduceMotion ? 8 : 18

        switch chapterId {
        case 1:
            // Ch.1 熄灯礁港: Drifting sea-mist ribbons + warm golden lantern fireflies
            for i in 0..<count {
                let seed = Double(i) * 1.73
                let x = CGFloat((sin(animT * 0.35 + seed) * 0.5 + 0.5)) * boardW
                let y = CGFloat(((seed * 0.29 - animT * 0.04).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardH
                let pulse = 0.25 + 0.55 * (sin(animT * 2.4 + seed * 2.1) * 0.5 + 0.5)
                let r: CGFloat = (i % 3 == 0) ? 2.6 : 1.7
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(0xFFD77A, pulse * 0.72)))
            }
        case 2:
            // Ch.2 潮汐石径: Tidal salt-spray motes whose flow responds to state.tide
            let speed = 0.05 + Double(state.tide) * 0.045
            for i in 0..<count {
                let seed = Double(i) * 2.17
                let x = CGFloat(((seed * 0.37 + animT * speed).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardW
                let y = CGFloat((sin(seed * 1.4 + animT * 0.9) * 0.5 + 0.5)) * boardH
                let r: CGFloat = (i % 4 == 0) ? 2.5 : 1.5
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(0x7DD3FC, 0.36)))
            }
        case 3:
            // Ch.3 晴雨镜林: Live Dual-Mode Weather (Major = sunlit berry petals; Minor = slanted rain streaks)
            if state.minor {
                for i in 0..<count {
                    let seed = Double(i) * 1.91
                    let fx = CGFloat(((seed * 0.43 - animT * 0.12).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardW
                    let fy = CGFloat(((seed * 0.27 + animT * 0.65).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardH
                    var drop = Path()
                    drop.move(to: CGPoint(x: fx, y: fy))
                    drop.addLine(to: CGPoint(x: fx - 3.5, y: fy + 10.5))
                    ctx.stroke(drop, with: .color(Color(0xCBD5E1, 0.35)), lineWidth: 1.1)
                }
            } else {
                for i in 0..<count {
                    let seed = Double(i) * 1.61
                    let fx = CGFloat(((seed * 0.31 + animT * 0.05 + sin(animT + seed) * 0.03).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardW
                    let fy = CGFloat(((seed * 0.47 + animT * 0.08).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardH
                    ctx.fill(Path(ellipseIn: CGRect(x: fx - 2.4, y: fy - 1.5, width: 4.8, height: 3.0)), with: .color(Color(0xFF7AA9, 0.48)))
                }
            }
        case 4:
            // Ch.4 悬音陶窟: Rising celadon & amber kiln updraft embers
            let boost = state.floatSteps > 0 ? 1.8 : 1.0
            for i in 0..<count {
                let seed = Double(i) * 2.33
                let x = CGFloat((sin(seed * 2.7 + animT * 0.6) * 0.5 + 0.5)) * boardW
                let y = CGFloat(((seed * 0.53 - animT * 0.09 * boost).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardH
                let col = (i % 2 == 0) ? Color(0x45E6BB, 0.52) : Color(0x6BB9FF, 0.45)
                ctx.fill(Path(ellipseIn: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)), with: .color(col))
            }
        case 5:
            // Ch.5 追忆回廊: Drifting iris-violet memory wisps
            for i in 0..<count {
                let seed = Double(i) * 1.87
                let x = CGFloat((cos(animT * 0.28 + seed) * 0.5 + 0.5)) * boardW
                let y = CGFloat((sin(animT * 0.42 + seed * 1.6) * 0.5 + 0.5)) * boardH
                let r: CGFloat = 2.0 + CGFloat(sin(animT * 2.0 + seed) * 0.8)
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(0xBCA3FF, 0.42)))
            }
        case 6:
            // Ch.6 踮脚风塔: High-altitude golden-blue wind streams
            for i in 0..<10 {
                let seed = Double(i) * 1.49
                let x = CGFloat(((seed * 0.31 + animT * 0.22).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardW
                let y = CGFloat(((seed * 0.71).truncatingRemainder(dividingBy: 1.0))) * boardH
                var streak = Path()
                streak.move(to: CGPoint(x: x - 16, y: y))
                streak.addQuadCurve(to: CGPoint(x: x + 16, y: y - 3), control: CGPoint(x: x, y: y - 6))
                ctx.stroke(streak, with: .color(Color(0xFFDF5E, 0.24)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }
        default:
            // Ch.7 百夜破晓: 7-note converging aurora motes + dawn radiance at Exit Arch when ready
            let palette: [UInt32] = [0xFF7B88, 0xFFB066, 0xFF7AA9, 0x45E6BB, 0x6BB9FF, 0xBCA3FF, 0xFFDF5E]
            for i in 0..<count {
                let seed = Double(i) * 1.57
                let x = CGFloat((sin(animT * 0.4 + seed) * 0.5 + 0.5)) * boardW
                let y = CGFloat(((seed * 0.41 - animT * 0.06).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * boardH
                let col = Color(palette[i % palette.count], 0.55)
                ctx.fill(Path(ellipseIn: CGRect(x: x - 2.1, y: y - 2.1, width: 4.2, height: 4.2)), with: .color(col))
            }
            if parsed.objectiveReady(state) {
                let ex = (CGFloat(parsed.exitPt.x) + 0.5) * T
                let ey = (CGFloat(parsed.exitPt.y) + 0.5) * T
                let dawnR = T * (2.2 + CGFloat(sin(animT * 2.2)) * 0.25)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: ex - dawnR, y: ey - dawnR, width: dawnR * 2, height: dawnR * 2)),
                    with: .radialGradient(Gradient(colors: [Color(0xFFD77A, 0.34), .clear]), center: CGPoint(x: ex, y: ey), startRadius: 0, endRadius: dawnR)
                )
            }
        }
    }
}
