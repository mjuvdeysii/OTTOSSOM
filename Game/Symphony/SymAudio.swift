import AVFoundation
import CoreHaptics
import UIKit

// MARK: - Core Haptics Custom Tactile Score (十二角色 · 八大和弦 · 潮汐与首领触觉谱)

struct SymHapticAtom: Equatable {
    let time: Double
    let duration: Double      // 0 = transient tap; > 0 = continuous texture
    let intensity: Float
    let sharpness: Float
}

struct SymHapticRecipe: Equatable {
    let id: String
    let label: String
    let atoms: [SymHapticAtom]
}

final class SymHaptics {
    static let shared = SymHaptics()

    private var engine: CHHapticEngine?
    private var engineReady = false

    private init() {}

    // MARK: - Canonical Tactile Recipes (12 IP Characters + Chords + Tide + Boss)

    static func buddyRecipe(for degree: Int) -> SymHapticRecipe {
        switch degree {
        case 1:
            // 1 Do 陶诺 (Taono): 陶钟余振 — 厚实敲击 + 温润低频钟鸣余韵
            return SymHapticRecipe(id: "buddy_1_do", label: "陶钟余振", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.74, sharpness: 0.26),
                SymHapticAtom(time: 0.03, duration: 0.28, intensity: 0.46, sharpness: 0.16),
                SymHapticAtom(time: 0.31, duration: 0.14, intensity: 0.18, sharpness: 0.12)
            ])
        case 2:
            // 2 Re 豆叩 (Doko): 木鱼脆响 — 干脆利落双连叩击
            return SymHapticRecipe(id: "buddy_2_re", label: "木鱼脆响", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.78, sharpness: 0.88),
                SymHapticAtom(time: 0.085, duration: 0.00, intensity: 0.54, sharpness: 0.92)
            ])
        case 3:
            // 3 Mi 拍咯 (Plokko): 不倒翁摇摆 — 轻盈左右摆荡 + 调式回正轻点
            return SymHapticRecipe(id: "buddy_3_mi", label: "不倒翁摇摆", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.56, sharpness: 0.45),
                SymHapticAtom(time: 0.05, duration: 0.18, intensity: 0.34, sharpness: 0.30),
                SymHapticAtom(time: 0.24, duration: 0.00, intensity: 0.62, sharpness: 0.68)
            ])
        case 4:
            // 4 Fa 呜嘟 (Udo): 陶笛气浪 — 柔和浮空吐息波
            return SymHapticRecipe(id: "buddy_4_fa", label: "陶笛气浪", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.16, intensity: 0.28, sharpness: 0.14),
                SymHapticAtom(time: 0.16, duration: 0.20, intensity: 0.56, sharpness: 0.20)
            ])
        case 5:
            // 5 Sol 壳咯 (Corllo): 海螺声束 — 三连螺旋递升脉冲 + 聚焦穿透尾波
            return SymHapticRecipe(id: "buddy_5_sol", label: "海螺声束", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.48, sharpness: 0.52),
                SymHapticAtom(time: 0.055, duration: 0.00, intensity: 0.64, sharpness: 0.66),
                SymHapticAtom(time: 0.11, duration: 0.00, intensity: 0.82, sharpness: 0.80),
                SymHapticAtom(time: 0.13, duration: 0.18, intensity: 0.42, sharpness: 0.60)
            ])
        case 6:
            // 6 La 钵莫 (Bomo): 手碟低频颤鸣 — 柔槌轻落 + 沉静双波泛音
            return SymHapticRecipe(id: "buddy_6_la", label: "手碟颤鸣", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.60, sharpness: 0.34),
                SymHapticAtom(time: 0.03, duration: 0.22, intensity: 0.42, sharpness: 0.22),
                SymHapticAtom(time: 0.25, duration: 0.16, intensity: 0.24, sharpness: 0.18)
            ])
        default:
            // 7 Ti 叮尖 (Tinki): 陀螺高频导音 — 清冽尖锐主击 + 高频余闪
            return SymHapticRecipe(id: "buddy_7_ti", label: "陀螺导音", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.86, sharpness: 0.96),
                SymHapticAtom(time: 0.055, duration: 0.00, intensity: 0.48, sharpness: 0.98)
            ])
        }
    }

    static func heroRecipe(for heroId: String) -> SymHapticRecipe {
        switch heroId {
        case "otto":
            // 奥托: 暖光灯丝渐亮
            return SymHapticRecipe(id: "hero_otto", label: "灯丝渐亮", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.18, intensity: 0.36, sharpness: 0.22),
                SymHapticAtom(time: 0.18, duration: 0.00, intensity: 0.68, sharpness: 0.48)
            ])
        case "moss":
            // 莫斯: 青苔藤蔓萌芽
            return SymHapticRecipe(id: "hero_moss", label: "藤蔓萌芽", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.58, sharpness: 0.38),
                SymHapticAtom(time: 0.08, duration: 0.16, intensity: 0.46, sharpness: 0.32)
            ])
        case "miemou":
            // 咩与哞: 潮水漫石（冷白瓷清脆水珠 + 沉静潮浪）
            return SymHapticRecipe(id: "hero_miemou", label: "潮水漫石", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.28, intensity: 0.44, sharpness: 0.18),
                SymHapticAtom(time: 0.15, duration: 0.00, intensity: 0.62, sharpness: 0.78)
            ])
        default:
            // 莫斯托: 歪王冠窃火心跳（调皮双搏心跳感）
            return SymHapticRecipe(id: "hero_mosto", label: "歪王冠窃火心跳", atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.78, sharpness: 0.56),
                SymHapticAtom(time: 0.125, duration: 0.00, intensity: 0.92, sharpness: 0.86)
            ])
        }
    }

    static func chordRecipe(isMinor: Bool, chordId: String? = nil) -> SymHapticRecipe {
        let sharpBase: Float = isMinor ? 0.42 : 0.68
        let peakIntensity: Float = (chordId == "octave_dawn") ? 0.96 : 0.86
        return SymHapticRecipe(
            id: "chord_\(chordId ?? (isMinor ? "minor" : "major"))",
            label: isMinor ? "小调和弦驻波" : "大调和弦驻波",
            atoms: [
                SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.55, sharpness: sharpBase),
                SymHapticAtom(time: 0.085, duration: 0.00, intensity: 0.72, sharpness: min(1.0, sharpBase + 0.12)),
                SymHapticAtom(time: 0.17, duration: 0.00, intensity: peakIntensity, sharpness: min(1.0, sharpBase + 0.22)),
                SymHapticAtom(time: 0.20, duration: 0.30, intensity: 0.48, sharpness: isMinor ? 0.24 : 0.38)
            ]
        )
    }

    static func tideRecipe(level: Int) -> SymHapticRecipe {
        let clamped = max(0, min(2, level))
        let intensity: Float = clamped == 0 ? 0.30 : (clamped == 1 ? 0.48 : 0.66)
        let dur: Double = clamped == 0 ? 0.22 : (clamped == 1 ? 0.28 : 0.36)
        return SymHapticRecipe(id: "tide_\(clamped)", label: "三石潮汐漫石", atoms: [
            SymHapticAtom(time: 0.00, duration: dur, intensity: intensity, sharpness: 0.16),
            SymHapticAtom(time: dur * 0.55, duration: 0.00, intensity: intensity + 0.14, sharpness: 0.46)
        ])
    }

    static func bossWarningRecipe() -> SymHapticRecipe {
        SymHapticRecipe(id: "boss_mechanic", label: "首领场地失律震颤", atoms: [
            SymHapticAtom(time: 0.00, duration: 0.00, intensity: 0.84, sharpness: 0.24),
            SymHapticAtom(time: 0.04, duration: 0.14, intensity: 0.58, sharpness: 0.18),
            SymHapticAtom(time: 0.19, duration: 0.00, intensity: 0.90, sharpness: 0.32)
        ])
    }

    // MARK: - Playback API

    func playBuddy(_ degree: Int) {
        play(Self.buddyRecipe(for: degree), fallback: .light)
    }

    func playHeroAction(_ heroId: String) {
        play(Self.heroRecipe(for: heroId), fallback: .light)
    }

    func playChordCrescendo(isMinor: Bool, chordId: String? = nil) {
        play(Self.chordRecipe(isMinor: isMinor, chordId: chordId), fallback: .success)
    }

    func playTideWave(level: Int) {
        play(Self.tideRecipe(level: level), fallback: .light)
    }

    func playBossMechanic() {
        play(Self.bossWarningRecipe(), fallback: .warn)
    }

    private enum FallbackKind { case light, warn, success }

    private func ensureEngine() -> CHHapticEngine? {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return nil }
        if engine == nil {
            do {
                let eng = try CHHapticEngine()
                eng.isAutoShutdownEnabled = true
                eng.resetHandler = { [weak self] in
                    self?.engineReady = false
                    try? self?.engine?.start()
                    self?.engineReady = true
                }
                eng.stoppedHandler = { [weak self] _ in
                    self?.engineReady = false
                }
                engine = eng
            } catch {
                return nil
            }
        }
        if !engineReady {
            do {
                try engine?.start()
                engineReady = true
            } catch {
                return nil
            }
        }
        return engine
    }

    private func play(_ recipe: SymHapticRecipe, fallback: FallbackKind) {
        guard Haptic.on else { return }
        guard let eng = ensureEngine() else {
            switch fallback {
            case .light: Haptic.light()
            case .warn: Haptic.warn()
            case .success: Haptic.success()
            }
            return
        }
        let events: [CHHapticEvent] = recipe.atoms.map { atom in
            let params = [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: atom.intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: atom.sharpness)
            ]
            if atom.duration > 0 {
                return CHHapticEvent(eventType: .hapticContinuous, parameters: params, relativeTime: atom.time, duration: atom.duration)
            } else {
                return CHHapticEvent(eventType: .hapticTransient, parameters: params, relativeTime: atom.time)
            }
        }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try eng.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            Haptic.light()
        }
    }
}

// MARK: - 100% Offline Procedural Felt-Piano, Kiln-Ceramic & Tidal Audio Engine

final class SymAudio {
    static let shared = SymAudio()
    static let loopBeats: Double = 64.0

    private let engine = AVAudioEngine()
    private let bgmPlayer = AVAudioPlayerNode()
    private var sfxPlayers: [AVAudioPlayerNode] = []
    private var sfxCursor = 0
    private var format: AVAudioFormat?
    private var started = false
    private var currentKey = ""
    private var lastScoreRequest: (chapter: Int, isMinor: Bool, isBoss: Bool)? = nil
    private var bgmCache: [String: AVAudioPCMBuffer] = [:]

    var soundOn: Bool {
        get { Sound.shared.enabled }
        set {
            Sound.shared.enabled = newValue
            Sound.shared.save()
            bgmPlayer.volume = (newValue && musicOn) ? 0.48 : 0
        }
    }

    var musicOn: Bool {
        get { Sound.shared.musicOn }
        set {
            Sound.shared.musicOn = newValue
            Sound.shared.save()
            bgmPlayer.volume = (soundOn && newValue) ? 0.48 : 0
        }
    }

    private init() {}

    static func chapterBPM(_ chapter: Int, isBoss: Bool = false) -> Double {
        let bpms: [Double] = [56, 60, 64, 70, 62, 66, 76, 68]
        let base = bpms[max(0, min(bpms.count - 1, chapter))]
        return isBoss ? (base * 1.08) : base
    }

    private func ensureStarted() {
        guard !started else { return }
        started = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let hwRate = engine.outputNode.inputFormat(forBus: 0).sampleRate
        let sr = hwRate > 0 ? hwRate : 44_100
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1) else { return }
        format = fmt

        engine.attach(bgmPlayer)
        engine.connect(bgmPlayer, to: engine.mainMixerNode, format: fmt)
        bgmPlayer.volume = (soundOn && musicOn) ? 0.48 : 0

        for _ in 0..<6 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: fmt)
            sfxPlayers.append(node)
        }
        engine.mainMixerNode.outputVolume = 0.9
        try? engine.start()

        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] n in
            guard let self, let raw = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .ended else { return }
            self.resumeAfterInterruption()
        }
        nc.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self, !self.engine.isRunning else { return }
            self.resumeAfterInterruption()
        }
    }

    private func resumeAfterInterruption() {
        try? AVAudioSession.sharedInstance().setActive(true)
        try? engine.start()
        if let req = lastScoreRequest {
            currentKey = ""
            playScore(chapter: req.chapter, isMinor: req.isMinor, isBoss: req.isBoss)
        }
    }

    func stopBGM() {
        currentKey = ""
        lastScoreRequest = nil
        if started { bgmPlayer.stop() }
    }

    /// Plays one of 8 procedural 64-beat dual-variation chamber scores (0 = Tidestone Haven, 1..7 = Chapters 1..7),
    /// modulating Major/Minor in real time and layering ceramic frame-drum tension during Boss duels.
    func playScore(chapter: Int, isMinor: Bool, isBoss: Bool = false) {
        ensureStarted()
        let key = "\(chapter)_\(isMinor ? "m" : "M")_\(isBoss ? "B" : "E")"
        lastScoreRequest = (chapter, isMinor, isBoss)
        guard key != currentKey, let fmt = format, engine.isRunning else { return }
        currentKey = key
        bgmPlayer.stop()

        if let cached = bgmCache[key] {
            bgmPlayer.scheduleBuffer(cached, at: nil, options: [.loops], completionHandler: nil)
            bgmPlayer.volume = (soundOn && musicOn) ? 0.48 : 0
            bgmPlayer.play()
            return
        }

        let sr = fmt.sampleRate
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let buf = Self.renderChapterLoop(chapter: chapter, isMinor: isMinor, isBoss: isBoss, sr: sr, fmt: fmt) else { return }
            DispatchQueue.main.async {
                guard let self, self.currentKey == key else { return }
                self.bgmCache[key] = buf
                self.bgmPlayer.scheduleBuffer(buf, at: nil, options: [.loops], completionHandler: nil)
                self.bgmPlayer.volume = (self.soundOn && self.musicOn) ? 0.48 : 0
                self.bgmPlayer.play()
            }
        }
    }

    /// Plays an expressive kiln-ceramic + felt-piano note for Scale Buddy 1..7 with coastal gallery slapback echo.
    func playDegree(_ degree: Int, isMinor: Bool) {
        guard soundOn else { return }
        ensureStarted()
        guard let fmt = format, engine.isRunning else { return }
        let midi = Self.degreeToMidi(degree, isMinor: isMinor, octaveOffset: 12)
        guard let buf = Self.renderCeramicNote(midi: midi, degree: degree, dur: 0.72, vol: 0.16, sr: fmt.sampleRate, fmt: fmt) else { return }
        scheduleSFX(buf)
    }

    /// Plays a rich arpeggiated 3-note + octave harmonic chord burst with ceramic hall resonance.
    func playChord(_ degrees: [Int], isMinor: Bool) {
        guard soundOn else { return }
        ensureStarted()
        guard let fmt = format, engine.isRunning else { return }
        let midis = degrees.map { Self.degreeToMidi($0, isMinor: isMinor, octaveOffset: 12) } + [72]
        guard let buf = Self.renderArpeggio(midis: midis, stepGap: 0.085, noteDur: 1.15, vol: 0.14, sr: fmt.sampleRate, fmt: fmt) else { return }
        scheduleSFX(buf)
    }

    func playTideShift(level: Int) {
        guard soundOn else { return }
        ensureStarted()
        guard let fmt = format, engine.isRunning else { return }
        let base = level == 0 ? [55, 52, 48] : level == 1 ? [48, 52, 55] : [48, 55, 60]
        guard let buf = Self.renderArpeggio(midis: base, stepGap: 0.07, noteDur: 0.62, vol: 0.12, sr: fmt.sampleRate, fmt: fmt) else { return }
        scheduleSFX(buf)
    }

    func playStep() {
        Sound.shared.step()
    }

    func playSuccess() {
        playChord([1, 3, 5], isMinor: false)
    }

    private func scheduleSFX(_ buf: AVAudioPCMBuffer) {
        guard !sfxPlayers.isEmpty else { return }
        let p = sfxPlayers[sfxCursor % sfxPlayers.count]
        sfxCursor += 1
        p.stop()
        p.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
        p.play()
    }

    // MARK: - Synthesis Math

    static func degreeToMidi(_ degree: Int, isMinor: Bool, octaveOffset: Int = 0) -> Int {
        let majorOffsets = [0, 2, 4, 5, 7, 9, 11]
        let minorOffsets = [0, 2, 3, 5, 7, 8, 10]
        let idx = max(0, min(6, degree - 1))
        let semi = isMinor ? minorOffsets[idx] : majorOffsets[idx]
        return 60 + semi + octaveOffset
    }

    private static func midiHz(_ m: Double) -> Double {
        440.0 * pow(2.0, (m - 69.0) / 12.0)
    }

    /// Applies a subtle 2-tap damped kiln-gallery slapback echo so mono synthesis breathes with acoustic depth.
    private static func applyCeramicEcho(_ out: UnsafeMutablePointer<Float>, count: Int, sr: Double, wrap: Bool) {
        let tap1 = Int(0.21 * sr)
        let tap2 = Int(0.42 * sr)
        guard count > tap2 else { return }
        var dry = [Float](repeating: 0, count: count)
        for i in 0..<count { dry[i] = out[i] }
        for i in 0..<count {
            let s1: Float
            let s2: Float
            if wrap {
                s1 = dry[(i - tap1 + count) % count]
                s2 = dry[(i - tap2 + count) % count]
            } else {
                s1 = i >= tap1 ? dry[i - tap1] : 0
                s2 = i >= tap2 ? dry[i - tap2] : 0
            }
            out[i] = dry[i] + s1 * 0.22 + s2 * 0.10
        }
    }

    private static func renderCeramicNote(midi: Int, degree: Int, dur: Double, vol: Float, sr: Double, fmt: AVAudioFormat) -> AVAudioPCMBuffer? {
        let count = Int((dur + 0.44) * sr)
        guard count > 0, let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(count)) else { return nil }
        buf.frameLength = AVAudioFrameCount(count)
        let out = buf.floatChannelData![0]
        for i in 0..<count { out[i] = 0 }
        let noteSamples = Int(dur * sr)
        let f = midiHz(Double(midi))
        // Different overtone ratios per kiln instrument (bell, mokugyo, tumbler, ocarina, conch, handpan, top)
        let overtoneRatio: Double = (degree == 1 || degree == 6) ? 2.0 : (degree == 2 ? 2.76 : (degree == 4 ? 1.5 : 3.0))
        let decayRate: Double = (degree == 2) ? 9.5 : (degree == 4 ? 3.2 : 5.0)

        var ph1 = 0.0, ph2 = 0.0, ph3 = 0.0
        for i in 0..<noteSamples {
            let t = Double(i) / sr
            let attack = min(1.0, t / (degree == 4 ? 0.035 : 0.005))
            let env = attack * exp(-t * decayRate)
            ph1 += f / sr
            ph2 += (f * overtoneRatio) / sr
            ph3 += (f * 0.5) / sr
            let feltHammer = t < 0.012 ? Double.random(in: -0.18...0.18) * (1.0 - t / 0.012) : 0.0
            let wave = sin(2.0 * .pi * ph1) + 0.28 * sin(2.0 * .pi * ph2) * exp(-t * 8.0) + 0.16 * sin(2.0 * .pi * ph3) + feltHammer
            out[i] = Float(wave * env) * vol
        }
        applyCeramicEcho(out, count: count, sr: sr, wrap: false)
        for i in 0..<count { out[i] = tanhf(out[i] * 1.25) / 1.25 }
        return buf
    }

    private static func renderArpeggio(midis: [Int], stepGap: Double, noteDur: Double, vol: Float, sr: Double, fmt: AVAudioFormat) -> AVAudioPCMBuffer? {
        let totalSec = Double(max(0, midis.count - 1)) * stepGap + noteDur + 0.44
        let total = Int(totalSec * sr)
        guard total > 0, let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(total)) else { return nil }
        buf.frameLength = AVAudioFrameCount(total)
        let out = buf.floatChannelData![0]
        for i in 0..<total { out[i] = 0 }

        for (idx, m) in midis.enumerated() {
            let startSample = Int(Double(idx) * stepGap * sr)
            let len = Int(noteDur * sr)
            let f = midiHz(Double(m))
            var p1 = 0.0, p2 = 0.0
            for i in 0..<len where startSample + i < total {
                let t = Double(i) / sr
                let env = min(1.0, t / 0.008) * exp(-t * 3.6)
                p1 += f / sr
                p2 += (f * 2.0) / sr
                let w = sin(2.0 * .pi * p1) + 0.26 * sin(2.0 * .pi * p2) * exp(-t * 6.5)
                out[startSample + i] += Float(w * env) * vol
            }
        }
        applyCeramicEcho(out, count: total, sr: sr, wrap: false)
        for i in 0..<total { out[i] = tanhf(out[i] * 1.3) / 1.3 }
        return buf
    }

    private static func renderChapterLoop(chapter: Int, isMinor: Bool, isBoss: Bool, sr: Double, fmt: AVAudioFormat) -> AVAudioPCMBuffer? {
        let bpm = chapterBPM(chapter, isBoss: isBoss)
        let beats = loopBeats
        let beatSec = 60.0 / bpm
        let total = Int(beats * beatSec * sr)
        guard total > 0, let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(total)) else { return nil }
        buf.frameLength = AVAudioFrameCount(total)
        let out = buf.floatChannelData![0]
        for i in 0..<total { out[i] = 0 }

        // Gentle ocean tide breath bed underneath all archipelago chapters
        var windFilter: Float = 0
        for i in 0..<total {
            let t = Double(i) / sr
            let swell = Float(0.5 + 0.5 * sin(2.0 * .pi * t / (8.0 * beatSec)))
            windFilter += (Float.random(in: -1...1) - windFilter) * 0.015
            out[i] = windFilter * (0.007 + 0.007 * swell)
        }

        // Section A (Beats 0..31) chapter-specific melodic motifs in Scale Degrees
        let motifs: [[(beat: Double, dur: Double, deg: Int, oct: Int)]] = [
            // 0: Tidestone Haven
            [(0, 2, 1, 0), (2, 2, 5, 0), (4, 3, 3, 1), (7, 1, 2, 1), (8, 4, 1, 1), (12, 2, 6, 0), (14, 2, 5, 0),
             (16, 2, 1, 0), (18, 2, 3, 1), (20, 3, 5, 1), (23, 1, 4, 1), (24, 4, 3, 1), (28, 4, 1, 1)],
            // 1: Dimmed Harbour
            [(0, 2, 1, 0), (2, 1, 2, 0), (3, 1, 3, 0), (4, 3, 5, 0), (8, 2, 4, 0), (10, 2, 3, 0), (12, 4, 2, 0),
             (16, 2, 1, 0), (18, 2, 5, 0), (20, 2, 6, 0), (22, 2, 5, 0), (24, 4, 3, 0), (28, 4, 1, 0)],
            // 2: Intertidal Causeway
            [(0, 1.5, 1, 1), (1.5, 1.5, 2, 1), (3, 1, 5, 0), (4, 3, 3, 1), (8, 1.5, 4, 1), (9.5, 1.5, 3, 1), (11, 1, 2, 1), (12, 4, 5, 0),
             (16, 1.5, 6, 0), (17.5, 1.5, 1, 1), (19, 1, 2, 1), (20, 4, 3, 1), (24, 2, 2, 1), (26, 2, 5, 0), (28, 4, 1, 1)],
            // 3: Bimodal Canopy
            [(0, 1, 3, 1), (1, 1, 5, 1), (2, 2, 6, 1), (4, 2, 5, 1), (6, 2, 3, 1), (8, 1, 4, 1), (9, 1, 3, 1), (10, 2, 2, 1), (12, 4, 1, 1),
             (16, 1, 3, 1), (17, 1, 2, 1), (18, 2, 1, 1), (20, 2, 7, 0), (22, 2, 1, 1), (24, 3, 5, 0), (28, 4, 1, 1)],
            // 4: Suspended Caverns
            [(0, 3, 4, 1), (3, 1, 3, 1), (4, 4, 5, 1), (8, 3, 4, 1), (11, 1, 2, 1), (12, 4, 1, 1),
             (16, 2, 5, 0), (18, 2, 1, 1), (20, 3, 4, 1), (24, 4, 5, 1), (28, 4, 1, 1)],
            // 5: Cloister of Echoes
            [(0, 2, 6, 0), (2, 2, 3, 1), (4, 2, 2, 1), (6, 2, 1, 1), (8, 2, 6, 0), (10, 2, 4, 1), (12, 4, 3, 1),
             (16, 2, 6, 0), (18, 2, 5, 1), (20, 2, 4, 1), (22, 2, 3, 1), (24, 2, 2, 1), (26, 2, 7, 0), (28, 4, 1, 1)],
            // 6: Spire of 7th Degree
            [(0, 1, 5, 1), (1, 1, 6, 1), (2, 2, 7, 1), (4, 2, 5, 1), (6, 2, 1, 2), (8, 2, 7, 1), (10, 2, 5, 1), (12, 4, 6, 1),
             (16, 1, 4, 1), (17, 1, 5, 1), (18, 2, 7, 1), (20, 4, 1, 2), (24, 2, 7, 1), (26, 2, 5, 1), (28, 4, 1, 1)],
            // 7: Great Octave Dawn
            [(0, 2, 1, 1), (2, 2, 3, 1), (4, 2, 5, 1), (6, 2, 1, 2), (8, 2, 7, 1), (10, 2, 6, 1), (12, 4, 5, 1),
             (16, 2, 4, 1), (18, 2, 3, 1), (20, 2, 2, 1), (22, 2, 5, 1), (24, 2, 7, 1), (26, 2, 1, 2), (28, 4, 1, 1)]
        ]

        // Warm harmonic pad progression across both Section A (0..31) and Section B (32..63)
        let padProgA = [(0.0, 1), (4.0, 6), (8.0, 4), (12.0, 5), (16.0, 1), (20.0, 3), (24.0, 4), (28.0, 5)]
        let padProgB = [(32.0, 6), (36.0, 4), (40.0, 1), (44.0, 5), (48.0, 4), (52.0, 2), (56.0, 5), (60.0, 1)]
        for (b0, rootDeg) in padProgA + padProgB {
            for thirdOffset in [0, 2, 4] {
                let deg = ((rootDeg - 1 + thirdOffset) % 7) + 1
                let midi = degreeToMidi(deg, isMinor: isMinor, octaveOffset: -12)
                let f = midiHz(Double(midi))
                let s0 = Int(b0 * beatSec * sr)
                let len = Int(4.2 * beatSec * sr)
                var ph = 0.0
                for i in 0..<len {
                    let t = Double(i) / sr
                    let env = sin(.pi * min(1.0, t / (4.2 * beatSec)))
                    ph += f / sr
                    let w = sin(2.0 * .pi * ph) + 0.18 * sin(4.0 * .pi * ph)
                    out[(s0 + i) % total] += Float(w * env) * 0.022
                }
            }
        }

        // Section B warm kiln sub-bass root pulse (every 4 beats in Beats 32..63)
        for (b0, rootDeg) in padProgB {
            let midi = degreeToMidi(rootDeg, isMinor: isMinor, octaveOffset: -24)
            let f = midiHz(Double(midi))
            let s0 = Int(b0 * beatSec * sr)
            let len = Int(3.6 * beatSec * sr)
            var ph = 0.0
            for i in 0..<len {
                let t = Double(i) / sr
                let env = min(1.0, t / 0.08) * exp(-t * 0.9)
                ph += f / sr
                out[(s0 + i) % total] += Float(sin(2.0 * .pi * ph) * env) * 0.044
            }
        }

        let seq = motifs[max(0, min(motifs.count - 1, chapter))]

        // Section A (Beats 0..31): Primary felt-piano voice
        for note in seq {
            let midi = degreeToMidi(note.deg, isMinor: isMinor, octaveOffset: note.oct * 12)
            let f = midiHz(Double(midi))
            let s0 = Int(note.beat * beatSec * sr)
            let len = Int((note.dur * beatSec + 0.45) * sr)
            var p1 = 0.0, p2 = 0.0
            for i in 0..<len {
                let t = Double(i) / sr
                let env = min(1.0, t / 0.015) * exp(-t * 2.8)
                p1 += f / sr
                p2 += (f * 2.0) / sr
                let w = sin(2.0 * .pi * p1) + 0.24 * sin(2.0 * .pi * p2) * exp(-t * 5.0)
                out[(s0 + i) % total] += Float(w * env) * 0.064
            }
        }

        // Section B (Beats 32..63): Expressive variation + sparkling ceramic bell counter-melody
        for (idx, note) in seq.enumerated() {
            // Softened primary voice on beats 32..63
            let midi = degreeToMidi(note.deg, isMinor: isMinor, octaveOffset: note.oct * 12)
            let f = midiHz(Double(midi))
            let s0 = Int((note.beat + 32.0) * beatSec * sr)
            let len = Int((note.dur * beatSec + 0.45) * sr)
            var p1 = 0.0, p2 = 0.0
            for i in 0..<len {
                let t = Double(i) / sr
                let env = min(1.0, t / 0.018) * exp(-t * 3.0)
                p1 += f / sr
                p2 += (f * 2.0) / sr
                let w = sin(2.0 * .pi * p1) + 0.20 * sin(2.0 * .pi * p2) * exp(-t * 5.5)
                out[(s0 + i) % total] += Float(w * env) * 0.048
            }

            // Counter-melody bell arpeggio (upper 3rd/5th harmony offset by half a beat)
            if idx % 2 == 0 {
                let harmonyDeg = ((note.deg - 1 + (idx % 4 == 0 ? 2 : 4)) % 7) + 1
                let bellMidi = degreeToMidi(harmonyDeg, isMinor: isMinor, octaveOffset: (note.oct + 1) * 12)
                let bf = midiHz(Double(bellMidi))
                let bs0 = Int((note.beat + 32.5) * beatSec * sr)
                let blen = Int(0.55 * sr)
                var bp1 = 0.0, bp2 = 0.0
                for i in 0..<blen {
                    let t = Double(i) / sr
                    let env = min(1.0, t / 0.006) * exp(-t * 5.6)
                    bp1 += bf / sr
                    bp2 += (bf * 2.76) / sr
                    let w = sin(2.0 * .pi * bp1) + 0.22 * sin(2.0 * .pi * bp2) * exp(-t * 9.0)
                    out[(bs0 + i) % total] += Float(w * env) * 0.032
                }
            }
        }

        // Boss Duel Tension Layer: restrained ceramic frame-drum ostinato on Beats 1, 2.5, 3
        if isBoss {
            var b = 0.0
            while b < beats {
                let hits: [(offset: Double, f0: Double, vol: Float)] = [
                    (0.0, 118.0, 0.085),
                    (1.5, 146.0, 0.055),
                    (2.0, 108.0, 0.072),
                    (3.5, 165.0, 0.048)
                ]
                for h in hits {
                    let hs0 = Int((b + h.offset) * beatSec * sr)
                    let hlen = Int(0.14 * sr)
                    var ph = 0.0
                    for i in 0..<hlen {
                        let t = Double(i) / sr
                        let freq = h.f0 * (1.0 - 0.32 * min(1.0, t / 0.12))
                        ph += freq / sr
                        let env = min(1.0, t / 0.004) * exp(-t * 16.0)
                        out[(hs0 + i) % total] += Float(sin(2.0 * .pi * ph) * env) * h.vol
                    }
                }
                b += 4.0
            }
        }

        applyCeramicEcho(out, count: total, sr: sr, wrap: true)
        for i in 0..<total { out[i] = tanhf(out[i] * 1.32) / 1.32 }
        return buf
    }
}
