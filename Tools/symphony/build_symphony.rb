#!/usr/bin/env ruby
# frozen_string_literal: true
# Tools/symphony/build_symphony.rb
# Deterministic generator, 63-stage BFS solver, 7-boss Monte Carlo combat verifier,
# and playtime auditor for 《灯台索魔 · 失律群岛》(OTTOSSOM: The Unsung Archipelago).

require "json"

HEROES = [
  {
    id: "otto", name: "奥托", enName: "Otto", title: "百夜守灯人",
    colorHex: "2F5AA8", accentHex: "FFD77A", hp: 58, atk: 11, def: 7, spd: 6,
    fieldVerb: "灯珠照影",
    fieldDesc: "开关琥珀灯珠：自动融化2格内寒影冰障(I)，交互点亮相邻音灯(L)。",
    bio: "守了灯塔城一百个长夜的独眼蓝陶大人。眼袋很重，总想睡十五分钟，却从未让最后一盏灯熄灭。"
  },
  {
    id: "moss", name: "莫斯", enName: "Moss", title: "摸石生芽的小孩",
    colorHex: "55704A", accentHex: "8CCBA5", hp: 52, atk: 12, def: 6, spd: 9,
    fieldVerb: "推碑生藤",
    fieldDesc: "推动沉重的陶碑巨石(B)压住踏板(P)，并在相邻藤渊(G)催生薄荷藤桥(V)，摸读古谱石碑。",
    bio: "头顶两对锯齿薄荷叶的圆润苔石小孩。见到什么都要摸一下，能听见石头里封存的旧日潮声。"
  },
  {
    id: "miemou", name: "咩与哞", enName: "Mie & Mou", title: "三石听潮双子",
    colorHex: "475569", accentHex: "FFB84D", hp: 62, atk: 10, def: 8, spd: 7,
    fieldVerb: "唤潮碎晶",
    fieldDesc: "哞呼吸切换三石潮位（潮尽0→半潮1→满潮2）改变礁径与浮筏；咩鸣角震碎2格内脆晶(C)并敲响音棱(K)。",
    bio: "冷白瓷云朵小羊「咩」与深靛板岩陶小牛「哞」。严守零腮红素瓷工艺，在潮汐涨落间替大海校音。"
  },
  {
    id: "mosto", name: "莫斯托", enName: "Mosto", title: "歪王冠窃火小魔王",
    colorHex: "633EBF", accentHex: "FFC45A", hp: 48, atk: 14, def: 5, spd: 11,
    fieldVerb: "掠影窃火",
    fieldDesc: "展开蝠翼飞渡深海(~)与裂隙(G/^)，从已亮音灯(*)抓取火种并送入远处的暗灯(L)。",
    bio: "自称统领长夜的紫陶小魔王，头顶歪戴三尖金冠。嘴上说要把火种全藏起来，其实只是怕它们冻着。"
  }
].freeze

SCALE_BUDDIES = [
  {
    degree: 1, id: "taono", solfege: "Do", name: "陶诺", enName: "Taono", role: "家",
    ceramicForm: "珊瑚红陶倒钟", bodyHex: "C85042", accentHex: "8F1D28", nightGlowHex: "FF7B88",
    midi: 60, unlockChapter: 1, fieldSkill: "归家钟锚",
    fieldDesc: "站在踏板(P)上安放共鸣陶钟持续压门；在别处再次鸣响可瞬移回归钟锚。",
    combatSkill: "主音护钟", combatDesc: "奏响 Do 主音，展开陶钟护盾并恢复生命，填入和弦槽 [1 Do]。"
  },
  {
    degree: 2, id: "doko", solfege: "Re", name: "豆叩", enName: "Doko", role: "迈步",
    ceramicForm: "暖杏陶小木鱼", bodyHex: "C97836", accentHex: "8A420A", nightGlowHex: "FFB066",
    midi: 62, unlockChapter: 2, fieldSkill: "迈步节拍",
    fieldDesc: "敲击清脆木鱼节拍，驱动全图正拍齿轮桥(:)与逆拍齿轮桥(;)交替开合。",
    combatSkill: "双拍连击", combatDesc: "奏响 Re 节拍，赋予迅捷连动并造成敲击伤害，填入和弦槽 [2 Re]。"
  },
  {
    degree: 3, id: "plokko", solfege: "Mi", name: "拍咯", enName: "Plokko", role: "晴雨",
    ceramicForm: "莓粉平衡不倒翁", bodyHex: "B85672", accentHex: "861942", nightGlowHex: "FF7AA9",
    midi: 64, unlockChapter: 3, fieldSkill: "晴雨转调",
    fieldDesc: "在大调（晴昼花桥+开启）与小调（雨夜镜桥-凝结）之间翻转世界与实时配乐调式。",
    combatSkill: "明暗变奏", combatDesc: "切换大/小调共鸣场（大调增伤暖光，小调穿透回响），填入和弦槽 [3 Mi]。"
  },
  {
    degree: 4, id: "udo", solfege: "Fa", name: "呜嘟", enName: "Udo", role: "悬步",
    ceramicForm: "影青瓷小陶笛", bodyHex: "2F8F76", accentHex: "085E45", nightGlowHex: "45E6BB",
    midi: 65, unlockChapter: 4, fieldSkill: "悬步浮空",
    fieldDesc: "吹响影青陶笛赋予3步悬空浮力，使任何角色可踏过悬空碎砖(^)、裂隙与深水(~)。",
    combatSkill: "挂留凝滞", combatDesc: "奏响 Fa 挂留音，延缓敌方行动并净化减益，填入和弦槽 [4 Fa]。"
  },
  {
    degree: 5, id: "corllo", solfege: "Sol", name: "壳咯", enName: "Corllo", role: "远望",
    ceramicForm: "宣瓷螺旋号角贝", bodyHex: "3B74A8", accentHex: "0F4C8A", nightGlowHex: "6BB9FF",
    midi: 67, unlockChapter: 4, fieldSkill: "远望号角",
    fieldDesc: "向十字四方发射贯穿螺旋声束，远程点亮同行/同列音棱(K)、震碎脆晶(C)并融化寒冰(I)。",
    combatSkill: "属音破障", combatDesc: "吹响宏亮 Sol 螺旋号角，击碎敌方失律护甲，填入和弦槽 [5 Sol]。"
  },
  {
    degree: 6, id: "bomo", solfege: "La", name: "钵莫", enName: "Bomo", role: "怀旧",
    ceramicForm: "鸢尾紫陶小手碟", bodyHex: "7A5EC2", accentHex: "3F2299", nightGlowHex: "BCA3FF",
    midi: 69, unlockChapter: 5, fieldSkill: "怀旧回响",
    fieldDesc: "在脚下踏板(P)留下一尊鸢尾紫记忆残影，与陶诺钟锚配合可同时压住多重机关。",
    combatSkill: "往昔回声", combatDesc: "奏响抒情 La 手碟泛音，重放回响伤害并回复灵光，填入和弦槽 [6 La]。"
  },
  {
    degree: 7, id: "tinki", solfege: "Ti", name: "叮尖", enName: "Tinki", role: "踮脚",
    ceramicForm: "暖阳金踮脚小陀螺", bodyHex: "C68824", accentHex: "7A4E00", nightGlowHex: "FFDF5E",
    midi: 71, unlockChapter: 6, fieldSkill: "导音牵引",
    fieldDesc: "释放 7→1 导音引力，将十字方向直线上的陶碑巨石(B)向自己拉近1格，或瞬移至陶诺钟锚。",
    combatSkill: "八度导引", combatDesc: "奏响高张力 Ti 导音，大幅提升暴击并预备八度终结技，填入和弦槽 [7 Ti]。"
  }
].freeze

CHORDS = [
  { id: "home_major", name: "归家大三和弦", degrees: [1, 3, 5], requireMinor: false, power: 2.35, heal: 24, lightGain: 2,
    desc: "Do · Mi · Sol（大调）：温暖的灯塔主和弦，净化全场失律杂音并恢复全队24点生命与2点灵光。" },
  { id: "rain_minor", name: "夜雨小三和弦", degrees: [1, 3, 5], requireMinor: true, power: 2.65, heal: 14, lightGain: 3,
    desc: "Do · bMi · Sol（小调）：深邃镜林共鸣，无视防御造成高额穿透调律并凝聚3点灵光。" },
  { id: "tide_subdominant", name: "流光下属和弦", degrees: [1, 4, 6], requireMinor: nil, power: 2.15, heal: 32, lightGain: 2,
    desc: "Do · Fa · La：如满潮漫过石径的包容和声，大幅恢复全队32点生命并张开潮汐减伤幕。" },
  { id: "horizon_dominant", name: "破晓属音和弦", degrees: [2, 5, 7], requireMinor: nil, power: 2.85, heal: 10, lightGain: 2,
    desc: "Re · Sol · Ti：蓄满张力的远航号角，对首领护盾造成双倍崩解并触发迅捷追击。" },
  { id: "memory_dorian", name: "拾忆六度咏叹", degrees: [2, 4, 6], requireMinor: nil, power: 2.45, heal: 20, lightGain: 3,
    desc: "Re · Fa · La：唤醒石碑旧梦的抒情三音，令敌方陷入怀旧迟缓并回复3点灵光。" },
  { id: "suspended_moon", name: "悬月挂留和弦", degrees: [1, 4, 5], requireMinor: nil, power: 2.30, heal: 18, lightGain: 3,
    desc: "Do · Fa · Sol（sus4）：凝固重力的澄澈泛音，打断首领蓄力并赋予全队浮空闪避。" },
  { id: "starlight_mediant", name: "晨星导音和弦", degrees: [3, 5, 7], requireMinor: nil, power: 2.75, heal: 15, lightGain: 2,
    desc: "Mi · Sol · Ti：如群星踮脚望向黎明，精准锁定失律核心造成高倍暴击调律。" },
  { id: "octave_dawn", name: "八度破晓大合奏", degrees: [7, 1, 5], requireMinor: nil, power: 3.25, heal: 28, lightGain: 4,
    desc: "Ti → Do → Sol：导音归家的终极解决式，倾泻金色晨曦净化一切长夜裂影！" }
].freeze

RELICS = [
  { id: "kelp_tea", kind: "consumable", slot: "bag", name: "苦海带暖茶", cost: 12, hp: 38, light: 1, hpBonus: 0, atkBonus: 0, defBonus: 0, spdBonus: 0, desc: "奥托熬夜百天的续命热茶，恢复38点生命与1点灵光。" },
  { id: "echo_dew", kind: "consumable", slot: "bag", name: "石候晨露", cost: 22, hp: 68, light: 2, hpBonus: 0, atkBonus: 0, defBonus: 0, spdBonus: 0, desc: "三石潮尽时凝结的清露，恢复全队68点生命与2点灵光。" },
  { id: "chord_spark", kind: "consumable", slot: "bag", name: "定频琥珀珠", cost: 28, hp: 25, light: 4, hpBonus: 0, atkBonus: 0, defBonus: 0, spdBonus: 0, desc: "捏碎后立即盈满4点灯塔灵光，适合首领战连续合奏。" },
  { id: "amber_wick", kind: "relic", slot: "otto", name: "琥珀聚光灯芯", cost: 35, hp: 0, light: 0, hpBonus: 14, atkBonus: 3, defBonus: 2, spdBonus: 0, desc: "奥托专属：灯珠温润不刺眼，最大生命+14，照影共鸣+3。" },
  { id: "mint_dew_crown", kind: "relic", slot: "moss", name: "薄荷初芽花环", cost: 35, hp: 0, light: 0, hpBonus: 12, atkBonus: 3, defBonus: 1, spdBonus: 2, desc: "莫斯专属：叶片精神抖擞，推石轻快，速度+2，攻击+3。" },
  { id: "porcelain_bell", kind: "relic", slot: "miemou", name: "冷白瓷驻波佩", cost: 42, hp: 0, light: 0, hpBonus: 18, atkBonus: 2, defBonus: 3, spdBonus: 1, desc: "咩与哞专属：承袭冷白瓷窑变工艺，生命+18，防御+3。" },
  { id: "crooked_gold_pin", kind: "relic", slot: "mosto", name: "歪王冠金羽扣", cost: 45, hp: 0, light: 0, hpBonus: 10, atkBonus: 5, defBonus: 1, spdBonus: 3, desc: "莫斯托专属：让王冠歪得更有气势，攻击+5，速度+3。" },
  { id: "celadon_mirror", kind: "relic", slot: "any", name: "影青护心瓷镜", cost: 50, hp: 0, light: 0, hpBonus: 22, atkBonus: 2, defBonus: 4, spdBonus: 0, desc: "影青釉色温润如水，装备者生命+22，防御+4。" },
  { id: "tidestone_seal", kind: "relic", slot: "any", name: "三石读潮印", cost: 58, hp: 0, light: 0, hpBonus: 18, atkBonus: 4, defBonus: 3, spdBonus: 1, desc: "镌刻孤礁与石径木刻纹样，全属性均衡跃升。" },
  { id: "conch_compass", kind: "relic", slot: "any", name: "螺旋贝风向仪", cost: 62, hp: 0, light: 0, hpBonus: 14, atkBonus: 5, defBonus: 2, spdBonus: 4, desc: "壳咯珍藏的航海罗盘，行动如海风般迅捷，速度+4，攻击+5。" },
  { id: "kiln_heart_gem", kind: "relic", slot: "any", name: "窑变深钴定频珠", cost: 68, hp: 0, light: 0, hpBonus: 24, atkBonus: 6, defBonus: 4, spdBonus: 2, desc: "赤陶釉边与深钴蓝交融的核心秘宝，大幅强化和弦调律威力。" },
  { id: "handpan_moon_ring", kind: "relic", slot: "any", name: "鸢尾月光碟环", cost: 72, hp: 0, light: 0, hpBonus: 28, atkBonus: 5, defBonus: 5, spdBonus: 2, desc: "钵莫打磨的紫陶共鸣环，在长夜中流淌不息的泛音庇护。" },
  { id: "keycap_throne", kind: "relic", slot: "mosto", name: "机械白轴小王座", cost: 80, hp: 0, light: 0, hpBonus: 18, atkBonus: 8, defBonus: 3, spdBonus: 4, desc: "莫斯托最心爱的键帽底座，按下时有清脆段落感，攻击+8！" },
  { id: "slumber_pillow", kind: "relic", slot: "otto", name: "十五分钟午睡枕", cost: 82, hp: 0, light: 0, hpBonus: 34, atkBonus: 6, defBonus: 6, spdBonus: 1, desc: "奥托梦寐以求的软枕——虽然还没睡上，但抱着就很安心。" },
  { id: "intertidal_woodcut", kind: "relic", slot: "miemou", name: "石候原版棠梨木刻", cost: 86, hp: 0, light: 0, hpBonus: 30, atkBonus: 7, defBonus: 6, spdBonus: 2, desc: "咩与哞守护的潮间带母版，潮汐之力生生不息。" },
  { id: "octave_sun_chime", kind: "relic", slot: "any", name: "八度破晓金钟坠", cost: 110, hp: 0, light: 0, hpBonus: 40, atkBonus: 9, defBonus: 7, spdBonus: 4, desc: "集齐七音阶共鸣后锻造的传世窑器，奏响最纯净的晨音。" }
].freeze

STELES = [
  { id: "stele_01", chapter: 1, title: "第一夜 · 停摆的晨钟", text: "第一百个没有日出的早晨，奥托把海带茶煮到了第七遍。他说太阳不是坏了，大概只是像他一样熬不动了。" },
  { id: "stele_02", chapter: 1, title: "苔石的记性", text: "人会忘记一百年前唱过的歌，但长满青苔的石头不会。只要莫斯把脸贴上去，石头就会把调子哼给他听。" },
  { id: "stele_03", chapter: 1, title: "归家主音 · Do", text: "陶诺是钟塔掉下来的第一枚陶铃。无论旋律走得多远，只要听见 Do，迷路的船就知道港口在哪。" },
  { id: "stele_04", chapter: 1, title: "雾号为什么沙哑", text: "老雾号巨像并不是想拦路。它只是对着黑漆漆的海面喊了一百天，嗓子锈住了，忘了怎么停下来。" },
  { id: "stele_05", chapter: 2, title: "三石读潮法", text: "古人不设催命的沙漏。满潮露一石，宜起航；半潮露二石，宜静听；潮尽三石连岸，万物归息。" },
  { id: "stele_06", chapter: 2, title: "咩的羊角与哞的呼吸", text: "咩从不催促哞醒来。高音像浪花拍碎薄冰，低音像海底缓慢托起群岛的暗流，缺一不可。" },
  { id: "stele_07", chapter: 2, title: "迈步之音 · Re", text: "豆叩总爱往前面蹦半步。没有 Re 的催动，齿轮会停在原地，故事也永远停在第一章。" },
  { id: "stele_08", chapter: 2, title: "吞潮的窑鲸", text: "海底沉睡的古窑曾烧制出整片群岛的音砖。当潮水失律，未熄的窑火便化作巨鲸在暗涌里翻身。" },
  { id: "stele_09", chapter: 3, title: "歪王冠的由来", text: "莫斯托坚持把王冠斜戴十四度。据他本人宣称，这样从侧面抢走火星时剪影比较有魔王风范。" },
  { id: "stele_10", chapter: 3, title: "键帽上的守夜者", text: "在没人看见的树洞里，莫斯托把偷来的七颗小火星排成一圈，用尾巴尖给它们讲睡前故事。" },
  { id: "stele_11", chapter: 3, title: "晴雨三音 · Mi", text: "拍咯向左晃是大调的晴空，向右晃是小调的夜雨。快乐与忧伤本就是同一枚不倒翁的两面。" },
  { id: "stele_12", chapter: 3, title: "镜林不照面容", text: "晴雨镜林里的水面只映出心里没说出口的话。奥托走过去时，水里映出一张铺着厚被子的大床。" },
  { id: "stele_13", chapter: 4, title: "悬而不落 · Fa", text: "呜嘟吹响陶笛时，连落石都会在半空停住三拍。有时候，犹豫不是怯懦，只是为了听清落点。" },
  { id: "stele_14", chapter: 4, title: "远望属音 · Sol", text: "壳咯把耳朵贴在螺旋贝壳里，能听见三座岛外的回声。它是大三和弦最稳健的脊梁。" },
  { id: "stele_15", chapter: 4, title: "空腔风琴的叹息", text: "地底陶窟的每一道风隙都是一根音管。堵住错误的裂口，整座山谷就会重新开始呼吸。" },
  { id: "stele_16", chapter: 4, title: "奥托与莫斯的争执", text: "莫斯想摸一下发光的岩浆陶胚，奥托用灯杆把他勾了回来。这是奥托一百天里跑得最快的一次。" },
  { id: "stele_17", chapter: 5, title: "怀旧六度 · La", text: "钵莫轻轻拍响手碟，四拍之前的脚印就会在紫雾里重现。走不出的迷宫，往往需要过去的自己搭一把手。" },
  { id: "stele_18", chapter: 5, title: "遗忘乐长的指挥棒", text: "老乐长并不是忘记了曲谱，他只是害怕奏完最后一个音符后，听众散场，剧场重归孤寂。" },
  { id: "stele_19", chapter: 5, title: "莫斯托的坦白", text: "『要是天亮了，谁还会注意夜里发光的小魔王？』莫斯托嘟囔着。莫斯拍拍他的角，递给他半块海带饼。" },
  { id: "stele_20", chapter: 5, title: "双生时间线", text: "潮水退去又涨起，看似回到原点，礁石上的刻痕却多了一道。回响从不是重复。" },
  { id: "stele_21", chapter: 6, title: "踮脚导音 · Ti", text: "叮尖总是单脚踮在风塔最高处。7 离 8 只有半音之遥，那是世间最迫切、最温柔的向往。" },
  { id: "stele_22", chapter: 6, title: "风塔上的四重接力", text: "灯照亮冰阶，藤蔓越过深涧，蝠翼掠过风眼，潮声托起云筏——没有一个人能独自登顶。" },
  { id: "stele_23", chapter: 6, title: "陀螺守卫的执念", text: "只要一直在旋转，就不会倒下。风旋守卫转了一百夜，直到叮尖教它停在主音的怀抱里。" },
  { id: "stele_24", chapter: 6, title: "黎明前的第七级台阶", text: "站在风塔顶端往下看，六座岛屿点亮的音灯连成了一条发光的五线谱。" },
  { id: "stele_25", chapter: 7, title: "倒悬钟塔的真相", text: "太阳并没有消失。它只是蜷缩在天穹窑心深处，像一颗烧得太久、渴望被允许熄灯小憩的灯珠。" },
  { id: "stele_26", chapter: 7, title: "失律之核的低语", text: "『如果停下，长夜会不会永远吞没群岛？』——原来困住太阳的，正是奥托心里同样的恐惧。" },
  { id: "stele_27", chapter: 7, title: "七音归位", text: "陶诺、豆叩、拍咯、呜嘟、壳咯、钵莫、叮尖围成圆环。冷白瓷与紫陶、青苔与深蓝在同一拍呼吸。" },
  { id: "stele_28", chapter: 7, title: "第一百零一夜之后", text: "太阳安心睡了一整晚，第二天清晨准时升起。而奥托终于在灯塔躺椅上盖着薄荷叶睡着了。" }
].freeze

FOES = [
  { id: "static_mote", name: "嘶鸣杂音团", title: "失律微尘", hp: 42, atk: 9, def: 2, spd: 6, weakDegree: 1, xp: 18, shards: 12, boss: false, sprite: "foe_shade", phases: [], desc: "失律凝成的细碎杂音，听见陶诺的主音就会安静下来。" },
  { id: "frost_husk", name: "寒影冻壳", title: "凝霜裂影", hp: 58, atk: 11, def: 5, spd: 5, weakDegree: 5, xp: 24, shards: 15, boss: false, sprite: "foe_shell", phases: [], desc: "裹着厚重冷霜的空壳，唯有暖灯与壳咯的号角能震裂外壳。" },
  { id: "offbeat_moth", name: "乱拍夜蛾", title: "错拍飞影", hp: 52, atk: 13, def: 3, spd: 10, weakDegree: 2, xp: 26, shards: 16, boss: false, sprite: "foe_moth", phases: [], desc: "扑闪着错位节拍的夜蛾，用豆叩的稳定木鱼即可校准。" },
  { id: "mirror_fang", name: "镜林倒影兽", title: "双调迷影", hp: 72, atk: 15, def: 5, spd: 9, weakDegree: 3, xp: 34, shards: 20, boss: false, sprite: "foe_fang", phases: [], desc: "在大调与小调夹缝间游走的裂影，随拍咯的转调而露出破绽。" },
  { id: "echo_wraith", name: "滞音残响", title: "回廊旧音", hp: 86, atk: 16, def: 6, spd: 8, weakDegree: 6, xp: 42, shards: 24, boss: false, sprite: "foe_bigshade", phases: [], desc: "徘徊在回廊里的旧日残音，需要钵莫的手碟泛音温柔抚平。" },
  { id: "gale_shard", name: "逆风尖啸体", title: "高塔风噪", hp: 96, atk: 18, def: 7, spd: 12, weakDegree: 7, xp: 48, shards: 28, boss: false, sprite: "foe_moth", phases: [], desc: "盘旋于风塔高空的尖锐啸叫，惧怕叮尖与陶诺的八度解决。" },
  {
    id: "boss_ch1_foghorn", name: "锈蚀雾号巨像", title: "第一章首领 · 嘶哑的守港旧器",
    hp: 210, atk: 14, def: 5, spd: 6, weakDegree: 1, xp: 90, shards: 60, boss: true, sprite: "foe_bigshade",
    phases: ["第一乐章【浓雾低鸣】：寒霜护甲包裹音腔，以奥托暖灯与陶诺 [1 Do] 软化锈蚀！", "第二乐章【孤港呼唤】：合奏三音共鸣抚平它百夜未歇的嘶鸣！"],
    desc: "替海港鸣笛百夜而锈死声门的青铜陶巨像。"
  },
  {
    id: "boss_ch2_kilnwhale", name: "暗涌窑鲸", title: "第二章首领 · 吞吐潮汐的古窑灵",
    hp: 420, atk: 18, def: 7, spd: 7, weakDegree: 2, xp: 125, shards: 75, boss: true, sprite: "foe_maw",
    phases: ["第一乐章【满潮潜渊】：咩与哞唤潮稳住海面，击碎水幕晶壳！", "第二乐章【乱流拍岸】：以豆叩 [2 Re] 校准暗涌节拍，完成调律净化！"],
    desc: "背负三块潮间古礁的深海巨灵。"
  },
  {
    id: "boss_ch3_marionette", name: "晴雨双面偶", title: "第三章首领 · 悲喜失衡的剧场守卫",
    hp: 680, atk: 22, def: 9, spd: 9, weakDegree: 3, xp: 160, shards: 90, boss: true, sprite: "foe_bigshade",
    phases: ["第一乐章【骄阳假面】：让拍咯 [3 Mi] 翻转大小调揭穿假面护盾！", "第二乐章【骤雨悲歌】：奏响「归家大三和弦」或「夜雨小三和弦」调和悲喜！"],
    desc: "困在镜林剧场中央、无法同时接纳晴天与雨天的双面陶偶。"
  },
  {
    id: "boss_ch4_organ", name: "空腔风琴岩灵", title: "第四章首领 · 地心百管共鸣体",
    hp: 840, atk: 26, def: 11, spd: 8, weakDegree: 5, xp: 200, shards: 110, boss: true, sprite: "foe_maw",
    phases: ["第一乐章【重力塌陷】：呜嘟 [4 Fa] 吹响悬步浮空化解震地冲击！", "第二乐章【闭锁音管】：壳咯 [5 Sol] 螺旋号角贯穿核心，奏响「悬月挂留和弦」！"],
    desc: "由整座地下陶窟风道构成的巨型管风琴石灵。"
  },
  {
    id: "boss_ch5_conductor", name: "遗忘乐长之影", title: "第五章首领 · 执着终章的旧日指挥",
    hp: 1020, atk: 30, def: 13, spd: 10, weakDegree: 6, xp: 245, shards: 130, boss: true, sprite: "foe_bigshade",
    phases: ["第一乐章【倒带休止符】：借钵莫 [6 La] 往昔回声突破休止屏障！", "第二乐章【未完咏叹】：合奏「拾忆六度咏叹 (2-4-6)」解开散场执念！"],
    desc: "害怕散场而将回廊时间永远锁在倒数第二小节的指挥家残影。"
  },
  {
    id: "boss_ch6_spindle", name: "风旋陀螺守卫", title: "第六章首领 · 永不停歇的尖塔风枢",
    hp: 1220, atk: 34, def: 15, spd: 12, weakDegree: 7, xp: 295, shards: 155, boss: true, sprite: "foe_moth",
    phases: ["第一乐章【超速离心】：叮尖 [7 Ti] 导音引力锚定高速陀螺！", "第二乐章【破晓导引】：奏响「破晓属音和弦 (2-5-7)」令风枢安稳归位！"],
    desc: "镇守第七风塔顶端的黄金风向陀螺。"
  },
  {
    id: "boss_ch7_silence", name: "百夜无声之核", title: "终章首领 · 倦怠太阳的梦魇外壳",
    hp: 1520, atk: 38, def: 17, spd: 12, weakDegree: 1, xp: 500, shards: 280, boss: true, sprite: "foe_maw",
    phases: [
      "第一乐章【百夜寒潮】：潮汐与调式交替震荡，四位伙伴轮换稳住灯火！",
      "第二乐章【失律迷障】：七音阶共鸣重燃窑釉，击碎梦魇外壳！",
      "第三乐章【让太阳睡一觉】：奏响终极「八度破晓大合奏 (7-1-5)」，温柔接住疲惫的太阳！"
    ],
    desc: "并非邪恶的魔王，而是太阳连续照耀万年后不敢闭眼的疲惫外壳。"
  }
].freeze

CHAPTERS = [
  {
    id: 1, title: "熄灯礁港", enTitle: "The Dimmed Tidestone",
    subtitle: "第一百个长夜，守灯人捡到了会长叶子的石头与一枚珊瑚红陶钟",
    themeBg: "town", paletteHex: %w[0F172A 1E293B F2C062 C85042], musicTheme: 1,
    unlockedHeroes: %w[otto moss], unlockedBuddies: [1], estMinutes: 32,
    introLines: [
      { who: "otto", text: "第一百个早上了……海带茶真苦。主灯的火芯只够再撑半夜。" },
      { who: "moss", text: "（从潮湿的石阶下滚出来，头顶薄荷叶抖了抖，伸手摸奥托的灯珠）" },
      { who: "otto", text: "烫。别摸。……你怀里抱着的红陶钟在响？" },
      { who: "taono", text: "♪ Do ——（陶诺轻轻摇晃双耳钟锤，发出一声温暖的归家主音）" }
    ]
  },
  {
    id: 2, title: "潮汐石径", enTitle: "Intertidal Causeway",
    subtitle: "不看钟表，只凭露出的三块礁石读出大海呼吸的节拍",
    themeBg: "dock", paletteHex: %w[0B192C 1E3E62 45E6BB C97836], musicTheme: 2,
    unlockedHeroes: %w[otto moss miemou], unlockedBuddies: [1, 2], estMinutes: 34,
    introLines: [
      { who: "moss", text: "路沉在水底下！奥托，背我过去。" },
      { who: "otto", text: "我也不会游泳……等等，礁石上睡着一头蓝陶小牛？" },
      { who: "miemou", text: "（冷白瓷小羊「咩」轻晃金色卷角，「哞」缓缓呼出一口气，海水退开第二块石脊）" },
      { who: "doko", text: "叩、叩！（暖杏木鱼「豆叩」踩着节拍从木筏上跳了下来）" }
    ]
  },
  {
    id: 3, title: "晴雨镜林", enTitle: "The Bimodal Canopy",
    subtitle: "歪王冠小魔王偷走了火种，而不倒翁在晴昼与雨夜之间摇摆",
    themeBg: "wilds", paletteHex: %w[1A142E 342454 FF7AA9 633EBF], musicTheme: 3,
    unlockedHeroes: %w[otto moss miemou mosto], unlockedBuddies: [1, 2, 3], estMinutes: 36,
    introLines: [
      { who: "mosto", text: "桀桀！这颗暖烘烘的火种，本魔王就勉为其难替你们保管啦！" },
      { who: "otto", text: "……把我的备用灯芯还回来。你王冠歪得快掉进水里了。" },
      { who: "mosto", text: "这叫十四度黄金魔王倾角！哎哟——前面镜桥怎么一变天就消失了？！" },
      { who: "plokko", text: "♪ Mi / bMi ～（莓粉不倒翁「拍咯」晃动双翼，林间骤然由晴转雨）" }
    ]
  },
  {
    id: 4, title: "悬音陶窟", enTitle: "Caverns of Suspended Breath",
    subtitle: "落石在陶笛声中悬停三拍，螺旋贝向地心吹响远望的号角",
    themeBg: "cellar", paletteHex: %w[0D1F1D 193833 45E6BB 6BB9FF], musicTheme: 4,
    unlockedHeroes: %w[otto moss miemou mosto], unlockedBuddies: [1, 2, 3, 4, 5], estMinutes: 35,
    introLines: [
      { who: "moss", text: "脚下的砖一踩就碎！莫斯托你有翅膀，不公平。" },
      { who: "mosto", text: "求本魔王呀～……咦，是谁在吹陶笛？连我的尾巴都飘起来了！" },
      { who: "udo", text: "呜——嘟——（影青小陶笛吹出澄澈的 Fa，碎石安静浮在半空）" },
      { who: "corllo", text: "嗡——！（宣瓷螺旋贝「壳咯」在远方岩台上吹出一道十字蓝光声束）" }
    ]
  },
  {
    id: 5, title: "追忆回廊", enTitle: "Cloister of Echoes",
    subtitle: "四拍之前的脚印化作紫雾残影，与过去的自己并肩解开死结",
    themeBg: "ruins", paletteHex: %w[18122B 2D2250 BCA3FF F2C062], musicTheme: 5,
    unlockedHeroes: %w[otto moss miemou mosto], unlockedBuddies: [1, 2, 3, 4, 5, 6], estMinutes: 35,
    introLines: [
      { who: "otto", text: "两块踏板隔着深渊，必须同时压住才能开启回廊石门。" },
      { who: "bomo", text: "咚……嗡……（鸢尾紫手碟「钵莫」轻轻震颤，一尊紫光记忆残影稳稳留在踏板上）" },
      { who: "moss", text: "哇！有借来的第二个莫斯！" },
      { who: "mosto", text: "太棒了，能变出两个本魔王一起叉腰吗？" }
    ]
  },
  {
    id: 6, title: "踮脚风塔", enTitle: "Spire of the Seventh Degree",
    subtitle: "第七级导音踮起脚尖，只差半音就能触碰到黎明的主音",
    themeBg: "tower", paletteHex: %w[1F1710 3B2A1A FFDF5E 6BB9FF], musicTheme: 6,
    unlockedHeroes: %w[otto moss miemou mosto], unlockedBuddies: [1, 2, 3, 4, 5, 6, 7], estMinutes: 36,
    introLines: [
      { who: "tinki", text: "叮——！（暖阳金小陀螺「叮尖」单脚踮在塔尖，急切地朝陶诺的方向倾斜）" },
      { who: "otto", text: "风太大了，陶碑卡在死角推不过来。" },
      { who: "mosto", text: "看叮尖的金珠！导音引力能把直线上的大石头往回吸！" },
      { who: "miemou", text: "（咩迎着高空长风鸣角，哞沉稳踏住云阶，七音只差最后一步归位）" }
    ]
  },
  {
    id: 7, title: "百夜破晓", enTitle: "The Great Octave Dawn",
    subtitle: "不是为了讨伐黑夜，而是替不敢合眼的太阳唱一首安眠与破晓之歌",
    themeBg: "nest", paletteHex: %w[140F1D 2C1E38 FFD77A FF7B88], musicTheme: 7,
    unlockedHeroes: %w[otto moss miemou mosto], unlockedBuddies: [1, 2, 3, 4, 5, 6, 7], estMinutes: 42,
    introLines: [
      { who: "otto", text: "原来天穹窑心里蜷缩着的……是和我有一样重眼袋的太阳。" },
      { who: "mosto", text: "哼，本魔王还以为是什么大恶龙呢。结果比奥托还能硬撑！" },
      { who: "moss", text: "摸摸它，让它睡一觉吧。我们有十二个人一起守夜呢！" },
      { who: "taono", text: "♪ Do · Re · Mi · Fa · Sol · La · Ti · Do ——（七只窑陶伙伴围成发光的八度圆环）" }
    ]
  }
].freeze

# =========================================================================
# 63 HANDCRAFTED MULTI-CORRIDOR DIORAMA STAGES (ZERO BLOCKED HALLWAYS!)
# =========================================================================
STAGES = [
  # --- CHAPTER 1: 熄灯礁港 (9 stages) ---
  {
    id: "c1_s1", chapter: 1, index: 1, kind: "story", name: "海带茶与熄灭的栈桥",
    heroes: %w[otto], buddies: [], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: "stele_01", chestRelic: "kelp_tea", foeEncounter: [], bossId: nil,
    talk: [{ who: "otto", text: "栈桥结了寒影冰障(I)。靠近两格内用灯珠融开它，点亮栈桥音灯(L)再走向拱门(E)吧。" }],
    map: [
      "########",
      "#@..I..#",
      "###.##.#",
      "#L.....E",
      "########"
    ]
  },
  {
    id: "c1_s2", chapter: 1, index: 2, kind: "story", name: "青苔石阶的来客",
    heroes: %w[otto moss], buddies: [], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: "stele_02", chestRelic: nil, foeEncounter: [], bossId: nil,
    talk: [{ who: "moss", text: "切换到莫斯：把陶碑(B)推上踏板(P)开门，站在藤渊(G)旁点行动就能长出薄荷藤桥！" }],
    map: [
      "#########",
      "#@.B.P..#",
      "#L.#.####",
      "#...G..DE",
      "#########"
    ]
  },
  {
    id: "c1_s3", chapter: 1, index: 3, kind: "story", name: "第一枚红陶钟 · 陶诺",
    heroes: %w[otto moss], buddies: [1], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: "stele_03", chestRelic: "amber_wick", foeEncounter: %w[static_mote static_mote], bossId: nil,
    talk: [{ who: "taono", text: "没有石头压踏板？站在踏板(P)上轻点 [1 Do] 陶诺放下归家钟锚，石门就会一直敞开！" }],
    map: [
      "#########",
      "#@..P...#",
      "###.###D#",
      "#L..I...E",
      "#########"
    ]
  },
  {
    id: "c1_s4", chapter: 1, index: 4, kind: "story", name: "冻港双灯巷",
    heroes: %w[otto moss], buddies: [1], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: %w[frost_husk], bossId: nil,
    talk: [{ who: "otto", text: "南北两盏引航灯都要点亮，藤桥与寒冰得轮换着开路。" }],
    map: [
      "#########",
      "#@.B.P.L#",
      "##.#.####",
      "#L.G.I.DE",
      "#########"
    ]
  },
  {
    id: "c1_s5", chapter: 1, index: 5, kind: "story", name: "钟锚回换步道",
    heroes: %w[otto moss], buddies: [1], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: "mint_dew_crown", foeEncounter: [], bossId: nil,
    talk: [{ who: "moss", text: "先在踏板安放陶诺开门，点完上层音灯再走下层拱门！" }],
    map: [
      "#########",
      "#@.P.I.L#",
      "##.######",
      "#L...D..E",
      "#########"
    ]
  },
  {
    id: "c1_s6", chapter: 1, index: 6, kind: "boss", name: "雾号灯台 · 锈蚀巨像",
    heroes: %w[otto moss], buddies: [1], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: "stele_04", chestRelic: nil, foeEncounter: [], bossId: "boss_ch1_foghorn",
    talk: [{ who: "otto", text: "踏上石阶(S)登上雾号高台(H)，点亮南北双灯替这尊喊了一百夜的老家伙校音！" }],
    map: [
      "###########",
      "#LSHHH.I.L#",
      "##.###.#.##",
      "#@.B.P....#",
      "##.###.####",
      "#..G...D.E#",
      "###########"
    ]
  },
  {
    id: "c1_v1", chapter: 1, index: 7, kind: "vault", name: "秘匣一 · 苔与霜的对位",
    heroes: %w[otto moss], buddies: [1], initTide: 1, initMinor: false, initBulb: false, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "#########",
      "#@.I...L#",
      "##.######",
      "#P.G..D.E",
      "#####L###",
      "#########"
    ]
  },
  {
    id: "c1_v2", chapter: 1, index: 8, kind: "vault", name: "秘匣二 · 石碑与钟锤",
    heroes: %w[otto moss], buddies: [1], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.B..P..#",
      "#L.#.#####",
      "#..P.I.D.E",
      "##########"
    ]
  },
  {
    id: "c1_v3", chapter: 1, index: 9, kind: "vault", name: "秘匣三 · 归港回响",
    heroes: %w[otto moss], buddies: [1], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.G.I..L#",
      "#L.#.#####",
      "#..P..D..E",
      "##########"
    ]
  },

  # --- CHAPTER 2: 潮汐石径 (9 stages) ---
  {
    id: "c2_s1", chapter: 2, index: 1, kind: "story", name: "初识三石潮尺",
    heroes: %w[otto miemou], buddies: [1], initTide: 2, initMinor: false, initBulb: true, goal: "all_chimes",
    stele: "stele_05", chestRelic: nil, foeEncounter: [], bossId: nil,
    talk: [{ who: "miemou", text: "切换到咩与哞：点行动让潮水退至潮尽(0)，踏过石径(2)并在两格内鸣角唤醒音棱(K)！" }],
    map: [
      "########",
      "#@.1.2.#",
      "#K##.#.#",
      "#....2.E",
      "########"
    ]
  },
  {
    id: "c2_s2", chapter: 2, index: 2, kind: "story", name: "浮陶木筏与脆晶礁",
    heroes: %w[otto moss miemou], buddies: [1], initTide: 0, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_06", chestRelic: "porcelain_bell", foeEncounter: %w[frost_husk static_mote], bossId: nil,
    talk: [{ who: "moss", text: "潮尽(0)走上层石径点灯，涨到满潮(2)才能踏上下层浮陶木筏(=)！" }],
    map: [
      "#########",
      "#@.2.C.L#",
      "#K.#.####",
      "#..=...E#",
      "#########"
    ]
  },
  {
    id: "c2_s3", chapter: 2, index: 3, kind: "story", name: "木鱼豆叩的迈步桥",
    heroes: %w[otto moss miemou], buddies: [1, 2], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_07", chestRelic: nil, foeEncounter: %w[offbeat_moth offbeat_moth], bossId: nil,
    talk: [{ who: "doko", text: "叩叩！点 [2 Re] 豆叩切换正拍桥(:)与逆拍桥(;)，把音灯与音棱一并唤醒！" }],
    map: [
      "#########",
      "#@.:.;.L#",
      "#K.#.####",
      "#..;.:..E",
      "#########"
    ]
  },
  {
    id: "c2_s4", chapter: 2, index: 4, kind: "story", name: "涨落之间推陶碑",
    heroes: %w[otto moss miemou], buddies: [1, 2], initTide: 2, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: "echo_dew", foeEncounter: [], bossId: nil,
    talk: [{ who: "otto", text: "退潮露出礁阶(1)后，莫斯就能把陶碑推上踏板了。" }],
    map: [
      "##########",
      "#@.1.B.P.#",
      "#L.#.#####",
      "#..C.;.D.E",
      "##########"
    ]
  },
  {
    id: "c2_s5", chapter: 2, index: 5, kind: "story", name: "三潮水车回环道",
    heroes: %w[otto moss miemou], buddies: [1, 2], initTide: 0, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: %w[frost_husk offbeat_moth], bossId: nil,
    talk: [{ who: "miemou", text: "潮尽(0)走礁径(2)，半潮(1)转水车闸桥(W)，满潮(2)渡浮陶木筏(=)——三潮合一！" }],
    map: [
      "###########",
      "#@.2..C..L#",
      "#K.##.###.#",
      "#..W..S.H.#",
      "#####.###.#",
      "#..=..:..E#",
      "###########"
    ]
  },
  {
    id: "c2_s6", chapter: 2, index: 6, kind: "boss", name: "沉窑海眼 · 暗涌窑鲸",
    heroes: %w[otto moss miemou], buddies: [1, 2], initTide: 2, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_08", chestRelic: nil, foeEncounter: [], bossId: "boss_ch2_kilnwhale",
    talk: [{ who: "miemou", text: "（海眼三石显露，水车闸桥随半潮转动——校准三潮与木鱼节拍迎接暗涌窑鲸！）" }],
    map: [
      "###########",
      "#@.=.C...L#",
      "#K.#.###.##",
      "#..W..I...#",
      "##.#####.##",
      "#..2..;..E#",
      "###########"
    ]
  },
  {
    id: "c2_v1", chapter: 2, index: 7, kind: "vault", name: "秘匣四 · 三石潮律",
    heroes: %w[otto miemou], buddies: [1, 2], initTide: 2, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "#########",
      "#@.=.C.L#",
      "#K.#.####",
      "#..2.;..E",
      "#########"
    ]
  },
  {
    id: "c2_v2", chapter: 2, index: 8, kind: "vault", name: "秘匣五 · 礁盘木鱼",
    heroes: %w[moss miemou], buddies: [1, 2], initTide: 2, initMinor: false, initBulb: true, goal: "all_chimes",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.B.1.P.#",
      "#K.#.#####",
      "#..:.;.D.E",
      "##########"
    ]
  },
  {
    id: "c2_v3", chapter: 2, index: 9, kind: "vault", name: "秘匣六 · 满潮归航",
    heroes: %w[otto moss miemou], buddies: [1, 2], initTide: 0, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.G.2.IL#",
      "#K.#.#####",
      "#...=.;..E",
      "##########"
    ]
  },

  # --- CHAPTER 3: 晴雨镜林 (9 stages) ---
  {
    id: "c3_s1", chapter: 3, index: 1, kind: "story", name: "歪王冠的窃火演习",
    heroes: %w[otto mosto], buddies: [1, 2], initTide: 1, initMinor: false, initBulb: false, goal: "all_lit",
    stele: "stele_09", chestRelic: nil, foeEncounter: [], bossId: nil,
    talk: [{ who: "mosto", text: "奥托灯珠没油啦？换本魔王抓取入口音灯(*)的火种，飞过深水(~)点亮对岸的暗灯(L)——然后再让奥托点亮第一盏！" }],
    map: [
      "#########",
      "#@..~...#",
      "#*#.###L#",
      "#...~...E",
      "#########"
    ]
  },
  {
    id: "c3_s2", chapter: 3, index: 2, kind: "story", name: "不倒翁拍咯与晴雨桥",
    heroes: %w[otto moss mosto], buddies: [1, 2, 3], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: "stele_11", chestRelic: "crooked_gold_pin", foeEncounter: %w[mirror_fang offbeat_moth], bossId: nil,
    talk: [{ who: "plokko", text: "大调开启晴昼花桥(+)，点 [3 Mi] 拍咯转入小调即可凝结雨夜镜桥(-)！" }],
    map: [
      "#########",
      "#@.+.-.L#",
      "#L.#.####",
      "#..-.+..E",
      "#########"
    ]
  },
  {
    id: "c3_s3", chapter: 3, index: 3, kind: "story", name: "树洞里的七颗火星",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3], initTide: 1, initMinor: true, initBulb: true, goal: "full_harmony",
    stele: "stele_10", chestRelic: nil, foeEncounter: %w[mirror_fang mirror_fang], bossId: nil,
    talk: [{ who: "mosto", text: "哼，黑水归我飞，脆晶和冰障交给咩和奥托！" }],
    map: [
      "##########",
      "#@.-.~..L#",
      "#K.#.#####",
      "#..+.C.I.E",
      "##########"
    ]
  },
  {
    id: "c3_s4", chapter: 3, index: 4, kind: "story", name: "倒影水榭的四重奏",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3], initTide: 2, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_12", chestRelic: "celadon_mirror", foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.+.2..L#",
      "#K.#.#####",
      "#..-.=.;.E",
      "##########"
    ]
  },
  {
    id: "c3_s5", chapter: 3, index: 5, kind: "story", name: "借火渡镜湖",
    heroes: %w[otto mosto], buddies: [1, 2, 3], initTide: 1, initMinor: false, initBulb: false, goal: "reach_exit",
    stele: nil, chestRelic: "chord_spark", foeEncounter: %w[mirror_fang frost_husk], bossId: nil,
    talk: [{ who: "otto", text: "用陶诺压住镜桥尽头的踏板，莫斯托飞渡镜湖直取拱门。" }],
    map: [
      "##########",
      "#@.+.-..P#",
      "##.#######",
      "#..~.-..DE",
      "##########"
    ]
  },
  {
    id: "c3_s6", chapter: 3, index: 6, kind: "boss", name: "镜林露天剧场 · 晴雨双面偶",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3], initTide: 1, initMinor: true, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: "boss_ch3_marionette",
    talk: [{ who: "plokko", text: "在晴昼高台与雨夜水榭间翻转调式，点亮剧场双灯与音棱唤醒双面偶！" }],
    map: [
      "###########",
      "#@.-.C...L#",
      "#K.#.###.##",
      "#..S.HHH..#",
      "##.###.#.##",
      "#..+.I.G.E#",
      "###########"
    ]
  },
  {
    id: "c3_v1", chapter: 3, index: 7, kind: "vault", name: "秘匣七 · 大小调赋格",
    heroes: %w[otto mosto], buddies: [1, 2, 3], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "#########",
      "#@.+.;.L#",
      "#L.#.####",
      "#.. -.:..E".delete(" "),
      "#########"
    ]
  },
  {
    id: "c3_v2", chapter: 3, index: 8, kind: "vault", name: "秘匣八 · 窃火飞渡",
    heroes: %w[mosto miemou], buddies: [1, 3], initTide: 1, initMinor: true, initBulb: false, goal: "all_chimes",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "#########",
      "#@.~.C.K#",
      "#K.#.####",
      "#..-.+..E",
      "#########"
    ]
  },
  {
    id: "c3_v3", chapter: 3, index: 9, kind: "vault", name: "秘匣九 · 镜林潮痕",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3], initTide: 2, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.+.2.C.#",
      "#K.#.###L#",
      "#..-.=...E",
      "##########"
    ]
  },

  # --- CHAPTER 4: 悬音陶窟 (9 stages) ---
  {
    id: "c4_s1", chapter: 4, index: 1, kind: "story", name: "影青陶笛的三步浮空",
    heroes: %w[otto moss], buddies: [1, 2, 3, 4], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: "stele_13", chestRelic: nil, foeEncounter: [], bossId: nil,
    talk: [{ who: "udo", text: "吹响 [4 Fa] 呜嘟陶笛获得3步悬空浮力，奥托也能轻盈踏过悬空碎砖(^)！" }],
    map: [
      "#########",
      "#@.^^..L#",
      "#L.##.###",
      "#..^^...E",
      "#########"
    ]
  },
  {
    id: "c4_s2", chapter: 4, index: 2, kind: "story", name: "回音棱镜与螺旋号角",
    heroes: %w[otto moss miemou], buddies: [1, 2, 3, 4, 5], initTide: 1, initMinor: false, initBulb: true, goal: "all_chimes",
    stele: "stele_14", chestRelic: "tidestone_seal", foeEncounter: %w[frost_husk echo_wraith], bossId: nil,
    talk: [{ who: "corllo", text: "看到岩窟转角的回音棱镜(\\)了吗？吹响 [5 Sol] 壳咯，螺旋声束会折射九十度绕过石壁唤醒密室音棱(K)！" }],
    map: [
      "###########",
      "#@..I....\\#",
      "###.#####.#",
      "#...C...#K#",
      "###.#.###.#",
      "#K./.....E#",
      "###########"
    ]
  },
  {
    id: "c4_s3", chapter: 4, index: 3, kind: "story", name: "风道音管回廊",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_15", chestRelic: nil, foeEncounter: %w[echo_wraith offbeat_moth], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.^^.I.L#",
      "#K.##.####",
      "#...C.+..E",
      "##########"
    ]
  },
  {
    id: "c4_s4", chapter: 4, index: 4, kind: "story", name: "莫斯别摸岩浆窑",
    heroes: %w[otto moss miemou], buddies: [1, 2, 3, 4, 5], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_16", chestRelic: "conch_compass", foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.B.P..K#",
      "#L.#.#####",
      "#..^^.2.DE",
      "##########"
    ]
  },
  {
    id: "c4_s5", chapter: 4, index: 5, kind: "story", name: "地心驻波棱镜阵",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5], initTide: 1, initMinor: true, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: %w[frost_husk mirror_fang], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.-.I..K#",
      "#L.#.#####",
      "#..+.C.;.E",
      "##########"
    ]
  },
  {
    id: "c4_s6", chapter: 4, index: 6, kind: "boss", name: "百管共鸣腔 · 空腔风琴岩灵",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: "boss_ch4_organ",
    talk: [{ who: "corllo", text: "用豆叩 [2 Re] 转动节拍棱镜(M)，再借壳咯 [5 Sol] 将声束折进岩灵两侧共鸣腔！" }],
    map: [
      "###########",
      "#K#....#..#",
      "#.#.~#.#.##",
      "#@..M..C.L#",
      "###.~#.####",
      "#K#.^^.G.E#",
      "###########"
    ]
  },
  {
    id: "c4_v1", chapter: 4, index: 7, kind: "vault", name: "秘匣十 · 悬步一线",
    heroes: %w[otto], buddies: [1, 4, 5], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "#########",
      "#@.^^.I.#",
      "#K.##.#L#",
      "#...^...E",
      "#########"
    ]
  },
  {
    id: "c4_v2", chapter: 4, index: 8, kind: "vault", name: "秘匣十一 · 隔海吹螺",
    heroes: %w[miemou], buddies: [2, 4, 5], initTide: 2, initMinor: false, initBulb: false, goal: "all_chimes",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "#########",
      "#@.~.~.K#",
      "#.##.####",
      "#K.2.:..E",
      "#########"
    ]
  },
  {
    id: "c4_v3", chapter: 4, index: 9, kind: "vault", name: "秘匣十二 · 五音齐鸣",
    heroes: %w[otto moss mosto], buddies: [1, 2, 3, 4, 5], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.+.^^.L#",
      "#K.#.#####",
      "#..-.I.;.E",
      "##########"
    ]
  },

  # --- CHAPTER 5: 追忆回廊 (9 stages) ---
  {
    id: "c5_s1", chapter: 5, index: 1, kind: "story", name: "手碟钵莫的紫雾残影",
    heroes: %w[otto moss], buddies: [1, 6], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: "stele_17", chestRelic: nil, foeEncounter: [], bossId: nil,
    talk: [{ who: "bomo", text: "双踏板石门：在第一块踏板放陶诺 [1 Do]，在第二块踏板留钵莫残影 [6 La]，两道机关便同时锁定！" }],
    map: [
      "#########",
      "#@.P...P#",
      "#L.#.####",
      "#....D..E",
      "#########"
    ]
  },
  {
    id: "c5_s2", chapter: 5, index: 2, kind: "story", name: "双生时间线长廊",
    heroes: %w[otto moss miemou], buddies: [1, 2, 5, 6], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_20", chestRelic: "handpan_moon_ring", foeEncounter: %w[echo_wraith echo_wraith], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.P.2.P.#",
      "#K.#.###L#",
      "#....D...E",
      "##########"
    ]
  },
  {
    id: "c5_s3", chapter: 5, index: 3, kind: "story", name: "莫斯托的海带饼",
    heroes: %w[otto moss mosto], buddies: [1, 3, 6], initTide: 1, initMinor: true, initBulb: true, goal: "all_lit",
    stele: "stele_19", chestRelic: nil, foeEncounter: %w[mirror_fang echo_wraith], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.P.-.P.#",
      "#L.#.#####",
      "#..+.D.~.E",
      "##########"
    ]
  },
  {
    id: "c5_s4", chapter: 5, index: 4, kind: "story", name: "三踏板记忆交响",
    heroes: %w[otto moss miemou], buddies: [1, 4, 6], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: "kiln_heart_gem", foeEncounter: [], bossId: nil,
    talk: [{ who: "moss", text: "三块踏板！陶碑推上一块、陶诺压住一块、钵莫残影留在一块，三重奏开门！" }],
    map: [
      "##########",
      "#@.B.P.P.#",
      "#L.#.#####",
      "#..P.^^.DE",
      "##########"
    ]
  },
  {
    id: "c5_s5", chapter: 5, index: 5, kind: "story", name: "倒数第二小节的剧院",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 5, 6], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_18", chestRelic: nil, foeEncounter: %w[echo_wraith gale_shard], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.+.P..K#",
      "#L.#.#####",
      "#..P.-..DE",
      "##########"
    ]
  },
  {
    id: "c5_s6", chapter: 5, index: 6, kind: "boss", name: "旧日指挥台 · 遗忘乐长之影",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: "boss_ch5_conductor",
    talk: [{ who: "bomo", text: "登上高台指挥席，以陶诺与钵莫残影双踏开闸，再借棱镜声束唤醒旧日剧场！" }],
    map: [
      "##########",
      '#@P.I...\#',
      "#L#.####.#",
      "#.S.HH.#K#",
      "###.####.#",
      "#..PC.DE.#",
      "##########"
    ]
  },
  {
    id: "c5_v1", chapter: 5, index: 7, kind: "vault", name: "秘匣十三 · 昔影双踏",
    heroes: %w[otto], buddies: [1, 4, 6], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "#########",
      "#@.P.^^P#",
      "#L.#.####",
      "#....D..E",
      "#########"
    ]
  },
  {
    id: "c5_v2", chapter: 5, index: 8, kind: "vault", name: "秘匣十四 · 紫雾潮汐",
    heroes: %w[moss miemou], buddies: [1, 5, 6], initTide: 2, initMinor: false, initBulb: false, goal: "all_chimes",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.P.=.P.#",
      "#K.#.#####",
      "#..2.D...E",
      "##########"
    ]
  },
  {
    id: "c5_v3", chapter: 5, index: 9, kind: "vault", name: "秘匣十五 · 三重留影",
    heroes: %w[otto moss], buddies: [1, 3, 6], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.B.P.+P#",
      "#L.#.#####",
      "#..P.-..DE",
      "##########"
    ]
  },

  # --- CHAPTER 6: 踮脚风塔 (9 stages) ---
  {
    id: "c6_s1", chapter: 6, index: 1, kind: "story", name: "叮尖的导音引力",
    heroes: %w[otto moss], buddies: [1, 7], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: "stele_21", chestRelic: nil, foeEncounter: [], bossId: nil,
    talk: [{ who: "tinki", text: "陶碑(B)贴着右墙推不出来？站在同行左边轻点 [7 Ti] 叮尖，导音引力会把它往左拉上踏板(P)！" }],
    map: [
      "#########",
      "#@..P..B#",
      "#L.#.####",
      "#....D..E",
      "#########"
    ]
  },
  {
    id: "c6_s2", chapter: 6, index: 2, kind: "story", name: "风眼云阶接力",
    heroes: %w[otto moss miemou mosto], buddies: [1, 4, 5, 7], initTide: 2, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_22", chestRelic: "keycap_throne", foeEncounter: %w[gale_shard gale_shard], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.=.^^.K#",
      "#L.#.#####",
      "#....P.B.#",
      "########D#",
      "#........E",
      "##########"
    ]
  },
  {
    id: "c6_s3", chapter: 6, index: 3, kind: "story", name: "隔渊吸石术",
    heroes: %w[otto moss mosto], buddies: [1, 3, 6, 7], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: %w[gale_shard mirror_fang], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.+.P..B#",
      "#L.#.#####",
      "#..P.-..DE",
      "##########"
    ]
  },
  {
    id: "c6_s4", chapter: 6, index: 4, kind: "story", name: "高塔旋风齿轮廊",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 5, 6, 7], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_24", chestRelic: "slumber_pillow", foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.:.P..B#",
      "#L.#.#####",
      "#K.;....DE",
      "##########"
    ]
  },
  {
    id: "c6_s5", chapter: 6, index: 5, kind: "story", name: "半音之遥的云顶",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 0, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: %w[gale_shard echo_wraith], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.2.C..K#",
      "#L.#.#####",
      "#....P.B.#",
      "########D#",
      "#........E",
      "##########"
    ]
  },
  {
    id: "c6_s6", chapter: 6, index: 6, kind: "boss", name: "第七风枢 · 风旋陀螺守卫",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_23", chestRelic: nil, foeEncounter: [], bossId: "boss_ch6_spindle",
    talk: [{ who: "tinki", text: "七位音符伙伴全员集结！登上云顶风台吸动陶碑、折射风枢棱镜，迎接陀螺守卫！" }],
    map: [
      "###########",
      "#@.I.P..B.#",
      "#L.#.####.#",
      "#..S.HH..\\#",
      "##.#.####.#",
      "#..C..DE#K#",
      "###########"
    ]
  },
  {
    id: "c6_v1", chapter: 6, index: 7, kind: "vault", name: "秘匣十六 · 导音引力场",
    heroes: %w[otto moss], buddies: [1, 6, 7], initTide: 1, initMinor: false, initBulb: true, goal: "all_lit",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.P.P..B#",
      "#L.#.#####",
      "#....D...E",
      "##########"
    ]
  },
  {
    id: "c6_v2", chapter: 6, index: 8, kind: "vault", name: "秘匣十七 · 飞羽与金陀螺",
    heroes: %w[mosto moss], buddies: [1, 3, 7], initTide: 1, initMinor: true, initBulb: false, goal: "reach_exit",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.-.P..B#",
      "##.#.#####",
      "#..~.+..DE",
      "##########"
    ]
  },
  {
    id: "c6_v3", chapter: 6, index: 9, kind: "vault", name: "秘匣十八 · 七阶登云",
    heroes: %w[otto moss miemou], buddies: [1, 2, 4, 5, 7], initTide: 2, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.=.^^.K#",
      "#L.#.#####",
      "#..:.P..B#",
      "########D#",
      "#........E",
      "##########"
    ]
  },

  # --- CHAPTER 7: 百夜破晓 (9 stages) ---
  {
    id: "c7_s1", chapter: 7, index: 1, kind: "story", name: "倒悬钟塔外环礁",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 2, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_25", chestRelic: "intertidal_woodcut", foeEncounter: [], bossId: nil,
    talk: [{ who: "otto", text: "前面就是天穹窑心了。所有人跟紧，把七个音阶一个不少地送进去。" }],
    map: [
      "##########",
      "#@.=.+..K#",
      "#L.#.#####",
      "#..2.-.G.E",
      "##########"
    ]
  },
  {
    id: "c7_s2", chapter: 7, index: 2, kind: "story", name: "光影与潮声的走廊",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 1, initMinor: true, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: %w[gale_shard echo_wraith], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.-.I..K#",
      "#L.#.#####",
      "#..+.C.;.E",
      "##########"
    ]
  },
  {
    id: "c7_s3", chapter: 7, index: 3, kind: "story", name: "十二伙伴的同心桥",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 0, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_26", chestRelic: nil, foeEncounter: %w[mirror_fang gale_shard], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.2.P..B#",
      "#K.#.#####",
      "#L.^^...DE",
      "##########"
    ]
  },
  {
    id: "c7_s4", chapter: 7, index: 4, kind: "story", name: "天穹窑火传递阵",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 1, initMinor: false, initBulb: false, goal: "reach_exit",
    stele: "stele_27", chestRelic: "octave_sun_chime", foeEncounter: [], bossId: nil,
    talk: [{ who: "mosto", text: "双踏板由陶诺与钵莫镇守，本魔王飞过深水直达天穹内门！" }],
    map: [
      "##########",
      "#@.~.P..P#",
      "#*#.######",
      "#..+....DE",
      "##########"
    ]
  },
  {
    id: "c7_s5", chapter: 7, index: 5, kind: "story", name: "日巢门前的静默阶",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 2, initMinor: true, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: %w[echo_wraith frost_husk gale_shard], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.I.P..B#",
      "#K.#.#####",
      "#L.-.C..DE",
      "##########"
    ]
  },
  {
    id: "c7_s6", chapter: 7, index: 6, kind: "boss", name: "天穹日巢 · 百夜无声之核",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 1, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: "stele_28", chestRelic: nil, foeEncounter: [], bossId: "boss_ch7_silence",
    talk: [
      { who: "otto", text: "十二位伙伴全部就位。跨越日巢高台、水车与回音棱镜，替太阳唱完最后一首安眠曲。" },
      { who: "moss", text: "明天早上见！" }
    ],
    map: [
      "############",
      "#@.+.I....\\#",
      "#L.#.#####.#",
      "#..W.S.HH#K#",
      "##.#.#####.#",
      "#..C.G....E#",
      "############"
    ]
  },
  {
    id: "c7_v1", chapter: 7, index: 7, kind: "vault", name: "秘匣十九 · 群岛大赋格",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 2, initMinor: true, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.=.-..K#",
      "#L.#.#####",
      "#..2.+.;.E",
      "##########"
    ]
  },
  {
    id: "c7_v2", chapter: 7, index: 8, kind: "vault", name: "秘匣二十 · 四季三石",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 0, initMinor: false, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@.2.P..B#",
      "#K.#.#####",
      "#L.=....DE",
      "##########"
    ]
  },
  {
    id: "c7_v3", chapter: 7, index: 9, kind: "vault", name: "秘匣廿一 · 八度破晓终试",
    heroes: %w[otto moss miemou mosto], buddies: [1, 2, 3, 4, 5, 6, 7], initTide: 1, initMinor: true, initBulb: true, goal: "full_harmony",
    stele: nil, chestRelic: nil, foeEncounter: [], bossId: nil, talk: [],
    map: [
      "##########",
      "#@-.P.B..#",
      "#L#.####.#",
      "#.W.S.HH\\#",
      "###.####.#",
      "#.+.CDE#K#",
      "##########"
    ]
  }
].freeze

# =========================================================================
# DETERMINISTIC BFS SOLVER (1:1 WITH SWIFT SymphonyEngine.swift)
# =========================================================================
DIRS = [
  ["U", 0, -1],
  ["R", 1, 0],
  ["D", 0, 1],
  ["L", -1, 0]
].freeze

def parse_stage(raw)
  h = raw[:map].length
  w = raw[:map][0].length
  grid = Array.new(h) { Array.new(w, ".") }
  start = [1, 1]
  exit_pt = [w - 2, h - 2]
  lanterns = []
  lantern_init_lit = 0
  chimes = []
  frosts = []
  crystals = []
  gaps = []
  plates = []
  boulders = []

  raw[:map].each_with_index do |line, y|
    raise "Ragged row in #{raw[:id]}" unless line.length == w
    line.chars.each_with_index do |ch, x|
      case ch
      when "@"
        start = [x, y]
        grid[y][x] = "."
      when "E"
        exit_pt = [x, y]
        grid[y][x] = "E"
      when "L"
        lanterns << [x, y]
        grid[y][x] = "L"
      when "*"
        lantern_init_lit |= (1 << lanterns.length)
        lanterns << [x, y]
        grid[y][x] = "L"
      when "K"
        chimes << [x, y]
        grid[y][x] = "K"
      when "I"
        frosts << [x, y]
        grid[y][x] = "I"
      when "C"
        crystals << [x, y]
        grid[y][x] = "C"
      when "G"
        gaps << [x, y]
        grid[y][x] = "G"
      when "P"
        plates << [x, y]
        grid[y][x] = "P"
      when "B"
        boulders << [x, y]
        grid[y][x] = "."
      else
        grid[y][x] = ch
      end
    end
  end

  {
    w: w, h: h, grid: grid, start: start, exit_pt: exit_pt,
    lanterns: lanterns, lantern_init_lit: lantern_init_lit,
    chimes: chimes, frosts: frosts, crystals: crystals, gaps: gaps, plates: plates,
    boulders_init: boulders, heroes: raw[:heroes], buddies: raw[:buddies],
    init_tide: raw[:initTide], init_minor: raw[:initMinor], init_bulb: raw[:initBulb],
    goal: raw[:goal]
  }
end

State = Struct.new(
  :x, :y, :hero_idx, :bulb, :carry, :tide, :minor, :beat, :float_steps,
  :lit_mask, :chime_mask, :melted_mask, :crystal_mask, :vine_mask,
  :boulders, :bell, :echo
)

def clone_state(s)
  State.new(
    s.x, s.y, s.hero_idx, s.bulb, s.carry, s.tide, s.minor, s.beat, s.float_steps,
    s.lit_mask, s.chime_mask, s.melted_mask, s.crystal_mask, s.vine_mask,
    s.boulders.map(&:dup), s.bell&.dup, s.echo&.dup
  )
end

def apply_otto_melt(ps, st)
  return unless ps[:heroes][st.hero_idx] == "otto" && st.bulb
  ps[:frosts].each_with_index do |(fx, fy), idx|
    st.melted_mask |= (1 << idx) if (fx - st.x).abs + (fy - st.y).abs <= 2
  end
end

def all_plates_pressed?(ps, st)
  return true if ps[:plates].empty?
  ps[:plates].all? do |(px, py)|
    (st.x == px && st.y == py) ||
      st.boulders.include?([px, py]) ||
      st.bell == [px, py] ||
      st.echo == [px, py]
  end
end

def walkable?(ps, st, x, y, for_boulder = false, from_x = nil, from_y = nil)
  return false if x < 0 || y < 0 || x >= ps[:w] || y >= ps[:h]
  hero = ps[:heroes][st.hero_idx]
  ch = ps[:grid][y][x]
  return false if %w[# L K T $ / \\ M].include?(ch)

  # Elevated Kiln Terrace (H): can only climb onto H from H or Stone Stairs (S) (or fly/float)
  if ch == "H" && !from_x.nil? && !from_y.nil?
    from_ch = ps[:grid][from_y][from_x]
    unless from_ch == "H" || from_ch == "S"
      return false if for_boulder
      return false if hero != "mosto" && st.float_steps <= 0
    end
  end

  case ch
  when "I"
    fi = ps[:frosts].index([x, y])
    return false if fi && (st.melted_mask & (1 << fi)) == 0
  when "C"
    ci = ps[:crystals].index([x, y])
    return false if ci && (st.crystal_mask & (1 << ci)) == 0
  when "D"
    return false unless all_plates_pressed?(ps, st)
  when "G"
    gi = ps[:gaps].index([x, y])
    vined = gi && (st.vine_mask & (1 << gi)) != 0
    unless vined
      return false if for_boulder
      return false if hero != "mosto" && st.float_steps <= 0
    end
  when "~", "^"
    return false if for_boulder
    return false if hero != "mosto" && st.float_steps <= 0
  when "1"
    if st.tide == 2
      return false if for_boulder
      return false if hero != "mosto" && st.float_steps <= 0
    end
  when "2"
    if st.tide != 0
      return false if for_boulder
      return false if hero != "mosto" && st.float_steps <= 0
    end
  when "W"
    # Tidal Waterwheel Sluice: walkable ONLY at Mid Tide (1)
    if st.tide != 1
      return false if for_boulder
      return false if hero != "mosto" && st.float_steps <= 0
    end
  when "="
    if st.tide != 2
      return false if for_boulder
      return false if hero != "mosto" && st.float_steps <= 0
    end
  when "+"
    return false if st.minor
  when "-"
    return false unless st.minor
  when ":"
    return false if st.beat != 0
  when ";"
    return false if st.beat != 1
  end
  true
end

def initial_state(ps)
  st = State.new(
    ps[:start][0], ps[:start][1], 0, ps[:init_bulb], false, ps[:init_tide], ps[:init_minor], 0, 0,
    ps[:lantern_init_lit], 0, 0, 0, 0,
    ps[:boulders_init].map(&:dup), nil, nil
  )
  apply_otto_melt(ps, st)
  st
end

def goal_met?(ps, st)
  return false unless st.x == ps[:exit_pt][0] && st.y == ps[:exit_pt][1]
  all_lit = st.lit_mask == ((1 << ps[:lanterns].length) - 1)
  all_chimes = st.chime_mask == ((1 << ps[:chimes].length) - 1)
  case ps[:goal]
  when "all_lit" then all_lit
  when "all_chimes" then all_chimes
  when "full_harmony" then all_lit && all_chimes
  else true
  end
end

def step_state(ps, st0, verb)
  st = clone_state(st0)
  hero = ps[:heroes][st.hero_idx]

  DIRS.each do |name, dx, dy|
    next unless verb == name
    nx = st.x + dx
    ny = st.y + dy
    bi = st.boulders.index([nx, ny])
    if bi
      return nil unless hero == "moss"
      bx = nx + dx
      by = ny + dy
      return nil if !walkable?(ps, st, bx, by, true, nx, ny) || st.boulders.include?([bx, by])
      st.boulders[bi] = [bx, by]
    end
    return nil unless walkable?(ps, st, nx, ny, false, st.x, st.y)
    st.x = nx
    st.y = ny
    st.float_steps -= 1 if st.float_steps > 0
    apply_otto_melt(ps, st)
    return st
  end

  if verb.start_with?("H")
    hi = verb[1..].to_i
    return nil if hi < 0 || hi >= ps[:heroes].length || hi == st.hero_idx
    st.hero_idx = hi
    return nil unless walkable?(ps, st, st.x, st.y, false)
    apply_otto_melt(ps, st)
    return st
  end

  if verb == "ACT"
    case hero
    when "otto"
      lit_any = false
      if st.bulb
        ps[:lanterns].each_with_index do |(lx, ly), li|
          if (lx - st.x).abs + (ly - st.y).abs == 1 && (st.lit_mask & (1 << li)) == 0
            st.lit_mask |= (1 << li)
            lit_any = true
          end
        end
      end
      unless lit_any
        return nil if st.bulb
        st.bulb = true
        apply_otto_melt(ps, st)
      end
      return st
    when "moss"
      sprouted = false
      ps[:gaps].each_with_index do |(gx, gy), gi|
        if (gx - st.x).abs + (gy - st.y).abs == 1 && (st.vine_mask & (1 << gi)) == 0
          st.vine_mask |= (1 << gi)
          sprouted = true
        end
      end
      return sprouted ? st : nil
    when "miemou"
      st.tide = (st.tide + 1) % 3
      ps[:crystals].each_with_index do |(cx, cy), ci|
        st.crystal_mask |= (1 << ci) if (cx - st.x).abs + (cy - st.y).abs <= 2
      end
      ps[:chimes].each_with_index do |(kx, ky), ki|
        st.chime_mask |= (1 << ki) if (kx - st.x).abs + (ky - st.y).abs <= 2
      end
      return walkable?(ps, st, st.x, st.y, false) ? st : nil
    when "mosto"
      ps[:lanterns].each_with_index do |(lx, ly), li|
        next unless (lx - st.x).abs + (ly - st.y).abs == 1
        is_lit = (st.lit_mask & (1 << li)) != 0
        if !st.carry && is_lit
          st.lit_mask &= ~(1 << li)
          st.carry = true
          return st
        elsif st.carry && !is_lit
          st.lit_mask |= (1 << li)
          st.carry = false
          return st
        end
      end
      return nil
    end
  end

  if verb.start_with?("B")
    deg = verb[1..].to_i
    return nil unless ps[:buddies].include?(deg)
    case deg
    when 1
      on_plate = ps[:plates].include?([st.x, st.y])
      if st.bell.nil?
        return nil unless on_plate
        st.bell = [st.x, st.y]
        return st
      elsif st.bell == [st.x, st.y]
        st.bell = nil
        return st
      elsif on_plate
        st.bell = [st.x, st.y]
        return st
      else
        st.x, st.y = st.bell[0], st.bell[1]
        return nil unless walkable?(ps, st, st.x, st.y, false)
        apply_otto_melt(ps, st)
        return st
      end
    when 2
      st.beat = 1 - st.beat
      return walkable?(ps, st, st.x, st.y, false) ? st : nil
    when 3
      st.minor = !st.minor
      return walkable?(ps, st, st.x, st.y, false) ? st : nil
    when 4
      return nil if st.float_steps > 0
      st.float_steps = 3
      return st
    when 5
      # Corllo [5 Sol] 4-way spiral acoustic beam with 90-degree reflection off Echo Prisms (/ \ M)
      changed = false
      DIRS.each do |_, init_dx, init_dy|
        dx = init_dx
        dy = init_dy
        cx = st.x + dx
        cy = st.y + dy
        bounces = 0
        steps_guard = 0
        while cx >= 0 && cy >= 0 && cx < ps[:w] && cy < ps[:h] && steps_guard < 48
          steps_guard += 1
          cell = ps[:grid][cy][cx]
          break if cell == "#"
          if cell == "/" || cell == "\\" || cell == "M"
            break if bounces >= 12
            bounces += 1
            slash = (cell == "/") || (cell == "M" && st.beat == 0)
            if slash
              dx, dy = -dy, -dx
            else
              dx, dy = dy, dx
            end
            cx += dx
            cy += dy
            next
          end
          if (fi = ps[:frosts].index([cx, cy])) && (st.melted_mask & (1 << fi)) == 0
            st.melted_mask |= (1 << fi)
            changed = true
          end
          if (ci = ps[:crystals].index([cx, cy])) && (st.crystal_mask & (1 << ci)) == 0
            st.crystal_mask |= (1 << ci)
            changed = true
          end
          if (ki = ps[:chimes].index([cx, cy])) && (st.chime_mask & (1 << ki)) == 0
            st.chime_mask |= (1 << ki)
            changed = true
          end
          cx += dx
          cy += dy
        end
      end
      return changed ? st : nil
    when 6
      return nil unless ps[:plates].include?([st.x, st.y])
      return nil if st.echo == [st.x, st.y]
      st.echo = [st.x, st.y]
      return st
    when 7
      DIRS.each do |_, dx, dy|
        sx = st.x + dx * 2
        sy = st.y + dy * 2
        while sx >= 0 && sy >= 0 && sx < ps[:w] && sy < ps[:h]
          break if ps[:grid][sy][sx] == "#"
          if (bi = st.boulders.index([sx, sy]))
            dest_x = sx - dx
            dest_y = sy - dy
            if [dest_x, dest_y] != [st.x, st.y] && walkable?(ps, st, dest_x, dest_y, true) && !st.boulders.include?([dest_x, dest_y])
              st.boulders[bi] = [dest_x, dest_y]
              return st
            end
            break
          end
          sx += dx
          sy += dy
        end
      end
      return nil
    end
  end

  nil
end

def solve_stage(raw, max_states = 80_000)
  ps = parse_stage(raw)
  s0 = initial_state(ps)
  return { solved: true, path: [], states: 1 } if goal_met?(ps, s0)

  flat_tiles = ps[:grid].flatten
  verbs = %w[U R D L ACT]
  ps[:heroes].each_index { |i| verbs << "H#{i}" }
  ps[:buddies].each do |b|
    case b
    when 1 then verbs << "B1" unless ps[:plates].empty?
    when 2 then verbs << "B2" if (flat_tiles & %w[: ; M]).any?
    when 3 then verbs << "B3" if flat_tiles.include?("+") || flat_tiles.include?("-")
    when 4 then verbs << "B4" if (flat_tiles & %w[^ ~ G 1 2 W = H]).any?
    when 5 then verbs << "B5" if (!ps[:chimes].empty? || !ps[:crystals].empty? || !ps[:frosts].empty?)
    when 6 then verbs << "B6" if ps[:plates].length >= 2
    when 7 then verbs << "B7" unless ps[:boulders_init].empty?
    end
  end

  queue = [s0]
  parents = [-1]
  moves = [""]
  visited = { s0.hash => true }
  # Use explicit array key to avoid hash collisions
  visited_exact = { s0.to_a => true }
  head = 0

  while head < queue.length && queue.length < max_states
    cur = queue[head]
    verbs.each do |vb|
      nxt = step_state(ps, cur, vb)
      next unless nxt
      key = nxt.to_a
      next if visited_exact[key]
      visited_exact[key] = true
      idx = queue.length
      queue << nxt
      parents << head
      moves << vb
      if goal_met?(ps, nxt)
        sol = []
        p = idx
        while p > 0
          sol << moves[p]
          p = parents[p]
        end
        return { solved: true, path: sol.reverse, states: queue.length }
      end
    end
    head += 1
  end

  { solved: false, path: [], states: queue.length }
end

puts "=== Verifying All 63 Stages via Deterministic BFS Solver ==="
out_stages = []
failed = []

STAGES.each_with_index do |stg, idx|
  res = solve_stage(stg)
  if res[:solved]
    enriched = stg.merge(par: res[:path].length, solution: res[:path], exploredStates: res[:states])
    out_stages << enriched
    puts format("OK [%02d/63] %-6s · %-22s -> par=%2d (%5d states)", idx + 1, stg[:id], stg[:name], res[:path].length, res[:states])
  else
    failed << stg[:id]
    puts "FAIL [#{idx + 1}/63] #{stg[:id]} (#{stg[:name]}) after #{res[:states]} states"
  end
end

raise "Unsolved stages: #{failed.join(', ')}" unless failed.empty?

puts "\n=== Simulating Tactical Light-Tide-Chord Boss Encounters (400 runs/boss) ==="
foe_by_id = FOES.each_with_object({}) { |f, h| h[f[:id]] = f }
hero_by_id = HEROES.each_with_object({}) { |h, m| m[h[:id]] = h }

[
  [1, "boss_ch1_foghorn"],
  [2, "boss_ch2_kilnwhale"],
  [3, "boss_ch3_marionette"],
  [4, "boss_ch4_organ"],
  [5, "boss_ch5_conductor"],
  [6, "boss_ch6_spindle"],
  [7, "boss_ch7_silence"]
].each do |ch_id, boss_id|
  boss = foe_by_id[boss_id]
  ch = CHAPTERS[ch_id - 1]
  lv = ch_id * 2
  wins = 0
  total_rounds = 0

  400.times do |seed|
    party = ch[:unlockedHeroes].map do |hid|
      base = hero_by_id[hid]
      mhp = base[:hp] + (lv - 1) * 9
      { id: hid, hp: mhp, max_hp: mhp, atk: base[:atk] + (lv - 1) * 3, def: base[:def] + ((lv - 1) * 1.4).floor }
    end
    bhp = boss[:hp]
    light = 4
    staff = []
    tea = 2
    round = 0

    while bhp > 0 && party.any? { |p| p[:hp] > 0 } && round < 32
      round += 1
      party.each_with_index do |actor, pi|
        next if actor[:hp] <= 0 || bhp <= 0
        if actor[:hp] < actor[:max_hp] * 0.38 && tea > 0
          actor[:hp] = [actor[:max_hp], actor[:hp] + 45].min
          tea -= 1
          next
        end
        avail = ch[:unlockedBuddies]
        deg = avail[(round + pi) % avail.length]
        if light >= 1
          light -= 1
          staff << deg
          bhp -= ([4, actor[:atk] - (boss[:def] * 0.5).floor].max + (deg == boss[:weakDegree] ? 9 : 3))
          if staff.length >= 3
            bhp -= (actor[:atk] * 2.45).floor
            light = [6, light + 2].min
            party.each { |ally| ally[:hp] = [ally[:max_hp], ally[:hp] + 16].min if ally[:hp] > 0 }
            staff.clear
          end
        else
          light = [6, light + 1].min
          bhp -= [3, (actor[:atk] * 0.85).floor - (boss[:def] * 0.5).floor].max
        end
      end
      break if bhp <= 0

      if (round % 3).zero?
        party.each do |t|
          next if t[:hp] <= 0
          dmg = [4, (boss[:atk] * 0.85).floor - t[:def]].max
          t[:hp] = [0, t[:hp] - dmg].max
        end
      else
        alive = party.select { |p| p[:hp] > 0 }
        tgt = alive[(seed + round) % alive.length]
        dmg = [5, boss[:atk] + (round % 4) - tgt[:def]].max
        tgt[:hp] = [0, tgt[:hp] - dmg].max
      end
      light = [6, light + 1].min
    end

    if bhp <= 0
      wins += 1
      total_rounds += round
    end
  end

  win_rate = (wins.to_f / 400.0) * 100.0
  avg_r = wins.positive? ? (total_rounds.to_f / wins) : 0.0
  puts format("Boss Ch.%d (%-20s): winRate=%5.1f%% | avgRounds=%.1f", ch_id, boss_id, win_rate, avg_r)
  raise "Boss balance out of target range for #{boss_id}" if win_rate < 75.0 || avg_r < 3.0
end

total_minutes = CHAPTERS.sum { |c| c[:estMinutes] }
puts "\n=== Content & Playtime Audit ==="
puts "7 Chapters | 63 Proven Stages (42 Story + 21 Master Vaults) | 12 Canonical IP Characters"
puts "8 Musical Chords | 16 Kiln Relics | 28 Lore Steles | Estimated First-Run Playtime: #{total_minutes} min (#{format('%.2f', total_minutes / 60.0)} hrs) + Endless Spire"

bundle = {
  version: "2.0.0",
  title: "灯台索魔 · 失律群岛",
  subtitle: "OTTOSSOM: The Unsung Archipelago",
  heroes: HEROES,
  scaleBuddies: SCALE_BUDDIES,
  chords: CHORDS,
  relics: RELICS,
  steles: STELES,
  foes: FOES,
  chapters: CHAPTERS,
  stages: out_stages
}

out_path = "/Users/someone/Projects/OTTOSSOM/Game/Resources/symphony.json"
File.write(out_path, JSON.pretty_generate(bundle))
puts "SUCCESS: Wrote #{out_path} (#{File.size(out_path)} bytes)"
