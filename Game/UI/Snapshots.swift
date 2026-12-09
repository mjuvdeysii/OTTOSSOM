import SwiftUI

/// CI only (launched with -snapshots): walks through flagship Symphony screens (title, 7-chapter atlas,
/// intertidal & bimodal stages, chord combat, boss finale, Tidestone Haven chamber & forge, Endless Spire)
/// so GitHub Actions captures clean iPhone Simulator screenshots of every major gameplay pillar.
@MainActor
enum Snapshots {
    static var dir: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("snap")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    static func say(_ name: String) { try? name.write(to: dir.appendingPathComponent("now.txt"), atomically: true, encoding: .utf8) }
    static func wait(_ s: Double) async { try? await Task.sleep(for: .milliseconds(Int(s * 1000))) }

    static func run(_ router: Router) async {
        Sound.shared.enabled = false
        SymSaveStore.shared.unlockAllForShowcase()

        let probes: [(String, String, Double)] = [
            ("title", "00_sym_title", 4.0),
            ("atlas", "01_sym_atlas", 3.5),
            ("stage1", "02_sym_harbour", 3.5),
            ("stage_tide", "03_sym_intertidal", 3.5),
            ("stage_mirror", "04_sym_mirror", 3.5),
            ("battle", "05_sym_chord_battle", 3.5),
            ("boss", "06_sym_final_boss", 3.5),
            ("haven", "07_sym_chamber_room", 3.5),
            ("forge", "08_sym_kiln_forge", 3.5),
            ("spire", "09_sym_endless_spire", 3.5)
        ]

        for (probe, shotName, hold) in probes {
            router.screen = .symphony(probe)
            await wait(hold)
            say(shotName)
            await wait(5.0)
        }
        router.screen = .title
        await wait(1.0)
        say("done")
    }
}
