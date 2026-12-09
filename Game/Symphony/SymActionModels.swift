import Foundation
import SwiftUI

// MARK: - OTTOSSOM v3.0 Direction A: One-Thumb Real-Time Action + 7-Note Orbital Scale Roguelite Models

/// Illustrated Cold-Open Prologue cards shown before the very first expedition (or via 1-tap replay)
/// so cold first-time players immediately grasp the world, characters, and core fantasy in 12 seconds.
struct SymPrologueSlide: Identifiable, Equatable {
    let id: Int
    let artName: String
    let eyebrow: String
    let title: String
    let body: String
    let cta: String

    static let openingSlides: [SymPrologueSlide] = [
        SymPrologueSlide(
            id: 0,
            artName: "v_prologue",
            eyebrow: "第一百个没有日出的夜晚",
            title: "失律的黑雾漫过了群岛",
            body: "太阳并不是坏了——它只是连续照耀了太久，躲进天穹深处不敢合眼。失去节拍的黑雾化作杂音怪，熄灭了海港所有的引航灯。",
            cta: "下一页"
        ),
        SymPrologueSlide(
            id: 1,
            artName: "v_lamp",
            eyebrow: "四位伙伴的守夜远征",
            title: "单指滑动，提灯破雾",
            body: "按住屏幕任意位置拖动即可自由走位：奥托暖灯融冰点灯、莫斯翻滚生藤推石、咩与哞唤潮弹反声波、莫斯托蝠翼闪现飞越深水。",
            cta: "下一页"
        ),
        SymPrologueSlide(
            id: 2,
            artName: "v_town",
            eyebrow: "七枚会唱歌的窑陶音符",
            title: "环绕星轨自动奏响和弦",
            body: "找回 Do 到 Ti 七只音高小陶偶，它们会像行星一样环绕在你身边自动发射音律飞弹！拾取星屑升级「三选一窑火赐福」，合奏破晓大招！",
            cta: "提灯出发 · 开始手把手序章"
        )
    ]
}

/// Interactive step-by-step live spotlight onboarding phases during Stage 1 (`c1_s1`) or Tutorial Replay.
/// Teaches ONE action at a time with an animated Ghost Hand and plain Chinese callouts (zero code letters!).
enum SymOnboardingPhase: Int, Equatable {
    case dragToBeacon = 0       // Step 1/4: Press & drag anywhere to walk Otto to the dimmed beacon lantern
    case wakeTaonoBuddy = 1     // Step 2/4: Walk up to shivering red bell [1 Do Taono] to recruit orbital ring
    case orbitalAndDash = 2     // Step 3/4: Watch Taono auto-fire at motes + tap Dash button & pick first 3-choice boon
    case castChordAndPortal = 3 // Step 4/4: Tap glowing Super-Chord Ultimate & walk into golden Dawn Portal
    case completed = 4

    var stepBadge: String {
        switch self {
        case .dragToBeacon: return "新手引导 1 / 4 · 单指自由走位"
        case .wakeTaonoBuddy: return "新手引导 2 / 4 · 唤醒环绕音符"
        case .orbitalAndDash: return "新手引导 3 / 4 · 自动攻击与冲刺特技"
        case .castChordAndPortal: return "新手引导 4 / 4 · 和弦大招与过关拱门"
        case .completed: return ""
        }
    }

    var instruction: String {
        switch self {
        case .dragToBeacon:
            return "按住屏幕任意位置拖动，控制奥托走到前方「熄灭的引航灯」旁，暖光会自动点亮它！"
        case .wakeTaonoBuddy:
            return "冰门已融化！走过去触碰发抖的红陶小钟「1 Do · 陶诺」，让它飞入你的环绕星轨！"
        case .orbitalAndDash:
            return "靠近杂音怪会自动环绕攻击！点右下角金色「冲刺特技」震飞它们并拾取蓝色星屑升级！"
        case .castChordAndPortal:
            return "和弦能量已满！点右下角闪烁的「奏响和弦」清场，再走入最上方的金色「破晓拱门」过关！"
        case .completed:
            return ""
        }
    }
}

/// Visual Field Guide topics accessible anytime from the top-right `? 指南` button.
struct SymFieldGuideTopic: Identifiable, Equatable {
    let id: String
    let icon: String
    let title: String
    let summary: String
    let bullets: [String]

    static let all: [SymFieldGuideTopic] = [
        SymFieldGuideTopic(
            id: "controls",
            icon: "hand.draw.fill",
            title: "单指操作与黄金风标",
            summary: "单手即可完成走位、机关互动、闪避弹反与大招释放，脚下金色箭头永远指向下一个目标。",
            bullets: [
                "自由移动：按住屏幕任意位置拖动，浮空摇杆会自动跟手移动角色。",
                "自动机关：无需找复杂按键——走近引航灯自动点亮、走近断涧自动长出藤桥、撞向圆石自动滚动。",
                "冲刺与弹反：点右下角「冲刺特技」（或在画面快速轻点一下）可无敌闪避并消散/反弹敌方弹幕！",
                "切换领队：点左下角伙伴头像可随时无缝换人上场，并释放登场震波。"
            ]
        ),
        SymFieldGuideTopic(
            id: "heroes",
            icon: "sparkles",
            title: "四位领队专属特技",
            summary: "四位主角拥有截然不同的场地通行能力与冲刺战技，遇到对应地形切换事半功倍。",
            bullets: [
                "奥托（百夜守灯人）：周身琥珀暖光圈自动融化寒霜冰门；冲刺释放暖光震波消弹并加护盾。",
                "莫斯（苔石生芽小孩）：走近断涧自动催生薄荷藤桥，可推动共鸣石球入槽；翻滚冲刺撞碎晶簇并眩晕敌人。",
                "咩与哞（冷白瓷与深靛陶双子）：走近沉水古桥自动唤潮托起石路；冲刺羊角声波可将首领金色音球三倍弹反！",
                "莫斯托（歪王冠小魔王）：蝠翼可直接飞越黑水与深渊，大范围磁吸星屑；冲刺瞬移并发射三枚追踪紫焰。"
            ]
        ),
        SymFieldGuideTopic(
            id: "orbitals",
            icon: "music.quarternote.3",
            title: "七只窑陶伙伴环绕星轨",
            summary: "已唤醒的音高伙伴会围绕你旋转飞行，随音乐节拍自动开火，升级星级可解锁双发与超武质变。",
            bullets: [
                "1 Do 陶诺（红陶钟）：周期性敲出环形钟震波击退近身怪并补充护盾。",
                "2 Re 豆叩（小木鱼）：高频连射暖杏音豆，在敌群之间连续弹跳。",
                "3 Mi 拍咯（不倒翁）：交替洒出晴昼回血金瓣与雨夜破甲音针。",
                "4 Fa 呜嘟（青陶笛）：张开影青减速风泡，令逼近的敌方弹幕与突进怪大幅变慢。",
                "5 Sol 壳咯（螺旋贝）：发射超远贯穿激光，击中场地水晶棱镜会分裂出十字光网！",
                "6 La 钵莫（紫手碟）& 7 Ti 叮尖（金陀螺）：钵莫在脚印铺设紫雾音爆阵，叮尖化作黄金回旋飞刃锁定首领！"
            ]
        ),
        SymFieldGuideTopic(
            id: "chords",
            icon: "wand.and.stars",
            title: "三选一窑火赐福与八大和弦",
            summary: "击败杂音怪拾取蓝色共鸣星屑即可在关卡内快速升级，自由构筑属于你的音律流派。",
            bullets: [
                "窑火赐福（三选一）：每次升级或开启宝箱时从 3 张强化卡中任选 1 张（召唤新音符、升至三星或解锁弹反/连锁词条）。",
                "和弦共鸣大招：右下角和弦槽蓄满后点击释放全屏大招（如 1-3-5 归家大三和弦回血清屏、2-5-7 破晓属音三道贯天激光、7-1-5 八度破晓流星雨）。",
                "灯塔港永久成长：过关获得的共鸣陶片可在「石候灯塔港 · 釉器坊」烧制 16 件永久佩戴釉器，挑战无尽回响幸存者试炼。"
            ]
        )
    ]
}

// MARK: - 18 Musical Roguelite Harmonic Boons (窑火共鸣赐福 · 三选一构筑池)

enum SymBoonCategory: String, Equatable {
    case buddy = "音轨伙伴"
    case skill = "领队战技"
    case synergy = "和弦增幅"
    case survival = "续航守护"

    var tintHex: UInt32 {
        switch self {
        case .buddy: return 0x6BB9FF
        case .skill: return 0xF2C062
        case .synergy: return 0xBCA3FF
        case .survival: return 0x45E6BB
        }
    }
}

struct SymHarmonicBoon: Identifiable, Equatable {
    let id: String
    let category: SymBoonCategory
    let icon: String
    let title: String
    let subtitle: String
    let buddyDegree: Int?

    static let passivePool: [SymHarmonicBoon] = [
        SymHarmonicBoon(
            id: "boon_orbit_speed", category: .synergy, icon: "hurricane",
            title: "急板双生星轨", subtitle: "环绕音符旋转与开火频率 +35%，音符本体撞到敌人也会造成高额震退伤害", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_ricochet", category: .synergy, icon: "arrow.triangle.branch",
            title: "连珠回响弹射", subtitle: "所有音符飞弹命中后额外弹射 +2 次，每次弹射伤害递增 18%", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_lantern_nova", category: .skill, icon: "sun.max.circle.fill",
            title: "琥珀扩光灯芯", subtitle: "冲刺特技震波范围扩大 40%、冷却缩短 25%，每次冲刺获得 12 点暖光护盾", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_parry_reflect", category: .skill, icon: "shield.lefthalf.filled.badge.checkmark",
            title: "冷白瓷弹反镜", subtitle: "冲刺时碰到的所有敌方弹幕都会化作黄金追踪音箭三倍奉还！", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_magnet_bolt", category: .synergy, icon: "bolt.circle.fill",
            title: "拾音导引落雷", subtitle: "星屑磁吸范围翻倍；每拾取 4 颗星屑自动向附近强敌劈下一道金色八度落雷", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_prism_beam", category: .synergy, icon: "rays",
            title: "宣瓷螺旋超载", subtitle: "每隔 3.2 秒自动向最近首领或敌群射出一道贯穿全场的螺旋蓝光束", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_echo_mine", category: .skill, icon: "waveform.circle.fill",
            title: "紫雾踏步余音", subtitle: "每次冲刺在起点与终点各留下一枚紫陶泛音阵，0.7 秒后范围炸裂", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_slow_field", category: .survival, icon: "wind.circle.fill",
            title: "影青凝滞风幕", subtitle: "周围 175 范围内的敌人与弹幕速度降低 38%，从容穿缝走位", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_crit_crown", category: .skill, icon: "crown.fill",
            title: "歪王冠暴击火羽", subtitle: "全体攻击暴击率 +28%，暴击时额外迸发两颗追踪紫焰火星", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_chord_haste", category: .synergy, icon: "sparkles",
            title: "八度共鸣极速", subtitle: "和弦大招充能速度 +50%，施放和弦大招后立即返还 30% 能量并刷新冲刺", buddyDegree: nil
        ),
        SymHarmonicBoon(
            id: "boon_kelp_vitality", category: .survival, icon: "leaf.circle.fill",
            title: "薄荷海带暖汤", subtitle: "最大生命 +35，立即恢复 60% 生命，并获得每秒 +3 持续回血", buddyDegree: nil
        )
    ]

    static func buddyBoon(degree: Int, currentRank: Int) -> SymHarmonicBoon? {
        guard let b = SymData.buddy(degree) else { return nil }
        if currentRank <= 0 {
            return SymHarmonicBoon(
                id: "buddy_\(degree)",
                category: .buddy,
                icon: "music.note.list",
                title: "召唤【\(b.degree) \(b.solfege) · \(b.name)】",
                subtitle: "加入环绕星轨（★1）：\(b.fieldDesc)",
                buddyDegree: degree
            )
        } else {
            let nextRank = currentRank + 1
            return SymHarmonicBoon(
                id: "buddy_\(degree)",
                category: .buddy,
                icon: "star.circle.fill",
                title: "升星【\(b.degree) \(b.solfege) · \(b.name)】→ ★\(nextRank)",
                subtitle: "★\(nextRank) 质变：\(b.fieldSkill)威力 +45%、射速加快并增加多重音弹共鸣！",
                buddyDegree: degree
            )
        }
    }
}

// MARK: - Real-Time World Entities, Interactive Props & Telegraphs

enum SymActionPropKind: Equatable {
    case beaconLantern          // 引航音灯：走近暖光自动点亮，驱散迷雾并计入过关目标
    case frostBarrier           // 寒霜冰门：奥托暖光走近或火焰/激光命中即可融化打开通路
    case vineChasm              // 断栈藤涧：莫斯走近自动生出薄荷藤桥（莫斯托可直接飞越）
    case tidalCauseway          // 沉水礁桥：咩与哞走近自动唤潮升起石桥（或随海潮自动浮现）
    case crystalCluster         // 脆晶音簇：冲刺撞击或音轨射击震碎，爆出大量星屑与和弦能量
    case resonanceBoulder       // 共鸣圆石：角色贴靠即可顺滑滚入金色符文底座
    case runeSocket             // 符文底座：滚入圆石或站上即可解除封印石闸
    case sealGate               // 封印石闸：底座激活或区域引航灯点亮后自动降下开启
    case echoPrism              // 水晶回音棱镜：任何我方音弹命中立即向十字四方分裂发射贯穿激光！
    case buddyCradle(Int)       // 迷路音符伙伴：走近立即唤醒该音高伙伴飞入环绕星轨！
    case treasureChest(String?) // 窑藏宝箱：走近开启爆出共鸣陶片并触发一次「三选一窑火赐福」
    case loreStele(String)      // 青苔古谱碑：走近自动拓印碑文浮现非打断铭文卡
    case healingHearth          // 海带暖茶炉：走近回满半管生命并赋予加速暖流
    case dawnPortal             // 破晓传送拱门：达成岛屿目标后金光开启，走入即可通关！
}

struct SymActionProp: Identifiable, Equatable {
    let id: String
    var kind: SymActionPropKind
    var pos: CGPoint
    var radius: CGFloat
    var activated: Bool = false
    var progress: Double = 0.0   // 0..1 smooth proximity activation progress
    var hp: Double = 40.0
    var maxHP: Double = 40.0

    var labelText: String? {
        switch kind {
        case .beaconLantern:
            return activated ? nil : "熄灭的引航灯 · 走近点亮"
        case .frostBarrier:
            return activated ? nil : "寒霜冰门 · 奥托走近融化"
        case .vineChasm:
            return activated ? nil : "断栈藤涧 · 莫斯走近生藤"
        case .tidalCauseway:
            return activated ? nil : "沉水古桥 · 咩与哞走近升桥"
        case .crystalCluster:
            return activated ? nil : "脆晶簇 · 冲刺或音弹击碎"
        case .resonanceBoulder:
            return activated ? "已归位" : "共鸣圆石 · 推向金色底座"
        case .runeSocket:
            return activated ? nil : "金色底座"
        case .sealGate:
            return activated ? nil : "封印石门 · 解开附近机关开启"
        case .echoPrism:
            return "回音棱镜 · 射击分裂十字激光"
        case .buddyCradle(let deg):
            if activated { return nil }
            let name = SymData.buddy(deg)?.name ?? "音符伙伴"
            return "迷路的\(name) · 走近唤醒"
        case .treasureChest:
            return activated ? nil : "窑火宝箱 · 走近开启赐福"
        case .loreStele:
            return activated ? nil : "古谱石碑 · 走近拓印"
        case .healingHearth:
            return activated ? nil : "暖茶篝火 · 走近回血"
        case .dawnPortal:
            return activated ? "破晓拱门 · 走入过关！" : "破晓拱门 · 完成上方目标后开启"
        }
    }

    var blocksMovement: Bool {
        switch kind {
        case .frostBarrier, .crystalCluster, .sealGate:
            return !activated
        case .vineChasm, .tidalCauseway:
            return !activated
        default:
            return false
        }
    }
}

struct SymActionObstacleRect: Identifiable, Equatable {
    let id: String
    let rect: CGRect
    let isWater: Bool   // Mosto can dash/glide across water; walls block everyone
}

struct SymActionFoe: Identifiable, Equatable {
    let id: String
    let specId: String
    let name: String
    let sprite: String
    let isBoss: Bool
    let weakDegree: Int
    var pos: CGPoint
    var vel: CGPoint = .zero
    var radius: CGFloat
    var hp: Double
    var maxHP: Double
    var atk: Double
    var moveSpeed: CGFloat
    var aiTimer: Double = 0
    var attackCooldown: Double = 1.4
    var stunTimer: Double = 0
    var slowTimer: Double = 0
    var hitFlash: Double = 0
    var bossPhase: Int = 0
    var chargeDir: CGPoint? = nil
    var spinShield: Int = 0
}

struct SymActionBullet: Identifiable, Equatable {
    let id: UUID = UUID()
    var fromPlayer: Bool
    var pos: CGPoint
    var vel: CGPoint
    var radius: CGFloat
    var damage: Double
    var colorHex: UInt32
    var degree: Int? = nil
    var ttl: Double
    var piercing: Int = 0
    var bouncesLeft: Int = 0
    var homing: Bool = false
    var parryableGold: Bool = false   // Golden boss orbs / parryable projectiles -> 3x damage reflect!
    var isEchoMine: Bool = false
}

struct SymBossTelegraph: Identifiable, Equatable {
    let id: UUID = UUID()
    var center: CGPoint
    var endPoint: CGPoint? = nil      // nil = circular AoE warning, non-nil = laser / charge corridor
    var radius: CGFloat
    var remaining: Double
    var duration: Double
    var damage: Double
    var kind: String                  // "nova" | "laser" | "staff_note" | "charge"
}

struct SymXPGem: Identifiable, Equatable {
    let id: UUID = UUID()
    var pos: CGPoint
    var value: Int
    var colorHex: UInt32
    var magnetized: Bool = false
}

struct SymFloatingText: Identifiable, Equatable {
    let id: UUID = UUID()
    var pos: CGPoint
    var text: String
    var colorHex: UInt32
    var scale: CGFloat = 1.0
    var age: Double = 0
    let duration: Double = 0.85
}

struct SymActionWaveFX: Identifiable, Equatable {
    let id: UUID = UUID()
    var pos: CGPoint
    var maxRadius: CGFloat
    var colorHex: UInt32
    var age: Double = 0
    var duration: Double = 0.42
}
