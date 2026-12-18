import Cocoa
import QuartzCore

// MARK: - Color Hex Helpers
extension NSColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var val: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&val)
        let r = CGFloat((val >> 16) & 0xFF) / 255.0
        let g = CGFloat((val >> 8) & 0xFF) / 255.0
        let b = CGFloat(val & 0xFF) / 255.0
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }

    var hexString: String {
        let srgb = self.usingColorSpace(.sRGB) ?? self
        let r = Int(round(srgb.redComponent * 255))
        let g = Int(round(srgb.greenComponent * 255))
        let b = Int(round(srgb.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }

    func mixed(with other: NSColor, fraction: CGFloat) -> NSColor {
        let c1 = self.usingColorSpace(.sRGB) ?? self
        let c2 = other.usingColorSpace(.sRGB) ?? other
        let f = max(0, min(1, fraction))
        return NSColor(
            srgbRed: c1.redComponent + (c2.redComponent - c1.redComponent) * f,
            green: c1.greenComponent + (c2.greenComponent - c1.greenComponent) * f,
            blue: c1.blueComponent + (c2.blueComponent - c1.blueComponent) * f,
            alpha: c1.alphaComponent + (c2.alphaComponent - c1.alphaComponent) * f
        )
    }
}

// MARK: - Localization
enum AppLanguage: String, Codable {
    case vi
    case en
}

struct L10n {
    let lang: AppLanguage
    func t(_ vi: String, _ en: String) -> String {
        return lang == .vi ? vi : en
    }
}

// MARK: - Configuration Models
enum WindowLayerMode: String, Codable {
    case desktop
    case floating
}

enum CircuitAreaMode: String, Codable {
    case fullScreen
    case dockStrip
}

enum CircuitClickAction: String, Codable {
    case dataPulse
    case triggerScanner
    case none
}

enum DataPace: String, Codable {
    case calm
    case balanced
    case lively

    var targetPackets: Int {
        switch self {
        case .calm: return 10
        case .balanced: return 20
        case .lively: return 32
        }
    }

    var speedRange: ClosedRange<CGFloat> {
        switch self {
        case .calm: return 82...115
        case .balanced: return 135...180
        case .lively: return 195...260
        }
    }
}

enum CircuitTheme: String, Codable {
    case cyberCyan
    case matrixEmerald
    case amberGold
    case synthViolet
    case custom
}

struct CircuitConfig: Codable {
    var language: AppLanguage
    var enabled: Bool
    var windowLayerMode: WindowLayerMode
    var areaMode: CircuitAreaMode
    var clickAction: CircuitClickAction
    var pace: DataPace
    var theme: CircuitTheme
    var customPrimaryHex: String
    var enableDataFlow: Bool
    var enableCircuitTraces: Bool
    var enableMouseMesh: Bool
    var enableSyncScanner: Bool

    static var appSupportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MacCircuit", isDirectory: true)
    }

    static var configURL: URL {
        return appSupportDir.appendingPathComponent("config.json")
    }

    static func defaultConfig() -> CircuitConfig {
        return CircuitConfig(
            language: .vi,
            enabled: true,
            windowLayerMode: .desktop,
            areaMode: .fullScreen,
            clickAction: .dataPulse,
            pace: .balanced,
            theme: .cyberCyan,
            customPrimaryHex: "#22D3EE",
            enableDataFlow: true,
            enableCircuitTraces: true,
            enableMouseMesh: true,
            enableSyncScanner: true
        )
    }

    init(language: AppLanguage,
         enabled: Bool,
         windowLayerMode: WindowLayerMode,
         areaMode: CircuitAreaMode,
         clickAction: CircuitClickAction,
         pace: DataPace,
         theme: CircuitTheme,
         customPrimaryHex: String,
         enableDataFlow: Bool,
         enableCircuitTraces: Bool,
         enableMouseMesh: Bool,
         enableSyncScanner: Bool) {
        self.language = language
        self.enabled = enabled
        self.windowLayerMode = windowLayerMode
        self.areaMode = areaMode
        self.clickAction = clickAction
        self.pace = pace
        self.theme = theme
        self.customPrimaryHex = customPrimaryHex
        self.enableDataFlow = enableDataFlow
        self.enableCircuitTraces = enableCircuitTraces
        self.enableMouseMesh = enableMouseMesh
        self.enableSyncScanner = enableSyncScanner
    }

    init(from decoder: Decoder) throws {
        let def = CircuitConfig.defaultConfig()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        self.windowLayerMode = try c.decodeIfPresent(WindowLayerMode.self, forKey: .windowLayerMode) ?? def.windowLayerMode
        self.areaMode = try c.decodeIfPresent(CircuitAreaMode.self, forKey: .areaMode) ?? def.areaMode
        self.clickAction = try c.decodeIfPresent(CircuitClickAction.self, forKey: .clickAction) ?? def.clickAction
        self.pace = try c.decodeIfPresent(DataPace.self, forKey: .pace) ?? def.pace
        self.theme = try c.decodeIfPresent(CircuitTheme.self, forKey: .theme) ?? def.theme
        self.customPrimaryHex = try c.decodeIfPresent(String.self, forKey: .customPrimaryHex) ?? def.customPrimaryHex
        self.enableDataFlow = try c.decodeIfPresent(Bool.self, forKey: .enableDataFlow) ?? true
        self.enableCircuitTraces = try c.decodeIfPresent(Bool.self, forKey: .enableCircuitTraces) ?? true
        self.enableMouseMesh = try c.decodeIfPresent(Bool.self, forKey: .enableMouseMesh) ?? true
        self.enableSyncScanner = try c.decodeIfPresent(Bool.self, forKey: .enableSyncScanner) ?? true
    }

    func resolvedColors() -> (primary: String, secondary: String) {
        switch theme {
        case .cyberCyan:     return ("#22D3EE", "#38BDF8")
        case .matrixEmerald: return ("#10B981", "#6EE7B7")
        case .amberGold:     return ("#F59E0B", "#FCD34D")
        case .synthViolet:   return ("#A855F7", "#F472B6")
        case .custom:
            let p = NSColor(hex: customPrimaryHex)
            let sec = p.mixed(with: .white, fraction: 0.35).hexString
            return (customPrimaryHex, sec)
        }
    }

    static func load() -> CircuitConfig {
        let url = configURL
        if let data = try? Data(contentsOf: url),
           let cfg = try? JSONDecoder().decode(CircuitConfig.self, from: data) {
            return cfg
        }
        let def = defaultConfig()
        def.save()
        return def
    }

    func save() {
        try? FileManager.default.createDirectory(at: CircuitConfig.appSupportDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(self) {
            try? data.write(to: CircuitConfig.configURL, options: .atomic)
        }
    }
}

// MARK: - PCB Graph Entities (Strict 0° / 45° / 90° Octilinear Routing)
final class CircuitNode {
    let id: Int
    let col: Int
    let row: Int
    let x: CGFloat
    let y: CGFloat
    var edgeIndices: [Int] = []
    var isHub: Bool = false
    var energy: Double = 0
    var phaseOffset: Double = Double.random(in: 0...(Double.pi * 2))

    init(id: Int, col: Int, row: Int, x: CGFloat, y: CGFloat) {
        self.id = id
        self.col = col
        self.row = row
        self.x = x
        self.y = y
    }
}

struct CircuitEdge {
    let id: Int
    let nodeA: Int
    let nodeB: Int
    let x1: CGFloat
    let y1: CGFloat
    let x2: CGFloat
    let y2: CGFloat
    let length: CGFloat
    let angle: CGFloat // Angle A -> B
}

final class ICHub {
    let nodeIndex: Int
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let phase: Double = Double.random(in: 0...(Double.pi * 2))

    init(nodeIndex: Int, x: CGFloat, y: CGFloat, size: CGFloat) {
        self.nodeIndex = nodeIndex
        self.x = x
        self.y = y
        self.size = size
    }
}

final class DataPacket {
    var edgeIndex: Int
    var forward: Bool // true: nodeA -> nodeB, false: nodeB -> nodeA
    var progress: CGFloat // 0...1 along edge
    var speed: CGFloat
    var x: CGFloat = 0
    var y: CGFloat = 0
    var angle: CGFloat = 0
    var isSecondary: Bool
    var isTemporaryBurst: Bool
    var hopsRemaining: Int // For temporary branched/burst packets
    var freeFlightTimer: Double = 0 // >0 while racing octilinearly from click point into graph
    var freeVx: CGFloat = 0
    var freeVy: CGFloat = 0
    var alive: Bool = true

    init(edgeIndex: Int, forward: Bool, progress: CGFloat, speed: CGFloat, isSecondary: Bool = false, isTemporaryBurst: Bool = false, hopsRemaining: Int = 999) {
        self.edgeIndex = edgeIndex
        self.forward = forward
        self.progress = progress
        self.speed = speed
        self.isSecondary = isSecondary
        self.isTemporaryBurst = isTemporaryBurst
        self.hopsRemaining = hopsRemaining
    }
}

final class OctagonalPulseFX {
    let x: CGFloat
    let y: CGFloat
    var age: Double = 0
    let duration: Double
    let maxScale: CGFloat

    init(x: CGFloat, y: CGFloat, duration: Double = 0.85, maxScale: CGFloat = 1.4) {
        self.x = x
        self.y = y
        self.duration = duration
        self.maxScale = maxScale
    }
}

final class SyncScanner {
    var isHorizontalBar: Bool // true: sweeps Y from h->0; false: sweeps X from 0->w
    var pos: CGFloat
    var vel: CGFloat
    var sweptNodeIds: Set<Int> = []
    var alive: Bool = true

    init(isHorizontalBar: Bool, startPos: CGFloat, vel: CGFloat) {
        self.isHorizontalBar = isHorizontalBar
        self.pos = startPos
        self.vel = vel
    }
}

// MARK: - Digital Circuit Simulation Engine
final class CircuitEngine {
    var nodes: [CircuitNode] = []
    var edges: [CircuitEdge] = []
    var hubs: [ICHub] = []
    var packets: [DataPacket] = []
    var pulses: [OctagonalPulseFX] = []
    var activeScanner: SyncScanner?
    var graphRevision: Int = 1

    // Mouse Node-Mesh tracking
    var meshLines: [(x1: CGFloat, y1: CGFloat, x2: CGFloat, y2: CGFloat, opacity: Float)] = []
    var reticleTarget: (x: CGFloat, y: CGFloat, opacity: Float, angle: CGFloat)?

    var bounds: NSRect
    var config: CircuitConfig

    var simTime: Double = 0
    private var scannerCooldown: Double = 16.0
    private var lastMousePt: NSPoint?
    private var mouseIdleTimer: Double = 0
    private var reticleAngle: CGFloat = 0

    // Static 2x Retina Tiny Sprite Caches
    private static var cacheThemeKey: String = ""
    private static var nodeViaCache: CGImage?
    private static var hubCache: CGImage?
    private static var packetPrimaryCache: CGImage?
    private static var packetSecondaryCache: CGImage?
    private static var octPulseCache: CGImage?
    private static var reticleCache: CGImage?
    private static var scannerHorizCache: CGImage?
    private static var scannerVertCache: CGImage?

    private static let nativeCS: CGColorSpace = {
        return NSScreen.screens.first?.colorSpace?.cgColorSpace ?? CGColorSpaceCreateDeviceRGB()
    }()
    private static let bitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    init(bounds: NSRect, config: CircuitConfig) {
        self.bounds = bounds
        self.config = config
        regenerateCircuit()
    }

    static func invalidateCacheIfNeeded(for config: CircuitConfig) {
        let c = config.resolvedColors()
        let key = "\(config.theme.rawValue)|\(c.primary)|\(c.secondary)"
        if cacheThemeKey != key {
            cacheThemeKey = key
            nodeViaCache = nil
            hubCache = nil
            packetPrimaryCache = nil
            packetSecondaryCache = nil
            octPulseCache = nil
            reticleCache = nil
            scannerHorizCache = nil
            scannerVertCache = nil
        }
    }

    func regenerateCircuit() {
        nodes.removeAll()
        edges.removeAll()
        hubs.removeAll()
        packets.removeAll()
        pulses.removeAll()
        activeScanner = nil

        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let step: CGFloat = h <= 260 ? 54.0 : 62.0

        // Leave >=10% right margin clear for macOS Desktop icons
        let usableLeft: CGFloat = 34.0
        let usableRight: CGFloat = max(usableLeft + 180, w * 0.89)
        let usableBottom: CGFloat = 24.0
        let usableTop: CGFloat = max(usableBottom + 100, h - 28.0)

        let cols = max(5, Int((usableRight - usableLeft) / step) + 1)
        let rows = max(3, Int((usableTop - usableBottom) / step) + 1)
        let dx = (usableRight - usableLeft) / CGFloat(max(1, cols - 1))
        let dy = (usableTop - usableBottom) / CGFloat(max(1, rows - 1))

        let targetNodeCount = h <= 260 ? Int.random(in: 24...32) : Int.random(in: 46...58)

        // Weighted candidate grid cells: denser left/bottom/upper-left, airier center
        var occupied: [String: Int] = [:]
        var candidates: [(c: Int, r: Int, weight: Double)] = []
        for c in 0..<cols {
            let nx = CGFloat(c) / CGFloat(max(1, cols - 1))
            for r in 0..<rows {
                let ny = CGFloat(r) / CGFloat(max(1, rows - 1))
                var wgt = 1.0
                if nx < 0.36 { wgt += 1.25 }
                if ny < 0.32 { wgt += 0.95 }
                if nx < 0.44 && ny > 0.65 { wgt += 0.85 }
                if nx > 0.40 && nx < 0.72 && ny > 0.35 && ny < 0.72 { wgt *= 0.55 }
                candidates.append((c, r, wgt * Double.random(in: 0.4...1.3)))
            }
        }
        candidates.sort { $0.weight > $1.weight }

        // Pick top weighted cells, enforcing nice spacing so graph reads cleanly
        var selectedCells: [(c: Int, r: Int)] = []
        for cand in candidates {
            if selectedCells.count >= targetNodeCount { break }
            let tooClose = selectedCells.contains { abs($0.c - cand.c) + abs($0.r - cand.r) <= 1 && Double.random(in: 0...1) < 0.45 }
            if tooClose { continue }
            selectedCells.append((cand.c, cand.r))
        }
        // Fallback fill if spacing filtered too many
        if selectedCells.count < min(targetNodeCount, candidates.count) {
            for cand in candidates where !selectedCells.contains(where: { $0.c == cand.c && $0.r == cand.r }) {
                if selectedCells.count >= targetNodeCount { break }
                selectedCells.append((cand.c, cand.r))
            }
        }

        // Quantized octilinear positions (exact grid so 0°/45°/90° edges are mathematically exact!)
        // Use uniform square cell step so 45° diagonals are true 45 degrees!
        let sqStep = min(dx, dy)
        let originX = usableLeft
        let originY = usableBottom
        let gridCols = max(5, Int((usableRight - originX) / sqStep) + 1)
        let gridRows = max(3, Int((usableTop - originY) / sqStep) + 1)

        selectedCells.removeAll()
        var weightedSq: [(c: Int, r: Int, score: Double)] = []
        for c in 0..<gridCols {
            let nx = CGFloat(c) / CGFloat(max(1, gridCols - 1))
            for r in 0..<gridRows {
                let ny = CGFloat(r) / CGFloat(max(1, gridRows - 1))
                var wgt = 1.0
                if nx < 0.36 { wgt += 1.25 }
                if ny < 0.32 { wgt += 0.95 }
                if nx < 0.44 && ny > 0.64 { wgt += 0.80 }
                if nx > 0.38 && nx < 0.72 && ny > 0.34 && ny < 0.72 { wgt *= 0.52 }
                weightedSq.append((c, r, wgt * Double.random(in: 0.35...1.35)))
            }
        }
        weightedSq.sort { $0.score > $1.score }
        for cand in weightedSq {
            if nodes.count >= targetNodeCount { break }
            let idx = nodes.count
            let px = originX + CGFloat(cand.c) * sqStep
            let py = originY + CGFloat(cand.r) * sqStep
            let node = CircuitNode(id: idx, col: cand.c, row: cand.r, x: px, y: py)
            nodes.append(node)
            occupied["\(cand.c),\(cand.r)"] = idx
        }

        // Track diagonal crosses inside unit squares to prevent X crossings
        var usedDiagonals: Set<String> = []
        var existingPairs: Set<String> = []

        func tryAddEdge(_ a: Int, _ b: Int) {
            guard a != b else { return }
            let na = nodes[a], nb = nodes[b]
            let dc = nb.col - na.col
            let dr = nb.row - na.row
            let adc = abs(dc), adr = abs(dr)
            // Strict 0°, 90°, or ±45° check:
            guard dc == 0 || dr == 0 || adc == adr else { return }
            let steps = max(adc, adr)
            guard steps >= 1 && steps <= 3 else { return }

            let key = a < b ? "\(a)-\(b)" : "\(b)-\(a)"
            if existingPairs.contains(key) { return }

            let sc = dc == 0 ? 0 : (dc > 0 ? 1 : -1)
            let sr = dr == 0 ? 0 : (dr > 0 ? 1 : -1)

            // Ensure edge doesn't pass directly over another node or X-cross a unit cell diagonal
            if steps > 1 {
                for s in 1..<steps {
                    let mc = na.col + sc * s
                    let mr = na.row + sr * s
                    if occupied["\(mc),\(mr)"] != nil { return }
                }
            }
            var newDiags: [String] = []
            if adc == adr {
                for s in 0..<steps {
                    let c0 = na.col + sc * s
                    let r0 = na.row + sr * s
                    let minC = min(c0, c0 + sc)
                    let minR = min(r0, r0 + sr)
                    let cellDiag = "\(minC),\(minR)"
                    if usedDiagonals.contains(cellDiag) { return }
                    newDiags.append(cellDiag)
                }
            }
            for d in newDiags { usedDiagonals.insert(d) }
            existingPairs.insert(key)

            let eIdx = edges.count
            let len = hypot(nb.x - na.x, nb.y - na.y)
            let ang = atan2(nb.y - na.y, nb.x - na.x)
            let edge = CircuitEdge(id: eIdx, nodeA: a, nodeB: b, x1: na.x, y1: na.y, x2: nb.x, y2: nb.y, length: len, angle: ang)
            edges.append(edge)
            na.edgeIndices.append(eIdx)
            nb.edgeIndices.append(eIdx)
        }

        // Connect each node to 2-3 nearby octilinear neighbors (0°, 90°, 45°)
        for i in 0..<nodes.count {
            let na = nodes[i]
            var octCandidates: [(idx: Int, dist: Int)] = []
            for j in 0..<nodes.count where i != j {
                let nb = nodes[j]
                let adc = abs(nb.col - na.col)
                let adr = abs(nb.row - na.row)
                if (adc == 0 || adr == 0 || adc == adr) && max(adc, adr) <= 3 {
                    octCandidates.append((j, adc * adc + adr * adr))
                }
            }
            octCandidates.sort { $0.dist < $1.dist }
            let limit = Int.random(in: 2...3)
            for cand in octCandidates {
                if na.edgeIndices.count >= limit + 1 { break }
                tryAddEdge(i, cand.idx)
            }
        }

        // Fallback: drop truly isolated nodes so packets never sit on dead singletons
        // Keep indices dense by rebuilding if needed or simply ensure each node has >= 1 edge
        let connected = nodes.filter { !$0.edgeIndices.isEmpty }
        if connected.count >= 6 && connected.count < nodes.count {
            var oldToNew: [Int: Int] = [:]
            var newNodes: [CircuitNode] = []
            for n in connected {
                let newIdx = newNodes.count
                oldToNew[n.id] = newIdx
                newNodes.append(CircuitNode(id: newIdx, col: n.col, row: n.row, x: n.x, y: n.y))
            }
            var newEdges: [CircuitEdge] = []
            for e in edges {
                if let na = oldToNew[e.nodeA], let nb = oldToNew[e.nodeB] {
                    let eIdx = newEdges.count
                    let ne = CircuitEdge(id: eIdx, nodeA: na, nodeB: nb, x1: e.x1, y1: e.y1, x2: e.x2, y2: e.y2, length: e.length, angle: e.angle)
                    newEdges.append(ne)
                    newNodes[na].edgeIndices.append(eIdx)
                    newNodes[nb].edgeIndices.append(eIdx)
                }
            }
            self.nodes = newNodes
            self.edges = newEdges
        }

        // Place 4-5 IC Hubs at well-spaced high-degree nodes
        let desiredHubs = h <= 260 ? 3 : Int.random(in: 4...5)
        let hubCandidates = nodes.sorted { $0.edgeIndices.count > $1.edgeIndices.count }
        for cand in hubCandidates {
            if hubs.count >= desiredHubs { break }
            let farEnough = hubs.allSatisfy { hypot($0.x - cand.x, $0.y - cand.y) >= 160 }
            if farEnough && cand.edgeIndices.count >= 2 {
                cand.isHub = true
                hubs.append(ICHub(nodeIndex: cand.id, x: cand.x, y: cand.y, size: CGFloat.random(in: 28...36)))
            }
        }

        graphRevision += 1
        syncPacketCount()
    }

    func syncPacketCount() {
        guard !edges.isEmpty else {
            packets.removeAll()
            return
        }
        let target = config.pace.targetPackets
        let permCount = packets.filter { !$0.isTemporaryBurst }.count
        if permCount < target {
            for _ in 0..<(target - permCount) {
                let eIdx = Int.random(in: 0..<edges.count)
                let spd = CGFloat.random(in: config.pace.speedRange)
                let pkt = DataPacket(
                    edgeIndex: eIdx,
                    forward: Bool.random(),
                    progress: CGFloat.random(in: 0...1),
                    speed: spd,
                    isSecondary: Double.random(in: 0...1) < 0.25
                )
                updatePacketCoords(pkt)
                packets.append(pkt)
            }
        } else if permCount > target {
            var toRemove = permCount - target
            packets.removeAll { p in
                if toRemove > 0 && !p.isTemporaryBurst {
                    toRemove -= 1
                    return true
                }
                return false
            }
        }
        // Adjust active speeds smoothly to current pace
        for p in packets where !p.isTemporaryBurst {
            let minS = config.pace.speedRange.lowerBound
            let maxS = config.pace.speedRange.upperBound
            if p.speed < minS || p.speed > maxS {
                p.speed = CGFloat.random(in: config.pace.speedRange)
            }
        }
    }

    private func updatePacketCoords(_ pkt: DataPacket) {
        guard pkt.edgeIndex >= 0 && pkt.edgeIndex < edges.count else { return }
        let e = edges[pkt.edgeIndex]
        if pkt.forward {
            pkt.x = e.x1 + (e.x2 - e.x1) * pkt.progress
            pkt.y = e.y1 + (e.y2 - e.y1) * pkt.progress
            pkt.angle = e.angle
        } else {
            pkt.x = e.x2 + (e.x1 - e.x2) * pkt.progress
            pkt.y = e.y2 + (e.y1 - e.y2) * pkt.progress
            pkt.angle = e.angle + .pi
        }
    }

    // MARK: - Pulse & Scanner Triggers
    func triggerAllCircuitPulse() {
        guard !nodes.isEmpty else { return }
        for n in nodes where Double.random(in: 0...1) < 0.45 {
            n.energy = 1.0
        }
        let sampleHubs = hubs.isEmpty ? Array(nodes.prefix(3)) : hubs.map { nodes[$0.nodeIndex] }
        for n in sampleHubs {
            pulses.append(OctagonalPulseFX(x: n.x, y: n.y, duration: 0.9, maxScale: 1.45))
            launchPacketsFromNode(n.id, count: 3, secondary: true)
        }
    }

    func launchScanner(passingThrough point: NSPoint? = nil) {
        let h = max(bounds.height, 180)
        let horiz = (point != nil) ? true : Bool.random()
        if horiz {
            let startY = point?.y ?? h
            activeScanner = SyncScanner(isHorizontalBar: true, startPos: min(h, startY + 24), vel: -230)
        } else {
            activeScanner = SyncScanner(isHorizontalBar: false, startPos: 0, vel: 280)
        }
    }

    private func launchPacketsFromNode(_ nodeIdx: Int, count: Int, secondary: Bool = true) {
        guard nodeIdx >= 0 && nodeIdx < nodes.count else { return }
        let node = nodes[nodeIdx]
        node.energy = 1.0
        for eIdx in node.edgeIndices.shuffled().prefix(count) {
            if packets.count >= 52 { break }
            let e = edges[eIdx]
            let pkt = DataPacket(
                edgeIndex: eIdx,
                forward: (e.nodeA == nodeIdx),
                progress: 0.0,
                speed: config.pace.speedRange.upperBound * 1.25,
                isSecondary: secondary,
                isTemporaryBurst: true,
                hopsRemaining: Int.random(in: 3...5)
            )
            updatePacketCoords(pkt)
            packets.append(pkt)
        }
    }

    // MARK: - Click Interaction Handler
    func handleDesktopClick(at point: NSPoint) {
        switch config.clickAction {
        case .none:
            return
        case .triggerScanner:
            launchScanner(passingThrough: point)
            return
        case .dataPulse:
            if pulses.count >= 16 { pulses.removeFirst(pulses.count - 15) }
            pulses.append(OctagonalPulseFX(x: point.x, y: point.y, duration: 0.85, maxScale: 1.5))

            // Find nearest node to enter graph cleanly, OR shoot 6-8 octilinear rays into nearest node
            var nearestIdx: Int?
            var bestD: CGFloat = .greatestFiniteMagnitude
            for n in nodes {
                let d = hypot(n.x - point.x, n.y - point.y)
                if d < bestD {
                    bestD = d
                    nearestIdx = n.id
                }
            }

            // Light up nearby nodes cleanly
            for n in nodes where hypot(n.x - point.x, n.y - point.y) < 120 {
                n.energy = 1.0
            }

            if let nid = nearestIdx, bestD <= 68 {
                launchPacketsFromNode(nid, count: 6, secondary: true)
            }

            // Launch 8 octilinear burst packets (0°, 45°, 90°...) from click point that fly straight & snap into nearby graph nodes!
            let rayCount = 8
            for i in 0..<rayCount {
                if packets.count >= 54 {
                    if let oldIdx = packets.firstIndex(where: { $0.isTemporaryBurst }) {
                        packets.remove(at: oldIdx)
                    } else {
                        break
                    }
                }
                let ang = CGFloat(i) * (.pi / 4.0) // Exact 0°, 45°, 90°, 135°, 180°, -135°, -90°, -45°
                let spd = config.pace.speedRange.upperBound * 1.35
                let pkt = DataPacket(
                    edgeIndex: 0, forward: true, progress: 0,
                    speed: spd, isSecondary: (i % 2 == 1), isTemporaryBurst: true, hopsRemaining: 3
                )
                pkt.x = point.x
                pkt.y = point.y
                pkt.angle = ang
                pkt.freeFlightTimer = 0.48
                pkt.freeVx = cos(ang) * spd
                pkt.freeVy = sin(ang) * spd
                packets.append(pkt)
            }
        }
    }

    // MARK: - Simulation Step
    func step(dt: Double, mouseLocal: NSPoint?) {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        simTime += dt

        // 1. Decay node energies
        for n in nodes where n.energy > 0 {
            n.energy = max(0, n.energy - dt * 1.8)
        }

        // 2. Advance Data Packets along 0°/45°/90° edges
        if config.enableDataFlow && !edges.isEmpty {
            var newForks: [DataPacket] = []
            for p in packets {
                if p.freeFlightTimer > 0 {
                    p.freeFlightTimer -= dt
                    p.x += p.freeVx * CGFloat(dt)
                    p.y += p.freeVy * CGFloat(dt)
                    // Snap smoothly into graph if passing near a node
                    if let snapNode = nodes.first(where: { hypot($0.x - p.x, $0.y - p.y) < 18 && !$0.edgeIndices.isEmpty }) {
                        snapNode.energy = 1.0
                        let nextEdgeIdx = snapNode.edgeIndices.randomElement()!
                        let ne = edges[nextEdgeIdx]
                        p.freeFlightTimer = 0
                        p.edgeIndex = nextEdgeIdx
                        p.forward = (ne.nodeA == snapNode.id)
                        p.progress = 0
                        updatePacketCoords(p)
                    } else if p.freeFlightTimer <= 0 || p.x < -40 || p.x > w + 40 || p.y < -40 || p.y > h + 40 {
                        p.alive = false
                    }
                    continue
                }

                guard p.edgeIndex >= 0 && p.edgeIndex < edges.count else { p.alive = false; continue }
                let edge = edges[p.edgeIndex]
                let stepProg = (p.speed * CGFloat(dt)) / max(10.0, edge.length)
                p.progress += stepProg

                if p.progress >= 1.0 {
                    let arrivedNodeIdx = p.forward ? edge.nodeB : edge.nodeA
                    let arrivedNode = nodes[arrivedNodeIdx]
                    arrivedNode.energy = 1.0

                    if p.isTemporaryBurst {
                        p.hopsRemaining -= 1
                        if p.hopsRemaining <= 0 {
                            p.alive = false
                            continue
                        }
                    }

                    // Choose next edge preferring forward continuation (minimal turn angle)
                    let curAngle = p.angle
                    let candidates = arrivedNode.edgeIndices.filter { $0 != p.edgeIndex }
                    let chosenEdgeIdx: Int
                    if candidates.isEmpty {
                        chosenEdgeIdx = p.edgeIndex // Reverse cleanly at dead-end
                    } else {
                        // Weight edges with smaller turn angle higher
                        var bestScore = -999.0
                        var picked = candidates[0]
                        for cIdx in candidates {
                            let ce = edges[cIdx]
                            let outAngle = (ce.nodeA == arrivedNodeIdx) ? ce.angle : (ce.angle + .pi)
                            var diff = abs(outAngle - curAngle).truncatingRemainder(dividingBy: .pi * 2)
                            if diff > .pi { diff = .pi * 2 - diff }
                            let score = Double.pi - Double(diff) + Double.random(in: 0...1.6)
                            if score > bestScore {
                                bestScore = score
                                picked = cIdx
                            }
                        }
                        chosenEdgeIdx = picked

                        // ~15% branch chance at degree >= 3 intersections
                        if arrivedNode.edgeIndices.count >= 3 && (packets.count + newForks.count) < (config.pace.targetPackets + 14) && Double.random(in: 0...1) < 0.15 {
                            if let branchEdge = candidates.first(where: { $0 != chosenEdgeIdx }) {
                                let be = edges[branchEdge]
                                let fork = DataPacket(
                                    edgeIndex: branchEdge,
                                    forward: (be.nodeA == arrivedNodeIdx),
                                    progress: 0.0,
                                    speed: p.speed,
                                    isSecondary: true,
                                    isTemporaryBurst: true,
                                    hopsRemaining: 2
                                )
                                updatePacketCoords(fork)
                                newForks.append(fork)
                            }
                        }
                    }

                    let nextEdge = edges[chosenEdgeIdx]
                    p.edgeIndex = chosenEdgeIdx
                    p.forward = (nextEdge.nodeA == arrivedNodeIdx)
                    p.progress = 0.0
                }
                updatePacketCoords(p)
            }
            packets.removeAll { !$0.alive }
            packets.append(contentsOf: newForks)
        }

        // 3. Pulses
        for fx in pulses { fx.age += dt }
        pulses.removeAll { $0.age >= $0.duration }

        // 4. Periodic Sync Scanner
        if config.enableSyncScanner {
            if activeScanner == nil {
                scannerCooldown -= dt
                if scannerCooldown <= 0 {
                    scannerCooldown = Double.random(in: 20.0...38.0)
                    launchScanner()
                }
            }
        }
        if let sc = activeScanner {
            sc.pos += sc.vel * CGFloat(dt)
            for n in nodes where !sc.sweptNodeIds.contains(n.id) {
                let np = sc.isHorizontalBar ? n.y : n.x
                if abs(np - sc.pos) < 16 {
                    sc.sweptNodeIds.insert(n.id)
                    n.energy = 1.0
                    if config.enableDataFlow && packets.count < (config.pace.targetPackets + 8) && Double.random(in: 0...1) < 0.35 {
                        launchPacketsFromNode(n.id, count: 1, secondary: false)
                    }
                }
            }
            if (sc.vel < 0 && sc.pos < -36) || (sc.vel > 0 && sc.pos > (sc.isHorizontalBar ? h + 36 : w + 36)) {
                activeScanner = nil
            }
        }

        // 5. Mouse Node-Mesh (up to 6 nearby nodes, max 12 lines + hex reticle)
        meshLines.removeAll()
        reticleTarget = nil
        if config.enableMouseMesh, let mp = mouseLocal {
            if let prev = lastMousePt, hypot(mp.x - prev.x, mp.y - prev.y) > 1.5 {
                mouseIdleTimer = 0
            } else {
                mouseIdleTimer += dt
            }
            lastMousePt = mp

            let idleFade: Double = mouseIdleTimer <= 2.5 ? 1.0 : max(0.0, 1.0 - (mouseIdleTimer - 2.5) / 1.5)
            if idleFade > 0.02 {
                var nearby: [(node: CircuitNode, dist: CGFloat)] = []
                for n in nodes {
                    let d = hypot(n.x - mp.x, n.y - mp.y)
                    if d <= 165 {
                        nearby.append((n, d))
                    }
                }
                nearby.sort { $0.dist < $1.dist }
                let picked = Array(nearby.prefix(6))

                if let closest = picked.first {
                    reticleAngle += CGFloat(dt) * 0.9
                    reticleTarget = (closest.node.x, closest.node.y, Float(0.45 * idleFade), reticleAngle)
                }

                for item in picked {
                    if meshLines.count >= 12 { break }
                    let op = Float((1.0 - Double(item.dist) / 165.0) * 0.62 * idleFade)
                    meshLines.append((mp.x, mp.y, item.node.x, item.node.y, op))
                }
                // Connect adjacent nodes inside mesh up to 12 total lines
                if picked.count >= 2 && meshLines.count < 12 {
                    for i in 0..<(picked.count - 1) {
                        for j in (i + 1)..<picked.count {
                            if meshLines.count >= 12 { break }
                            let a = picked[i].node
                            let b = picked[j].node
                            let nd = hypot(a.x - b.x, a.y - b.y)
                            if nd < 150 {
                                let op = Float((1.0 - Double(nd) / 150.0) * 0.35 * idleFade)
                                meshLines.append((a.x, a.y, b.x, b.y, op))
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helper Tiny 2x Retina CGImages
    private static func makeBitmapCGImage(widthPt: CGFloat, heightPt: CGFloat, scale: CGFloat = 2.0, draw: (CGContext) -> Void) -> CGImage? {
        let pxW = max(1, Int(ceil(widthPt * scale)))
        let pxH = max(1, Int(ceil(heightPt * scale)))
        guard let ctx = CGContext(data: nil, width: pxW, height: pxH, bitsPerComponent: 8, bytesPerRow: 0, space: nativeCS, bitmapInfo: bitmapInfo) else {
            return nil
        }
        ctx.clear(CGRect(x: 0, y: 0, width: pxW, height: pxH))
        ctx.scaleBy(x: scale, y: scale)
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        draw(ctx)
        return ctx.makeImage()
    }

    static func nodeViaSprite(for config: CircuitConfig) -> CGImage? {
        invalidateCacheIfNeeded(for: config)
        if let hit = nodeViaCache { return hit }
        let c = config.resolvedColors()
        let pNS = NSColor(hex: c.primary)
        nodeViaCache = makeBitmapCGImage(widthPt: 16, heightPt: 16, scale: 2.0) { ctx in
            let cx: CGFloat = 8, cy: CGFloat = 8
            if let g = CGGradient(colorsSpace: nativeCS, colors: [
                pNS.withAlphaComponent(0.75).cgColor,
                pNS.withAlphaComponent(0.18).cgColor,
                NSColor.clear.cgColor
            ] as CFArray, locations: [0, 0.5, 1]) {
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: cx, y: cy), startRadius: 0, endCenter: CGPoint(x: cx, y: cy), endRadius: 7.5, options: [])
            }
            ctx.setFillColor(NSColor(srgbRed: 0.04, green: 0.09, blue: 0.16, alpha: 0.95).cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - 3.2, y: cy - 3.2, width: 6.4, height: 6.4))
            ctx.setStrokeColor(pNS.cgColor)
            ctx.setLineWidth(1.1)
            ctx.strokeEllipse(in: CGRect(x: cx - 3.2, y: cy - 3.2, width: 6.4, height: 6.4))
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.9).cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - 1.2, y: cy - 1.2, width: 2.4, height: 2.4))
        }
        return nodeViaCache
    }

    static func hubSprite(for config: CircuitConfig) -> CGImage? {
        invalidateCacheIfNeeded(for: config)
        if let hit = hubCache { return hit }
        let c = config.resolvedColors()
        let pNS = NSColor(hex: c.primary)
        let sNS = NSColor(hex: c.secondary)
        hubCache = makeBitmapCGImage(widthPt: 36, heightPt: 36, scale: 2.0) { ctx in
            let cx: CGFloat = 18, cy: CGFloat = 18
            // Corner metallic pins
            ctx.setStrokeColor(pNS.withAlphaComponent(0.75).cgColor)
            ctx.setLineWidth(1.4)
            for off in [-6.5 as CGFloat, 0.0, 6.5] {
                ctx.beginPath()
                ctx.move(to: CGPoint(x: cx + off, y: 4)); ctx.addLine(to: CGPoint(x: cx + off, y: 32))
                ctx.move(to: CGPoint(x: 4, y: cy + off)); ctx.addLine(to: CGPoint(x: 32, y: cy + off))
                ctx.strokePath()
            }

            let bodyRect = CGRect(x: 7, y: 7, width: 22, height: 22)
            let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: 3.5, cornerHeight: 3.5, transform: nil)
            ctx.setFillColor(NSColor(srgbRed: 0.04, green: 0.08, blue: 0.16, alpha: 0.96).cgColor)
            ctx.addPath(bodyPath)
            ctx.fillPath()
            ctx.addPath(bodyPath)
            ctx.setStrokeColor(pNS.withAlphaComponent(0.90).cgColor)
            ctx.setLineWidth(1.1)
            ctx.strokePath()

            let innerRect = CGRect(x: 11.5, y: 11.5, width: 13, height: 13)
            ctx.setStrokeColor(sNS.withAlphaComponent(0.55).cgColor)
            ctx.setLineWidth(0.75)
            ctx.stroke(innerRect)

            // Central status LED
            if let g = CGGradient(colorsSpace: nativeCS, colors: [
                NSColor.white.cgColor,
                pNS.cgColor,
                NSColor.clear.cgColor
            ] as CFArray, locations: [0, 0.45, 1]) {
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: cx, y: cy), startRadius: 0, endCenter: CGPoint(x: cx, y: cy), endRadius: 5.5, options: [])
            }
        }
        return hubCache
    }

    static func packetSprite(for config: CircuitConfig, secondary: Bool) -> CGImage? {
        invalidateCacheIfNeeded(for: config)
        if !secondary, let hit = packetPrimaryCache { return hit }
        if secondary, let hit = packetSecondaryCache { return hit }

        let c = config.resolvedColors()
        let col = NSColor(hex: secondary ? c.secondary : c.primary)
        let img = makeBitmapCGImage(widthPt: 42, heightPt: 10, scale: 2.0) { ctx in
            let cy: CGFloat = 5.0
            // Gradient light trail from left (transparent) to right (bright head)
            if let g = CGGradient(colorsSpace: nativeCS, colors: [
                col.withAlphaComponent(0.0).cgColor,
                col.withAlphaComponent(0.45).cgColor,
                col.withAlphaComponent(0.95).cgColor
            ] as CFArray, locations: [0.0, 0.60, 1.0]) {
                ctx.saveGState()
                ctx.clip(to: CGRect(x: 2, y: cy - 1.1, width: 35, height: 2.2))
                ctx.drawLinearGradient(g, start: CGPoint(x: 2, y: cy), end: CGPoint(x: 37, y: cy), options: [])
                ctx.restoreGState()
            }
            // Bright head halo + sharp white core at right (+X)
            if let hg = CGGradient(colorsSpace: nativeCS, colors: [
                NSColor.white.cgColor,
                col.withAlphaComponent(0.90).cgColor,
                NSColor.clear.cgColor
            ] as CFArray, locations: [0, 0.42, 1]) {
                ctx.drawRadialGradient(hg, startCenter: CGPoint(x: 37, y: cy), startRadius: 0, endCenter: CGPoint(x: 37, y: cy), endRadius: 4.8, options: [])
            }
        }
        if secondary { packetSecondaryCache = img } else { packetPrimaryCache = img }
        return img
    }

    static func octPulseSprite(for config: CircuitConfig) -> CGImage? {
        invalidateCacheIfNeeded(for: config)
        if let hit = octPulseCache { return hit }
        let pNS = NSColor(hex: config.resolvedColors().primary)
        octPulseCache = makeBitmapCGImage(widthPt: 80, heightPt: 80, scale: 2.0) { ctx in
            ctx.translateBy(x: 40, y: 40)
            let r: CGFloat = 34
            let path = CGMutablePath()
            for i in 0..<8 {
                let a = CGFloat(i) * (.pi / 4.0) + (.pi / 8.0)
                let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            ctx.addPath(path)
            ctx.setStrokeColor(pNS.withAlphaComponent(0.88).cgColor)
            ctx.setLineWidth(1.6)
            ctx.strokePath()
        }
        return octPulseCache
    }

    static func reticleSprite(for config: CircuitConfig) -> CGImage? {
        invalidateCacheIfNeeded(for: config)
        if let hit = reticleCache { return hit }
        let sNS = NSColor(hex: config.resolvedColors().secondary)
        reticleCache = makeBitmapCGImage(widthPt: 22, heightPt: 22, scale: 2.0) { ctx in
            ctx.translateBy(x: 11, y: 11)
            let r: CGFloat = 8.8
            let path = CGMutablePath()
            for i in 0..<6 {
                let a = CGFloat(i) * (.pi / 3.0)
                let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            ctx.addPath(path)
            ctx.setStrokeColor(sNS.withAlphaComponent(0.95).cgColor)
            ctx.setLineWidth(1.1)
            ctx.strokePath()
        }
        return reticleCache
    }

    static func scannerSprite(for config: CircuitConfig, horizontal: Bool) -> CGImage? {
        invalidateCacheIfNeeded(for: config)
        if horizontal, let hit = scannerHorizCache { return hit }
        if !horizontal, let hit = scannerVertCache { return hit }

        let pNS = NSColor(hex: config.resolvedColors().primary)
        let img: CGImage?
        if horizontal {
            // Sweeping downward: bright crisp 3pt bottom core + 25pt fade tail upward
            img = makeBitmapCGImage(widthPt: 32, heightPt: 28, scale: 2.0) { ctx in
                if let g = CGGradient(colorsSpace: nativeCS, colors: [
                    pNS.withAlphaComponent(0.0).cgColor,
                    pNS.withAlphaComponent(0.32).cgColor,
                    NSColor.white.withAlphaComponent(0.92).cgColor
                ] as CFArray, locations: [0.0, 0.85, 1.0]) {
                    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 28), end: CGPoint(x: 0, y: 2), options: [])
                }
                ctx.setFillColor(pNS.cgColor)
                ctx.fill(CGRect(x: 0, y: 0, width: 32, height: 2.4))
            }
            scannerHorizCache = img
        } else {
            // Sweeping rightward: bright crisp 3pt right core + 25pt fade tail left
            img = makeBitmapCGImage(widthPt: 28, heightPt: 32, scale: 2.0) { ctx in
                if let g = CGGradient(colorsSpace: nativeCS, colors: [
                    pNS.withAlphaComponent(0.0).cgColor,
                    pNS.withAlphaComponent(0.32).cgColor,
                    NSColor.white.withAlphaComponent(0.92).cgColor
                ] as CFArray, locations: [0.0, 0.85, 1.0]) {
                    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 26, y: 0), options: [])
                }
                ctx.setFillColor(pNS.cgColor)
                ctx.fill(CGRect(x: 25.6, y: 0, width: 2.4, height: 32))
            }
            scannerVertCache = img
        }
        return img
    }
}

// MARK: - CircuitView (Pure Hardware CALayer Pooling, Zero Fullscreen Bitmap)
final class CircuitView: NSView {
    let engine: CircuitEngine

    private var traceLayers: [CALayer] = []
    private var nodeLayers: [CALayer] = []
    private var hubLayers: [CALayer] = []
    private var packetLayers: [CALayer] = []
    private var pulseLayers: [CALayer] = []
    private var meshLineLayers: [CALayer] = []
    private var reticleLayer: CALayer?
    private var scannerLayer: CALayer?

    private var builtGraphRev: Int = -1
    private var builtThemeKey: String = ""

    init(frame: NSRect, engine: CircuitEngine) {
        self.engine = engine
        super.init(frame: frame)
        self.wantsLayer = true
        self.layerContentsRedrawPolicy = .never
        self.layer?.masksToBounds = true
        self.layer?.backgroundColor = nil
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isOpaque: Bool { return false }
    override var wantsUpdateLayer: Bool { return true }

    override func updateLayer() {
        layer?.backgroundColor = nil
        syncVectorLayers()
    }

    private func ensurePool(_ layers: inout [CALayer], count: Int, root: CALayer, configure: (CALayer) -> Void) {
        while layers.count < count {
            let l = CALayer()
            configure(l)
            root.addSublayer(l)
            layers.append(l)
        }
    }

    func syncVectorLayers() {
        guard let rootLayer = self.layer else { return }
        let c = engine.config.resolvedColors()
        let themeKey = "\(engine.config.theme.rawValue)|\(c.primary)|\(c.secondary)"
        let primaryCG = NSColor(hex: c.primary).cgColor
        let secondaryCG = NSColor(hex: c.secondary).cgColor

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // 1. Static PCB Traces (Zero-allocation thin CALayers rotated 0°/45°/90°)
        let edges = engine.edges
        let showTraces = engine.config.enableCircuitTraces
        if builtGraphRev != engine.graphRevision || builtThemeKey != themeKey {
            builtGraphRev = engine.graphRevision
            builtThemeKey = themeKey
            ensurePool(&traceLayers, count: edges.count, root: rootLayer) { l in
                l.zPosition = 1
            }
            for i in 0..<traceLayers.count {
                let l = traceLayers[i]
                if i < edges.count {
                    let e = edges[i]
                    l.bounds = CGRect(x: 0, y: 0, width: e.length, height: 1.2)
                    l.position = CGPoint(x: (e.x1 + e.x2) * 0.5, y: (e.y1 + e.y2) * 0.5)
                    l.transform = CATransform3DMakeRotation(e.angle, 0, 0, 1)
                    l.backgroundColor = primaryCG
                    l.opacity = 0.16
                } else {
                    l.isHidden = true
                }
            }
        }
        for i in 0..<traceLayers.count {
            traceLayers[i].isHidden = !(showTraces && i < edges.count)
        }

        // 2. Circuit Nodes / Vias
        let nodes = engine.nodes
        ensurePool(&nodeLayers, count: nodes.count, root: rootLayer) { l in
            l.zPosition = 4
        }
        let viaImg = CircuitEngine.nodeViaSprite(for: engine.config)
        for i in 0..<nodeLayers.count {
            let l = nodeLayers[i]
            if i < nodes.count && (showTraces || nodes[i].energy > 0.05) {
                let n = nodes[i]
                l.isHidden = false
                l.contents = viaImg
                l.bounds = CGRect(x: 0, y: 0, width: 16, height: 16)
                l.position = CGPoint(x: n.x, y: n.y)
                let sc = CGFloat(0.82 + n.energy * 0.52)
                l.transform = CATransform3DMakeScale(sc, sc, 1)
                l.opacity = Float(0.28 + n.energy * 0.72)
            } else {
                l.isHidden = true
            }
        }

        // 3. IC Hubs (Microchips at main intersections)
        let hubs = engine.hubs
        ensurePool(&hubLayers, count: hubs.count, root: rootLayer) { l in
            l.zPosition = 6
        }
        let hubImg = CircuitEngine.hubSprite(for: engine.config)
        for i in 0..<hubLayers.count {
            let l = hubLayers[i]
            if showTraces && i < hubs.count {
                let h = hubs[i]
                let energy = h.nodeIndex < nodes.count ? nodes[h.nodeIndex].energy : 0
                l.isHidden = false
                l.contents = hubImg
                l.bounds = CGRect(x: 0, y: 0, width: h.size, height: h.size)
                l.position = CGPoint(x: h.x, y: h.y)
                let breath = 0.72 + 0.14 * sin(engine.simTime * 1.8 + h.phase) + energy * 0.25
                l.opacity = Float(min(1.0, breath))
            } else {
                l.isHidden = true
            }
        }

        // 4. Data Packets with aligned gradient tails
        let pkts = engine.packets
        ensurePool(&packetLayers, count: pkts.count, root: rootLayer) { l in
            l.zPosition = 12
            l.anchorPoint = CGPoint(x: 0.88, y: 0.5)
        }
        let pImg1 = CircuitEngine.packetSprite(for: engine.config, secondary: false)
        let pImg2 = CircuitEngine.packetSprite(for: engine.config, secondary: true)
        for i in 0..<packetLayers.count {
            let l = packetLayers[i]
            if engine.config.enableDataFlow && i < pkts.count {
                let p = pkts[i]
                l.isHidden = false
                l.contents = p.isSecondary ? pImg2 : pImg1
                l.bounds = CGRect(x: 0, y: 0, width: p.isSecondary ? 32 : 42, height: 10)
                l.position = CGPoint(x: p.x, y: p.y)
                l.transform = CATransform3DMakeRotation(p.angle, 0, 0, 1)
                l.opacity = p.isTemporaryBurst ? 0.96 : 0.88
            } else {
                l.isHidden = true
            }
        }

        // 5. Octagonal Pulse Waves
        let pulses = engine.pulses
        ensurePool(&pulseLayers, count: pulses.count, root: rootLayer) { l in
            l.zPosition = 14
        }
        let pulseImg = CircuitEngine.octPulseSprite(for: engine.config)
        for i in 0..<pulseLayers.count {
            let l = pulseLayers[i]
            if i < pulses.count {
                let fx = pulses[i]
                let prog = max(0, min(1, fx.age / fx.duration))
                l.isHidden = false
                l.contents = pulseImg
                l.bounds = CGRect(x: 0, y: 0, width: 80, height: 80)
                l.position = CGPoint(x: fx.x, y: fx.y)
                let sc = CGFloat(0.24 + prog * Double(fx.maxScale - 0.24))
                l.transform = CATransform3DMakeScale(sc, sc, 1)
                l.opacity = Float((1.0 - prog) * 0.90)
            } else {
                l.isHidden = true
            }
        }

        // 6. Mouse Node-Mesh (Max 12 thin line layers + 1 hexagonal reticle)
        let lines = engine.meshLines
        ensurePool(&meshLineLayers, count: 12, root: rootLayer) { l in
            l.zPosition = 16
        }
        for i in 0..<meshLineLayers.count {
            let l = meshLineLayers[i]
            if engine.config.enableMouseMesh && i < lines.count {
                let seg = lines[i]
                let len = hypot(seg.x2 - seg.x1, seg.y2 - seg.y1)
                let ang = atan2(seg.y2 - seg.y1, seg.x2 - seg.x1)
                l.isHidden = false
                l.bounds = CGRect(x: 0, y: 0, width: len, height: 1.0)
                l.position = CGPoint(x: (seg.x1 + seg.x2) * 0.5, y: (seg.y1 + seg.y2) * 0.5)
                l.transform = CATransform3DMakeRotation(ang, 0, 0, 1)
                l.backgroundColor = secondaryCG
                l.opacity = seg.opacity
            } else {
                l.isHidden = true
            }
        }

        if reticleLayer == nil {
            let rl = CALayer()
            rl.zPosition = 17
            rl.bounds = CGRect(x: 0, y: 0, width: 22, height: 22)
            rootLayer.addSublayer(rl)
            reticleLayer = rl
        }
        if let rl = reticleLayer {
            if engine.config.enableMouseMesh, let rt = engine.reticleTarget {
                rl.isHidden = false
                rl.contents = CircuitEngine.reticleSprite(for: engine.config)
                rl.position = CGPoint(x: rt.x, y: rt.y)
                rl.transform = CATransform3DMakeRotation(rt.angle, 0, 0, 1)
                rl.opacity = rt.opacity
            } else {
                rl.isHidden = true
            }
        }

        // 7. Periodic Sync Scanner Beam (thin ~28pt bar, NOT fullscreen overlay)
        if scannerLayer == nil {
            let sl = CALayer()
            sl.zPosition = 20
            rootLayer.addSublayer(sl)
            scannerLayer = sl
        }
        if let sl = scannerLayer {
            if let sc = engine.activeScanner {
                sl.isHidden = false
                sl.contents = CircuitEngine.scannerSprite(for: engine.config, horizontal: sc.isHorizontalBar)
                if sc.isHorizontalBar {
                    sl.bounds = CGRect(x: 0, y: 0, width: bounds.width, height: 28)
                    sl.position = CGPoint(x: bounds.width * 0.5, y: sc.pos + 14)
                } else {
                    sl.bounds = CGRect(x: 0, y: 0, width: 28, height: bounds.height)
                    sl.position = CGPoint(x: sc.pos - 14, y: bounds.height * 0.5)
                }
                sl.opacity = 0.72
            } else {
                sl.isHidden = true
            }
        }

        CATransaction.commit()
    }
}

// MARK: - Minimalist Menu Bar Vector Icon (Square Microchip & Circuit Pins)
func makeMenuBarCircuitIcon() -> NSImage {
    let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setStrokeColor(NSColor.black.cgColor)
        ctx.setLineWidth(1.4)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Outer chip housing
        let outer = CGPath(roundedRect: CGRect(x: 4.5, y: 4.5, width: 9.0, height: 9.0), cornerWidth: 1.5, cornerHeight: 1.5, transform: nil)
        ctx.addPath(outer)
        ctx.strokePath()

        // Inner core square
        ctx.stroke(CGRect(x: 7.4, y: 7.4, width: 3.2, height: 3.2))

        // 3 pins on each side
        for pos in [6.5 as CGFloat, 9.0, 11.5] {
            ctx.beginPath()
            ctx.move(to: CGPoint(x: pos, y: 13.5)); ctx.addLine(to: CGPoint(x: pos, y: 16.0))
            ctx.move(to: CGPoint(x: pos, y: 4.5)); ctx.addLine(to: CGPoint(x: pos, y: 2.0))
            ctx.move(to: CGPoint(x: 4.5, y: pos)); ctx.addLine(to: CGPoint(x: 2.0, y: pos))
            ctx.move(to: CGPoint(x: 13.5, y: pos)); ctx.addLine(to: CGPoint(x: 16.0, y: pos))
            ctx.strokePath()
        }
        return true
    }
    img.isTemplate = true
    return img
}

// MARK: - Flipped Helper View
final class FlippedView: NSView {
    override var isFlipped: Bool { return true }
}

// MARK: - Circuit Control Panel (1-Column, 408 x 540pt, Bilingual VI/EN)
final class CircuitControlController: NSWindowController {
    private var config: CircuitConfig
    private var onConfigChanged: (CircuitConfig, Bool) -> Void
    private var onPulseAll: () -> Void
    private var onRegenerateLayout: () -> Void
    private var getActiveCount: () -> (packets: Int, nodes: Int)

    private var titleLabel: NSTextField!
    private var langSegment: NSSegmentedControl!
    private var enabledCheck: NSButton!

    private var displayHeader: NSTextField!
    private var layerLabel: NSTextField!
    private var layerPopup: NSPopUpButton!
    private var areaLabel: NSTextField!
    private var areaPopup: NSPopUpButton!
    private var clickLabel: NSTextField!
    private var clickPopup: NSPopUpButton!
    private var paceLabel: NSTextField!
    private var paceSegment: NSSegmentedControl!

    private var themeHeader: NSTextField!
    private var themeLabel: NSTextField!
    private var themePopup: NSPopUpButton!
    private var customColorWell: NSColorWell!

    private var modulesHeader: NSTextField!
    private var dataFlowCheck: NSButton!
    private var tracesCheck: NSButton!
    private var mouseMeshCheck: NSButton!
    private var scannerCheck: NSButton!

    private var pulseBtn: NSButton!
    private var relayoutBtn: NSButton!
    private var resetBtn: NSButton!
    private var footerLabel: NSTextField!

    init(config: CircuitConfig,
         onConfigChanged: @escaping (CircuitConfig, Bool) -> Void,
         onPulseAll: @escaping () -> Void,
         onRegenerateLayout: @escaping () -> Void,
         getActiveCount: @escaping () -> (packets: Int, nodes: Int)) {
        self.config = config
        self.onConfigChanged = onConfigChanged
        self.onPulseAll = onPulseAll
        self.onRegenerateLayout = onRegenerateLayout
        self.getActiveCount = getActiveCount

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 432, height: 538),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacCircuit"
        win.center()
        win.isReleasedWhenClosed = false
        super.init(window: win)

        setupUI()
        refreshUI()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func makeLabel(_ text: String, size: CGFloat = 12, bold: Bool = false, color: NSColor = .labelColor) -> NSTextField {
        let tf = NSTextField(labelWithString: text)
        tf.font = bold ? NSFont.systemFont(ofSize: size, weight: .semibold) : NSFont.systemFont(ofSize: size)
        tf.textColor = color
        return tf
    }

    private func setupUI() {
        guard let content = window?.contentView else { return }
        let root = FlippedView(frame: content.bounds)
        root.autoresizingMask = [.width, .height]
        content.addSubview(root)

        let pad: CGFloat = 16
        let fullW: CGFloat = 400

        // Header
        titleLabel = makeLabel("MacCircuit", size: 15, bold: true)
        titleLabel.frame = NSRect(x: pad, y: 14, width: 240, height: 24)
        root.addSubview(titleLabel)

        langSegment = NSSegmentedControl(labels: ["Tiếng Việt", "English"], trackingMode: .selectOne, target: self, action: #selector(languageChanged))
        langSegment.frame = NSRect(x: 262, y: 13, width: 154, height: 26)
        root.addSubview(langSegment)

        let div1 = NSBox(frame: NSRect(x: pad, y: 46, width: fullW, height: 1))
        div1.boxType = .separator
        root.addSubview(div1)

        var y: CGFloat = 55
        enabledCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        enabledCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(enabledCheck)
        y += 27

        // Section 1: Display & Interaction
        displayHeader = makeLabel("", size: 12.5, bold: true)
        displayHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(displayHeader)
        y += 24

        let col1W: CGFloat = 128
        let col2X: CGFloat = 148
        let col2W: CGFloat = 268

        layerLabel = makeLabel("", size: 12)
        layerLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(layerLabel)
        layerPopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        layerPopup.target = self; layerPopup.action = #selector(controlChanged)
        root.addSubview(layerPopup)
        y += 28

        areaLabel = makeLabel("", size: 12)
        areaLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(areaLabel)
        areaPopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        areaPopup.target = self; areaPopup.action = #selector(controlChanged)
        root.addSubview(areaPopup)
        y += 28

        clickLabel = makeLabel("", size: 12)
        clickLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(clickLabel)
        clickPopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        clickPopup.target = self; clickPopup.action = #selector(controlChanged)
        root.addSubview(clickPopup)
        y += 29

        paceLabel = makeLabel("", size: 12)
        paceLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(paceLabel)
        paceSegment = NSSegmentedControl(labels: ["", "", ""], trackingMode: .selectOne, target: self, action: #selector(controlChanged))
        paceSegment.frame = NSRect(x: col2X, y: y, width: col2W, height: 24)
        root.addSubview(paceSegment)
        y += 33

        let div2 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div2.boxType = .separator
        root.addSubview(div2)
        y += 10

        // Section 2: Circuit Theme
        themeHeader = makeLabel("", size: 12.5, bold: true)
        themeHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(themeHeader)
        y += 24

        themeLabel = makeLabel("", size: 12)
        themeLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(themeLabel)
        themePopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: 212, height: 24))
        themePopup.target = self; themePopup.action = #selector(controlChanged)
        root.addSubview(themePopup)

        customColorWell = NSColorWell(frame: NSRect(x: 366, y: y, width: 50, height: 24))
        customColorWell.target = self; customColorWell.action = #selector(controlChanged)
        root.addSubview(customColorWell)
        y += 33

        let div3 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div3.boxType = .separator
        root.addSubview(div3)
        y += 10

        // Section 3: Modules (4 Checkboxes)
        modulesHeader = makeLabel("", size: 12.5, bold: true)
        modulesHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(modulesHeader)
        y += 23

        let checkH: CGFloat = 19
        let stepY: CGFloat = 23

        dataFlowCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        dataFlowCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(dataFlowCheck); y += stepY

        tracesCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        tracesCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(tracesCheck); y += stepY

        mouseMeshCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        mouseMeshCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(mouseMeshCheck); y += stepY

        scannerCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        scannerCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(scannerCheck); y += 28

        let div4 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div4.boxType = .separator
        root.addSubview(div4)
        y += 11

        // Footer buttons
        pulseBtn = NSButton(title: "", target: self, action: #selector(pulseTapped))
        pulseBtn.bezelStyle = .rounded
        pulseBtn.frame = NSRect(x: pad, y: y, width: 156, height: 26)
        root.addSubview(pulseBtn)

        relayoutBtn = NSButton(title: "", target: self, action: #selector(relayoutTapped))
        relayoutBtn.bezelStyle = .rounded
        relayoutBtn.frame = NSRect(x: pad + 162, y: y, width: 144, height: 26)
        root.addSubview(relayoutBtn)

        resetBtn = NSButton(title: "", target: self, action: #selector(resetTapped))
        resetBtn.bezelStyle = .rounded
        resetBtn.frame = NSRect(x: pad + 312, y: y, width: 88, height: 26)
        root.addSubview(resetBtn)
        y += 33

        footerLabel = makeLabel("", size: 11, color: .secondaryLabelColor)
        footerLabel.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(footerLabel)
    }

    func updateStats() {
        let l = L10n(lang: config.language)
        let st = getActiveCount()
        footerLabel.stringValue = l.t(
            "Đang chạy: \(st.packets) gói dữ liệu • \(st.nodes) nút mạch • Tự động lưu",
            "Active: \(st.packets) data packets • \(st.nodes) circuit nodes • Auto-saved"
        )
    }

    func refreshUI() {
        let l = L10n(lang: config.language)
        window?.title = l.t("MacCircuit — Mạch Dữ Liệu Số", "MacCircuit — Digital Circuit")
        titleLabel.stringValue = l.t("MacCircuit — Mạch Dữ Liệu Số", "MacCircuit — Digital Circuit")
        langSegment.selectedSegment = (config.language == .vi) ? 0 : 1
        enabledCheck.title = l.t("Bật Mạch Số ngoài màn hình", "Enable Desktop Digital Circuit")
        enabledCheck.state = config.enabled ? .on : .off

        displayHeader.stringValue = l.t("Hiển thị & Tương tác", "Display & Interaction")
        layerLabel.stringValue = l.t("Lớp hiển thị:", "Window Layer:")
        layerPopup.removeAllItems()
        layerPopup.addItems(withTitles: [
            l.t("Nằm sát nền Desktop", "Desktop level (behind apps)"),
            l.t("Nổi trên cửa sổ (Floating)", "Float above windows")
        ])
        layerPopup.selectItem(at: config.windowLayerMode == .desktop ? 0 : 1)

        areaLabel.stringValue = l.t("Vùng hoạt động:", "Active Area:")
        areaPopup.removeAllItems()
        areaPopup.addItems(withTitles: [
            l.t("Toàn màn hình (trên Dock)", "Full screen (above Dock)"),
            l.t("Dải sát Dock (240px)", "Dock strip (240px)")
        ])
        areaPopup.selectItem(at: config.areaMode == .fullScreen ? 0 : 1)

        clickLabel.stringValue = l.t("Khi click Desktop:", "Desktop Click:")
        clickPopup.removeAllItems()
        clickPopup.addItems(withTitles: [
            l.t("Phát xung dữ liệu 8 hướng", "8-Way Data Pulse"),
            l.t("Kích hoạt Thanh Quét", "Trigger Sync Scanner"),
            l.t("Chỉ quan sát (Tắt)", "Observe only (Off)")
        ])
        switch config.clickAction {
        case .dataPulse: clickPopup.selectItem(at: 0)
        case .triggerScanner: clickPopup.selectItem(at: 1)
        case .none: clickPopup.selectItem(at: 2)
        }

        paceLabel.stringValue = l.t("Nhịp độ dữ liệu:", "Data Pace:")
        paceSegment.setLabel(l.t("Tĩnh lặng", "Calm"), forSegment: 0)
        paceSegment.setLabel(l.t("Cân bằng", "Balanced"), forSegment: 1)
        paceSegment.setLabel(l.t("Tăng tốc", "Turbo"), forSegment: 2)
        switch config.pace {
        case .calm: paceSegment.selectedSegment = 0
        case .balanced: paceSegment.selectedSegment = 1
        case .lively: paceSegment.selectedSegment = 2
        }

        themeHeader.stringValue = l.t("Bảng màu Mạch (Circuit Theme)", "Circuit Color Theme")
        themeLabel.stringValue = l.t("Phối màu:", "Palette:")
        themePopup.removeAllItems()
        themePopup.addItems(withTitles: [
            "Cyber Cyan",
            "Matrix Emerald",
            "Amber Gold",
            "Synth Violet",
            l.t("Tùy chỉnh", "Custom")
        ])
        switch config.theme {
        case .cyberCyan: themePopup.selectItem(at: 0)
        case .matrixEmerald: themePopup.selectItem(at: 1)
        case .amberGold: themePopup.selectItem(at: 2)
        case .synthViolet: themePopup.selectItem(at: 3)
        case .custom: themePopup.selectItem(at: 4)
        }
        customColorWell.color = NSColor(hex: config.customPrimaryHex)
        customColorWell.isHidden = (config.theme != .custom)
        themePopup.frame.size.width = (config.theme == .custom) ? 212 : 268

        modulesHeader.stringValue = l.t("Các Mô-đun Mạch Số", "Circuit Modules")
        dataFlowCheck.title = l.t("Luồng gói dữ liệu chạy mạch 90° / 45°", "90° / 45° routed data packet stream")
        dataFlowCheck.state = config.enableDataFlow ? .on : .off

        tracesCheck.title = l.t("Khung mạch PCB nền & Chip IC", "Background PCB traces & IC hubs")
        tracesCheck.state = config.enableCircuitTraces ? .on : .off

        mouseMeshCheck.title = l.t("Mạng liên kết nút theo con trỏ chuột", "Mouse proximity node mesh & reticle")
        mouseMeshCheck.state = config.enableMouseMesh ? .on : .off

        scannerCheck.title = l.t("Thanh quét đồng bộ định kỳ", "Periodic synchronization scan bar")
        scannerCheck.state = config.enableSyncScanner ? .on : .off

        pulseBtn.title = l.t("Phát xung toàn mạch", "Pulse All Nodes")
        relayoutBtn.title = l.t("Đổi bố cục mạch", "New Circuit Layout")
        resetBtn.title = l.t("Mặc định", "Defaults")

        updateStats()
    }

    func updateExternalConfig(_ newCfg: CircuitConfig) {
        self.config = newCfg
        refreshUI()
    }

    @objc private func languageChanged() {
        config.language = (langSegment.selectedSegment == 0) ? .vi : .en
        config.save()
        refreshUI()
        onConfigChanged(config, false)
    }

    @objc private func controlChanged() {
        let oldLayer = config.windowLayerMode
        let oldArea = config.areaMode

        config.enabled = (enabledCheck.state == .on)
        config.windowLayerMode = (layerPopup.indexOfSelectedItem == 1) ? .floating : .desktop
        config.areaMode = (areaPopup.indexOfSelectedItem == 1) ? .dockStrip : .fullScreen
        switch clickPopup.indexOfSelectedItem {
        case 1: config.clickAction = .triggerScanner
        case 2: config.clickAction = .none
        default: config.clickAction = .dataPulse
        }
        switch paceSegment.selectedSegment {
        case 0: config.pace = .calm
        case 2: config.pace = .lively
        default: config.pace = .balanced
        }

        switch themePopup.indexOfSelectedItem {
        case 1: config.theme = .matrixEmerald
        case 2: config.theme = .amberGold
        case 3: config.theme = .synthViolet
        case 4: config.theme = .custom
        default: config.theme = .cyberCyan
        }
        config.customPrimaryHex = customColorWell.color.hexString
        customColorWell.isHidden = (config.theme != .custom)
        themePopup.frame.size.width = (config.theme == .custom) ? 212 : 268

        config.enableDataFlow = (dataFlowCheck.state == .on)
        config.enableCircuitTraces = (tracesCheck.state == .on)
        config.enableMouseMesh = (mouseMeshCheck.state == .on)
        config.enableSyncScanner = (scannerCheck.state == .on)

        config.save()
        let windowNeedsRebuild = (oldLayer != config.windowLayerMode) || (oldArea != config.areaMode)
        onConfigChanged(config, windowNeedsRebuild)
        updateStats()
    }

    @objc private func pulseTapped() {
        onPulseAll()
    }

    @objc private func relayoutTapped() {
        onRegenerateLayout()
    }

    @objc private func resetTapped() {
        let lang = config.language
        var def = CircuitConfig.defaultConfig()
        def.language = lang
        config = def
        config.save()
        refreshUI()
        onConfigChanged(config, true)
    }
}

// MARK: - Main Application Delegate
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var circuitWindow: NSWindow!
    private var circuitView: CircuitView!
    private var engine: CircuitEngine!
    private var config: CircuitConfig = CircuitConfig.load()
    private var controlPanel: CircuitControlController?

    private var timer: Timer?
    private var currentInterval: TimeInterval = 1.0 / 20.0
    private var lastTickTime: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()
    private var isScreenAsleep: Bool = false
    private var statsTick: Int = 0
    private var clickMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let screenRect = computeWindowFrame()
        engine = CircuitEngine(bounds: NSRect(origin: .zero, size: screenRect.size), config: config)
        buildCircuitWindow(rect: screenRect)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = makeMenuBarCircuitIcon()
            btn.imagePosition = .imageOnly
            btn.toolTip = "MacCircuit"
        }
        rebuildMenu()

        let wsnc = NSWorkspace.shared.notificationCenter
        wsnc.addObserver(self, selector: #selector(screensDidSleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        wsnc.addObserver(self, selector: #selector(screensDidWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        installGlobalClickMonitor()
        resetLoop(fps: desiredFPS())
    }

    private func computeWindowFrame() -> NSRect {
        let vf = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
        if config.areaMode == .dockStrip {
            return NSRect(x: vf.origin.x, y: vf.origin.y, width: vf.width, height: min(240.0, vf.height))
        }
        return vf
    }

    private func buildCircuitWindow(rect: NSRect) {
        if circuitWindow != nil {
            circuitWindow.orderOut(nil)
        }
        let win = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = false
        win.ignoresMouseEvents = true
        win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        if config.windowLayerMode == .floating {
            win.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.floatingWindow)))
        } else {
            win.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        }

        circuitView = CircuitView(frame: NSRect(origin: .zero, size: rect.size), engine: engine)
        circuitView.autoresizingMask = [.width, .height]
        win.contentView = circuitView
        if config.enabled {
            win.orderFront(nil)
        }
        circuitWindow = win
        circuitView.syncVectorLayers()
    }

    private func desiredFPS() -> Double {
        if !config.enabled || isScreenAsleep { return 0 }
        if !engine.pulses.isEmpty || engine.activeScanner != nil || engine.reticleTarget != nil {
            return 30.0
        }
        switch config.pace {
        case .calm: return 12.0
        case .balanced: return 20.0
        case .lively: return 24.0
        }
    }

    private func resetLoop(fps: Double) {
        timer?.invalidate()
        timer = nil
        guard fps > 0 else { return }
        currentInterval = 1.0 / fps
        lastTickTime = CFAbsoluteTimeGetCurrent()
        let t = Timer(timeInterval: currentInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
        t.tolerance = currentInterval * 0.2
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        let now = CFAbsoluteTimeGetCurrent()
        let dt = min(0.08, max(0.004, now - lastTickTime))
        lastTickTime = now

        let screenPt = NSEvent.mouseLocation
        let localPt: NSPoint?
        if let f = circuitWindow?.frame, f.contains(screenPt) {
            localPt = NSPoint(x: screenPt.x - f.origin.x, y: screenPt.y - f.origin.y)
        } else {
            localPt = nil
        }

        engine.step(dt: dt, mouseLocal: localPt)
        circuitView.syncVectorLayers()

        statsTick += 1
        if statsTick % 15 == 0 {
            controlPanel?.updateStats()
        }

        let targetFPS = desiredFPS()
        if targetFPS > 0 && abs((1.0 / targetFPS) - currentInterval) > 0.006 {
            resetLoop(fps: targetFPS)
        }
    }

    private func installGlobalClickMonitor() {
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            guard let self = self, self.config.enabled, self.config.clickAction != .none else { return }
            let screenPt = NSEvent.mouseLocation
            if let panelWin = self.controlPanel?.window, panelWin.isVisible, panelWin.frame.contains(screenPt) {
                return
            }
            guard let win = self.circuitWindow, let view = self.circuitView, win.frame.contains(screenPt) else { return }

            let isOptionPressed = event.modifierFlags.contains(.option)
            if isOptionPressed || self.isClickOnEmptyDesktop(at: screenPt) {
                let winPt = win.convertPoint(fromScreen: screenPt)
                let local = view.convert(winPt, from: nil)
                DispatchQueue.main.async {
                    self.engine.handleDesktopClick(at: local)
                    self.resetLoop(fps: self.desiredFPS())
                }
            }
        }
    }

    private func isClickOnEmptyDesktop(at globalAppKitPoint: NSPoint) -> Bool {
        if let panelWin = controlPanel?.window, panelWin.isVisible, panelWin.frame.contains(globalAppKitPoint) {
            return false
        }
        guard let targetScreen = NSScreen.screens.first(where: { NSMouseInRect(globalAppKitPoint, $0.frame, false) }) ?? NSScreen.main ?? NSScreen.screens.first else {
            return false
        }
        if globalAppKitPoint.y >= targetScreen.visibleFrame.maxY {
            return false
        }
        let primaryScreen = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first
        let primaryH = primaryScreen?.frame.height ?? targetScreen.frame.height
        let quartzPoint = CGPoint(x: globalAppKitPoint.x, y: primaryH - globalAppKitPoint.y)

        let myPID = ProcessInfo.processInfo.processIdentifier
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return true
        }
        let statusLevel = Int(CGWindowLevelForKey(.statusWindow))
        let ignoredOwners: Set<String> = [
            "MacWorld", "MacFish", "MacForest", "MacSpace", "MacZen", "MacCircuit", "MacRealm", "MacStorm", "MacPond",
            "Dock", "Window Server", "WindowManager", "Wallpaper", "WallpaperAgent",
            "WallpaperImageExtension", "WallpaperVideoExtension", "NotificationCenter",
            "ControlCenter", "Trung tâm điều khiển", "SystemUIServer", "Spotlight", "ScreenSaverEngine"
        ]
        for win in list {
            if let pid = win[kCGWindowOwnerPID as String] as? Int32, pid == myPID { continue }
            let layer = (win[kCGWindowLayer as String] as? Int) ?? 0
            if layer < 0 || layer >= statusLevel || layer != 0 { continue }
            if let alpha = win[kCGWindowAlpha as String] as? Double, alpha <= 0.05 { continue }
            guard let boundsDict = win[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else { continue }
            if rect.width <= 1 || rect.height <= 1 { continue }
            if !rect.contains(quartzPoint) { continue }

            let owner = (win[kCGWindowOwnerName as String] as? String) ?? ""
            let name = (win[kCGWindowName as String] as? String) ?? ""
            if ignoredOwners.contains(owner) { continue }
            if owner == "Finder" {
                let matchesScreen = NSScreen.screens.contains { s in
                    abs(rect.width - s.frame.width) <= 2 && abs(rect.height - s.frame.height) <= 2
                }
                if matchesScreen && (name.isEmpty || name == "Desktop") { continue }
            }
            return false
        }
        return true
    }

    @objc private func screensDidSleep() {
        isScreenAsleep = true
        timer?.invalidate()
        timer = nil
    }

    @objc private func screensDidWake() {
        isScreenAsleep = false
        resetLoop(fps: desiredFPS())
    }

    @objc private func screenChanged() {
        let newRect = computeWindowFrame()
        engine.bounds = NSRect(origin: .zero, size: newRect.size)
        circuitWindow.setFrame(newRect, display: true)
        engine.regenerateCircuit()
        circuitView.syncVectorLayers()
    }

    private func rebuildMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()

        let openItem = NSMenuItem(title: l.t("Mở Bảng Điều Khiển Mạch...", "Open Circuit Control Panel..."), action: #selector(menuOpenPanel), keyEquivalent: ",")
        openItem.target = self
        menu.addItem(openItem)

        let pulseItem = NSMenuItem(title: l.t("Phát xung toàn mạch", "Pulse All Nodes"), action: #selector(menuPulseAll), keyEquivalent: "p")
        pulseItem.target = self
        menu.addItem(pulseItem)

        let scanItem = NSMenuItem(title: l.t("Chạy Thanh Quét ngay", "Run Sync Scanner"), action: #selector(menuRunScanner), keyEquivalent: "s")
        scanItem.target = self
        menu.addItem(scanItem)

        let layoutItem = NSMenuItem(title: l.t("Tạo bố cục mạch mới", "Generate New Circuit Layout"), action: #selector(menuRegenerateLayout), keyEquivalent: "r")
        layoutItem.target = self
        menu.addItem(layoutItem)

        menu.addItem(NSMenuItem.separator())

        let toggleTitle = config.enabled
            ? l.t("Tạm ẩn Mạch Số", "Pause Digital Circuit")
            : l.t("Hiện lại Mạch Số", "Resume Digital Circuit")
        let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(menuToggleEnabled), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let quitItem = NSMenuItem(title: l.t("Thoát MacCircuit", "Quit MacCircuit"), action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func menuOpenPanel() {
        if controlPanel == nil {
            controlPanel = CircuitControlController(
                config: config,
                onConfigChanged: { [weak self] updated, rebuildWin in
                    self?.applyUpdatedConfig(updated, rebuildWindow: rebuildWin)
                },
                onPulseAll: { [weak self] in
                    self?.menuPulseAll()
                },
                onRegenerateLayout: { [weak self] in
                    self?.menuRegenerateLayout()
                },
                getActiveCount: { [weak self] in
                    guard let self = self else { return (0, 0) }
                    return (self.engine.packets.count, self.engine.nodes.count)
                }
            )
        }
        controlPanel?.updateExternalConfig(config)
        controlPanel?.showWindow(nil)
        controlPanel?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func menuPulseAll() {
        engine.triggerAllCircuitPulse()
        resetLoop(fps: desiredFPS())
    }

    @objc private func menuRunScanner() {
        engine.launchScanner()
        resetLoop(fps: desiredFPS())
    }

    @objc private func menuRegenerateLayout() {
        engine.regenerateCircuit()
        circuitView.syncVectorLayers()
        controlPanel?.updateStats()
    }

    @objc private func menuToggleEnabled() {
        config.enabled.toggle()
        config.save()
        applyUpdatedConfig(config, rebuildWindow: false)
        controlPanel?.updateExternalConfig(config)
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }

    private func applyUpdatedConfig(_ newCfg: CircuitConfig, rebuildWindow: Bool) {
        self.config = newCfg
        engine.config = newCfg
        engine.syncPacketCount()

        if rebuildWindow {
            let newRect = computeWindowFrame()
            engine.bounds = NSRect(origin: .zero, size: newRect.size)
            engine.regenerateCircuit()
            buildCircuitWindow(rect: newRect)
        } else {
            if newCfg.enabled {
                circuitWindow.orderFront(nil)
            } else {
                circuitWindow.orderOut(nil)
            }
            circuitView.syncVectorLayers()
        }

        rebuildMenu()
        resetLoop(fps: desiredFPS())
    }
}

// MARK: - Entry Point
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
