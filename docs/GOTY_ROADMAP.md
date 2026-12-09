# 《灯台索魔 · 失律群岛》App Store 年度游戏（GOTY）持续推进路线图

> **最高红线**：
> 1. **官方 IP 红区零篡改**：严格保护 Moss、Otto、Mosto（含 `Game/Resources/Art3D` 与 `Tools/art` 官方 3D 模型与贴图）、Mie & Mou（冷白瓷与深靛板岩釉、严禁腮红与暖黄底）及 7 位音高窑陶伙伴（陶诺、豆叩、拍咯、呜嘟、壳咯、钵莫、叮尖）的造型、比例、官方色值与性格设定。
> 2. **跨项目绝对隔离**：仅允许读写 `/Users/someone/Projects/OTTOSSOM` 目录，严禁改动 `/Users/someone/Projects` 下的任何其他项目。
> 3. **对标水准**：以历届 App Store 年度 iPhone 游戏（*Monument Valley*、*Afterplace*、*Sky: Children of the Light*、*Lara Croft GO*、*Balatro*）的交互手感、视听微演出、关卡巧思与心流密度为唯一停机验收线。

## 已完成里程碑

- [x] **Sprint 01（v2.0 核心架构与全 IP 集结基座）**
  - 完成全 12 位官方 IP 角色同台机制化（4 组领队角色 + 7 位音高窑陶伙伴驻波调谐盘）。
  - 构建 7 大群岛章节、63 座箱庭解谜探索关卡（42 幕主线 + 21 间大师调律秘匣），100% 通过 `Tools/symphony/build_symphony.rb` 确定性 BFS 最优步数求解证明。
  - 构建「光 · 潮 · 和弦」零废招策略共鸣战斗引擎、8 大真实乐理和弦、7 场多乐章首领战（通过 2,800 场蒙特卡洛胜率与回合数平衡模拟）。
  - 落地 100% 离线 `AVAudioEngine` 毛毡钢琴 + 窑陶泛音 + 大/小调实时转调配乐引擎、石候灯塔港（七音合奏室 / 16 件窑变釉器坊 / 28 碑古谱录）、双结局与无尽回响塔，总单周目流程达 4.1+ 小时。

- [x] **Sprint 02（关卡空间纵深扩充：大型多层复合箱庭与章节专属新机关）**
  - 在 `Tools/symphony/build_symphony.rb` 与 `Game/Symphony/SymEngine.swift` 中完成 1:1 同步新增 4 组建筑箱庭新机关：立体窑台高差（`H`）与石阶坡道（`S`）、半潮水车闸桥（`W`）、固定回音棱镜（`/` `\`）与节拍旋转棱镜（`M`），并让壳咯 `[5 Sol]` 螺旋声束实现 90° 多段折返穿墙唤醒密室音棱。
  - 将全部 7 座章节首领战前厅与 3 座核心机制关（`c1_s6`, `c2_s5`, `c2_s6`, `c3_s6`, `c4_s2`, `c4_s6`, `c5_s6`, `c6_s6`, `c7_s6`, `c7_v3`）重制为 10×7 / 11×7 / 12×7 多层复合建筑箱庭，全部 63/63 关 100% 通过确定性 BFS 最优解校验并更新 `Game/Resources/symphony.json`（103,338 bytes）。
  - 在 `SymIPCanvas.swift` 与 `SymphonyViews.swift` 中落地立体窑台立面投影、阶梯纹理、半潮旋转水车轮叶、棱镜镜面与壳咯多段折返发光声束（`traceCorlloBeams`），并新增 `testSprint02DioramaElevationWaterwheelAndEchoPrisms` 单元测试。

- [x] **Sprint 03（电影级 Canvas 微演出、粒子光影与镜头呼吸）**
  - 在 `Game/Symphony/SymIPCanvas.swift` 中落地 **7 大章节专属生态粒子光影层**（Ch.1 礁港金萤、Ch.2 随三石潮位变速的海盐潮沫、Ch.3 随大/小调实时切换的晴昼花瓣与雨夜斜雨、Ch.4 随呜嘟浮空加速的陶窟热气流、Ch.5 回廊紫雾与钵莫残影绕环、Ch.6 风塔流云金线、Ch.7 七音汇聚晨光与破晓拱门日辉），并全面适配 `accessibilityReduceMotion`。
  - 将箱庭 `SymDioramaBoardView` 升级至 60Hz 镜头呼吸（`breathScale`），落地角色 **步态平滑插值 + 跃步抛物线 + 挤压拉伸（Squash & Stretch）**、高台海拔抬升、`SymBoardBurst` 动作微尘/潮汐波纹/调式切变/七音驻波扩散环。
  - 新增 `SymChordResonanceOverlay` **八大和弦全屏驻波光环**（三音伙伴官方釉色同心驻波 + 12 道窑陶星芒）并接入 `SymCombatTheaterView` 与敌方受击回弹微动效，同步补充 `testSprint03VFXPrimitivesAndChordResonanceColors`。

- [x] **Sprint 04（七大首领专属机制演出与支线 NPC 群岛剧场）**
  - 在 `Game/Symphony/SymCombat.swift` 与 `SymCombatTheaterView` 中为全部 7 位章节首领落地差异化场地干扰机制（Ch.1 雾号吹散灵光、Ch.2 窑鲸掀潮改位、Ch.3 双面偶假面强切大小调、Ch.4 风琴岩灵闭锁音管 1 回合、Ch.5 遗忘乐长倒带和弦末音并返还灵光、Ch.6 陀螺守卫 2 层离心护盾由叮尖 `[7 Ti]` 或和弦击碎、Ch.7 无声之核三乐章动态演进并在第三乐章赠予晨曦灵光），并落地战场机制横幅、音管闭锁态与离心盾角标。
  - 在 `SymModels.swift` 与 `SymHavenScreen` 中新增向后兼容的 `claimedQuests` 存档字段与 **7 项石候灯塔港「群岛委托剧场」**，覆盖全部 12 位官方 IP 角色，支持实时进度追踪、陶片/茶点领奖及可随时回看的港湾短剧。
  - 在 `GameTests/SymphonyTests.swift` 新增 `testSprint04BossSignatureMechanicsAndHavenQuests` 专项单元测试，2,800 场新机制蒙特卡洛首领模拟胜率 100.0%（3.0–5.0 回合）。

- [x] **Sprint 05（声学细节精修与 Core Haptics 定制触觉谱）**
  - 在 `Game/Symphony/SymAudio.swift` 中落地 `SymHaptics` Core Haptics 引擎与可单测触觉谱配方：覆盖全部 12 位官方 IP 角色（奥托灯丝渐亮、莫斯藤蔓萌芽、咩与哞潮水漫石、莫斯托歪王冠窃火双搏心跳，以及 7 位窑陶伙伴的陶钟余振/木鱼脆响/不倒翁摇摆/陶笛气浪/海螺声束/手碟颤鸣/陀螺导音）、8 大和弦三段渐强驻波、三石潮汐漫石波与首领机制低频预警震颤，并完整支持 `Haptic.on` 开关与无 Core Haptics 设备降级。
  - 将 `SymAudio` 全 8 首章节室内乐升级为 **64 拍 A/B 双变奏曲式**（B 段编入低音窑陶根音脉冲与上三度/五度陶钟对位副旋律），新增 2-tap 阻尼窑洞回声尾音（`applyCeramicEcho`）、来电/切后台自动恢复监听，以及首领战专属陶框鼓张力层（`playScore(chapter:isMinor:isBoss:)`，BPM 提升 8%）。
  - 在 `SymphonyViews.swift` 全界面（标题 7 音互动队列、箱庭移动/领队技能/潮汐/音盘、战斗剧场出招/和弦爆发/首领机制横幅、灯塔港室内乐房、无尽回响塔）完成触觉与首领配乐接入，并在 `GameTests/SymphonyTests.swift` 新增 `testSprint05AcousticDualVariationAndHapticSpecs` 单元测试。

- [x] **Sprint 06（无障碍体验、动态字体、iPad/iPhone 全尺寸自适应与零瑕疵终审）**
  - 在 `Game/Symphony/SymModels.swift` 中新增 `SymSaveData.schemaVersion`（v2）、`sanitize()` 自愈校验、`decodeSafely(from:)` 与双键自动热备恢复（`storageKey` + `backupKey`），杜绝跨版本升级或异常退出的存档损坏风险。
  - 落地 `SymAdaptiveLayout` 全尺寸屏幕自适应体系（覆盖 iPhone SE 至 iPad Pro `.regular` 宽屏，箱庭扩展至 980pt、战斗剧场 820pt、灯塔港合奏室自动切换 2 列 / 4 列网格），并全面接入 `.dynamicTypeSize(.small ... .accessibility2)` 与 `.minimumScaleFactor`。
  - 落地 `SymAccessibility` VoiceOver 语义引擎，补齐箱庭棋盘、三石潮汐徽章、四向步进、领队技能、7 位窑陶伙伴、首领离心盾/音管闭锁态的无障碍标签与 `UIAccessibility.post(.announcement)` 实时播报；全面贯通 `accessibilityReduceMotion`（含标题背景呼吸与战斗受击震动保护）。
  - 在 `GameTests/SymphonyTests.swift` 新增 `testSprint06AccessibilityAdaptiveLayoutAndSaveResilience` 专项单测，完成全部 6 个 Sprint 的 App Store 年度游戏水准终审闭环。

## 封版验收状态

- **全 6 阶段路线图（Sprint 01 – Sprint 06）已 100% 完成**，具备提交本地 Xcode 模拟器联调与 TestFlight 封版验收条件。
