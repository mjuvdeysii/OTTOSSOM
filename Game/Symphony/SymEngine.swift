import Foundation

// MARK: - Grid Coordinate & Deterministic Puzzle-Exploration State Machine
// Exact 1:1 parity with Tools/symphony/build_symphony.rb so all 63 proven solutions replay & live hints solve in <5ms.

struct SymPt: Hashable, Codable, Equatable {
    var x: Int
    var y: Int
    init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
    func manhattan(_ other: SymPt) -> Int { abs(x - other.x) + abs(y - other.y) }
}

struct SymBoardState: Hashable, Equatable {
    var x: Int
    var y: Int
    var heroIdx: Int
    var bulb: Bool
    var carry: Bool
    var tide: Int          // 0 = 潮尽(Ebb, 3 stones), 1 = 半潮(Mid, 2 stones), 2 = 满潮(High, 1 stone)
    var minor: Bool        // false = 大调(Major), true = 小调(Minor)
    var beat: Int          // 0 or 1 (Doko clockwork parity)
    var floatSteps: Int    // 0..3 (Udo ocarina float steps)
    var litMask: Int
    var chimeMask: Int
    var meltedMask: Int
    var crystalMask: Int
    var vineMask: Int
    var boulders: [SymPt]
    var bell: SymPt?       // Taono [1 Do] Home-Bell anchor
    var echo: SymPt?       // Bomo [6 La] Violet Memory Echo
    var steps: Int = 0

    // Semantic equality for BFS visited deduplication (excludes step counter)
    var bfsKey: SymBFSKey {
        SymBFSKey(
            x: x, y: y, heroIdx: heroIdx, bulb: bulb, carry: carry,
            tide: tide, minor: minor, beat: beat, floatSteps: floatSteps,
            litMask: litMask, chimeMask: chimeMask, meltedMask: meltedMask,
            crystalMask: crystalMask, vineMask: vineMask,
            boulders: boulders, bell: bell, echo: echo
        )
    }
}

struct SymBFSKey: Hashable {
    let x: Int
    let y: Int
    let heroIdx: Int
    let bulb: Bool
    let carry: Bool
    let tide: Int
    let minor: Bool
    let beat: Int
    let floatSteps: Int
    let litMask: Int
    let chimeMask: Int
    let meltedMask: Int
    let crystalMask: Int
    let vineMask: Int
    let boulders: [SymPt]
    let bell: SymPt?
    let echo: SymPt?
}

struct SymBeamFlash: Equatable {
    let origin: SymPt
    let polylines: [[SymPt]]
    let at: Date
}

final class SymParsedStage {
    let spec: SymStageSpec
    let w: Int
    let h: Int
    let grid: [[Character]]
    let start: SymPt
    let exitPt: SymPt
    let lanterns: [SymPt]
    let lanternInitLit: Int
    let chimes: [SymPt]
    let frosts: [SymPt]
    let crystals: [SymPt]
    let gaps: [SymPt]
    let plates: [SymPt]
    let bouldersInit: [SymPt]

    static let dirs: [(verb: String, dx: Int, dy: Int)] = [
        ("U", 0, -1), ("R", 1, 0), ("D", 0, 1), ("L", -1, 0)
    ]

    init(_ spec: SymStageSpec) {
        self.spec = spec
        let rows = spec.map
        self.h = rows.count
        self.w = rows.first?.count ?? 0

        var g = Array(repeating: Array(repeating: Character("."), count: w), count: h)
        var st = SymPt(1, 1)
        var ex = SymPt(max(1, w - 2), max(1, h - 2))
        var lants: [SymPt] = []
        var initLit = 0
        var chms: [SymPt] = []
        var frs: [SymPt] = []
        var crys: [SymPt] = []
        var gps: [SymPt] = []
        var plts: [SymPt] = []
        var blds: [SymPt] = []

        for (y, line) in rows.enumerated() {
            for (x, ch) in line.enumerated() where x < w {
                let pt = SymPt(x, y)
                switch ch {
                case "@":
                    st = pt; g[y][x] = "."
                case "E":
                    ex = pt; g[y][x] = "E"
                case "L":
                    lants.append(pt); g[y][x] = "L"
                case "*":
                    initLit |= (1 << lants.count)
                    lants.append(pt); g[y][x] = "L"
                case "K":
                    chms.append(pt); g[y][x] = "K"
                case "I":
                    frs.append(pt); g[y][x] = "I"
                case "C":
                    crys.append(pt); g[y][x] = "C"
                case "G":
                    gps.append(pt); g[y][x] = "G"
                case "P":
                    plts.append(pt); g[y][x] = "P"
                case "B":
                    blds.append(pt); g[y][x] = "."
                default:
                    g[y][x] = ch
                }
            }
        }

        self.grid = g
        self.start = st
        self.exitPt = ex
        self.lanterns = lants
        self.lanternInitLit = initLit
        self.chimes = chms
        self.frosts = frs
        self.crystals = crys
        self.gaps = gps
        self.plates = plts
        self.bouldersInit = blds
    }

    var initialState: SymBoardState {
        var st = SymBoardState(
            x: start.x, y: start.y, heroIdx: 0,
            bulb: spec.initBulb, carry: false,
            tide: spec.initTide, minor: spec.initMinor,
            beat: 0, floatSteps: 0,
            litMask: lanternInitLit, chimeMask: 0,
            meltedMask: 0, crystalMask: 0, vineMask: 0,
            boulders: bouldersInit, bell: nil, echo: nil, steps: 0
        )
        applyOttoMelt(&st)
        return st
    }

    func activeHeroId(_ st: SymBoardState) -> String {
        guard spec.heroes.indices.contains(st.heroIdx) else { return "otto" }
        return spec.heroes[st.heroIdx]
    }

    func applyOttoMelt(_ st: inout SymBoardState) {
        guard activeHeroId(st) == "otto" && st.bulb else { return }
        let me = SymPt(st.x, st.y)
        for (i, fp) in frosts.enumerated() where fp.manhattan(me) <= 2 {
            st.meltedMask |= (1 << i)
        }
    }

    func allPlatesPressed(_ st: SymBoardState) -> Bool {
        if plates.isEmpty { return true }
        let me = SymPt(st.x, st.y)
        return plates.allSatisfy { p in
            me == p || st.boulders.contains(p) || st.bell == p || st.echo == p
        }
    }

    func isWalkable(_ st: SymBoardState, x: Int, y: Int, forBoulder: Bool = false, from: SymPt? = nil) -> Bool {
        guard x >= 0, y >= 0, x < w, y < h else { return false }
        let hero = activeHeroId(st)
        let ch = grid[y][x]
        if ch == "#" || ch == "L" || ch == "K" || ch == "T" || ch == "$" || ch == "/" || ch == "\\" || ch == "M" { return false }

        // Elevated Kiln Terrace (H): can only climb onto H from H or Stone Stairs (S), or fly/float
        if ch == "H", let src = from, src.x >= 0, src.y >= 0, src.x < w, src.y < h {
            let fromCh = grid[src.y][src.x]
            if fromCh != "H" && fromCh != "S" {
                if forBoulder { return false }
                if hero != "mosto" && st.floatSteps <= 0 { return false }
            }
        }

        let pt = SymPt(x, y)

        switch ch {
        case "I":
            if let fi = frosts.firstIndex(of: pt), (st.meltedMask & (1 << fi)) == 0 { return false }
        case "C":
            if let ci = crystals.firstIndex(of: pt), (st.crystalMask & (1 << ci)) == 0 { return false }
        case "D":
            if !allPlatesPressed(st) { return false }
        case "G":
            let gi = gaps.firstIndex(of: pt)
            let vined = gi.map { (st.vineMask & (1 << $0)) != 0 } ?? false
            if !vined {
                if forBoulder { return false }
                if hero != "mosto" && st.floatSteps <= 0 { return false }
            }
        case "~", "^":
            if forBoulder { return false }
            if hero != "mosto" && st.floatSteps <= 0 { return false }
        case "1":
            if st.tide == 2 {
                if forBoulder { return false }
                if hero != "mosto" && st.floatSteps <= 0 { return false }
            }
        case "2":
            if st.tide != 0 {
                if forBoulder { return false }
                if hero != "mosto" && st.floatSteps <= 0 { return false }
            }
        case "W":
            // Tidal Waterwheel Sluice: solid bridge ONLY at Mid Tide (1)
            if st.tide != 1 {
                if forBoulder { return false }
                if hero != "mosto" && st.floatSteps <= 0 { return false }
            }
        case "=":
            if st.tide != 2 {
                if forBoulder { return false }
                if hero != "mosto" && st.floatSteps <= 0 { return false }
            }
        case "+":
            if st.minor { return false }
        case "-":
            if !st.minor { return false }
        case ":":
            if st.beat != 0 { return false }
        case ";":
            if st.beat != 1 { return false }
        default:
            break
        }
        return true
    }

    func objectiveReady(_ st: SymBoardState) -> Bool {
        let allLit = st.litMask == ((1 << lanterns.count) - 1)
        let allChimes = st.chimeMask == ((1 << chimes.count) - 1)
        switch spec.goal {
        case "all_lit": return allLit
        case "all_chimes": return allChimes
        case "full_harmony": return allLit && allChimes
        default: return true
        }
    }

    func goalMet(_ st: SymBoardState) -> Bool {
        st.x == exitPt.x && st.y == exitPt.y && objectiveReady(st)
    }

    /// Applies one atomic verb ("U","R","D","L", "H0".."H3", "ACT", "B1".."B7").
    /// Set `strictBFS` to true during solver runs for exact 1:1 state pruning with build_symphony.rb.
    func step(_ st0: SymBoardState, verb: String, strictBFS: Bool = false) -> SymBoardState? {
        var st = st0
        let hero = activeHeroId(st)

        for d in Self.dirs where verb == d.verb {
            let curPt = SymPt(st.x, st.y)
            let nx = st.x + d.dx
            let ny = st.y + d.dy
            let npt = SymPt(nx, ny)
            if let bi = st.boulders.firstIndex(of: npt) {
                guard hero == "moss" else { return nil }
                let bx = nx + d.dx
                let by = ny + d.dy
                let bpt = SymPt(bx, by)
                guard isWalkable(st, x: bx, y: by, forBoulder: true, from: npt), !st.boulders.contains(bpt) else { return nil }
                st.boulders[bi] = bpt
            }
            guard isWalkable(st, x: nx, y: ny, forBoulder: false, from: curPt) else { return nil }
            st.x = nx
            st.y = ny
            if st.floatSteps > 0 { st.floatSteps -= 1 }
            st.steps += 1
            applyOttoMelt(&st)
            return st
        }

        if verb.hasPrefix("H"), let hi = Int(verb.dropFirst()) {
            guard spec.heroes.indices.contains(hi), hi != st.heroIdx else { return nil }
            st.heroIdx = hi
            guard isWalkable(st, x: st.x, y: st.y, forBoulder: false) else { return nil }
            st.steps += 1
            applyOttoMelt(&st)
            return st
        }

        if verb == "ACT" {
            let me = SymPt(st.x, st.y)
            switch hero {
            case "otto":
                var litAny = false
                if st.bulb {
                    for (li, lp) in lanterns.enumerated() where lp.manhattan(me) == 1 && (st.litMask & (1 << li)) == 0 {
                        st.litMask |= (1 << li)
                        litAny = true
                    }
                }
                if !litAny {
                    if strictBFS && st.bulb { return nil }
                    st.bulb.toggle()
                    applyOttoMelt(&st)
                }
                st.steps += 1
                return st

            case "moss":
                var sprouted = false
                for (gi, gp) in gaps.enumerated() where gp.manhattan(me) == 1 && (st.vineMask & (1 << gi)) == 0 {
                    st.vineMask |= (1 << gi)
                    sprouted = true
                }
                guard sprouted else { return nil }
                st.steps += 1
                return st

            case "miemou":
                st.tide = (st.tide + 1) % 3
                for (ci, cp) in crystals.enumerated() where cp.manhattan(me) <= 2 {
                    st.crystalMask |= (1 << ci)
                }
                for (ki, kp) in chimes.enumerated() where kp.manhattan(me) <= 2 {
                    st.chimeMask |= (1 << ki)
                }
                guard isWalkable(st, x: st.x, y: st.y, forBoulder: false) else { return nil }
                st.steps += 1
                return st

            case "mosto":
                for (li, lp) in lanterns.enumerated() where lp.manhattan(me) == 1 {
                    let isLit = (st.litMask & (1 << li)) != 0
                    if !st.carry && isLit {
                        st.litMask &= ~(1 << li)
                        st.carry = true
                        st.steps += 1
                        return st
                    } else if st.carry && !isLit {
                        st.litMask |= (1 << li)
                        st.carry = false
                        st.steps += 1
                        return st
                    }
                }
                return nil

            default:
                return nil
            }
        }

        if verb.hasPrefix("B"), let deg = Int(verb.dropFirst()) {
            guard spec.buddies.contains(deg) else { return nil }
            let me = SymPt(st.x, st.y)
            switch deg {
            case 1:
                let onPlate = plates.contains(me)
                if st.bell == nil {
                    guard onPlate else { return nil }
                    st.bell = me
                } else if st.bell == me {
                    st.bell = nil
                } else if onPlate {
                    st.bell = me
                } else if let b = st.bell {
                    st.x = b.x; st.y = b.y
                    guard isWalkable(st, x: st.x, y: st.y, forBoulder: false) else { return nil }
                    applyOttoMelt(&st)
                }
                st.steps += 1
                return st

            case 2:
                st.beat = 1 - st.beat
                guard isWalkable(st, x: st.x, y: st.y, forBoulder: false) else { return nil }
                st.steps += 1
                return st

            case 3:
                st.minor.toggle()
                guard isWalkable(st, x: st.x, y: st.y, forBoulder: false) else { return nil }
                st.steps += 1
                return st

            case 4:
                if strictBFS && st.floatSteps > 0 { return nil }
                if st.floatSteps == 3 { return nil }
                st.floatSteps = 3
                st.steps += 1
                return st

            case 5:
                // Corllo [5 Sol] 4-way spiral acoustic beam with 90-degree reflection off Echo Prisms (/ \ M)
                var changed = false
                for d in Self.dirs {
                    var dx = d.dx
                    var dy = d.dy
                    var cx = st.x + dx
                    var cy = st.y + dy
                    var bounces = 0
                    var stepsGuard = 0
                    while cx >= 0 && cy >= 0 && cx < w && cy < h && stepsGuard < 48 {
                        stepsGuard += 1
                        let cell = grid[cy][cx]
                        if cell == "#" { break }
                        if cell == "/" || cell == "\\" || cell == "M" {
                            if bounces >= 12 { break }
                            bounces += 1
                            let slash = (cell == "/") || (cell == "M" && st.beat == 0)
                            let ndx = slash ? -dy : dy
                            let ndy = slash ? -dx : dx
                            dx = ndx; dy = ndy
                            cx += dx; cy += dy
                            continue
                        }
                        let pt = SymPt(cx, cy)
                        if let fi = frosts.firstIndex(of: pt), (st.meltedMask & (1 << fi)) == 0 {
                            st.meltedMask |= (1 << fi); changed = true
                        }
                        if let ci = crystals.firstIndex(of: pt), (st.crystalMask & (1 << ci)) == 0 {
                            st.crystalMask |= (1 << ci); changed = true
                        }
                        if let ki = chimes.firstIndex(of: pt), (st.chimeMask & (1 << ki)) == 0 {
                            st.chimeMask |= (1 << ki); changed = true
                        }
                        cx += dx; cy += dy
                    }
                }
                guard changed else { return nil }
                st.steps += 1
                return st

            case 6:
                guard plates.contains(me), st.echo != me else { return nil }
                st.echo = me
                st.steps += 1
                return st

            case 7:
                for d in Self.dirs {
                    var sx = st.x + d.dx * 2
                    var sy = st.y + d.dy * 2
                    while sx >= 0 && sy >= 0 && sx < w && sy < h {
                        if grid[sy][sx] == "#" { break }
                        let spt = SymPt(sx, sy)
                        if let bi = st.boulders.firstIndex(of: spt) {
                            let dx = sx - d.dx
                            let dy = sy - d.dy
                            let dpt = SymPt(dx, dy)
                            if dpt != me && isWalkable(st, x: dx, y: dy, forBoulder: true) && !st.boulders.contains(dpt) {
                                st.boulders[bi] = dpt
                                st.steps += 1
                                return st
                            }
                            break
                        }
                        sx += d.dx; sy += d.dy
                    }
                }
                return nil

            default:
                return nil
            }
        }
        return nil
    }

    /// Shortest walking path on current board state for tap-to-move touch navigation.
    func shortestWalk(from st: SymBoardState, to target: SymPt) -> [String]? {
        let startPt = SymPt(st.x, st.y)
        if startPt == target { return [] }

        // If tapping an adjacent pushable boulder with Moss, push directly!
        if startPt.manhattan(target) == 1 {
            for d in Self.dirs where startPt.x + d.dx == target.x && startPt.y + d.dy == target.y {
                if step(st, verb: d.verb) != nil { return [d.verb] }
            }
        }

        var queue: [(SymBoardState, [String])] = [(st, [])]
        var seen: Set<SymPt> = [startPt]
        var head = 0

        while head < queue.count {
            let (cur, path) = queue[head]
            head += 1
            for d in Self.dirs {
                let npt = SymPt(cur.x + d.dx, cur.y + d.dy)
                guard !seen.contains(npt), !cur.boulders.contains(npt) else { continue }
                guard let nxt = step(cur, verb: d.verb) else { continue }
                let nextPath = path + [d.verb]
                if npt == target { return nextPath }
                seen.insert(npt)
                queue.append((nxt, nextPath))
            }
        }
        return nil
    }

    /// Traces Corllo [5 Sol] 4-way reflected acoustic beams across Echo Prisms (/ \ M) for live Canvas VFX.
    func traceCorlloBeams(from origin: SymPt, state st: SymBoardState) -> [[SymPt]] {
        var rays: [[SymPt]] = []
        for d in Self.dirs {
            var pts: [SymPt] = [origin]
            var dx = d.dx
            var dy = d.dy
            var cx = origin.x + dx
            var cy = origin.y + dy
            var bounces = 0
            var stepsGuard = 0
            while cx >= 0 && cy >= 0 && cx < w && cy < h && stepsGuard < 48 {
                stepsGuard += 1
                let cell = grid[cy][cx]
                if cell == "#" { break }
                pts.append(SymPt(cx, cy))
                if cell == "/" || cell == "\\" || cell == "M" {
                    if bounces >= 12 { break }
                    bounces += 1
                    let slash = (cell == "/") || (cell == "M" && st.beat == 0)
                    let ndx = slash ? -dy : dy
                    let ndy = slash ? -dx : dx
                    dx = ndx; dy = ndy
                }
                cx += dx; cy += dy
            }
            if pts.count > 1 { rays.append(pts) }
        }
        return rays
    }

    /// Live on-device BFS solver: computes optimal hint from ANY current player state!
    func solve(from startState: SymBoardState? = nil, maxStates: Int = 85_000) -> (path: [String], states: Int)? {
        let s0 = startState ?? initialState
        if goalMet(s0) { return ([], 1) }

        let flat = Set(grid.joined())
        var verbs = ["U", "R", "D", "L", "ACT"]
        for i in spec.heroes.indices { verbs.append("H\(i)") }
        for b in spec.buddies {
            switch b {
            case 1: if !plates.isEmpty { verbs.append("B1") }
            case 2: if flat.contains(":") || flat.contains(";") || flat.contains("M") { verbs.append("B2") }
            case 3: if flat.contains("+") || flat.contains("-") { verbs.append("B3") }
            case 4: if !flat.isDisjoint(with: ["^", "~", "G", "1", "2", "W", "=", "H"]) { verbs.append("B4") }
            case 5: if !chimes.isEmpty || !crystals.isEmpty || !frosts.isEmpty { verbs.append("B5") }
            case 6: if plates.count >= 2 { verbs.append("B6") }
            case 7: if !bouldersInit.isEmpty { verbs.append("B7") }
            default: break
            }
        }

        var queue: [SymBoardState] = [s0]
        var parents: [Int] = [-1]
        var moves: [String] = [""]
        var visited: Set<SymBFSKey> = [s0.bfsKey]
        var head = 0

        while head < queue.count && queue.count < maxStates {
            let cur = queue[head]
            for vb in verbs {
                guard let nxt = step(cur, verb: vb, strictBFS: true) else { continue }
                let key = nxt.bfsKey
                if visited.contains(key) { continue }
                visited.insert(key)
                let idx = queue.count
                queue.append(nxt)
                parents.append(head)
                moves.append(vb)
                if goalMet(nxt) {
                    var sol: [String] = []
                    var p = idx
                    while p > 0 {
                        sol.append(moves[p])
                        p = parents[p]
                    }
                    return (sol.reversed(), queue.count)
                }
            }
            head += 1
        }
        return nil
    }
}
