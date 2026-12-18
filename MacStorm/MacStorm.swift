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
enum StormIntensity: String, Codable {
    case drizzle
    case storm
    case tempest

    var rainCount: Int {
        switch self {
        case .drizzle: return 55
        case .storm: return 75
        case .tempest: return 90
        }
    }

    var lightningInterval: ClosedRange<Double> {
        switch self {
        case .drizzle: return 14.0...26.0
        case .storm: return 6.5...14.0
        case .tempest: return 3.2...7.5
        }
    }

    var baseWind: CGFloat {
        switch self {
        case .drizzle: return 35.0
        case .storm: return 85.0
        case .tempest: return 145.0
        }
    }
}

enum StormTheme: String, Codable {
    case classicBlue
    case galaxyViolet
    case supercellTeal
    case amberStorm

    var colors: (glowHex: String, coreHex: String) {
        switch self {
        case .classicBlue:   return ("#60A5FA", "#F0F9FF")
        case .galaxyViolet:  return ("#C084FC", "#FAF5FF")
        case .supercellTeal: return ("#2DD4BF", "#F0FDFA")
        case .amberStorm:    return ("#FBBF24", "#FFFBEB")
        }
    }
}

enum WindowLayerMode: String, Codable {
    case desktop
    case floating
}

enum StormAreaMode: String, Codable {
    case fullScreen
    case dockStrip
}

enum StormClickAction: String, Codable {
    case callLightning
    case spawnBallLightning
    case none
}

struct StormConfig: Codable {
    var language: AppLanguage
    var enabled: Bool
    var intensity: StormIntensity
    var theme: StormTheme
    var windowLayerMode: WindowLayerMode
    var areaMode: StormAreaMode
    var clickAction: StormClickAction
    var enableLightning: Bool
    var enableClouds: Bool
    var enableRain: Bool
    var enableBallLightning: Bool
    var enableMouseDeflect: Bool

    static var appSupportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MacStorm", isDirectory: true)
    }

    static var configURL: URL {
        return appSupportDir.appendingPathComponent("config.json")
    }

    static func defaultConfig() -> StormConfig {
        return StormConfig(
            language: .vi,
            enabled: true,
            intensity: .storm,
            theme: .classicBlue,
            windowLayerMode: .desktop,
            areaMode: .fullScreen,
            clickAction: .callLightning,
            enableLightning: true,
            enableClouds: true,
            enableRain: true,
            enableBallLightning: true,
            enableMouseDeflect: true
        )
    }

    init(language: AppLanguage,
         enabled: Bool,
         intensity: StormIntensity,
         theme: StormTheme,
         windowLayerMode: WindowLayerMode,
         areaMode: StormAreaMode,
         clickAction: StormClickAction,
         enableLightning: Bool,
         enableClouds: Bool,
         enableRain: Bool,
         enableBallLightning: Bool,
         enableMouseDeflect: Bool) {
        self.language = language
        self.enabled = enabled
        self.intensity = intensity
        self.theme = theme
        self.windowLayerMode = windowLayerMode
        self.areaMode = areaMode
        self.clickAction = clickAction
        self.enableLightning = enableLightning
        self.enableClouds = enableClouds
        self.enableRain = enableRain
        self.enableBallLightning = enableBallLightning
        self.enableMouseDeflect = enableMouseDeflect
    }

    init(from decoder: Decoder) throws {
        let def = StormConfig.defaultConfig()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        self.intensity = try c.decodeIfPresent(StormIntensity.self, forKey: .intensity) ?? def.intensity
        self.theme = try c.decodeIfPresent(StormTheme.self, forKey: .theme) ?? def.theme
        self.windowLayerMode = try c.decodeIfPresent(WindowLayerMode.self, forKey: .windowLayerMode) ?? def.windowLayerMode
        self.areaMode = try c.decodeIfPresent(StormAreaMode.self, forKey: .areaMode) ?? def.areaMode
        self.clickAction = try c.decodeIfPresent(StormClickAction.self, forKey: .clickAction) ?? def.clickAction
        self.enableLightning = try c.decodeIfPresent(Bool.self, forKey: .enableLightning) ?? true
        self.enableClouds = try c.decodeIfPresent(Bool.self, forKey: .enableClouds) ?? true
        self.enableRain = try c.decodeIfPresent(Bool.self, forKey: .enableRain) ?? true
        self.enableBallLightning = try c.decodeIfPresent(Bool.self, forKey: .enableBallLightning) ?? true
        self.enableMouseDeflect = try c.decodeIfPresent(Bool.self, forKey: .enableMouseDeflect) ?? true
    }

    static func load() -> StormConfig {
        let url = configURL
        if let data = try? Data(contentsOf: url),
           let cfg = try? JSONDecoder().decode(StormConfig.self, from: data) {
            return cfg
        }
        let def = defaultConfig()
        def.save()
        return def
    }

    func save() {
        try? FileManager.default.createDirectory(at: StormConfig.appSupportDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(self) {
            try? data.write(to: StormConfig.configURL, options: .atomic)
        }
    }
}

// MARK: - Midpoint Displacement Branching Lightning Generator
enum LightningBoltGenerator {
    static func buildPaths(start: CGPoint, end: CGPoint) -> (trunk: CGPath, branches: CGPath) {
        let trunkPts = subdivide(p1: start, p2: end, depth: 5, maxOffset: max(28, abs(start.y - end.y) * 0.16))
        let trunk = CGMutablePath()
        if let first = trunkPts.first {
            trunk.move(to: first)
            for pt in trunkPts.dropFirst() {
                trunk.addLine(to: pt)
            }
        }

        let branches = CGMutablePath()
        let branchCount = Int.random(in: 2...4)
        let maxAnchorIdx = max(2, Int(Double(trunkPts.count) * 0.72))
        for _ in 0..<branchCount {
            guard trunkPts.count > 4 else { break }
            let idx = Int.random(in: 2..<min(trunkPts.count - 1, maxAnchorIdx))
            let origin = trunkPts[idx]
            let side: CGFloat = Bool.random() ? 1.0 : -1.0
            let dx = side * CGFloat.random(in: 36...105)
            let dy = -CGFloat.random(in: 55...135)
            let bEnd = CGPoint(x: origin.x + dx, y: max(12, origin.y + dy))
            let bPts = subdivide(p1: origin, p2: bEnd, depth: 3, maxOffset: 18)
            if let f = bPts.first {
                branches.move(to: f)
                for pt in bPts.dropFirst() {
                    branches.addLine(to: pt)
                }
            }
        }
        return (trunk, branches)
    }

    private static func subdivide(p1: CGPoint, p2: CGPoint, depth: Int, maxOffset: CGFloat) -> [CGPoint] {
        var pts = [p1, p2]
        var disp = maxOffset
        for _ in 0..<depth {
            var next: [CGPoint] = [pts[0]]
            for i in 0..<(pts.count - 1) {
                let a = pts[i]
                let b = pts[i + 1]
                let mx = (a.x + b.x) * 0.5 + CGFloat.random(in: -disp...disp)
                let my = (a.y + b.y) * 0.5 + CGFloat.random(in: -(disp * 0.25)...(disp * 0.25))
                next.append(CGPoint(x: mx, y: my))
                next.append(b)
            }
            pts = next
            disp *= 0.52
        }
        return pts
    }

    static func buildBallArcs(burst: Bool = false) -> CGPath {
        let path = CGMutablePath()
        let radialCount = burst ? 4 : Int.random(in: 3...4)
        for i in 0..<radialCount {
            let baseAngle = (CGFloat(i) / CGFloat(radialCount)) * .pi * 2.0 + CGFloat.random(in: -0.45...0.45)
            let isLong = !burst && (i == 0) && Double.random(in: 0...1) < 0.35
            let len: CGFloat = burst ? CGFloat.random(in: 16...28) : (isLong ? CGFloat.random(in: 34...42) : CGFloat.random(in: 14...32))
            let startR: CGFloat = 3.5
            let p1 = CGPoint(x: cos(baseAngle) * startR, y: sin(baseAngle) * startR)
            let p2 = CGPoint(x: cos(baseAngle) * len, y: sin(baseAngle) * len)
            let pts = subdivideNormal(p1: p1, p2: p2, depth: 3, maxOffset: isLong ? 7.5 : 5.2)
            if let first = pts.first {
                path.move(to: first)
                for pt in pts.dropFirst() { path.addLine(to: pt) }
            }
        }
        // Occasional curved orbital plasma arc hugging the core
        if !burst && Double.random(in: 0...1) < 0.50 {
            let r = CGFloat.random(in: 12...18)
            let a0 = CGFloat.random(in: 0...(CGFloat.pi * 2))
            let sweep = CGFloat.random(in: 1.2...2.1) * (Bool.random() ? 1.0 : -1.0)
            let segs = 5
            var pts: [CGPoint] = []
            for s in 0...segs {
                let t = CGFloat(s) / CGFloat(segs)
                let a = a0 + sweep * t
                let jitter = (s == 0 || s == segs) ? 0 : CGFloat.random(in: -3.2...3.2)
                pts.append(CGPoint(x: cos(a) * (r + jitter), y: sin(a) * (r + jitter)))
            }
            if let f = pts.first {
                path.move(to: f)
                for pt in pts.dropFirst() { path.addLine(to: pt) }
            }
        }
        return path
    }

    private static func subdivideNormal(p1: CGPoint, p2: CGPoint, depth: Int, maxOffset: CGFloat) -> [CGPoint] {
        var pts = [p1, p2]
        var disp = maxOffset
        for _ in 0..<depth {
            var next: [CGPoint] = [pts[0]]
            for i in 0..<(pts.count - 1) {
                let a = pts[i], b = pts[i + 1]
                let dx = b.x - a.x, dy = b.y - a.y
                let len = max(0.001, hypot(dx, dy))
                let nx = -dy / len, ny = dx / len
                let off = CGFloat.random(in: -disp...disp)
                next.append(CGPoint(x: (a.x + b.x) * 0.5 + nx * off, y: (a.y + b.y) * 0.5 + ny * off))
                next.append(b)
            }
            pts = next
            disp *= 0.55
        }
        return pts
    }
}

// MARK: - Storm Entities (Bounded Pools)
final class LightningSlot {
    var isActive: Bool = false
    var trunkPath: CGPath?
    var branchPath: CGPath?
    var age: Double = 0
    var maxLife: Double = 0.42
    var pathVersion: Int = 0

    func flickerOpacity() -> Float {
        let p = max(0, min(1, age / max(0.01, maxLife)))
        // Natural double-flicker envelope: 1.0 -> 0.22 -> 0.88 -> 0.0
        if p < 0.24 {
            let k = p / 0.24
            return Float(1.0 - 0.78 * k)
        } else if p < 0.43 {
            let k = (p - 0.24) / 0.19
            return Float(0.22 + 0.66 * k)
        } else {
            let k = (p - 0.43) / 0.57
            return Float(max(0.0, 0.88 * (1.0 - k)))
        }
    }
}

final class SheetFlashEntity {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var scale: CGFloat = 1.0
    var age: Double = 0
    var maxLife: Double = 0.42
    var matchBoltFlicker: Bool = false

    func flashOpacity() -> Float {
        let p = max(0, min(1, age / max(0.01, maxLife)))
        if matchBoltFlicker {
            // Double-flicker matching main bolt (capped <= 0.42)
            if p < 0.24 {
                return Float(0.42 - 0.28 * (p / 0.24))
            } else if p < 0.43 {
                return Float(0.14 + 0.24 * ((p - 0.24) / 0.19))
            } else {
                return Float(max(0.0, 0.38 * (1.0 - (p - 0.43) / 0.57)))
            }
        }
        let env: Double = p < 0.2 ? (p / 0.2) : max(0.0, 1.0 - (p - 0.2) / 0.8)
        return Float(0.36 * env)
    }
}

final class StormCloud {
    var x: CGFloat
    var y: CGFloat
    let variant: Int
    let depth: CGFloat
    let isTopTier: Bool
    var speed: CGFloat
    let baseOpacity: Float
    var driftPhase: Double

    init(x: CGFloat, y: CGFloat, variant: Int, depth: CGFloat, isTopTier: Bool, speed: CGFloat, baseOpacity: Float) {
        self.x = x; self.y = y; self.variant = variant
        self.depth = depth; self.isTopTier = isTopTier; self.speed = speed
        self.baseOpacity = baseOpacity
        self.driftPhase = Double.random(in: 0...(Double.pi * 2))
    }
}

final class RainDrop {
    var x: CGFloat
    var y: CGFloat
    var vxOffset: CGFloat = 0
    let fallSpeed: CGFloat
    let isNearLayer: Bool
    let baseOpacity: Float
    var angle: CGFloat = 0

    init(x: CGFloat, y: CGFloat, fallSpeed: CGFloat, isNearLayer: Bool, baseOpacity: Float) {
        self.x = x; self.y = y; self.fallSpeed = fallSpeed
        self.isNearLayer = isNearLayer; self.baseOpacity = baseOpacity
    }
}

final class BallLightningEntity {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var age: Double = 0
    var maxLife: Double = 10.0
    var phase: Double = 0
    var arcPath: CGPath?
    var arcVersion: Int = 0
    var arcTimer: Double = 0
    var trailSparkTimer: Double = 0.14
    var motionSurgeTimer: Double = 1.4
    var scaleJitter: CGFloat = 1.0
    var opacityJitter: Float = 0.92
    var didBurstExit: Bool = false
}

final class ElectricSpark {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var age: Double = 0
    var maxLife: Double = 0.6
}

final class StaticRingFX {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var age: Double = 0
    var maxLife: Double = 0.48
}

final class WindMistMote {
    var x: CGFloat
    var y: CGFloat
    var speedScale: CGFloat
    var size: CGFloat
    var phase: Double

    init(x: CGFloat, y: CGFloat, speedScale: CGFloat, size: CGFloat) {
        self.x = x; self.y = y; self.speedScale = speedScale; self.size = size
        self.phase = Double.random(in: 0...(Double.pi * 2))
    }
}

// MARK: - Midnight Storm Simulation Engine
final class StormEngine {
    var lightningSlots: [LightningSlot] = (0..<4).map { _ in LightningSlot() }
    var sheetFlashes: [SheetFlashEntity] = (0..<4).map { _ in SheetFlashEntity() }
    var clouds: [StormCloud] = []
    var rainDrops: [RainDrop] = []
    var ballLightnings: [BallLightningEntity] = (0..<2).map { _ in BallLightningEntity() }
    var sparks: [ElectricSpark] = (0..<48).map { _ in ElectricSpark() }
    var rings: [StaticRingFX] = (0..<6).map { _ in StaticRingFX() }
    var motes: [WindMistMote] = []

    var bounds: NSRect
    var config: StormConfig

    var simTime: Double = 0
    var currentWindX: CGFloat = 80.0
    var gustBoost: CGFloat = 0
    var gustActiveTimer: Double = 0
    private var nextGustCooldown: Double = 14.0
    private var lightningTimer: Double = 5.0
    private var ballTimer: Double = 18.0
    private var lastMousePt: NSPoint?
    private var lastBounds: NSSize = .zero

    // Static 2x Retina CGImage Caches
    private static var cachedThemeKey: String = ""
    private static var mistRibbonCache: [CGImage] = []
    private static var sheetGlowCache: CGImage?
    private static var rainStreakCache: CGImage?
    private static var ballCoreCache: CGImage?
    private static var sparkCache: CGImage?
    private static var ringCache: CGImage?
    private static var moteCache: CGImage?

    private static let nativeCS: CGColorSpace = {
        return NSScreen.screens.first?.colorSpace?.cgColorSpace ?? CGColorSpaceCreateDeviceRGB()
    }()
    private static let bitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    init(bounds: NSRect, config: StormConfig) {
        self.bounds = bounds
        self.config = config
        rebuildCloudsAndMotes()
        syncRainPopulation()
    }

    static func invalidateThemeCacheIfNeeded(theme: StormTheme) {
        if cachedThemeKey != theme.rawValue {
            cachedThemeKey = theme.rawValue
            sheetGlowCache = nil
            ballCoreCache = nil
            sparkCache = nil
            ringCache = nil
        }
    }

    func rebuildCloudsAndMotes() {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        lastBounds = bounds.size

        clouds.removeAll()
        // Bottom Sea of Storm Mist (6 soft borderless bands at y = -15...135pt)
        let bottomCount = (h <= 260) ? 5 : 6
        for i in 0..<bottomCount {
            let cx = w * CGFloat(0.06 + Double(i) * (0.88 / Double(max(1, bottomCount - 1)))) + CGFloat.random(in: -35...35)
            let cy = (h <= 260) ? CGFloat.random(in: -10...65) : CGFloat.random(in: -15...135)
            let d = CGFloat.random(in: 0.85...1.20)
            let op = Float.random(in: 0.18...0.34)
            clouds.append(StormCloud(x: cx, y: cy, variant: i % 3, depth: d, isTopTier: false, speed: d * 11.0, baseOpacity: op))
        }
        // Upper Wind-Swept Mist Wisps (2-3 ultra-thin haze bands at y = 65%...90%, keeping moon & right icons clear)
        if h > 260 {
            let upperOffsets: [CGFloat] = [0.36, 0.56, 0.72]
            for i in 0..<upperOffsets.count {
                let cx = w * upperOffsets[i] + CGFloat.random(in: -24...24)
                let cy = h * CGFloat.random(in: 0.65...0.89)
                let d = CGFloat.random(in: 0.78...1.05)
                let op = Float.random(in: 0.10...0.18)
                clouds.append(StormCloud(x: cx, y: cy, variant: (i + 1) % 3, depth: d, isTopTier: true, speed: d * 16.0, baseOpacity: op))
            }
        }

        motes.removeAll()
        for _ in 0..<18 {
            motes.append(WindMistMote(
                x: CGFloat.random(in: 0...w),
                y: CGFloat.random(in: 20...h),
                speedScale: CGFloat.random(in: 0.75...1.35),
                size: CGFloat.random(in: 4...7)
            ))
        }
    }

    func syncRainPopulation() {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let target = config.intensity.rainCount
        if rainDrops.count < target {
            for i in rainDrops.count..<target {
                let near = (i % 2 == 0)
                rainDrops.append(RainDrop(
                    x: CGFloat.random(in: -80...(w + 80)),
                    y: CGFloat.random(in: 0...h),
                    fallSpeed: near ? CGFloat.random(in: 520...680) : CGFloat.random(in: 360...460),
                    isNearLayer: near,
                    baseOpacity: near ? Float.random(in: 0.38...0.62) : Float.random(in: 0.18...0.30)
                ))
            }
        } else if rainDrops.count > target {
            rainDrops.removeLast(rainDrops.count - target)
        }
    }

    // MARK: - Triggers & Bounded Pool Allocators
    func triggerGust() {
        gustActiveTimer = Double.random(in: 3.2...5.0)
        gustBoost = CGFloat.random(in: 120...195)
    }

    private func spawnSheetFlash(x: CGFloat, y: CGFloat, scale: CGFloat = 1.0, matchBoltFlicker: Bool = false) {
        let slot = sheetFlashes.first(where: { !$0.isActive })
            ?? sheetFlashes.max(by: { $0.age < $1.age })
            ?? sheetFlashes[0]
        slot.isActive = true
        slot.x = x
        slot.y = y
        slot.scale = scale
        slot.age = 0
        slot.maxLife = 0.42
        slot.matchBoltFlicker = matchBoltFlicker
    }

    private func spawnSpark(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat) {
        let slot = sparks.first(where: { !$0.isActive })
            ?? sparks.max(by: { $0.age < $1.age })
            ?? sparks[0]
        slot.isActive = true
        slot.x = x
        slot.y = y
        slot.vx = vx
        slot.vy = vy
        slot.age = 0
        slot.maxLife = Double.random(in: 0.42...0.68)
    }

    private func spawnRing(x: CGFloat, y: CGFloat) {
        let slot = rings.first(where: { !$0.isActive })
            ?? rings.max(by: { $0.age < $1.age })
            ?? rings[0]
        slot.isActive = true
        slot.x = x
        slot.y = y
        slot.age = 0
        slot.maxLife = 0.48
    }

    func strikeLightning(atTarget targetPoint: NSPoint? = nil) {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let tx = targetPoint?.x ?? CGFloat.random(in: (w * 0.08)...(w * 0.86))
        let ty = targetPoint?.y ?? CGFloat.random(in: 16...max(36, min(95, h * 0.25)))
        let startX = max(30, min(w - 30, tx + CGFloat.random(in: -90...90)))
        let startY = max(ty + 90, h - CGFloat.random(in: 10...55))

        let slot = lightningSlots.first(where: { !$0.isActive })
            ?? lightningSlots.max(by: { $0.age < $1.age })
            ?? lightningSlots[0]

        let generated = LightningBoltGenerator.buildPaths(start: CGPoint(x: startX, y: startY), end: CGPoint(x: tx, y: ty))
        slot.isActive = true
        slot.trunkPath = generated.trunk
        slot.branchPath = generated.branches
        slot.age = 0
        slot.maxLife = 0.42
        slot.pathVersion += 1

        // 1-2 Sheet lightning glows illuminating nen.png cloud sea (NO fullscreen white flash)
        if config.enableClouds {
            spawnSheetFlash(x: tx, y: max(36, min(140, ty + 24)), scale: 1.05, matchBoltFlicker: true)
            spawnSheetFlash(x: startX, y: min(h - 36, startY - 28), scale: 0.85, matchBoltFlicker: true)
        } else {
            spawnSheetFlash(x: startX, y: min(h - 36, startY - 28), scale: 0.90, matchBoltFlicker: true)
        }

        // Ground / target sparks + compact static ring
        if targetPoint != nil || ty < 120 {
            let sparkCount = Int.random(in: 8...12)
            for _ in 0..<sparkCount {
                let ang = CGFloat.random(in: 0.2...(CGFloat.pi - 0.2))
                let spd = CGFloat.random(in: 75...180)
                spawnSpark(x: tx, y: ty, vx: cos(ang) * spd, vy: sin(ang) * spd)
            }
            spawnRing(x: tx, y: ty)
        }
    }

    func spawnBallLightning(at point: NSPoint? = nil) {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let slot = ballLightnings.first(where: { !$0.isActive })
            ?? ballLightnings.max(by: { $0.age < $1.age })
            ?? ballLightnings[0]

        let minY = min(h * 0.45, 130.0)
        let maxY = max(minY + 30, h * 0.76)
        slot.isActive = true
        slot.x = point?.x ?? (Bool.random() ? CGFloat.random(in: 40...(w * 0.35)) : CGFloat.random(in: (w * 0.65)...(w - 40)))
        slot.y = point?.y ?? CGFloat.random(in: minY...maxY)
        slot.vx = (point != nil ? (Bool.random() ? 1.0 : -1.0) : (slot.x < w * 0.5 ? 1.0 : -1.0)) * CGFloat.random(in: 24...48)
        slot.vy = CGFloat.random(in: -10...12)
        slot.age = 0
        slot.maxLife = Double.random(in: 8.5...12.0)
        slot.phase = Double.random(in: 0...4)
        slot.arcPath = LightningBoltGenerator.buildBallArcs(burst: false)
        slot.arcVersion += 1
        slot.arcTimer = Double.random(in: 0.07...0.11)
        slot.trailSparkTimer = Double.random(in: 0.12...0.20)
        slot.motionSurgeTimer = Double.random(in: 1.0...2.2)
        slot.scaleJitter = 1.0
        slot.opacityJitter = 0.94
        slot.didBurstExit = false
    }

    // MARK: - Desktop Click Handler
    func handleDesktopClick(at point: NSPoint) {
        switch config.clickAction {
        case .none:
            return
        case .spawnBallLightning:
            spawnBallLightning(at: point)
            return
        case .callLightning:
            strikeLightning(atTarget: point)
        }
    }

    // MARK: - Simulation Step
    func step(dt: Double, mouseLocal: NSPoint?) {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        if abs(w - lastBounds.width) > 40 || abs(h - lastBounds.height) > 40 {
            rebuildCloudsAndMotes()
        }

        simTime += dt

        var mouseVel = NSPoint.zero
        if let mp = mouseLocal, let prev = lastMousePt, dt > 0.001 {
            mouseVel = NSPoint(x: (mp.x - prev.x) / CGFloat(dt), y: (mp.y - prev.y) / CGFloat(dt))
        }
        lastMousePt = mouseLocal
        let mouseSpeed = hypot(mouseVel.x, mouseVel.y)

        // 1. Dynamic Gust Wind Field
        if gustActiveTimer > 0 {
            gustActiveTimer -= dt
        } else {
            gustBoost *= CGFloat(pow(0.35, dt))
            nextGustCooldown -= dt
            if nextGustCooldown <= 0 {
                nextGustCooldown = Double.random(in: 12.0...24.0)
                triggerGust()
            }
        }
        let gentleWave = 24.0 * CGFloat(sin(simTime * 0.35)) + 12.0 * CGFloat(sin(simTime * 0.85 + 1.0))
        currentWindX = config.intensity.baseWind + gentleWave + gustBoost

        // 2. Auto Lightning & Sheet Flashes
        if config.enableLightning {
            lightningTimer -= dt
            if lightningTimer <= 0 {
                lightningTimer = Double.random(in: config.intensity.lightningInterval)
                if Double.random(in: 0...1) < 0.30 && config.enableClouds {
                    // Occasional cloud sheet flash without ground bolt
                    spawnSheetFlash(x: CGFloat.random(in: (w * 0.12)...(w * 0.78)), y: h * CGFloat.random(in: 0.76...0.92), scale: 1.2)
                } else {
                    strikeLightning()
                }
            }
        }
        for slot in lightningSlots where slot.isActive {
            slot.age += dt
            if slot.age >= slot.maxLife { slot.isActive = false }
        }
        for sh in sheetFlashes where sh.isActive {
            sh.age += dt
            if sh.age >= sh.maxLife { sh.isActive = false }
        }

        // 3. Multi-Layer Storm Mist & Haze Drift
        if config.enableClouds {
            for cl in clouds {
                cl.driftPhase += dt * (cl.isTopTier ? 0.55 : 0.35)
                let windFactor: CGFloat = cl.isTopTier ? 0.14 : 0.08
                cl.x += (cl.speed + currentWindX * windFactor) * CGFloat(dt)
                if cl.isTopTier {
                    cl.y += CGFloat(sin(cl.driftPhase)) * 2.4 * CGFloat(dt)
                }
                if cl.x > w + 240 {
                    cl.x = -240
                }
            }
        }

        // 4. Slanted Rain + Mouse Umbrella Deflection
        if config.enableRain {
            for d in rainDrops {
                let targetVx = currentWindX * (d.isNearLayer ? 1.05 : 0.78)
                var vx = targetVx + d.vxOffset
                d.vxOffset *= CGFloat(pow(0.08, dt))

                if config.enableMouseDeflect, let mp = mouseLocal {
                    let dx = d.x - mp.x
                    let dy = d.y - mp.y
                    let dist = hypot(dx, dy)
                    if dist < 95 && dist > 1 {
                        let influence = (1.0 - dist / 95.0)
                        let pushSide: CGFloat = (dx >= 0) ? 1.0 : -1.0
                        d.vxOffset += pushSide * influence * 340.0 * CGFloat(dt)
                        vx += pushSide * influence * 140.0
                    }
                }

                d.x += vx * CGFloat(dt)
                d.y -= d.fallSpeed * CGFloat(dt)
                d.angle = atan2(vx, d.fallSpeed)

                if d.y < -36 {
                    d.y = h + CGFloat.random(in: 10...50)
                    d.x = CGFloat.random(in: -140...(w + 140))
                    d.vxOffset = 0
                }
                if d.x < -180 { d.x = w + 120 }
                else if d.x > w + 180 { d.x = -120 }
            }
        }

        // Fast cursor flick sparks
        if config.enableMouseDeflect, let mp = mouseLocal, mouseSpeed > 320, Double.random(in: 0...1) < 0.35 {
            for _ in 0..<2 {
                spawnSpark(x: mp.x, y: mp.y, vx: CGFloat.random(in: -45...45), vy: CGFloat.random(in: -20...55))
            }
        }

        // 5. Ball Lightning & Static Mist Motes
        if config.enableBallLightning {
            ballTimer -= dt
            if ballTimer <= 0 {
                ballTimer = Double.random(in: 20.0...38.0)
                if ballLightnings.filter({ $0.isActive }).count < 2 {
                    spawnBallLightning()
                }
            }
            for bl in ballLightnings where bl.isActive {
                bl.age += dt
                bl.phase += dt * 13.5
                bl.motionSurgeTimer -= dt
                if bl.motionSurgeTimer <= 0 {
                    bl.motionSurgeTimer = Double.random(in: 1.1...2.4)
                    // Soft buoyant pause / sudden wind surge impulse
                    let dir: CGFloat = bl.vx >= 0 ? 1.0 : -1.0
                    bl.vx = dir * CGFloat.random(in: 18...56)
                    bl.vy = CGFloat.random(in: -14...16)
                }
                let inertiaLag = 0.72 + 0.28 * CGFloat(sin(bl.phase * 0.19))
                let stepVx = (bl.vx * inertiaLag) + currentWindX * 0.16 + CGFloat(sin(bl.phase * 0.27)) * 16
                let stepVy = bl.vy + CGFloat(cos(bl.phase * 0.33)) * 14
                bl.x += stepVx * CGFloat(dt)
                bl.y += stepVy * CGFloat(dt)

                // Irregular high-voltage core flicker (scale 0.90...1.12, opacity 0.82...1.0)
                let waveA = sin(bl.phase * 1.35) * 0.55 + cos(bl.phase * 2.7) * 0.45
                bl.scaleJitter = 1.01 + CGFloat(waveA) * 0.105
                bl.opacityJitter = Float(max(0.82, min(1.0, 0.91 + sin(bl.phase * 2.1 + 0.7) * 0.09)))

                let remaining = bl.maxLife - bl.age
                // Real-time crackling arcs every 0.07...0.11s
                bl.arcTimer -= dt
                if bl.arcTimer <= 0 {
                    bl.arcTimer = Double.random(in: 0.07...0.11)
                    bl.arcPath = LightningBoltGenerator.buildBallArcs(burst: false)
                    bl.arcVersion += 1
                }

                // Trailing static sparks every 0.12...0.20s
                bl.trailSparkTimer -= dt
                if bl.trailSparkTimer <= 0 {
                    bl.trailSparkTimer = Double.random(in: 0.12...0.20)
                    let count = Int.random(in: 1...2)
                    for _ in 0..<count {
                        let backVx = -stepVx * CGFloat.random(in: 0.25...0.55) + CGFloat.random(in: -32...32)
                        let backVy = CGFloat.random(in: -28...26)
                        spawnSpark(x: bl.x + CGFloat.random(in: -4...4),
                                   y: bl.y + CGFloat.random(in: -4...4),
                                   vx: backVx, vy: backVy)
                    }
                }

                // Final collapse burst when remaining < 0.35s
                if remaining < 0.35 && !bl.didBurstExit {
                    bl.didBurstExit = true
                    bl.arcPath = LightningBoltGenerator.buildBallArcs(burst: true)
                    bl.arcVersion += 1
                    let burstCount = Int.random(in: 5...6)
                    for _ in 0..<burstCount {
                        let ang = CGFloat.random(in: 0...(CGFloat.pi * 2))
                        let spd = CGFloat.random(in: 45...105)
                        spawnSpark(x: bl.x, y: bl.y, vx: cos(ang) * spd, vy: sin(ang) * spd)
                    }
                }

                if bl.age >= bl.maxLife || bl.x < -70 || bl.x > w + 70 {
                    bl.isActive = false
                }
            }
            for m in motes {
                m.phase += dt * 2.2
                m.x += (currentWindX * 0.85 * m.speedScale) * CGFloat(dt)
                m.y -= (32.0 * m.speedScale) * CGFloat(dt)
                if m.x > w + 20 { m.x = -16 }
                if m.y < -12 { m.y = h + 12; m.x = CGFloat.random(in: 0...w) }
            }
        }

        // 6. Sparks & Rings
        for sp in sparks where sp.isActive {
            sp.age += dt
            sp.vy -= 260.0 * CGFloat(dt)
            sp.x += sp.vx * CGFloat(dt)
            sp.y += sp.vy * CGFloat(dt)
            if sp.age >= sp.maxLife { sp.isActive = false }
        }
        for rg in rings where rg.isActive {
            rg.age += dt
            if rg.age >= rg.maxLife { rg.isActive = false }
        }
    }

    // MARK: - 2x Retina Vector Artwork Cache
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

    static func cachedMistRibbonSprite(variant: Int) -> CGImage? {
        if mistRibbonCache.isEmpty {
            let sizes: [CGSize] = [
                CGSize(width: 340, height: 112),
                CGSize(width: 400, height: 124),
                CGSize(width: 460, height: 138)
            ]
            // Zero outlines, zero closed polygon cloud shapes: purely overlapping soft radial puffs fading to alpha 0.0 inside frame
            for idx in 0..<3 {
                let sz = sizes[idx]
                let img = makeBitmapCGImage(widthPt: sz.width, heightPt: sz.height, scale: 1.0) { ctx in
                    let w = sz.width, h = sz.height
                    let puffCount = 10 + idx * 2
                    for p in 0..<puffCount {
                        let t = CGFloat(p) / CGFloat(max(1, puffCount - 1))
                        let cx = w * (0.20 + t * 0.60) + CGFloat(sin(Double(p * 17 + idx * 13))) * (w * 0.05)
                        let tier = p % 3 // 0: deep base, 1: mid storm indigo, 2: faint moonlight upper haze
                        let cy: CGFloat
                        let color: NSColor
                        let rx: CGFloat
                        let ry: CGFloat
                        if tier == 0 {
                            cy = h * (0.34 + CGFloat(cos(Double(p * 7 + idx))) * 0.06)
                            color = NSColor(srgbRed: 0.043, green: 0.082, blue: 0.157, alpha: 0.66) // #0B1528
                            rx = w * 0.18
                            ry = h * 0.25
                        } else if tier == 1 {
                            cy = h * (0.50 + CGFloat(sin(Double(p * 11 + idx))) * 0.08)
                            color = (p % 2 == 0)
                                ? NSColor(srgbRed: 0.118, green: 0.227, blue: 0.373, alpha: 0.50) // #1E3A5F
                                : NSColor(srgbRed: 0.200, green: 0.306, blue: 0.482, alpha: 0.42) // #334E7B
                            rx = w * 0.17
                            ry = h * 0.24
                        } else {
                            cy = h * (0.64 + CGFloat(cos(Double(p * 19 + idx))) * 0.06)
                            color = NSColor(srgbRed: 0.576, green: 0.773, blue: 0.992, alpha: 0.17) // #93C5FD subtle moonlit haze
                            rx = w * 0.15
                            ry = h * 0.19
                        }

                        // Clamp ellipse radius strictly inside canvas bounds so alpha ALWAYS hits 0.0 before edge
                        let safeRx = max(12, min(rx, min(cx - 4, w - cx - 4)))
                        let safeRy = max(10, min(ry, min(cy - 4, h - cy - 4)))
                        if let rg = CGGradient(colorsSpace: nativeCS, colors: [
                            color.cgColor,
                            color.withAlphaComponent(color.alphaComponent * 0.42).cgColor,
                            NSColor.clear.cgColor
                        ] as CFArray, locations: [0.0, 0.48, 1.0]) {
                            ctx.saveGState()
                            ctx.translateBy(x: cx, y: cy)
                            ctx.scaleBy(x: 1.0, y: safeRy / safeRx)
                            ctx.drawRadialGradient(rg, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: safeRx, options: [])
                            ctx.restoreGState()
                        }
                    }
                }
                if let cg = img { mistRibbonCache.append(cg) }
            }
        }
        return mistRibbonCache.isEmpty ? nil : mistRibbonCache[variant % mistRibbonCache.count]
    }

    static func sheetGlowSprite(theme: StormTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if let hit = sheetGlowCache { return hit }
        let gCol = NSColor(hex: theme.colors.glowHex)
        let cCol = NSColor(hex: theme.colors.coreHex)
        sheetGlowCache = makeBitmapCGImage(widthPt: 340, heightPt: 170, scale: 1.0) { ctx in
            if let g = CGGradient(colorsSpace: nativeCS, colors: [
                cCol.withAlphaComponent(0.90).cgColor,
                gCol.withAlphaComponent(0.55).cgColor,
                NSColor.clear.cgColor
            ] as CFArray, locations: [0, 0.40, 1.0]) {
                ctx.saveGState()
                ctx.translateBy(x: 170, y: 85)
                ctx.scaleBy(x: 2.0, y: 1.0)
                ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 82, options: [])
                ctx.restoreGState()
            }
        }
        return sheetGlowCache
    }

    static func rainStreakSprite() -> CGImage? {
        if let hit = rainStreakCache { return hit }
        rainStreakCache = makeBitmapCGImage(widthPt: 6, heightPt: 48, scale: 1.0) { ctx in
            // Bottom tip (+y=0) brighter silver-cyan, top tail (+y=48) fades to clear
            if let g = CGGradient(colorsSpace: nativeCS, colors: [
                NSColor(srgbRed: 0.75, green: 0.90, blue: 1.0, alpha: 0.0).cgColor,
                NSColor(srgbRed: 0.78, green: 0.92, blue: 1.0, alpha: 0.65).cgColor,
                NSColor.white.withAlphaComponent(0.95).cgColor
            ] as CFArray, locations: [0.0, 0.75, 1.0]) {
                ctx.saveGState()
                ctx.clip(to: CGRect(x: 2.0, y: 1, width: 2.0, height: 46))
                ctx.drawLinearGradient(g, start: CGPoint(x: 3, y: 47), end: CGPoint(x: 3, y: 1), options: [])
                ctx.restoreGState()
            }
        }
        return rainStreakCache
    }

    static func ballCoreSprite(theme: StormTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if let hit = ballCoreCache { return hit }
        let gCol = NSColor(hex: theme.colors.glowHex)
        let cCol = NSColor(hex: theme.colors.coreHex)
        // 96x96px at 2x Retina (48x48pt logical), crisp 3-layer plasma core fading cleanly to 0.0
        ballCoreCache = makeBitmapCGImage(widthPt: 48, heightPt: 48, scale: 2.0) { ctx in
            let c = CGPoint(x: 24, y: 24)
            if let rg = CGGradient(colorsSpace: nativeCS, colors: [
                NSColor.white.cgColor,
                NSColor.white.withAlphaComponent(0.95).cgColor,
                cCol.withAlphaComponent(0.90).cgColor,
                gCol.withAlphaComponent(0.48).cgColor,
                NSColor.clear.cgColor
            ] as CFArray, locations: [0.0, 0.16, 0.30, 0.56, 1.0]) {
                ctx.drawRadialGradient(rg, startCenter: c, startRadius: 0, endCenter: c, endRadius: 23.0, options: [])
            }
        }
        return ballCoreCache
    }

    static func sparkSprite(theme: StormTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if let hit = sparkCache { return hit }
        let gCol = NSColor(hex: theme.colors.glowHex)
        sparkCache = makeBitmapCGImage(widthPt: 10, heightPt: 10, scale: 2.0) { ctx in
            if let rg = CGGradient(colorsSpace: nativeCS, colors: [
                NSColor.white.cgColor,
                gCol.withAlphaComponent(0.85).cgColor,
                NSColor.clear.cgColor
            ] as CFArray, locations: [0, 0.45, 1.0]) {
                ctx.drawRadialGradient(rg, startCenter: CGPoint(x: 5, y: 5), startRadius: 0, endCenter: CGPoint(x: 5, y: 5), endRadius: 4.8, options: [])
            }
        }
        return sparkCache
    }

    static func ringSprite(theme: StormTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if let hit = ringCache { return hit }
        let gCol = NSColor(hex: theme.colors.glowHex)
        ringCache = makeBitmapCGImage(widthPt: 52, heightPt: 52, scale: 2.0) { ctx in
            ctx.setStrokeColor(gCol.withAlphaComponent(0.85).cgColor)
            ctx.setLineWidth(1.6)
            ctx.strokeEllipse(in: CGRect(x: 4, y: 4, width: 44, height: 44))
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.65).cgColor)
            ctx.setLineWidth(0.9)
            ctx.strokeEllipse(in: CGRect(x: 8, y: 8, width: 36, height: 36))
        }
        return ringCache
    }

    static func moteSprite() -> CGImage? {
        if let hit = moteCache { return hit }
        moteCache = makeBitmapCGImage(widthPt: 12, heightPt: 12, scale: 1.0) { ctx in
            if let rg = CGGradient(colorsSpace: nativeCS, colors: [
                NSColor(srgbRed: 0.78, green: 0.92, blue: 1.0, alpha: 0.9).cgColor,
                NSColor.clear.cgColor
            ] as CFArray, locations: [0, 1]) {
                ctx.drawRadialGradient(rg, startCenter: CGPoint(x: 6, y: 6), startRadius: 0, endCenter: CGPoint(x: 6, y: 6), endRadius: 5.5, options: [])
            }
        }
        return moteCache
    }
}

// MARK: - StormView (Hybrid CAShapeLayer Lightning + CALayer Sprite Pooling)
final class StormView: NSView {
    let engine: StormEngine

    private struct LightningLayerSlot {
        let trunkGlow: CAShapeLayer
        let trunkCore: CAShapeLayer
        let branchGlow: CAShapeLayer
        let branchCore: CAShapeLayer
        var appliedVersion: Int = -1
    }

    private struct BallLightningLayerSlot {
        let coreLayer: CALayer
        let arcGlowLayer: CAShapeLayer
        let arcCoreLayer: CAShapeLayer
        var appliedArcVersion: Int = -1
    }

    private var sheetFlashLayers: [CALayer] = []
    private var topCloudLayers: [CALayer] = []
    private var bottomCloudLayers: [CALayer] = []
    private var moteLayers: [CALayer] = []
    private var rainLayers: [CALayer] = []
    private var lightningLayerSlots: [LightningLayerSlot] = []
    private var ballLayerSlots: [BallLightningLayerSlot] = []
    private var sparkLayers: [CALayer] = []
    private var ringLayers: [CALayer] = []

    init(frame: NSRect, engine: StormEngine) {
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
        syncStormLayers()
    }

    private func ensurePool(_ layers: inout [CALayer], count: Int, root: CALayer, zPos: CGFloat) {
        while layers.count < count {
            let l = CALayer()
            l.zPosition = zPos
            root.addSublayer(l)
            layers.append(l)
        }
    }

    private func ensureLightningSlots(count: Int, root: CALayer) {
        while lightningLayerSlots.count < count {
            let tg = CAShapeLayer(); tg.fillColor = nil; tg.lineWidth = 7.2; tg.lineCap = .round; tg.lineJoin = .round; tg.zPosition = 14
            let bg = CAShapeLayer(); bg.fillColor = nil; bg.lineWidth = 4.0; bg.lineCap = .round; bg.lineJoin = .round; bg.zPosition = 14
            let tc = CAShapeLayer(); tc.fillColor = nil; tc.lineWidth = 2.2; tc.lineCap = .round; tc.lineJoin = .round; tc.zPosition = 15
            let bc = CAShapeLayer(); bc.fillColor = nil; bc.lineWidth = 1.3; bc.lineCap = .round; bc.lineJoin = .round; bc.zPosition = 15
            root.addSublayer(tg); root.addSublayer(bg); root.addSublayer(tc); root.addSublayer(bc)
            lightningLayerSlots.append(LightningLayerSlot(trunkGlow: tg, trunkCore: tc, branchGlow: bg, branchCore: bc))
        }
    }

    private func ensureBallLightningSlots(count: Int, root: CALayer) {
        while ballLayerSlots.count < count {
            let core = CALayer()
            core.zPosition = 18
            let arcGlow = CAShapeLayer()
            arcGlow.fillColor = nil; arcGlow.lineWidth = 3.5; arcGlow.lineCap = .round; arcGlow.lineJoin = .round; arcGlow.zPosition = 19
            let arcCore = CAShapeLayer()
            arcCore.fillColor = nil; arcCore.lineWidth = 1.2; arcCore.lineCap = .round; arcCore.lineJoin = .round; arcCore.zPosition = 20
            root.addSublayer(core)
            root.addSublayer(arcGlow)
            root.addSublayer(arcCore)
            ballLayerSlots.append(BallLightningLayerSlot(coreLayer: core, arcGlowLayer: arcGlow, arcCoreLayer: arcCore))
        }
    }

    func syncStormLayers() {
        guard let root = self.layer else { return }
        let theme = engine.config.theme
        let themeColors = theme.colors
        let glowCG = NSColor(hex: themeColors.glowHex).cgColor
        let coreCG = NSColor(hex: themeColors.coreHex).cgColor

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // 1. Sheet Lightning Glows (illuminating nen.png clouds, zPos 3)
        let flashes = engine.sheetFlashes
        ensurePool(&sheetFlashLayers, count: flashes.count, root: root, zPos: 3)
        let glowImg = StormEngine.sheetGlowSprite(theme: theme)
        for i in 0..<sheetFlashLayers.count {
            let l = sheetFlashLayers[i]
            if engine.config.enableLightning && i < flashes.count && flashes[i].isActive {
                let sh = flashes[i]
                l.isHidden = false
                l.contents = glowImg
                l.bounds = CGRect(x: 0, y: 0, width: 340 * sh.scale, height: 170 * sh.scale)
                l.position = CGPoint(x: sh.x, y: sh.y)
                l.opacity = sh.flashOpacity()
            } else {
                l.isHidden = true
            }
        }

        // 2. Soft Drifting Storm Mist & Cloud Haze (Zero outlines, Upper zPos 5, Bottom Sea zPos 10)
        let topClouds = engine.clouds.filter { $0.isTopTier }
        let botClouds = engine.clouds.filter { !$0.isTopTier }
        ensurePool(&topCloudLayers, count: topClouds.count, root: root, zPos: 5)
        ensurePool(&bottomCloudLayers, count: botClouds.count, root: root, zPos: 10)

        for i in 0..<topCloudLayers.count {
            let l = topCloudLayers[i]
            if engine.config.enableClouds && i < topClouds.count, let img = StormEngine.cachedMistRibbonSprite(variant: topClouds[i].variant) {
                let c = topClouds[i]
                l.isHidden = false
                l.contents = img
                l.bounds = CGRect(x: 0, y: 0, width: CGFloat(img.width) * c.depth, height: CGFloat(img.height) * c.depth)
                l.position = CGPoint(x: c.x, y: c.y)
                l.opacity = c.baseOpacity
            } else {
                l.isHidden = true
            }
        }
        for i in 0..<bottomCloudLayers.count {
            let l = bottomCloudLayers[i]
            if engine.config.enableClouds && i < botClouds.count, let img = StormEngine.cachedMistRibbonSprite(variant: botClouds[i].variant) {
                let c = botClouds[i]
                l.isHidden = false
                l.contents = img
                l.bounds = CGRect(x: 0, y: 0, width: CGFloat(img.width) * c.depth, height: CGFloat(img.height) * c.depth)
                l.position = CGPoint(x: c.x, y: c.y)
                l.opacity = c.baseOpacity
            } else {
                l.isHidden = true
            }
        }

        // 3. Static Mist Motes
        let motes = engine.motes
        ensurePool(&moteLayers, count: motes.count, root: root, zPos: 6)
        let mImg = StormEngine.moteSprite()
        for i in 0..<moteLayers.count {
            let l = moteLayers[i]
            if engine.config.enableBallLightning && i < motes.count {
                let m = motes[i]
                l.isHidden = false
                l.contents = mImg
                l.bounds = CGRect(x: 0, y: 0, width: m.size, height: m.size)
                l.position = CGPoint(x: m.x, y: m.y)
                l.opacity = Float(0.18 + 0.14 * sin(m.phase))
            } else {
                l.isHidden = true
            }
        }

        // 4. Slanted Raindrops
        let drops = engine.rainDrops
        ensurePool(&rainLayers, count: drops.count, root: root, zPos: 8)
        let rImg = StormEngine.rainStreakSprite()
        for i in 0..<rainLayers.count {
            let l = rainLayers[i]
            if engine.config.enableRain && i < drops.count {
                let d = drops[i]
                l.isHidden = false
                l.contents = rImg
                l.bounds = d.isNearLayer ? CGRect(x: 0, y: 0, width: 3.6, height: 34) : CGRect(x: 0, y: 0, width: 2.4, height: 22)
                l.position = CGPoint(x: d.x, y: d.y)
                l.transform = CATransform3DMakeRotation(d.angle, 0, 0, 1)
                l.opacity = d.baseOpacity
            } else {
                l.isHidden = true
            }
        }

        // 5. Branching Lightning Bolts (CAShapeLayer Pool -> 0 MB Bitmap RAM!)
        let slots = engine.lightningSlots
        ensureLightningSlots(count: slots.count, root: root)
        for i in 0..<lightningLayerSlots.count {
            var sl = lightningLayerSlots[i]
            if engine.config.enableLightning && i < slots.count && slots[i].isActive {
                let model = slots[i]
                let alpha = model.flickerOpacity()
                if sl.appliedVersion != model.pathVersion {
                    sl.appliedVersion = model.pathVersion
                    sl.trunkGlow.path = model.trunkPath
                    sl.trunkCore.path = model.trunkPath
                    sl.branchGlow.path = model.branchPath
                    sl.branchCore.path = model.branchPath
                    lightningLayerSlots[i] = sl
                }
                sl.trunkGlow.strokeColor = glowCG
                sl.branchGlow.strokeColor = glowCG
                sl.trunkCore.strokeColor = NSColor.white.cgColor
                sl.branchCore.strokeColor = coreCG

                sl.trunkGlow.isHidden = false; sl.trunkCore.isHidden = false
                sl.branchGlow.isHidden = false; sl.branchCore.isHidden = false

                sl.trunkGlow.opacity = 0.48 * alpha
                sl.trunkCore.opacity = alpha
                sl.branchGlow.opacity = 0.36 * alpha
                sl.branchCore.opacity = 0.88 * alpha
            } else {
                sl.trunkGlow.isHidden = true; sl.trunkCore.isHidden = true
                sl.branchGlow.isHidden = true; sl.branchCore.isHidden = true
            }
        }

        // 6. Dynamic Branching Ball Lightning (Plasma Core + 2 Real-Time CAShapeLayer Arcs)
        let balls = engine.ballLightnings
        ensureBallLightningSlots(count: balls.count, root: root)
        let coreImg = StormEngine.ballCoreSprite(theme: theme)
        for i in 0..<ballLayerSlots.count {
            var sl = ballLayerSlots[i]
            if engine.config.enableBallLightning && i < balls.count && balls[i].isActive {
                let bl = balls[i]
                let remaining = max(0.0, bl.maxLife - bl.age)
                let fadeIn = min(1.0, bl.age / 0.45)
                let collapseRatio = remaining < 0.35 ? max(0.15, remaining / 0.35) : 1.0
                let fadeOut = remaining < 0.35 ? max(0.0, remaining / 0.35) : 1.0
                let combinedAlpha = Float(fadeIn * fadeOut) * bl.opacityJitter
                let coreScale = bl.scaleJitter * CGFloat(collapseRatio)

                sl.coreLayer.isHidden = false
                sl.coreLayer.contents = coreImg
                sl.coreLayer.bounds = CGRect(x: 0, y: 0, width: 52, height: 52)
                sl.coreLayer.position = CGPoint(x: bl.x, y: bl.y)
                sl.coreLayer.transform = CATransform3DMakeScale(coreScale, coreScale, 1)
                sl.coreLayer.opacity = combinedAlpha

                if sl.appliedArcVersion != bl.arcVersion {
                    sl.appliedArcVersion = bl.arcVersion
                    sl.arcGlowLayer.path = bl.arcPath
                    sl.arcCoreLayer.path = bl.arcPath
                    ballLayerSlots[i] = sl
                }
                sl.arcGlowLayer.isHidden = false
                sl.arcCoreLayer.isHidden = false
                sl.arcGlowLayer.position = CGPoint(x: bl.x, y: bl.y)
                sl.arcCoreLayer.position = CGPoint(x: bl.x, y: bl.y)
                sl.arcGlowLayer.strokeColor = glowCG
                sl.arcCoreLayer.strokeColor = NSColor.white.cgColor
                sl.arcGlowLayer.opacity = Float(0.55 * fadeIn * fadeOut)
                sl.arcCoreLayer.opacity = Float(0.95 * fadeIn * fadeOut)
            } else {
                sl.coreLayer.isHidden = true
                sl.arcGlowLayer.isHidden = true
                sl.arcCoreLayer.isHidden = true
            }
        }

        // 7. Electric Sparks & Ground Static Rings
        let sparks = engine.sparks
        ensurePool(&sparkLayers, count: sparks.count, root: root, zPos: 20)
        let spImg = StormEngine.sparkSprite(theme: theme)
        for i in 0..<sparkLayers.count {
            let l = sparkLayers[i]
            if i < sparks.count && sparks[i].isActive {
                let sp = sparks[i]
                let prog = sp.age / max(0.01, sp.maxLife)
                l.isHidden = false
                l.contents = spImg
                l.bounds = CGRect(x: 0, y: 0, width: 8, height: 8)
                l.position = CGPoint(x: sp.x, y: sp.y)
                l.opacity = Float(max(0, 1.0 - prog))
            } else {
                l.isHidden = true
            }
        }

        let rings = engine.rings
        ensurePool(&ringLayers, count: rings.count, root: root, zPos: 19)
        let rgImg = StormEngine.ringSprite(theme: theme)
        for i in 0..<ringLayers.count {
            let l = ringLayers[i]
            if i < rings.count && rings[i].isActive {
                let rg = rings[i]
                let prog = rg.age / max(0.01, rg.maxLife)
                let sc = CGFloat(0.28 + prog * 0.72)
                l.isHidden = false
                l.contents = rgImg
                l.bounds = CGRect(x: 0, y: 0, width: 52, height: 52)
                l.position = CGPoint(x: rg.x, y: rg.y)
                l.transform = CATransform3DMakeScale(sc, sc, 1)
                l.opacity = Float(max(0, 1.0 - prog))
            } else {
                l.isHidden = true
            }
        }

        CATransaction.commit()
    }
}

// MARK: - Minimalist Menu Bar Vector Icon (Storm Cloud & Lightning Bolt)
func makeMenuBarStormIcon() -> NSImage {
    let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setStrokeColor(NSColor.black.cgColor)
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.setLineWidth(1.45)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Minimalist cloud outline
        let cloud = CGMutablePath()
        cloud.move(to: CGPoint(x: 4.5, y: 7.5))
        cloud.addCurve(to: CGPoint(x: 4.2, y: 12.0), control1: CGPoint(x: 2.0, y: 7.6), control2: CGPoint(x: 1.8, y: 11.4))
        cloud.addCurve(to: CGPoint(x: 9.2, y: 14.8), control1: CGPoint(x: 4.8, y: 14.4), control2: CGPoint(x: 7.4, y: 15.2))
        cloud.addCurve(to: CGPoint(x: 14.0, y: 12.0), control1: CGPoint(x: 11.4, y: 15.2), control2: CGPoint(x: 13.8, y: 13.8))
        cloud.addCurve(to: CGPoint(x: 13.4, y: 7.5), control1: CGPoint(x: 16.0, y: 11.6), control2: CGPoint(x: 16.0, y: 7.6))
        cloud.addLine(to: CGPoint(x: 11.2, y: 7.5))
        ctx.addPath(cloud)
        ctx.strokePath()

        // Crisp lightning bolt extending downward from cloud center
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 9.6, y: 10.6))
        ctx.addLine(to: CGPoint(x: 7.2, y: 6.4))
        ctx.addLine(to: CGPoint(x: 9.8, y: 6.4))
        ctx.addLine(to: CGPoint(x: 8.2, y: 2.2))
        ctx.strokePath()
        return true
    }
    img.isTemplate = true
    return img
}

// MARK: - Flipped Helper View
final class FlippedView: NSView {
    override var isFlipped: Bool { return true }
}

// MARK: - Storm Control Panel ("Trạm Dự Báo Bão", 424 x 548pt, Bilingual VI/EN)
final class StormControlController: NSWindowController {
    private var config: StormConfig
    private var onConfigChanged: (StormConfig, Bool) -> Void
    private var onStrikeNow: () -> Void
    private var onTriggerGust: () -> Void
    private var getActiveStats: () -> (rain: Int, clouds: Int, windKmH: Int)

    private var titleLabel: NSTextField!
    private var langSegment: NSSegmentedControl!
    private var enabledCheck: NSButton!

    private var climateHeader: NSTextField!
    private var intensityLabel: NSTextField!
    private var intensitySegment: NSSegmentedControl!
    private var themeLabel: NSTextField!
    private var themePopup: NSPopUpButton!

    private var displayHeader: NSTextField!
    private var layerLabel: NSTextField!
    private var layerPopup: NSPopUpButton!
    private var areaLabel: NSTextField!
    private var areaPopup: NSPopUpButton!
    private var clickLabel: NSTextField!
    private var clickPopup: NSPopUpButton!

    private var modulesHeader: NSTextField!
    private var lightningCheck: NSButton!
    private var cloudsCheck: NSButton!
    private var rainCheck: NSButton!
    private var ballCheck: NSButton!
    private var mouseCheck: NSButton!

    private var strikeBtn: NSButton!
    private var gustBtn: NSButton!
    private var resetBtn: NSButton!
    private var footerLabel: NSTextField!

    init(config: StormConfig,
         onConfigChanged: @escaping (StormConfig, Bool) -> Void,
         onStrikeNow: @escaping () -> Void,
         onTriggerGust: @escaping () -> Void,
         getActiveStats: @escaping () -> (rain: Int, clouds: Int, windKmH: Int)) {
        self.config = config
        self.onConfigChanged = onConfigChanged
        self.onStrikeNow = onStrikeNow
        self.onTriggerGust = onTriggerGust
        self.getActiveStats = getActiveStats

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 428, height: 548),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacStorm"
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
        let fullW: CGFloat = 396

        // Header
        titleLabel = makeLabel("MacStorm", size: 15, bold: true)
        titleLabel.frame = NSRect(x: pad, y: 14, width: 236, height: 24)
        root.addSubview(titleLabel)

        langSegment = NSSegmentedControl(labels: ["Tiếng Việt", "English"], trackingMode: .selectOne, target: self, action: #selector(languageChanged))
        langSegment.frame = NSRect(x: 258, y: 13, width: 154, height: 26)
        root.addSubview(langSegment)

        let div1 = NSBox(frame: NSRect(x: pad, y: 46, width: fullW, height: 1))
        div1.boxType = .separator
        root.addSubview(div1)

        var y: CGFloat = 55
        enabledCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        enabledCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(enabledCheck)
        y += 26

        // Section 1: Climate & Palette
        climateHeader = makeLabel("", size: 12.5, bold: true)
        climateHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(climateHeader)
        y += 23

        let col1W: CGFloat = 122
        let col2X: CGFloat = 142
        let col2W: CGFloat = 270

        intensityLabel = makeLabel("", size: 12)
        intensityLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(intensityLabel)
        intensitySegment = NSSegmentedControl(labels: ["", "", ""], trackingMode: .selectOne, target: self, action: #selector(controlChanged))
        intensitySegment.frame = NSRect(x: col2X, y: y, width: col2W, height: 24)
        root.addSubview(intensitySegment)
        y += 29

        themeLabel = makeLabel("", size: 12)
        themeLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(themeLabel)
        themePopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        themePopup.target = self; themePopup.action = #selector(controlChanged)
        root.addSubview(themePopup)
        y += 32

        let div2 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div2.boxType = .separator
        root.addSubview(div2)
        y += 10

        // Section 2: Display & Interaction
        displayHeader = makeLabel("", size: 12.5, bold: true)
        displayHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(displayHeader)
        y += 23

        layerLabel = makeLabel("", size: 12)
        layerLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(layerLabel)
        layerPopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        layerPopup.target = self; layerPopup.action = #selector(controlChanged)
        root.addSubview(layerPopup)
        y += 27

        areaLabel = makeLabel("", size: 12)
        areaLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(areaLabel)
        areaPopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        areaPopup.target = self; areaPopup.action = #selector(controlChanged)
        root.addSubview(areaPopup)
        y += 27

        clickLabel = makeLabel("", size: 12)
        clickLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(clickLabel)
        clickPopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        clickPopup.target = self; clickPopup.action = #selector(controlChanged)
        root.addSubview(clickPopup)
        y += 31

        let div3 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div3.boxType = .separator
        root.addSubview(div3)
        y += 10

        // Section 3: Storm Modules (5 Checkboxes)
        modulesHeader = makeLabel("", size: 12.5, bold: true)
        modulesHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(modulesHeader)
        y += 22

        let checkH: CGFloat = 19
        let stepY: CGFloat = 22

        lightningCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        lightningCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(lightningCheck); y += stepY

        cloudsCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        cloudsCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(cloudsCheck); y += stepY

        rainCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        rainCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(rainCheck); y += stepY

        ballCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        ballCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(ballCheck); y += stepY

        mouseCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        mouseCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(mouseCheck); y += 27

        let div4 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div4.boxType = .separator
        root.addSubview(div4)
        y += 11

        // Footer buttons
        strikeBtn = NSButton(title: "", target: self, action: #selector(strikeTapped))
        strikeBtn.bezelStyle = .rounded
        strikeBtn.frame = NSRect(x: pad, y: y, width: 132, height: 26)
        root.addSubview(strikeBtn)

        gustBtn = NSButton(title: "", target: self, action: #selector(gustTapped))
        gustBtn.bezelStyle = .rounded
        gustBtn.frame = NSRect(x: pad + 138, y: y, width: 160, height: 26)
        root.addSubview(gustBtn)

        resetBtn = NSButton(title: "", target: self, action: #selector(resetTapped))
        resetBtn.bezelStyle = .rounded
        resetBtn.frame = NSRect(x: pad + 304, y: y, width: 92, height: 26)
        root.addSubview(resetBtn)
        y += 33

        footerLabel = makeLabel("", size: 11, color: .secondaryLabelColor)
        footerLabel.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(footerLabel)
    }

    func updateStats() {
        let l = L10n(lang: config.language)
        let st = getActiveStats()
        footerLabel.stringValue = l.t(
            "Mưa: \(st.rain) hạt • Sương mây: \(st.clouds) dải • Gió: \(st.windKmH) km/h • Tự động lưu",
            "Rain: \(st.rain) drops • Mist: \(st.clouds) bands • Wind: \(st.windKmH) km/h • Auto-saved"
        )
    }

    func refreshUI() {
        let l = L10n(lang: config.language)
        window?.title = l.t("MacStorm — Trạm Dự Báo Bão", "MacStorm — Storm Control Station")
        titleLabel.stringValue = l.t("MacStorm — Đêm Bão Sét", "MacStorm — Midnight Storm")
        langSegment.selectedSegment = (config.language == .vi) ? 0 : 1
        enabledCheck.title = l.t("Bật Bão Đêm ngoài màn hình", "Enable Desktop Midnight Storm")
        enabledCheck.state = config.enabled ? .on : .off

        climateHeader.stringValue = l.t("Khí Hậu & Bảng Màu", "Climate & Lightning Palette")
        intensityLabel.stringValue = l.t("Cường độ bão:", "Storm level:")
        intensitySegment.setLabel(l.t("Mưa Phùn", "Drizzle"), forSegment: 0)
        intensitySegment.setLabel(l.t("Bão Đêm", "Storm"), forSegment: 1)
        intensitySegment.setLabel(l.t("Giông Dữ", "Tempest"), forSegment: 2)
        switch config.intensity {
        case .drizzle: intensitySegment.selectedSegment = 0
        case .storm: intensitySegment.selectedSegment = 1
        case .tempest: intensitySegment.selectedSegment = 2
        }

        themeLabel.stringValue = l.t("Tông màu sét:", "Bolt palette:")
        themePopup.removeAllItems()
        themePopup.addItems(withTitles: [
            l.t("Lam Điện Kinh Điển", "Classic Electric Blue"),
            l.t("Tím Sét Ngân Hà", "Galaxy Violet"),
            l.t("Lục Lam Siêu Bão", "Supercell Teal"),
            l.t("Vàng Đồng Bão Đêm", "Amber Night Storm")
        ])
        switch config.theme {
        case .classicBlue: themePopup.selectItem(at: 0)
        case .galaxyViolet: themePopup.selectItem(at: 1)
        case .supercellTeal: themePopup.selectItem(at: 2)
        case .amberStorm: themePopup.selectItem(at: 3)
        }

        displayHeader.stringValue = l.t("Hiển Thị & Tương Tác", "Display & Interaction")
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
            l.t("Gọi Sét đánh xuống", "Call Lightning Strike"),
            l.t("Thả Cầu Sét", "Release Ball Lightning"),
            l.t("Chỉ quan sát (Tắt)", "Observe only (Off)")
        ])
        switch config.clickAction {
        case .callLightning: clickPopup.selectItem(at: 0)
        case .spawnBallLightning: clickPopup.selectItem(at: 1)
        case .none: clickPopup.selectItem(at: 2)
        }

        modulesHeader.stringValue = l.t("Các Mô-đun Bão Đêm", "Storm Modules")
        lightningCheck.title = l.t("Tia sét phân nhánh & Chớp hắt trong mây", "Branching lightning & in-cloud sheet flashes")
        lightningCheck.state = config.enableLightning ? .on : .off

        cloudsCheck.title = l.t("Sương bão & Khói mây trôi đa tầng", "Drifting Storm Mist & Cloud Haze")
        cloudsCheck.state = config.enableClouds ? .on : .off

        rainCheck.title = l.t("Mưa rào xiên theo từng đợt gió giật", "Slanted rain driven by dynamic wind gusts")
        rainCheck.state = config.enableRain ? .on : .off

        ballCheck.title = l.t("Cầu sét trôi & Tia tĩnh điện", "Floating ball lightning & static sparks")
        ballCheck.state = config.enableBallLightning ? .on : .off

        mouseCheck.title = l.t("Vùng rẽ mưa & Tĩnh điện quanh con trỏ chuột", "Mouse umbrella rain-deflect & static sparks")
        mouseCheck.state = config.enableMouseDeflect ? .on : .off

        strikeBtn.title = l.t("Gọi Sét Ngay", "Strike Bolt")
        gustBtn.title = l.t("Nổi Đợt Gió Giật", "Trigger Wind Gust")
        resetBtn.title = l.t("Mặc định", "Defaults")

        updateStats()
    }

    func updateExternalConfig(_ newCfg: StormConfig) {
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
        switch intensitySegment.selectedSegment {
        case 0: config.intensity = .drizzle
        case 2: config.intensity = .tempest
        default: config.intensity = .storm
        }
        switch themePopup.indexOfSelectedItem {
        case 1: config.theme = .galaxyViolet
        case 2: config.theme = .supercellTeal
        case 3: config.theme = .amberStorm
        default: config.theme = .classicBlue
        }

        config.windowLayerMode = (layerPopup.indexOfSelectedItem == 1) ? .floating : .desktop
        config.areaMode = (areaPopup.indexOfSelectedItem == 1) ? .dockStrip : .fullScreen
        switch clickPopup.indexOfSelectedItem {
        case 1: config.clickAction = .spawnBallLightning
        case 2: config.clickAction = .none
        default: config.clickAction = .callLightning
        }

        config.enableLightning = (lightningCheck.state == .on)
        config.enableClouds = (cloudsCheck.state == .on)
        config.enableRain = (rainCheck.state == .on)
        config.enableBallLightning = (ballCheck.state == .on)
        config.enableMouseDeflect = (mouseCheck.state == .on)

        config.save()
        let windowNeedsRebuild = (oldLayer != config.windowLayerMode) || (oldArea != config.areaMode)
        onConfigChanged(config, windowNeedsRebuild)
        updateStats()
    }

    @objc private func strikeTapped() { onStrikeNow() }
    @objc private func gustTapped() { onTriggerGust() }

    @objc private func resetTapped() {
        let lang = config.language
        var def = StormConfig.defaultConfig()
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
    private var stormWindow: NSWindow!
    private var stormView: StormView!
    private var engine: StormEngine!
    private var config: StormConfig = StormConfig.load()
    private var controlPanel: StormControlController?

    private var timer: Timer?
    private var currentInterval: TimeInterval = 1.0 / 22.0
    private var lastTickTime: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()
    private var isScreenAsleep: Bool = false
    private var statsTick: Int = 0
    private var clickMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let screenRect = computeWindowFrame()
        engine = StormEngine(bounds: NSRect(origin: .zero, size: screenRect.size), config: config)
        buildStormWindow(rect: screenRect)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = makeMenuBarStormIcon()
            btn.imagePosition = .imageOnly
            btn.toolTip = "MacStorm"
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

    private func buildStormWindow(rect: NSRect) {
        if stormWindow != nil {
            stormWindow.orderOut(nil)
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

        stormView = StormView(frame: NSRect(origin: .zero, size: rect.size), engine: engine)
        stormView.autoresizingMask = [.width, .height]
        win.contentView = stormView
        if config.enabled {
            win.orderFront(nil)
        }
        stormWindow = win
        stormView.syncStormLayers()
    }

    private func desiredFPS() -> Double {
        if !config.enabled || isScreenAsleep { return 0 }
        let hasHighMotion = engine.lightningSlots.contains(where: { $0.isActive })
            || engine.sheetFlashes.contains(where: { $0.isActive })
            || engine.sparks.contains(where: { $0.isActive })
            || engine.rings.contains(where: { $0.isActive })
            || engine.gustActiveTimer > 0
        if hasHighMotion {
            return 30.0
        }
        if config.intensity == .drizzle {
            return 14.0
        }
        return 22.0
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
        if let f = stormWindow?.frame, f.contains(screenPt) {
            localPt = NSPoint(x: screenPt.x - f.origin.x, y: screenPt.y - f.origin.y)
        } else {
            localPt = nil
        }

        engine.step(dt: dt, mouseLocal: localPt)
        stormView.syncStormLayers()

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
            guard let win = self.stormWindow, let view = self.stormView, win.frame.contains(screenPt) else { return }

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
        engine.rebuildCloudsAndMotes()
        stormWindow.setFrame(newRect, display: true)
        stormView.syncStormLayers()
    }

    private func rebuildMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()

        let openItem = NSMenuItem(title: l.t("Mở Trạm Điều Khiển Bão...", "Open Storm Control Station..."), action: #selector(menuOpenPanel), keyEquivalent: ",")
        openItem.target = self
        menu.addItem(openItem)

        let strikeItem = NSMenuItem(title: l.t("Gọi Sét Ngay", "Strike Lightning Now"), action: #selector(menuStrikeNow), keyEquivalent: "s")
        strikeItem.target = self
        menu.addItem(strikeItem)

        let gustItem = NSMenuItem(title: l.t("Nổi Đợt Gió Giật", "Trigger Wind Gust"), action: #selector(menuTriggerGust), keyEquivalent: "g")
        gustItem.target = self
        menu.addItem(gustItem)

        menu.addItem(NSMenuItem.separator())

        let toggleTitle = config.enabled
            ? l.t("Tạm ẩn Bão Đêm", "Pause Night Storm")
            : l.t("Hiện lại Bão Đêm", "Resume Night Storm")
        let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(menuToggleEnabled), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let quitItem = NSMenuItem(title: l.t("Thoát MacStorm", "Quit MacStorm"), action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func menuOpenPanel() {
        if controlPanel == nil {
            controlPanel = StormControlController(
                config: config,
                onConfigChanged: { [weak self] updated, rebuildWin in
                    self?.applyUpdatedConfig(updated, rebuildWindow: rebuildWin)
                },
                onStrikeNow: { [weak self] in
                    self?.menuStrikeNow()
                },
                onTriggerGust: { [weak self] in
                    self?.menuTriggerGust()
                },
                getActiveStats: { [weak self] in
                    guard let self = self else { return (0, 0, 0) }
                    return (
                        self.config.enableRain ? self.engine.rainDrops.count : 0,
                        self.config.enableClouds ? self.engine.clouds.count : 0,
                        Int(round(self.engine.currentWindX * 0.42))
                    )
                }
            )
        }
        controlPanel?.updateExternalConfig(config)
        controlPanel?.showWindow(nil)
        controlPanel?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func menuStrikeNow() {
        engine.strikeLightning()
        resetLoop(fps: desiredFPS())
    }

    @objc private func menuTriggerGust() {
        engine.triggerGust()
        resetLoop(fps: desiredFPS())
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

    private func applyUpdatedConfig(_ newCfg: StormConfig, rebuildWindow: Bool) {
        self.config = newCfg
        engine.config = newCfg
        engine.syncRainPopulation()

        if rebuildWindow {
            let newRect = computeWindowFrame()
            engine.bounds = NSRect(origin: .zero, size: newRect.size)
            engine.rebuildCloudsAndMotes()
            buildStormWindow(rect: newRect)
        } else {
            if newCfg.enabled {
                stormWindow.orderFront(nil)
            } else {
                stormWindow.orderOut(nil)
            }
            stormView.syncStormLayers()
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
