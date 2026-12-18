import Cocoa
import Foundation

// MARK: - Color Hex Helpers
extension NSColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: CGFloat
        if cleaned.count == 6 {
            r = CGFloat((int >> 16) & 0xFF) / 255.0
            g = CGFloat((int >> 8) & 0xFF) / 255.0
            b = CGFloat(int & 0xFF) / 255.0
        } else {
            r = 0.22; g = 0.74; b = 0.97
        }
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }

    var hexString: String {
        guard let rgb = self.usingColorSpace(.sRGB) else { return "#38BDF8" }
        let r = Int(round(rgb.redComponent * 255.0))
        let g = Int(round(rgb.greenComponent * 255.0))
        let b = Int(round(rgb.blueComponent * 255.0))
        return String(format: "#%02X%02X%02X", r, g, b)
    }

    func blended(with other: NSColor, fraction: CGFloat) -> NSColor {
        let f = min(1.0, max(0.0, fraction))
        let c1 = self.usingColorSpace(.sRGB) ?? self
        let c2 = other.usingColorSpace(.sRGB) ?? other
        let r = c1.redComponent + (c2.redComponent - c1.redComponent) * f
        let g = c1.greenComponent + (c2.greenComponent - c1.greenComponent) * f
        let b = c1.blueComponent + (c2.blueComponent - c1.blueComponent) * f
        let a = c1.alphaComponent + (c2.alphaComponent - c1.alphaComponent) * f
        return NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    }

    func lighter(by amount: CGFloat = 0.34) -> NSColor {
        return blended(with: .white, fraction: amount)
    }

    func darker(by amount: CGFloat = 0.30) -> NSColor {
        return blended(with: .black, fraction: amount)
    }

    func shiftedHue(byDegrees deg: CGFloat) -> NSColor {
        guard let hsb = self.usingColorSpace(.sRGB) else { return self }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        hsb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        let shifted = (h + deg / 360.0).truncatingRemainder(dividingBy: 1.0)
        let normH = shifted < 0 ? shifted + 1.0 : shifted
        return NSColor(hue: normH, saturation: max(0.45, s), brightness: max(0.70, b), alpha: a)
    }
}

// MARK: - Space Configuration Models
enum AppLanguage: String, Codable {
    case vi
    case en
}

enum WindowLayerMode: String, Codable {
    case desktop
    case floating
}

enum SpaceAreaMode: String, Codable {
    case fullScreen
    case dockStrip
}

enum DesktopClickAction: String, Codable {
    case smartSpaceAction
    case launchComet
    case none
}

enum SpacePace: String, Codable {
    case calm
    case balanced
    case lively

    var spawnMultiplier: Double {
        switch self {
        case .calm: return 1.65
        case .balanced: return 1.0
        case .lively: return 0.58
        }
    }

    var maxAsteroids: Int {
        switch self {
        case .calm: return 3
        case .balanced: return 5
        case .lively: return 8
        }
    }

    var maxOrbitalCraft: Int {
        switch self {
        case .calm: return 3
        case .balanced: return 5
        case .lively: return 7
        }
    }
}

enum FleetPalettePreset: String, Codable {
    case cyanSciFi
    case orbitalGold
    case nebulaViolet
    case custom
}

struct SpaceConfig: Codable {
    var language: AppLanguage
    var enabled: Bool
    var windowLayerMode: WindowLayerMode
    var spaceAreaMode: SpaceAreaMode
    var clickAction: DesktopClickAction
    var pace: SpacePace
    var fleetPalette: FleetPalettePreset
    var customPrimaryHex: String

    // 6 Toggle Checkboxes
    var enableFleetTransit: Bool
    var enableOrbitalTraffic: Bool
    var enableMiningOps: Bool
    var enableSkirmish: Bool
    var enableAmbientSpace: Bool
    var enableMouseParallax: Bool

    enum CodingKeys: String, CodingKey {
        case language, enabled, windowLayerMode, spaceAreaMode, clickAction
        case pace, fleetPalette, customPrimaryHex
        case enableFleetTransit, enableOrbitalTraffic, enableMiningOps
        case enableSkirmish, enableAmbientSpace, enableMouseParallax
    }

    init(language: AppLanguage,
         enabled: Bool,
         windowLayerMode: WindowLayerMode,
         spaceAreaMode: SpaceAreaMode,
         clickAction: DesktopClickAction,
         pace: SpacePace,
         fleetPalette: FleetPalettePreset,
         customPrimaryHex: String,
         enableFleetTransit: Bool,
         enableOrbitalTraffic: Bool,
         enableMiningOps: Bool,
         enableSkirmish: Bool,
         enableAmbientSpace: Bool,
         enableMouseParallax: Bool) {
        self.language = language
        self.enabled = enabled
        self.windowLayerMode = windowLayerMode
        self.spaceAreaMode = spaceAreaMode
        self.clickAction = clickAction
        self.pace = pace
        self.fleetPalette = fleetPalette
        self.customPrimaryHex = customPrimaryHex
        self.enableFleetTransit = enableFleetTransit
        self.enableOrbitalTraffic = enableOrbitalTraffic
        self.enableMiningOps = enableMiningOps
        self.enableSkirmish = enableSkirmish
        self.enableAmbientSpace = enableAmbientSpace
        self.enableMouseParallax = enableMouseParallax
    }

    init(from decoder: Decoder) throws {
        let def = SpaceConfig.defaultConfig()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        self.windowLayerMode = try c.decodeIfPresent(WindowLayerMode.self, forKey: .windowLayerMode) ?? def.windowLayerMode
        self.spaceAreaMode = try c.decodeIfPresent(SpaceAreaMode.self, forKey: .spaceAreaMode) ?? def.spaceAreaMode
        self.clickAction = try c.decodeIfPresent(DesktopClickAction.self, forKey: .clickAction) ?? def.clickAction
        self.pace = try c.decodeIfPresent(SpacePace.self, forKey: .pace) ?? def.pace
        self.fleetPalette = try c.decodeIfPresent(FleetPalettePreset.self, forKey: .fleetPalette) ?? def.fleetPalette
        self.customPrimaryHex = try c.decodeIfPresent(String.self, forKey: .customPrimaryHex) ?? def.customPrimaryHex
        self.enableFleetTransit = try c.decodeIfPresent(Bool.self, forKey: .enableFleetTransit) ?? true
        self.enableOrbitalTraffic = try c.decodeIfPresent(Bool.self, forKey: .enableOrbitalTraffic) ?? true
        self.enableMiningOps = try c.decodeIfPresent(Bool.self, forKey: .enableMiningOps) ?? true
        self.enableSkirmish = try c.decodeIfPresent(Bool.self, forKey: .enableSkirmish) ?? true
        self.enableAmbientSpace = try c.decodeIfPresent(Bool.self, forKey: .enableAmbientSpace) ?? true
        self.enableMouseParallax = try c.decodeIfPresent(Bool.self, forKey: .enableMouseParallax) ?? true
    }

    static func defaultConfig() -> SpaceConfig {
        return SpaceConfig(
            language: .vi,
            enabled: true,
            windowLayerMode: .desktop,
            spaceAreaMode: .fullScreen,
            clickAction: .smartSpaceAction,
            pace: .balanced,
            fleetPalette: .cyanSciFi,
            customPrimaryHex: "#38BDF8",
            enableFleetTransit: true,
            enableOrbitalTraffic: true,
            enableMiningOps: true,
            enableSkirmish: true,
            enableAmbientSpace: true,
            enableMouseParallax: true
        )
    }

    func resolvedColors() -> (hullTop: String, hullMid: String, hullDark: String, primary: String, secondary: String) {
        switch fleetPalette {
        case .cyanSciFi:
            return ("#E2E8F0", "#64748B", "#1E293B", "#38BDF8", "#FB7185")
        case .orbitalGold:
            return ("#F8FAFC", "#94A3B8", "#334155", "#FBBF24", "#38BDF8")
        case .nebulaViolet:
            return ("#CBD5E1", "#475569", "#0F172A", "#C084FC", "#22D3EE")
        case .custom:
            let sec = NSColor(hex: customPrimaryHex).shiftedHue(byDegrees: 145).hexString
            return ("#E2E8F0", "#64748B", "#1E293B", customPrimaryHex, sec)
        }
    }

    static var configURL: URL {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("MacSpace", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("config.json")
    }

    static func load() -> SpaceConfig {
        guard let data = try? Data(contentsOf: configURL),
              let decoded = try? JSONDecoder().decode(SpaceConfig.self, from: data) else {
            let def = defaultConfig()
            def.save()
            return def
        }
        return decoded
    }

    func save() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        if let data = try? encoder.encode(self) {
            try? data.write(to: SpaceConfig.configURL)
        }
    }
}

// MARK: - Localization
struct L10n {
    let lang: AppLanguage
    func t(_ vi: String, _ en: String) -> String {
        return lang == .vi ? vi : en
    }
}

// MARK: - Space Entities (360° Vector Flight, Orbital Curves, Tactical Combat & Mining)
enum ShipKind: String, Hashable {
    case dreadnought   // Capital Spearhead (~92pt)
    case interceptor   // Delta-Wing Fighter (~20pt)
    case freighter     // Industrial Cargo Ship (~46pt)
    case satellite     // Orbital Solar Satellite (~40pt)
    case miner         // Autonomous Mining Ship (~26pt)
    case raider        // High-Speed Scout/Target (~24pt)
}

enum ShipBehavior {
    case fleetLeader(warpOutX: CGFloat, hasWarpedOut: Bool)
    case fleetEscort(leaderID: Int, offsetForward: CGFloat, offsetSide: CGFloat)
    case horizonOrbit(baseY: CGFloat, archHeight: CGFloat, speedX: CGFloat)
    case straightCruise(vx: CGFloat, vy: CGFloat, curveRate: CGFloat)
    case miningMission(targetAsteroidID: Int, state: Int, timer: Double, exitVx: CGFloat, exitVy: CGFloat) // 0: approach, 1: lasing, 2: depart
    case skirmishTarget(vx: CGFloat, vy: CGFloat, shieldFlash: Double)
    case skirmishChaser(targetShipID: Int, offsetBack: CGFloat, offsetSide: CGFloat, fireCooldown: Double)
}

final class ShipEntity {
    let id: Int
    let kind: ShipKind
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var angle: CGFloat
    let depth: CGFloat
    var useSecondaryColor: Bool
    var behavior: ShipBehavior
    var navTimer: Double = Double.random(in: 0...1.6)
    var ionAccum: Double = 0
    var warpFadeIn: Double = 0 // >0 fades in smoothly from Warp Gate
    var alive: Bool = true

    init(id: Int, kind: ShipKind, x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, depth: CGFloat, useSecondary: Bool = false, behavior: ShipBehavior) {
        self.id = id
        self.kind = kind
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.angle = atan2(vy, vx)
        self.depth = depth
        self.useSecondaryColor = useSecondary
        self.behavior = behavior
    }
}

final class AsteroidEntity {
    let id: Int
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let variant: Int
    let scale: CGFloat
    var angle: CGFloat
    var spinSpeed: CGFloat
    var alive: Bool = true

    init(id: Int, x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, variant: Int, scale: CGFloat) {
        self.id = id
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.variant = variant
        self.scale = scale
        self.angle = CGFloat.random(in: 0...6.28)
        self.spinSpeed = CGFloat.random(in: 0.22...0.58) * (Bool.random() ? 1 : -1)
    }
}

final class AsteroidFragment {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var angle: CGFloat
    var spin: CGFloat
    var scale: CGFloat
    var age: Double = 0
    let maxAge: Double = 1.6

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, scale: CGFloat) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.angle = CGFloat.random(in: 0...6.28)
        self.spin = CGFloat.random(in: -4.2...4.2)
        self.scale = scale
    }
}

final class IonTrailDot {
    var x: CGFloat
    var y: CGFloat
    var age: Double = 0
    let maxAge: Double
    let size: CGFloat
    let useSecondary: Bool

    init(x: CGFloat, y: CGFloat, size: CGFloat, maxAge: Double = 0.72, useSecondary: Bool = false) {
        self.x = x
        self.y = y
        self.size = size
        self.maxAge = maxAge
        self.useSecondary = useSecondary
    }
}

final class WarpGateFX {
    var x: CGFloat
    var y: CGFloat
    var angle: CGFloat
    var age: Double = 0
    let duration: Double = 0.92
    let scale: CGFloat

    init(x: CGFloat, y: CGFloat, angle: CGFloat, scale: CGFloat = 1.0) {
        self.x = x
        self.y = y
        self.angle = angle
        self.scale = scale
    }
}

final class LaserBeamFX {
    var x1: CGFloat
    var y1: CGFloat
    var x2: CGFloat
    var y2: CGFloat
    var age: Double = 0
    let duration: Double
    let isMining: Bool

    init(x1: CGFloat, y1: CGFloat, x2: CGFloat, y2: CGFloat, duration: Double, isMining: Bool) {
        self.x1 = x1
        self.y1 = y1
        self.x2 = x2
        self.y2 = y2
        self.duration = duration
        self.isMining = isMining
    }
}

final class EnergyBolt {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var angle: CGFloat
    let targetShipID: Int?
    var age: Double = 0
    let maxAge: Double = 1.15
    var alive: Bool = true

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, targetShipID: Int?) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.angle = atan2(vy, vx)
        self.targetShipID = targetShipID
    }
}

final class ShockwaveFX {
    var x: CGFloat
    var y: CGFloat
    var age: Double = 0
    let duration: Double
    let maxScale: CGFloat
    let isShield: Bool

    init(x: CGFloat, y: CGFloat, duration: Double = 0.75, maxScale: CGFloat = 1.9, isShield: Bool = false) {
        self.x = x
        self.y = y
        self.duration = duration
        self.maxScale = maxScale
        self.isShield = isShield
    }
}

final class SparkMote {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var age: Double = 0
    let maxAge: Double
    let size: CGFloat

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, size: CGFloat = 4.5, maxAge: Double = 0.6) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.size = size
        self.maxAge = maxAge
    }
}

final class CometEntity {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var angle: CGFloat
    var age: Double = 0
    let maxAge: Double
    let scale: CGFloat
    var alive: Bool = true

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, maxAge: Double = 6.5, scale: CGFloat = 1.0) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.angle = atan2(vy, vx)
        self.maxAge = maxAge
        self.scale = scale
    }
}

final class ParallaxStar {
    let baseXFrac: CGFloat
    let baseYFrac: CGFloat
    let size: CGFloat
    var phase: Double
    let nearLayer: Bool // false = far (±6pt), true = near (±14pt)

    init(xFrac: CGFloat, yFrac: CGFloat, size: CGFloat, nearLayer: Bool) {
        self.baseXFrac = xFrac
        self.baseYFrac = yFrac
        self.size = size
        self.phase = Double.random(in: 0...6.28)
        self.nearLayer = nearLayer
    }
}

// MARK: - Deep Space Simulation Engine
final class SpaceEngine {
    var ships: [ShipEntity] = []
    var asteroids: [AsteroidEntity] = []
    var fragments: [AsteroidFragment] = []
    var ionDots: [IonTrailDot] = []
    var warpGates: [WarpGateFX] = []
    var laserBeams: [LaserBeamFX] = []
    var bolts: [EnergyBolt] = []
    var shockwaves: [ShockwaveFX] = []
    var sparks: [SparkMote] = []
    var comets: [CometEntity] = []
    var stars: [ParallaxStar] = []

    var parallaxOffsetFar: CGPoint = .zero
    var parallaxOffsetNear: CGPoint = .zero

    private var nextEntityID: Int = 1
    private var fleetTimer: Double = 2.0
    private var orbitalTimer: Double = 1.0
    private var asteroidTimer: Double = 1.2
    private var miningTimer: Double = 8.0
    private var skirmishTimer: Double = 16.0
    private var cometTimer: Double = 14.0
    private var lastBounds: NSSize = .zero

    var bounds: NSRect
    var config: SpaceConfig

    private struct TacticalPalette {
        let key: String
        let hullTop: CGColor
        let hullMid: CGColor
        let hullDark: CGColor
        let hullOutline: CGColor
        let primary: CGColor
        let primaryBright: CGColor
        let secondary: CGColor
        let secondaryBright: CGColor
    }
    private static var paletteCache: [String: TacticalPalette] = [:]

    private struct ShipCacheKey: Hashable {
        let kind: ShipKind
        let paletteKey: String
        let secondary: Bool
        let navOn: Bool
    }
    struct CachedShipSprite {
        let image: CGImage
        let size: CGSize
    }
    private static var shipCache: [ShipCacheKey: CachedShipSprite] = [:]
    private static var asteroidCache: [Int: CGImage] = [:]
    private static var asteroidPaletteKey: String = ""
    private static var fragmentCache: CGImage?
    private static var warpGateCache: CGImage?
    private static var warpPaletteKey: String = ""
    private static var shockwaveCache: CGImage?
    private static var shieldCache: CGImage?
    private static var ionDotCache: [String: CGImage] = [:]
    private static var starFarCache: CGImage?
    private static var starNearCache: CGImage?
    private static var cometCache: CGImage?
    private static var boltCache: CGImage?
    private static var boltPaletteKey: String = ""
    private static var laserSegmentCache: CGImage?
    private static var laserPaletteKey: String = ""

    private static let nativeColorSpace: CGColorSpace = {
        return NSScreen.screens.first?.colorSpace?.cgColorSpace ?? CGColorSpaceCreateDeviceRGB()
    }()
    private static let nativeBitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    init(bounds: NSRect, config: SpaceConfig) {
        self.bounds = bounds
        self.config = config
        rebuildStarfield()
        seedInitialScene()
    }

    private func allocID() -> Int {
        nextEntityID += 1
        return nextEntityID
    }

    private static func currentPalette(for config: SpaceConfig) -> TacticalPalette {
        let c = config.resolvedColors()
        let key = "\(config.fleetPalette.rawValue)|\(c.primary)"
        if let hit = paletteCache[key] { return hit }
        let pNS = NSColor(hex: c.primary)
        let sNS = NSColor(hex: c.secondary)
        let pal = TacticalPalette(
            key: key,
            hullTop: NSColor(hex: c.hullTop).cgColor,
            hullMid: NSColor(hex: c.hullMid).cgColor,
            hullDark: NSColor(hex: c.hullDark).cgColor,
            hullOutline: NSColor(srgbRed: 0.06, green: 0.09, blue: 0.16, alpha: 0.88).cgColor,
            primary: pNS.cgColor,
            primaryBright: pNS.lighter(by: 0.45).cgColor,
            secondary: sNS.cgColor,
            secondaryBright: sNS.lighter(by: 0.42).cgColor
        )
        paletteCache[key] = pal
        return pal
    }

    static func pruneCaches(for config: SpaceConfig) {
        let pal = currentPalette(for: config)
        shipCache = shipCache.filter { $0.key.paletteKey == pal.key }
        if asteroidPaletteKey != pal.key { asteroidCache.removeAll() }
        if warpPaletteKey != pal.key { warpGateCache = nil }
        if boltPaletteKey != pal.key { boltCache = nil }
        if laserPaletteKey != pal.key { laserSegmentCache = nil }
        ionDotCache = ionDotCache.filter { $0.key.hasPrefix(pal.key) }
    }

    func updateConfig(_ newConfig: SpaceConfig, rebuild: Bool = false) {
        self.config = newConfig
        SpaceEngine.pruneCaches(for: newConfig)
        if !newConfig.enableFleetTransit {
            ships.removeAll {
                if case .fleetLeader = $0.behavior { return true }
                if case .fleetEscort = $0.behavior { return true }
                return false
            }
        }
        if !newConfig.enableOrbitalTraffic {
            ships.removeAll {
                if case .horizonOrbit = $0.behavior { return true }
                if case .straightCruise = $0.behavior { return true }
                return false
            }
        }
        if !newConfig.enableMiningOps {
            asteroids.removeAll()
            fragments.removeAll()
            ships.removeAll {
                if case .miningMission = $0.behavior { return true }
                return false
            }
        }
        if !newConfig.enableSkirmish {
            bolts.removeAll()
            ships.removeAll {
                if case .skirmishTarget = $0.behavior { return true }
                if case .skirmishChaser = $0.behavior { return true }
                return false
            }
        }
        if !newConfig.enableAmbientSpace {
            comets.removeAll()
        } else if stars.isEmpty {
            rebuildStarfield()
        }
        if rebuild {
            ships.removeAll()
            asteroids.removeAll()
            seedInitialScene()
        }
    }

    func rebuildStarfield() {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        lastBounds = NSSize(width: w, height: h)
        stars = (0..<42).map { i in
            let near = (i % 2 == 1)
            return ParallaxStar(
                xFrac: CGFloat.random(in: 0.02...0.98),
                yFrac: CGFloat.random(in: 0.04...0.97),
                size: near ? CGFloat.random(in: 5.0...8.2) : CGFloat.random(in: 3.4...5.8),
                nearLayer: near
            )
        }
    }

    func rebuildAmbientIfNeeded() {
        if abs(bounds.width - lastBounds.width) > 4 || abs(bounds.height - lastBounds.height) > 4 {
            rebuildStarfield()
        }
    }

    private func seedInitialScene() {
        let w = max(bounds.width, 400)
        let h = max(bounds.height, 240)
        if config.enableOrbitalTraffic {
            spawnSatelliteOrFreighter(onScreen: true)
            spawnSatelliteOrFreighter(onScreen: true)
        }
        if config.enableMiningOps {
            for _ in 0..<2 {
                spawnAsteroid(onScreen: true)
            }
        }
        if config.enableFleetTransit {
            fleetTimer = 1.5
        }
        _ = (w, h)
    }

    // MARK: - Spawners (Modules 1..5 & Click Actions)
    func spawnFleetFormation(atOrigin point: NSPoint? = nil, escortOnly: Bool = false) {
        let w = max(bounds.width, 400)
        let h = max(bounds.height, 240)
        let fromLeft = point != nil ? (point!.x < w * 0.5) : Bool.random()
        let startX = point?.x ?? (fromLeft ? w * CGFloat.random(in: 0.12...0.22) : w * CGFloat.random(in: 0.78...0.88))
        let startY = point?.y ?? (h * CGFloat.random(in: 0.44...0.82))
        let dirAngle: CGFloat = fromLeft ? CGFloat.random(in: -0.22...0.16) : (.pi + CGFloat.random(in: -0.16...0.22))
        let speed: CGFloat = escortOnly ? CGFloat.random(in: 125...165) : CGFloat.random(in: 62...84)
        let vx = cos(dirAngle) * speed
        let vy = sin(dirAngle) * speed
        let depth = CGFloat.random(in: 0.90...1.08)

        warpGates.append(WarpGateFX(x: startX, y: startY, angle: dirAngle, scale: escortOnly ? 0.95 : 1.35))

        if escortOnly {
            let leaderID = allocID()
            let leader = ShipEntity(
                id: leaderID, kind: .interceptor, x: startX, y: startY, vx: vx, vy: vy, depth: depth,
                behavior: .straightCruise(vx: vx, vy: vy, curveRate: 0)
            )
            leader.warpFadeIn = 0.45
            ships.append(leader)

            for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                let escort = ShipEntity(
                    id: allocID(), kind: .interceptor,
                    x: startX - cos(dirAngle) * 24 - sin(dirAngle) * side * 22,
                    y: startY - sin(dirAngle) * 24 + cos(dirAngle) * side * 22,
                    vx: vx, vy: vy, depth: depth,
                    behavior: .fleetEscort(leaderID: leaderID, offsetForward: -26, offsetSide: side * 24)
                )
                escort.warpFadeIn = 0.45
                ships.append(escort)
            }
            return
        }

        let warpOutX = fromLeft ? w * CGFloat.random(in: 0.84...0.93) : w * CGFloat.random(in: 0.07...0.16)
        let leaderID = allocID()
        let dread = ShipEntity(
            id: leaderID, kind: .dreadnought, x: startX, y: startY, vx: vx, vy: vy, depth: depth,
            behavior: .fleetLeader(warpOutX: warpOutX, hasWarpedOut: false)
        )
        dread.warpFadeIn = 0.55
        ships.append(dread)

        let escortCount = (config.pace == .calm) ? 2 : (config.pace == .lively ? 4 : 3)
        let slots: [(fwd: CGFloat, side: CGFloat)] = [
            (-16, 46), (-16, -46), (-42, 72), (-42, -72)
        ]
        for i in 0..<min(escortCount, slots.count) {
            let sl = slots[i]
            let fx = cos(dirAngle), fy = sin(dirAngle)
            let nx = -fy, ny = fx
            let ex = startX + fx * sl.fwd + nx * sl.side
            let ey = startY + fy * sl.fwd + ny * sl.side
            let escort = ShipEntity(
                id: allocID(), kind: .interceptor, x: ex, y: ey, vx: vx, vy: vy, depth: depth,
                behavior: .fleetEscort(leaderID: leaderID, offsetForward: sl.fwd, offsetSide: sl.side)
            )
            escort.warpFadeIn = 0.55
            ships.append(escort)
        }
    }

    private func spawnSatelliteOrFreighter(onScreen: Bool = false) {
        let w = max(bounds.width, 400)
        let h = max(bounds.height, 240)
        let fromLeft = Bool.random()
        let isSat = Bool.random()
        let spd = isSat ? CGFloat.random(in: 24...36) : CGFloat.random(in: 34...48)
        let speedX = fromLeft ? spd : -spd
        let startX = onScreen
            ? CGFloat.random(in: (w * 0.14)...(w * 0.86))
            : (fromLeft ? -48 : w + 48)

        if isSat || h <= 260 {
            // Curved planetary horizon arc along bottom of screen (y = 35..125pt)
            let baseY = CGFloat.random(in: 34...54)
            let archH = min(h * 0.25, CGFloat.random(in: 36...78))
            let t = max(0.0, min(1.0, startX / w))
            let startY = baseY + archH * sin(t * .pi)
            let sat = ShipEntity(
                id: allocID(),
                kind: isSat ? .satellite : .freighter,
                x: startX, y: startY, vx: speedX, vy: 0,
                depth: CGFloat.random(in: 0.85...1.04),
                behavior: .horizonOrbit(baseY: baseY, archHeight: archH, speedX: speedX)
            )
            ships.append(sat)
        } else {
            let startY = CGFloat.random(in: (h * 0.22)...(h * 0.62))
            let vy = CGFloat.random(in: -5...5)
            let freight = ShipEntity(
                id: allocID(), kind: .freighter,
                x: startX, y: startY, vx: speedX, vy: vy,
                depth: CGFloat.random(in: 0.86...1.06),
                behavior: .straightCruise(vx: speedX, vy: vy, curveRate: CGFloat.random(in: -0.015...0.015))
            )
            ships.append(freight)
        }
    }

    private func spawnAsteroid(onScreen: Bool = false) {
        let w = max(bounds.width, 400)
        let h = max(bounds.height, 240)
        let fromLeft = Bool.random()
        let x = onScreen ? CGFloat.random(in: (w * 0.15)...(w * 0.85)) : (fromLeft ? -36 : w + 36)
        let y = CGFloat.random(in: (h * 0.18)...(h * 0.86))
        let spd = CGFloat.random(in: 18...30)
        let vx = fromLeft ? spd : -spd
        let vy = CGFloat.random(in: -9...9)
        asteroids.append(AsteroidEntity(
            id: allocID(), x: x, y: y, vx: vx, vy: vy,
            variant: Int.random(in: 0..<3),
            scale: CGFloat.random(in: 0.64...1.08)
        ))
    }

    private func spawnMiningShip(for asteroid: AsteroidEntity) {
        let w = max(bounds.width, 400)
        let h = max(bounds.height, 240)
        let fromLeft = asteroid.x < w * 0.5
        let startX = fromLeft ? -32 : w + 32
        let startY = min(max(asteroid.y + CGFloat.random(in: -80...80), 60), h - 60)
        let dx = asteroid.x - startX
        let dy = asteroid.y - startY
        let dist = max(1, hypot(dx, dy))
        let spd: CGFloat = 110
        let miner = ShipEntity(
            id: allocID(), kind: .miner,
            x: startX, y: startY, vx: (dx / dist) * spd, vy: (dy / dist) * spd,
            depth: 1.0,
            behavior: .miningMission(targetAsteroidID: asteroid.id, state: 0, timer: Double.random(in: 3.0...5.0), exitVx: fromLeft ? 135 : -135, exitVy: CGFloat.random(in: -22...22))
        )
        ships.append(miner)
    }

    private func spawnSkirmishGroup() {
        let w = max(bounds.width, 400)
        let h = max(bounds.height, 240)
        let fromLeft = Bool.random()
        let startX = fromLeft ? -36 : w + 36
        let startY = CGFloat.random(in: (h * 0.28)...(h * 0.78))
        let ang: CGFloat = fromLeft ? CGFloat.random(in: -0.25...0.25) : (.pi + CGFloat.random(in: -0.25...0.25))
        let spd: CGFloat = CGFloat.random(in: 185...230)
        let vx = cos(ang) * spd
        let vy = sin(ang) * spd
        let depth = CGFloat.random(in: 0.92...1.08)

        let targetID = allocID()
        let target = ShipEntity(
            id: targetID, kind: .raider,
            x: startX, y: startY, vx: vx, vy: vy, depth: depth, useSecondary: true,
            behavior: .skirmishTarget(vx: vx, vy: vy, shieldFlash: 0)
        )
        ships.append(target)

        for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
            let offsetBack = -CGFloat.random(in: 85...115)
            let offsetSide = side * CGFloat.random(in: 22...36)
            let chaser = ShipEntity(
                id: allocID(), kind: .interceptor,
                x: startX + cos(ang) * offsetBack - sin(ang) * offsetSide,
                y: startY + sin(ang) * offsetBack + cos(ang) * offsetSide,
                vx: vx, vy: vy, depth: depth,
                behavior: .skirmishChaser(targetShipID: targetID, offsetBack: offsetBack, offsetSide: offsetSide, fireCooldown: Double.random(in: 0.55...1.15))
            )
            ships.append(chaser)
        }
    }

    func spawnComet(at point: NSPoint? = nil) {
        let w = max(bounds.width, 400)
        let h = max(bounds.height, 240)
        let dirRight = Bool.random()
        let sx = point?.x ?? (dirRight ? CGFloat.random(in: -20...(w * 0.35)) : CGFloat.random(in: (w * 0.65)...(w + 20)))
        let sy = point?.y ?? CGFloat.random(in: (h * 0.64)...max(h * 0.72, h * 0.92))
        let ang: CGFloat = dirRight ? CGFloat.random(in: -0.30 ... -0.10) : (-CGFloat.pi + CGFloat.random(in: 0.10...0.30))
        let spd: CGFloat = CGFloat.random(in: 145...195)
        comets.append(CometEntity(x: sx, y: sy, vx: cos(ang) * spd, vy: sin(ang) * spd, maxAge: 7.5, scale: CGFloat.random(in: 0.88...1.18)))
    }

    // MARK: - Click Interaction Handler
    func handleDesktopClick(at point: NSPoint) {
        switch config.clickAction {
        case .none:
            return
        case .launchComet:
            spawnComet(at: point)
            return
        case .smartSpaceAction:
            // Check if click is within 45pt of an Asteroid -> fire pulse laser & shatter!
            var hitAst: AsteroidEntity?
            var bestD: CGFloat = 45.0
            for a in asteroids where a.alive {
                let d = hypot(a.x - point.x, a.y - point.y)
                if d < bestD {
                    bestD = d
                    hitAst = a
                }
            }
            if let ast = hitAst {
                shatterAsteroid(ast)
            } else {
                // Open Warp Gate at empty space and launch 1-3 craft flying across screen!
                spawnFleetFormation(atOrigin: point, escortOnly: true)
            }
        }
    }

    private func shatterAsteroid(_ ast: AsteroidEntity) {
        ast.alive = false
        let w = max(bounds.width, 400)
        let h = max(bounds.height, 240)

        // Fire fast pulse beam from nearest ship or nearest screen edge
        var originPt: NSPoint?
        var bestDist: CGFloat = 520
        for s in ships where s.alive && s.kind != .satellite {
            let d = hypot(s.x - ast.x, s.y - ast.y)
            if d < bestDist {
                bestDist = d
                originPt = NSPoint(x: s.x, y: s.y)
            }
        }
        let beamStart = originPt ?? NSPoint(x: ast.x < w * 0.5 ? 0 : w, y: min(h, ast.y + 80))
        laserBeams.append(LaserBeamFX(x1: beamStart.x, y1: beamStart.y, x2: ast.x, y2: ast.y, duration: 0.24, isMining: false))
        shockwaves.append(ShockwaveFX(x: ast.x, y: ast.y, duration: 0.72, maxScale: 2.0, isShield: false))

        let fragCount = Int.random(in: 4...6)
        for i in 0..<fragCount {
            let ang = (CGFloat(i) / CGFloat(fragCount)) * (.pi * 2.0) + CGFloat.random(in: -0.3...0.3)
            let spd = CGFloat.random(in: 45...95)
            fragments.append(AsteroidFragment(
                x: ast.x, y: ast.y,
                vx: cos(ang) * spd + ast.vx * 0.4,
                vy: sin(ang) * spd + ast.vy * 0.4,
                scale: ast.scale * CGFloat.random(in: 0.38...0.62)
            ))
        }
    }

    // MARK: - Simulation Step
    func step(dt: Double, normalizedMouse: CGPoint?) {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        let paceMult = config.pace.spawnMultiplier

        // 1. Starfield & smooth mouse Parallax
        if config.enableAmbientSpace {
            for s in stars { s.phase += dt * 1.1 }
            let targetFar: CGPoint
            let targetNear: CGPoint
            if config.enableMouseParallax, let nm = normalizedMouse {
                targetFar = CGPoint(x: -(nm.x - 0.5) * 12.0, y: -(nm.y - 0.5) * 12.0)   // ±6pt
                targetNear = CGPoint(x: -(nm.x - 0.5) * 28.0, y: -(nm.y - 0.5) * 28.0) // ±14pt
            } else {
                targetFar = .zero
                targetNear = .zero
            }
            let lerp = CGFloat(min(1.0, dt * 4.5))
            parallaxOffsetFar.x += (targetFar.x - parallaxOffsetFar.x) * lerp
            parallaxOffsetFar.y += (targetFar.y - parallaxOffsetFar.y) * lerp
            parallaxOffsetNear.x += (targetNear.x - parallaxOffsetNear.x) * lerp
            parallaxOffsetNear.y += (targetNear.y - parallaxOffsetNear.y) * lerp

            cometTimer -= dt
            if cometTimer <= 0 {
                cometTimer = Double.random(in: 22.0...44.0) * paceMult
                spawnComet()
            }
        }

        // Update Comets
        for cm in comets {
            cm.age += dt
            cm.x += cm.vx * CGFloat(dt)
            cm.y += (cm.vy - CGFloat(cm.age * 1.2)) * CGFloat(dt)
            cm.angle = atan2(cm.vy - CGFloat(cm.age * 1.2), cm.vx)
            if cm.age >= cm.maxAge || cm.x < -120 || cm.x > w + 120 || cm.y < -80 {
                cm.alive = false
            }
        }
        comets.removeAll { !$0.alive }

        // 2. Module Spawners
        if config.enabled {
            if config.enableFleetTransit {
                let hasLeader = ships.contains { if case .fleetLeader = $0.behavior { return true }; return false }
                if !hasLeader {
                    fleetTimer -= dt
                    if fleetTimer <= 0 {
                        fleetTimer = Double.random(in: 14.0...26.0) * paceMult
                        spawnFleetFormation()
                    }
                }
            }

            if config.enableOrbitalTraffic {
                let orbitalCount = ships.filter {
                    if case .horizonOrbit = $0.behavior { return true }
                    if case .straightCruise = $0.behavior { return true }
                    return false
                }.count
                if orbitalCount < config.pace.maxOrbitalCraft {
                    orbitalTimer -= dt
                    if orbitalTimer <= 0 {
                        orbitalTimer = Double.random(in: 4.0...9.0) * paceMult
                        spawnSatelliteOrFreighter()
                    }
                }
            }

            if config.enableMiningOps {
                if asteroids.count < config.pace.maxAsteroids {
                    asteroidTimer -= dt
                    if asteroidTimer <= 0 {
                        asteroidTimer = Double.random(in: 4.5...9.5) * paceMult
                        spawnAsteroid()
                    }
                }
                let hasMiner = ships.contains { $0.kind == .miner }
                if !hasMiner {
                    miningTimer -= dt
                    if miningTimer <= 0 {
                        if let midAst = asteroids.first(where: { $0.alive && $0.x > w * 0.20 && $0.x < w * 0.80 }) {
                            miningTimer = Double.random(in: 16.0...28.0) * paceMult
                            spawnMiningShip(for: midAst)
                        } else {
                            miningTimer = 2.0
                        }
                    }
                }
            }

            if config.enableSkirmish {
                let hasSkirmish = ships.contains { $0.kind == .raider }
                if !hasSkirmish {
                    skirmishTimer -= dt
                    if skirmishTimer <= 0 {
                        skirmishTimer = Double.random(in: 25.0...45.0) * paceMult
                        spawnSkirmishGroup()
                    }
                }
            }
        }

        // 3. Update Asteroids & Shattered Fragments
        for a in asteroids {
            a.x += a.vx * CGFloat(dt)
            a.y += a.vy * CGFloat(dt)
            a.angle += a.spinSpeed * CGFloat(dt)
            if a.x < -64 || a.x > w + 64 || a.y < -64 || a.y > h + 64 {
                a.alive = false
            }
        }
        asteroids.removeAll { !$0.alive }

        for f in fragments {
            f.age += dt
            f.x += f.vx * CGFloat(dt)
            f.y += f.vy * CGFloat(dt)
            f.vx *= 0.985
            f.vy *= 0.985
            f.angle += f.spin * CGFloat(dt)
        }
        fragments.removeAll { $0.age >= $0.maxAge }

        // 4. Update Ships (360° vector flight, NO wall-bouncing!)
        let shipMap = Dictionary(uniqueKeysWithValues: ships.map { ($0.id, $0) })
        let astMap = Dictionary(uniqueKeysWithValues: asteroids.map { ($0.id, $0) })

        for s in ships {
            s.navTimer += dt
            if s.warpFadeIn > 0 { s.warpFadeIn = max(0, s.warpFadeIn - dt) }

            switch s.behavior {
            case .fleetLeader(let warpOutX, var hasWarpedOut):
                s.x += s.vx * CGFloat(dt)
                s.y += s.vy * CGFloat(dt)
                if !hasWarpedOut {
                    let reachedWarp = (s.vx >= 0 && s.x >= warpOutX) || (s.vx < 0 && s.x <= warpOutX)
                    if reachedWarp {
                        hasWarpedOut = true
                        warpGates.append(WarpGateFX(x: s.x, y: s.y, angle: s.angle, scale: 1.45))
                        s.alive = false
                        // Escorts jump with leader!
                        for other in ships {
                            if case .fleetEscort(let lid, _, _) = other.behavior, lid == s.id {
                                warpGates.append(WarpGateFX(x: other.x, y: other.y, angle: other.angle, scale: 0.72))
                                other.alive = false
                            }
                        }
                    }
                }
                s.behavior = .fleetLeader(warpOutX: warpOutX, hasWarpedOut: hasWarpedOut)

            case .fleetEscort(let leaderID, let fwd, let side):
                if let leader = shipMap[leaderID], leader.alive {
                    let la = leader.angle
                    let fx = cos(la), fy = sin(la)
                    let nx = -fy, ny = fx
                    let targetX = leader.x + fx * fwd + nx * side
                    let targetY = leader.y + fy * fwd + ny * side
                    s.vx = leader.vx + (targetX - s.x) * 3.5
                    s.vy = leader.vy + (targetY - s.y) * 3.5
                    s.x += s.vx * CGFloat(dt)
                    s.y += s.vy * CGFloat(dt)
                    s.angle = leader.angle
                } else {
                    s.x += s.vx * CGFloat(dt)
                    s.y += s.vy * CGFloat(dt)
                }

            case .horizonOrbit(let baseY, let archH, let speedX):
                s.x += speedX * CGFloat(dt)
                let t = s.x / max(1, w)
                let nextY = baseY + archH * sin(max(-0.15, min(1.15, t)) * .pi)
                let slopeY = archH * (.pi / max(1, w)) * cos(max(-0.15, min(1.15, t)) * .pi) * speedX
                s.vx = speedX
                s.vy = slopeY
                s.y = nextY
                s.angle = atan2(s.vy, s.vx)

            case .straightCruise(var vx, var vy, let curveRate):
                if curveRate != 0 {
                    let rot = CGFloat(dt) * curveRate
                    let nvx = vx * cos(rot) - vy * sin(rot)
                    let nvy = vx * sin(rot) + vy * cos(rot)
                    vx = nvx; vy = nvy
                    s.behavior = .straightCruise(vx: vx, vy: vy, curveRate: curveRate)
                }
                s.vx = vx; s.vy = vy
                s.x += vx * CGFloat(dt)
                s.y += vy * CGFloat(dt)
                s.angle = atan2(vy, vx)

            case .miningMission(let astID, let state, let timer, let exitVx, let exitVy):
                if state == 0 { // Approach asteroid
                    if let ast = astMap[astID], ast.alive {
                        let standX = ast.x + (s.x < ast.x ? -54 : 54)
                        let standY = ast.y + 18
                        let dx = standX - s.x
                        let dy = standY - s.y
                        let d = max(1, hypot(dx, dy))
                        let spd: CGFloat = min(130, max(45, d * 1.4))
                        s.vx += ((dx / d) * spd - s.vx) * CGFloat(dt) * 3.5
                        s.vy += ((dy / d) * spd - s.vy) * CGFloat(dt) * 3.5
                        s.x += s.vx * CGFloat(dt)
                        s.y += s.vy * CGFloat(dt)
                        s.angle = atan2(ast.y - s.y, ast.x - s.x)
                        if d < 18 {
                            s.behavior = .miningMission(targetAsteroidID: astID, state: 1, timer: timer, exitVx: exitVx, exitVy: exitVy)
                        }
                    } else {
                        s.behavior = .miningMission(targetAsteroidID: astID, state: 2, timer: 0, exitVx: exitVx, exitVy: exitVy)
                    }
                } else if state == 1 { // Lasing asteroid for 3-5s
                    let rem = timer - dt
                    if let ast = astMap[astID], ast.alive, rem > 0 {
                        let targetX = ast.x + (s.x < ast.x ? -54 : 54)
                        let targetY = ast.y + 18
                        s.vx = (targetX - s.x) * 3.0 + ast.vx
                        s.vy = (targetY - s.y) * 3.0 + ast.vy
                        s.x += s.vx * CGFloat(dt)
                        s.y += s.vy * CGFloat(dt)
                        s.angle = atan2(ast.y - s.y, ast.x - s.x)
                        let noseX = s.x + cos(s.angle) * 14.0
                        let noseY = s.y + sin(s.angle) * 14.0
                        laserBeams.append(LaserBeamFX(x1: noseX, y1: noseY, x2: ast.x, y2: ast.y, duration: 0.06, isMining: true))
                        if Double.random(in: 0...1) < 0.35 && sparks.count < 24 {
                            sparks.append(SparkMote(
                                x: ast.x + CGFloat.random(in: -4...4),
                                y: ast.y + CGFloat.random(in: -4...4),
                                vx: CGFloat.random(in: -28...28),
                                vy: CGFloat.random(in: -18...32),
                                size: CGFloat.random(in: 3.5...6.0),
                                maxAge: 0.45
                            ))
                        }
                        s.behavior = .miningMission(targetAsteroidID: astID, state: 1, timer: rem, exitVx: exitVx, exitVy: exitVy)
                    } else {
                        s.behavior = .miningMission(targetAsteroidID: astID, state: 2, timer: 0, exitVx: exitVx, exitVy: exitVy)
                    }
                } else { // Depart off-screen
                    s.vx += (exitVx - s.vx) * CGFloat(dt) * 2.5
                    s.vy += (exitVy - s.vy) * CGFloat(dt) * 2.5
                    s.x += s.vx * CGFloat(dt)
                    s.y += s.vy * CGFloat(dt)
                    s.angle = atan2(s.vy, s.vx)
                }

            case .skirmishTarget(let vx, let vy, let flash):
                s.vx = vx; s.vy = vy
                s.x += vx * CGFloat(dt)
                s.y += vy * CGFloat(dt)
                s.angle = atan2(vy, vx)
                if flash > 0 {
                    s.behavior = .skirmishTarget(vx: vx, vy: vy, shieldFlash: max(0, flash - dt))
                }

            case .skirmishChaser(let tid, let back, let side, var cd):
                if let tgt = shipMap[tid], tgt.alive {
                    let ta = tgt.angle
                    let tx = tgt.x + cos(ta) * back - sin(ta) * side
                    let ty = tgt.y + sin(ta) * back + cos(ta) * side
                    s.vx = tgt.vx + (tx - s.x) * 2.8
                    s.vy = tgt.vy + (ty - s.y) * 2.8
                    s.x += s.vx * CGFloat(dt)
                    s.y += s.vy * CGFloat(dt)
                    s.angle = atan2(tgt.y - s.y, tgt.x - s.x)
                    cd -= dt
                    if cd <= 0 && s.x > 40 && s.x < w - 40 {
                        cd = Double.random(in: 0.75...1.35)
                        let aimAng = atan2(tgt.y - s.y, tgt.x - s.x) + CGFloat.random(in: -0.05...0.05)
                        let bSpd: CGFloat = 520
                        bolts.append(EnergyBolt(
                            x: s.x + cos(aimAng) * 12,
                            y: s.y + sin(aimAng) * 12,
                            vx: cos(aimAng) * bSpd + s.vx * 0.2,
                            vy: sin(aimAng) * bSpd + s.vy * 0.2,
                            targetShipID: tid
                        ))
                    }
                    s.behavior = .skirmishChaser(targetShipID: tid, offsetBack: back, offsetSide: side, fireCooldown: cd)
                } else {
                    s.x += s.vx * CGFloat(dt)
                    s.y += s.vy * CGFloat(dt)
                }
            }

            // Spawn fading ion engine trail dots behind ships
            if s.kind != .satellite && s.warpFadeIn <= 0.1 {
                s.ionAccum += dt
                let rate: Double = (s.kind == .dreadnought || s.kind == .interceptor) ? 0.045 : 0.075
                if s.ionAccum >= rate && ionDots.count < 140 {
                    s.ionAccum = 0
                    let tailDist: CGFloat = s.kind == .dreadnought ? 42 : (s.kind == .freighter ? 22 : (s.kind == .raider ? 12 : 10))
                    let bx = s.x - cos(s.angle) * tailDist
                    let by = s.y - sin(s.angle) * tailDist
                    let dotSz: CGFloat = s.kind == .dreadnought ? 6.5 : (s.kind == .freighter ? 4.8 : 3.6)
                    ionDots.append(IonTrailDot(x: bx, y: by, size: dotSz, maxAge: 0.65, useSecondary: s.useSecondaryColor))
                }
            }

            // Exit screen cleanly (never bounce!)
            if s.x < -120 || s.x > w + 120 || s.y < -120 || s.y > h + 120 {
                s.alive = false
            }
        }
        ships.removeAll { !$0.alive }

        // 5. Update Energy Bolts & subtle shield impact flash
        for b in bolts {
            b.age += dt
            b.x += b.vx * CGFloat(dt)
            b.y += b.vy * CGFloat(dt)
            if let tid = b.targetShipID, let tgt = shipMap[tid], tgt.alive {
                if hypot(tgt.x - b.x, tgt.y - b.y) < 16 {
                    b.alive = false
                    shockwaves.append(ShockwaveFX(x: tgt.x, y: tgt.y, duration: 0.42, maxScale: 1.05, isShield: true))
                }
            }
            if b.age >= b.maxAge || b.x < -40 || b.x > w + 40 || b.y < -40 || b.y > h + 40 {
                b.alive = false
            }
        }
        bolts.removeAll { !$0.alive }

        // 6. Update transient FX pools
        for d in ionDots { d.age += dt }
        ionDots.removeAll { $0.age >= $0.maxAge }

        for g in warpGates { g.age += dt }
        warpGates.removeAll { $0.age >= $0.duration }

        for l in laserBeams { l.age += dt }
        laserBeams.removeAll { $0.age >= $0.duration }

        for sw in shockwaves { sw.age += dt }
        shockwaves.removeAll { $0.age >= $0.duration }

        for sp in sparks {
            sp.age += dt
            sp.x += sp.vx * CGFloat(dt)
            sp.y += sp.vy * CGFloat(dt)
        }
        sparks.removeAll { $0.age >= $0.maxAge }
    }

    // MARK: - Sharp Tactical Sci-Fi Vector Sprite Cache (2x Retina)
    static func cachedShipSprite(kind: ShipKind, config: SpaceConfig, useSecondary: Bool, navOn: Bool) -> CachedShipSprite? {
        let pal = currentPalette(for: config)
        let key = ShipCacheKey(kind: kind, paletteKey: pal.key, secondary: useSecondary, navOn: navOn)
        if let hit = shipCache[key] { return hit }

        let ptSize: CGSize
        switch kind {
        case .dreadnought: ptSize = CGSize(width: 96, height: 34)
        case .freighter:   ptSize = CGSize(width: 52, height: 22)
        case .satellite:   ptSize = CGSize(width: 44, height: 40)
        case .miner:       ptSize = CGSize(width: 32, height: 22)
        case .raider:      ptSize = CGSize(width: 28, height: 20)
        case .interceptor: ptSize = CGSize(width: 24, height: 20)
        }

        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil,
            width: Int(ceil(ptSize.width * scale)),
            height: Int(ceil(ptSize.height * scale)),
            bitsPerComponent: 8, bytesPerRow: 0,
            space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.setAllowsAntialiasing(true)
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: ptSize.width * 0.5, y: ptSize.height * 0.5)

        let accent = useSecondary ? pal.secondary : pal.primary
        let accentBright = useSecondary ? pal.secondaryBright : pal.primaryBright

        switch kind {
        case .dreadnought:
            drawDreadnought(ctx: ctx, pal: pal, accent: accent, accentBright: accentBright, navOn: navOn)
        case .interceptor:
            drawInterceptor(ctx: ctx, pal: pal, accent: accent, accentBright: accentBright, navOn: navOn)
        case .freighter:
            drawFreighter(ctx: ctx, pal: pal, accent: accent, accentBright: accentBright, navOn: navOn)
        case .satellite:
            drawSatellite(ctx: ctx, pal: pal, accent: accent, navOn: navOn)
        case .miner:
            drawMiner(ctx: ctx, pal: pal, accent: accent, accentBright: accentBright, navOn: navOn)
        case .raider:
            drawRaider(ctx: ctx, pal: pal, accent: accent, accentBright: accentBright, navOn: navOn)
        }

        guard let img = ctx.makeImage() else { return nil }
        let entry = CachedShipSprite(image: img, size: ptSize)
        shipCache[key] = entry
        return entry
    }

    private static func drawNavBeacon(ctx: CGContext, x: CGFloat, y: CGFloat, isGreen: Bool, navOn: Bool) {
        guard navOn else { return }
        ctx.setFillColor(isGreen
            ? NSColor(srgbRed: 0.20, green: 0.96, blue: 0.55, alpha: 0.95).cgColor
            : NSColor(srgbRed: 1.0, green: 0.28, blue: 0.36, alpha: 0.95).cgColor)
        ctx.fillEllipse(in: CGRect(x: x - 1.1, y: y - 1.1, width: 2.2, height: 2.2))
    }

    private static func drawDreadnought(ctx: CGContext, pal: TacticalPalette, accent: CGColor, accentBright: CGColor, navOn: Bool) {
        // 3 Rear Engine Nacelles + ion vents
        for ey in [-8.0 as CGFloat, 0.0, 8.0] {
            let w: CGFloat = ey == 0 ? 11.0 : 9.0
            let h: CGFloat = ey == 0 ? 4.4 : 3.2
            ctx.setFillColor(pal.hullDark)
            ctx.fill(CGRect(x: -44.0, y: ey - h * 0.5, width: w, height: h))
            ctx.setFillColor(accentBright)
            ctx.fill(CGRect(x: -45.5, y: ey - h * 0.32, width: 2.5, height: h * 0.64))
        }

        // Sharp polygonal spearhead hull (Homeworld-inspired split armor)
        let hull = CGMutablePath()
        hull.move(to: CGPoint(x: 44.0, y: 0.0))
        hull.addLine(to: CGPoint(x: 18.0, y: 7.5))
        hull.addLine(to: CGPoint(x: -14.0, y: 13.5))
        hull.addLine(to: CGPoint(x: -36.0, y: 10.5))
        hull.addLine(to: CGPoint(x: -39.0, y: 4.5))
        hull.addLine(to: CGPoint(x: -39.0, y: -4.5))
        hull.addLine(to: CGPoint(x: -36.0, y: -10.5))
        hull.addLine(to: CGPoint(x: -14.0, y: -13.5))
        hull.addLine(to: CGPoint(x: 18.0, y: -7.5))
        hull.closeSubpath()

        ctx.saveGState()
        ctx.addPath(hull)
        ctx.clip()
        if let grad = CGGradient(colorsSpace: nativeColorSpace, colors: [pal.hullDark, pal.hullMid, pal.hullTop] as CFArray, locations: [0.0, 0.48, 1.0]) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: -14), end: CGPoint(x: 0, y: 14), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        // Dark dorsal armor crease on lower half
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 44, y: 0)); ctx.addLine(to: CGPoint(x: -39, y: 0))
        ctx.addLine(to: CGPoint(x: -39, y: -14)); ctx.addLine(to: CGPoint(x: 44, y: -14))
        ctx.closePath()
        ctx.setFillColor(NSColor.black.withAlphaComponent(0.22).cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.addPath(hull)
        ctx.setStrokeColor(pal.hullOutline)
        ctx.setLineWidth(1.0)
        ctx.strokePath()

        // Armored dorsal command deck + bridge superstructure
        let deck = CGMutablePath()
        deck.move(to: CGPoint(x: 24, y: 0))
        deck.addLine(to: CGPoint(x: -16, y: 6.2))
        deck.addLine(to: CGPoint(x: -32, y: 4.0))
        deck.addLine(to: CGPoint(x: -32, y: -4.0))
        deck.addLine(to: CGPoint(x: -16, y: -6.2))
        deck.closeSubpath()
        ctx.addPath(deck)
        ctx.setFillColor(pal.hullTop)
        ctx.setStrokeColor(pal.hullOutline)
        ctx.setLineWidth(0.75)
        ctx.drawPath(using: .fillStroke)

        // Bridge tower & 3 glowing command windows
        ctx.setFillColor(pal.hullDark)
        ctx.fill(CGRect(x: -24.0, y: -3.2, width: 11.0, height: 6.4))
        ctx.setFillColor(accentBright)
        for wy in [-2.0 as CGFloat, -0.4, 1.2] {
            ctx.fill(CGRect(x: -14.2, y: wy, width: 1.6, height: 0.9))
        }

        // Sharp energy trim strips along forward edges
        ctx.setStrokeColor(accent)
        ctx.setLineWidth(1.25)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 38, y: 0.8)); ctx.addLine(to: CGPoint(x: 6, y: 6.2))
        ctx.move(to: CGPoint(x: 38, y: -0.8)); ctx.addLine(to: CGPoint(x: 6, y: -6.2))
        ctx.strokePath()

        drawNavBeacon(ctx: ctx, x: -14, y: 12.6, isGreen: true, navOn: navOn)
        drawNavBeacon(ctx: ctx, x: -14, y: -12.6, isGreen: false, navOn: navOn)
    }

    private static func drawInterceptor(ctx: CGContext, pal: TacticalPalette, accent: CGColor, accentBright: CGColor, navOn: Bool) {
        let ship = CGMutablePath()
        ship.move(to: CGPoint(x: 10.5, y: 0.0))
        ship.addLine(to: CGPoint(x: 1.5, y: 2.2))
        ship.addLine(to: CGPoint(x: -8.5, y: 8.6))
        ship.addLine(to: CGPoint(x: -5.8, y: 2.0))
        ship.addLine(to: CGPoint(x: -9.5, y: 1.4))
        ship.addLine(to: CGPoint(x: -9.5, y: -1.4))
        ship.addLine(to: CGPoint(x: -5.8, y: -2.0))
        ship.addLine(to: CGPoint(x: -8.5, y: -8.6))
        ship.addLine(to: CGPoint(x: 1.5, y: -2.2))
        ship.closeSubpath()

        ctx.saveGState()
        ctx.addPath(ship)
        ctx.clip()
        if let g = CGGradient(colorsSpace: nativeColorSpace, colors: [pal.hullDark, pal.hullTop] as CFArray, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: -8), end: CGPoint(x: 0, y: 8), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        ctx.addPath(ship)
        ctx.setStrokeColor(pal.hullOutline)
        ctx.setLineWidth(0.7)
        ctx.strokePath()

        ctx.setStrokeColor(accent)
        ctx.setLineWidth(1.0)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 1.5, y: 2.4)); ctx.addLine(to: CGPoint(x: -8.2, y: 8.2))
        ctx.move(to: CGPoint(x: 1.5, y: -2.4)); ctx.addLine(to: CGPoint(x: -8.2, y: -8.2))
        ctx.strokePath()

        ctx.setFillColor(accentBright)
        ctx.fillEllipse(in: CGRect(x: 2.0, y: -1.0, width: 4.5, height: 2.0))
        ctx.fill(CGRect(x: -10.5, y: -1.0, width: 1.5, height: 2.0))
        if navOn {
            drawNavBeacon(ctx: ctx, x: -8.2, y: 8.2, isGreen: true, navOn: true)
        }
    }

    private static func drawFreighter(ctx: CGContext, pal: TacticalPalette, accent: CGColor, accentBright: CGColor, navOn: Bool) {
        // Rear industrial thruster block
        ctx.setFillColor(pal.hullDark)
        ctx.fill(CGRect(x: -23.0, y: -3.5, width: 5.0, height: 7.0))
        ctx.setFillColor(accentBright)
        ctx.fill(CGRect(x: -24.2, y: -2.2, width: 1.8, height: 4.4))

        // Long spine chassis
        ctx.setFillColor(pal.hullMid)
        ctx.fill(CGRect(x: -18.5, y: -2.2, width: 34.0, height: 4.4))

        // 3 Lit Cargo Container Pods along spine
        let podWarm = NSColor(srgbRed: 1.0, green: 0.84, blue: 0.42, alpha: 0.94).cgColor
        for px in [-14.5 as CGFloat, -6.0, 2.5] {
            for py in [-6.8 as CGFloat, 2.4] {
                let pod = CGRect(x: px, y: py, width: 6.8, height: 4.4)
                ctx.setFillColor(py > 0 ? pal.hullTop : pal.hullDark)
                ctx.fill(pod)
                ctx.setStrokeColor(pal.hullOutline)
                ctx.setLineWidth(0.65)
                ctx.stroke(pod)
                ctx.setFillColor(py > 0 ? accent : podWarm)
                ctx.fill(CGRect(x: px + 1.5, y: py + 1.5, width: 1.8, height: 1.2))
            }
        }

        // Blunt armored industrial cockpit prow
        let prow = CGMutablePath()
        prow.move(to: CGPoint(x: 23.0, y: 0.0))
        prow.addLine(to: CGPoint(x: 16.0, y: 5.2))
        prow.addLine(to: CGPoint(x: 11.0, y: 5.2))
        prow.addLine(to: CGPoint(x: 11.0, y: -5.2))
        prow.addLine(to: CGPoint(x: 16.0, y: -5.2))
        prow.closeSubpath()
        ctx.addPath(prow)
        ctx.setFillColor(pal.hullTop)
        ctx.setStrokeColor(pal.hullOutline)
        ctx.setLineWidth(0.8)
        ctx.drawPath(using: .fillStroke)

        ctx.setFillColor(accentBright)
        ctx.fill(CGRect(x: 16.5, y: -2.0, width: 3.2, height: 4.0))
        drawNavBeacon(ctx: ctx, x: 13.0, y: 5.4, isGreen: true, navOn: navOn)
    }

    private static func drawSatellite(ctx: CGContext, pal: TacticalPalette, accent: CGColor, navOn: Bool) {
        let solarBlue = NSColor(srgbRed: 0.10, green: 0.30, blue: 0.68, alpha: 0.96).cgColor
        let solarGrid = NSColor(srgbRed: 0.45, green: 0.78, blue: 0.98, alpha: 0.75).cgColor
        let goldFoil = NSColor(srgbRed: 0.92, green: 0.72, blue: 0.22, alpha: 1.0).cgColor

        // Solar boom strut along Y (perpendicular to flight +X)
        ctx.setStrokeColor(pal.hullTop)
        ctx.setLineWidth(1.6)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0, y: -17)); ctx.addLine(to: CGPoint(x: 0, y: 17))
        ctx.strokePath()

        // Upper & lower gridded solar wings
        for py in [-17.5 as CGFloat, 6.5] {
            let panel = CGRect(x: -6.5, y: py, width: 13.0, height: 11.0)
            ctx.setFillColor(solarBlue)
            ctx.fill(panel)
            ctx.setStrokeColor(pal.hullTop)
            ctx.setLineWidth(0.85)
            ctx.stroke(panel)
            ctx.setStrokeColor(solarGrid)
            ctx.setLineWidth(0.5)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: -2.2, y: py)); ctx.addLine(to: CGPoint(x: -2.2, y: py + 11))
            ctx.move(to: CGPoint(x: 2.2, y: py)); ctx.addLine(to: CGPoint(x: 2.2, y: py + 11))
            ctx.move(to: CGPoint(x: -6.5, y: py + 5.5)); ctx.addLine(to: CGPoint(x: 6.5, y: py + 5.5))
            ctx.strokePath()
        }

        // Gold/Titanium core bus
        let bus = CGRect(x: -5.5, y: -4.5, width: 11.0, height: 9.0)
        ctx.setFillColor(goldFoil)
        ctx.fill(bus)
        ctx.setStrokeColor(pal.hullOutline)
        ctx.setLineWidth(0.85)
        ctx.stroke(bus)

        // Forward dish & antenna
        ctx.beginPath()
        ctx.addArc(center: CGPoint(x: 9.0, y: 0), radius: 4.5, startAngle: .pi * 0.65, endAngle: .pi * 1.35, clockwise: false)
        ctx.closePath()
        ctx.setFillColor(pal.hullTop)
        ctx.setStrokeColor(pal.hullOutline)
        ctx.drawPath(using: .fillStroke)

        ctx.setFillColor(accent)
        ctx.fillEllipse(in: CGRect(x: -1.5, y: -1.5, width: 3.0, height: 3.0))
        drawNavBeacon(ctx: ctx, x: -5.5, y: 0, isGreen: false, navOn: navOn)
    }

    private static func drawMiner(ctx: CGContext, pal: TacticalPalette, accent: CGColor, accentBright: CGColor, navOn: Bool) {
        let hazardAmber = NSColor(srgbRed: 0.96, green: 0.66, blue: 0.16, alpha: 1.0).cgColor

        // Forward twin industrial laser prongs
        ctx.setStrokeColor(pal.hullTop)
        ctx.setLineWidth(1.8)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 5, y: 3.8)); ctx.addLine(to: CGPoint(x: 13.5, y: 2.2))
        ctx.move(to: CGPoint(x: 5, y: -3.8)); ctx.addLine(to: CGPoint(x: 13.5, y: -2.2))
        ctx.strokePath()
        ctx.setFillColor(accentBright)
        ctx.fillEllipse(in: CGRect(x: 12.2, y: 1.2, width: 2.2, height: 2.2))
        ctx.fillEllipse(in: CGRect(x: 12.2, y: -3.4, width: 2.2, height: 2.2))

        // Compact boxy industrial mining frame
        let body = CGRect(x: -10.5, y: -5.5, width: 17.5, height: 11.0)
        ctx.setFillColor(pal.hullMid)
        ctx.fill(body)
        ctx.setFillColor(hazardAmber)
        ctx.fill(CGRect(x: -8.0, y: -5.5, width: 3.5, height: 11.0))
        ctx.setStrokeColor(pal.hullOutline)
        ctx.setLineWidth(0.85)
        ctx.stroke(body)

        ctx.setFillColor(accent)
        ctx.fill(CGRect(x: 0.5, y: -2.5, width: 4.5, height: 5.0))
        ctx.setFillColor(accentBright)
        ctx.fill(CGRect(x: -12.0, y: -3.2, width: 1.6, height: 6.4))
        drawNavBeacon(ctx: ctx, x: -9.5, y: 5.2, isGreen: true, navOn: navOn)
    }

    private static func drawRaider(ctx: CGContext, pal: TacticalPalette, accent: CGColor, accentBright: CGColor, navOn: Bool) {
        // Forward-swept sleek hostile scout silhouette
        let craft = CGMutablePath()
        craft.move(to: CGPoint(x: 12.0, y: 0.0))
        craft.addLine(to: CGPoint(x: 0.0, y: 2.8))
        craft.addLine(to: CGPoint(x: 5.0, y: 8.4))
        craft.addLine(to: CGPoint(x: -6.5, y: 4.2))
        craft.addLine(to: CGPoint(x: -11.0, y: 1.8))
        craft.addLine(to: CGPoint(x: -11.0, y: -1.8))
        craft.addLine(to: CGPoint(x: -6.5, y: -4.2))
        craft.addLine(to: CGPoint(x: 5.0, y: -8.4))
        craft.addLine(to: CGPoint(x: 0.0, y: -2.8))
        craft.closeSubpath()

        ctx.saveGState()
        ctx.addPath(craft)
        ctx.clip()
        if let g = CGGradient(colorsSpace: nativeColorSpace, colors: [pal.hullDark, pal.hullMid] as CFArray, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: -8), end: CGPoint(x: 0, y: 8), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        ctx.addPath(craft)
        ctx.setStrokeColor(accent)
        ctx.setLineWidth(1.0)
        ctx.strokePath()

        ctx.setFillColor(accentBright)
        ctx.fillEllipse(in: CGRect(x: 2.0, y: -1.2, width: 5.2, height: 2.4))
        drawNavBeacon(ctx: ctx, x: -10.5, y: 0, isGreen: false, navOn: navOn)
    }

    // MARK: - Cached FX & Environment CGImages (2x Retina)
    static func cachedAsteroidSprite(variant: Int, config: SpaceConfig) -> CGImage? {
        let pal = currentPalette(for: config)
        if asteroidPaletteKey != pal.key {
            asteroidCache.removeAll()
            asteroidPaletteKey = pal.key
        }
        let v = abs(variant) % 3
        if let hit = asteroidCache[v] { return hit }

        let size = 44
        let scale: CGFloat = 2.0
        let polygons: [[CGPoint]] = [
            [CGPoint(x: 22, y: 40), CGPoint(x: 35, y: 35), CGPoint(x: 41, y: 22), CGPoint(x: 34, y: 9), CGPoint(x: 21, y: 5), CGPoint(x: 9, y: 11), CGPoint(x: 5, y: 24), CGPoint(x: 11, y: 36)],
            [CGPoint(x: 17, y: 39), CGPoint(x: 33, y: 37), CGPoint(x: 40, y: 24), CGPoint(x: 32, y: 9), CGPoint(x: 18, y: 6), CGPoint(x: 6, y: 15), CGPoint(x: 7, y: 30)],
            [CGPoint(x: 25, y: 40), CGPoint(x: 38, y: 31), CGPoint(x: 39, y: 15), CGPoint(x: 27, y: 5), CGPoint(x: 12, y: 8), CGPoint(x: 6, y: 20), CGPoint(x: 10, y: 34)]
        ]

        guard let ctx = CGContext(
            data: nil, width: size * Int(scale), height: size * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)

        let poly = polygons[v]
        let path = CGMutablePath()
        for (i, pt) in poly.enumerated() {
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        if let g = CGGradient(colorsSpace: nativeColorSpace, colors: [pal.hullDark, pal.hullMid, pal.hullTop] as CFArray, locations: [0.0, 0.55, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 36, y: 8), end: CGPoint(x: 10, y: 38), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }

        // Crisp angular facet split
        ctx.beginPath()
        ctx.move(to: poly[0]); ctx.addLine(to: CGPoint(x: 22, y: 22)); ctx.addLine(to: poly[poly.count / 2]); ctx.addLine(to: poly[poly.count - 1])
        ctx.closePath()
        ctx.setFillColor(NSColor.black.withAlphaComponent(0.24).cgColor)
        ctx.fillPath()

        // Craters & glowing ore seam
        ctx.setFillColor(NSColor(srgbRed: 0.12, green: 0.15, blue: 0.22, alpha: 0.72).cgColor)
        ctx.fillEllipse(in: CGRect(x: 14 + CGFloat(v) * 2, y: 23, width: 7.5, height: 6.0))
        ctx.fillEllipse(in: CGRect(x: 26, y: 14, width: 5.2, height: 4.5))

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 16, y: 16)); ctx.addLine(to: CGPoint(x: 23, y: 22)); ctx.addLine(to: CGPoint(x: 29, y: 28))
        ctx.setStrokeColor(pal.primaryBright)
        ctx.setLineWidth(1.2)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.addPath(path)
        ctx.setStrokeColor(pal.hullOutline)
        ctx.setLineWidth(1.0)
        ctx.setLineJoin(.round)
        ctx.strokePath()

        if let img = ctx.makeImage() {
            asteroidCache[v] = img
            return img
        }
        return nil
    }

    static func cachedFragmentSprite() -> CGImage? {
        if let hit = fragmentCache { return hit }
        let size = 16
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: size * Int(scale), height: size * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 8, y: 14)); ctx.addLine(to: CGPoint(x: 14, y: 9)); ctx.addLine(to: CGPoint(x: 11, y: 3))
        ctx.addLine(to: CGPoint(x: 4, y: 4)); ctx.addLine(to: CGPoint(x: 2, y: 10))
        ctx.closePath()
        ctx.setFillColor(NSColor(srgbRed: 0.65, green: 0.72, blue: 0.82, alpha: 1.0).cgColor)
        ctx.setStrokeColor(NSColor(srgbRed: 1.0, green: 0.72, blue: 0.35, alpha: 0.90).cgColor)
        ctx.setLineWidth(0.9)
        ctx.drawPath(using: .fillStroke)
        fragmentCache = ctx.makeImage()
        return fragmentCache
    }

    static func cachedWarpGateSprite(config: SpaceConfig) -> CGImage? {
        let pal = currentPalette(for: config)
        if warpPaletteKey != pal.key { warpGateCache = nil; warpPaletteKey = pal.key }
        if let hit = warpGateCache { return hit }

        let size = 56
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: size * Int(scale), height: size * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let c = CGPoint(x: 28, y: 28)

        if let glow = CGGradient(colorsSpace: nativeColorSpace, colors: [NSColor.white.cgColor, pal.primary, NSColor.clear.cgColor] as CFArray, locations: [0.0, 0.36, 1.0]) {
            ctx.drawRadialGradient(glow, startCenter: c, startRadius: 0, endCenter: c, endRadius: 24, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }

        // Crisp geometric hexagonal warp ring
        ctx.beginPath()
        for k in 0..<6 {
            let ang = CGFloat(k) * (.pi / 3.0)
            let px = c.x + cos(ang) * 20.0
            let py = c.y + sin(ang) * 20.0
            if k == 0 { ctx.move(to: CGPoint(x: px, y: py)) } else { ctx.addLine(to: CGPoint(x: px, y: py)) }
        }
        ctx.closePath()
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.92).cgColor)
        ctx.setLineWidth(1.6)
        ctx.strokePath()

        ctx.setStrokeColor(pal.primaryBright)
        ctx.setLineWidth(1.2)
        ctx.strokeEllipse(in: CGRect(x: c.x - 13, y: c.y - 13, width: 26, height: 26))

        warpGateCache = ctx.makeImage()
        return warpGateCache
    }

    static func cachedShockwaveSprite(isShield: Bool) -> CGImage? {
        if isShield, let hit = shieldCache { return hit }
        if !isShield, let hit = shockwaveCache { return hit }
        let size = 48
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: size * Int(scale), height: size * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        if isShield {
            ctx.setFillColor(NSColor(srgbRed: 0.25, green: 0.88, blue: 1.0, alpha: 0.16).cgColor)
            ctx.fillEllipse(in: CGRect(x: 4, y: 4, width: 40, height: 40))
            ctx.setStrokeColor(NSColor(srgbRed: 0.55, green: 0.94, blue: 1.0, alpha: 0.88).cgColor)
            ctx.setLineWidth(1.5)
            ctx.strokeEllipse(in: CGRect(x: 4, y: 4, width: 40, height: 40))
            shieldCache = ctx.makeImage()
            return shieldCache
        } else {
            ctx.setStrokeColor(NSColor(srgbRed: 1.0, green: 0.82, blue: 0.42, alpha: 0.90).cgColor)
            ctx.setLineWidth(1.6)
            ctx.strokeEllipse(in: CGRect(x: 3, y: 3, width: 42, height: 42))
            shockwaveCache = ctx.makeImage()
            return shockwaveCache
        }
    }

    static func cachedIonDotSprite(config: SpaceConfig, useSecondary: Bool) -> CGImage? {
        let pal = currentPalette(for: config)
        let key = "\(pal.key)|\(useSecondary)"
        if let hit = ionDotCache[key] { return hit }
        let size = 16
        guard let ctx = CGContext(
            data: nil, width: size, height: size,
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        let c = CGPoint(x: 8, y: 8)
        let col = useSecondary ? pal.secondary : pal.primary
        if let g = CGGradient(colorsSpace: nativeColorSpace, colors: [NSColor.white.cgColor, col, NSColor.clear.cgColor] as CFArray, locations: [0.0, 0.35, 1.0]) {
            ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: 8, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        let img = ctx.makeImage()
        ionDotCache[key] = img
        return img
    }

    static func cachedStarSprite(near: Bool) -> CGImage? {
        if near, let hit = starNearCache { return hit }
        if !near, let hit = starFarCache { return hit }
        let size = 24
        guard let ctx = CGContext(
            data: nil, width: size, height: size,
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        let c = CGPoint(x: 12, y: 12)
        if near {
            if let glow = CGGradient(colorsSpace: nativeColorSpace, colors: [NSColor.white.cgColor, NSColor(srgbRed: 0.65, green: 0.88, blue: 1.0, alpha: 0.36).cgColor, NSColor.clear.cgColor] as CFArray, locations: [0.0, 0.4, 1.0]) {
                ctx.drawRadialGradient(glow, startCenter: c, startRadius: 0, endCenter: c, endRadius: 11, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            ctx.beginPath()
            ctx.move(to: CGPoint(x: 12, y: 2)); ctx.addQuadCurve(to: CGPoint(x: 22, y: 12), control: CGPoint(x: 13.5, y: 10.5))
            ctx.addQuadCurve(to: CGPoint(x: 12, y: 22), control: CGPoint(x: 13.5, y: 13.5))
            ctx.addQuadCurve(to: CGPoint(x: 2, y: 12), control: CGPoint(x: 10.5, y: 13.5))
            ctx.addQuadCurve(to: CGPoint(x: 12, y: 2), control: CGPoint(x: 10.5, y: 10.5))
            ctx.closePath()
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.fillPath()
            starNearCache = ctx.makeImage()
            return starNearCache
        } else {
            if let glow = CGGradient(colorsSpace: nativeColorSpace, colors: [NSColor.white.withAlphaComponent(0.9).cgColor, NSColor(srgbRed: 0.78, green: 0.86, blue: 1.0, alpha: 0.35).cgColor, NSColor.clear.cgColor] as CFArray, locations: [0.0, 0.4, 1.0]) {
                ctx.drawRadialGradient(glow, startCenter: c, startRadius: 0, endCenter: c, endRadius: 9, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            starFarCache = ctx.makeImage()
            return starFarCache
        }
    }

    static func cachedCometSprite() -> CGImage? {
        if let hit = cometCache { return hit }
        let w = 96, h = 20
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let cy: CGFloat = 10, headX: CGFloat = 86

        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: 2, y: cy)); tail.addLine(to: CGPoint(x: headX, y: cy + 3.8)); tail.addLine(to: CGPoint(x: headX, y: cy - 3.8)); tail.closeSubpath()
        ctx.saveGState()
        ctx.addPath(tail)
        ctx.clip()
        if let g = CGGradient(colorsSpace: nativeColorSpace, colors: [
            NSColor.clear.cgColor,
            NSColor(srgbRed: 0.30, green: 0.85, blue: 0.98, alpha: 0.32).cgColor,
            NSColor(srgbRed: 0.74, green: 0.96, blue: 1.0, alpha: 0.85).cgColor,
            NSColor.white.cgColor
        ] as CFArray, locations: [0.0, 0.42, 0.82, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 2, y: cy), end: CGPoint(x: headX, y: cy), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        if let halo = CGGradient(colorsSpace: nativeColorSpace, colors: [NSColor.white.cgColor, NSColor(srgbRed: 0.56, green: 0.94, blue: 1.0, alpha: 0.65).cgColor, NSColor.clear.cgColor] as CFArray, locations: [0.0, 0.42, 1.0]) {
            ctx.drawRadialGradient(halo, startCenter: CGPoint(x: headX, y: cy), startRadius: 0, endCenter: CGPoint(x: headX, y: cy), endRadius: 8.5, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillEllipse(in: CGRect(x: headX - 2.6, y: cy - 2.6, width: 5.2, height: 5.2))
        cometCache = ctx.makeImage()
        return cometCache
    }

    static func cachedBoltSprite(config: SpaceConfig) -> CGImage? {
        let pal = currentPalette(for: config)
        if boltPaletteKey != pal.key { boltCache = nil; boltPaletteKey = pal.key }
        if let hit = boltCache { return hit }
        let w = 18, h = 6
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        ctx.setFillColor(pal.primary)
        ctx.fill(CGRect(x: 1, y: 1.2, width: 16, height: 3.6))
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fill(CGRect(x: 4, y: 2.1, width: 12, height: 1.8))
        boltCache = ctx.makeImage()
        return boltCache
    }

    static func cachedLaserSprite(config: SpaceConfig) -> CGImage? {
        let pal = currentPalette(for: config)
        if laserPaletteKey != pal.key { laserSegmentCache = nil; laserPaletteKey = pal.key }
        if let hit = laserSegmentCache { return hit }
        let w = 32, h = 8
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        ctx.setFillColor(pal.primary)
        ctx.fill(CGRect(x: 0, y: 1.5, width: 32, height: 5.0))
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fill(CGRect(x: 0, y: 3.0, width: 32, height: 2.0))
        laserSegmentCache = ctx.makeImage()
        return laserSegmentCache
    }
}

// MARK: - SpaceView (Pure Hardware CALayer Sprite Pooling)
final class SpaceView: NSView {
    let engine: SpaceEngine
    private var starLayers: [CALayer] = []
    private var cometLayers: [CALayer] = []
    private var ionLayers: [CALayer] = []
    private var asteroidLayers: [CALayer] = []
    private var fragmentLayers: [CALayer] = []
    private var shipLayers: [CALayer] = []
    private var warpLayers: [CALayer] = []
    private var laserLayers: [CALayer] = []
    private var boltLayers: [CALayer] = []
    private var shockwaveLayers: [CALayer] = []
    private var sparkLayers: [CALayer] = []

    init(frame: NSRect, engine: SpaceEngine) {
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

    private func syncPool(_ layers: inout [CALayer], count: Int, root: CALayer, configureNew: (CALayer) -> Void) {
        while layers.count < count {
            let l = CALayer()
            configureNew(l)
            root.addSublayer(l)
            layers.append(l)
        }
    }

    func syncVectorLayers() {
        guard let rootLayer = self.layer else { return }
        let w = bounds.width
        let h = bounds.height

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let showAmbient = engine.config.enableAmbientSpace

        // 1. Parallax 2-Layer Starfield
        let stars = showAmbient ? engine.stars : []
        syncPool(&starLayers, count: stars.count, root: rootLayer) { l in l.zPosition = -28 }
        for i in 0..<starLayers.count {
            let l = starLayers[i]
            if i < stars.count {
                let st = stars[i]
                if l.isHidden { l.isHidden = false }
                if let img = SpaceEngine.cachedStarSprite(near: st.nearLayer), l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                let pOff = st.nearLayer ? engine.parallaxOffsetNear : engine.parallaxOffsetFar
                let sz = st.size * 1.5
                l.bounds = CGRect(x: 0, y: 0, width: sz, height: sz)
                l.position = CGPoint(x: st.baseXFrac * w + pOff.x, y: st.baseYFrac * h + pOff.y)
                l.zPosition = st.nearLayer ? -24 : -28
                l.opacity = Float(0.48 + 0.36 * sin(st.phase * 1.3))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 2. Comets
        let comets = showAmbient ? engine.comets : []
        syncPool(&cometLayers, count: comets.count, root: rootLayer) { l in
            l.bounds = CGRect(x: 0, y: 0, width: 96, height: 20)
            l.anchorPoint = CGPoint(x: 0.90, y: 0.5)
            l.contents = SpaceEngine.cachedCometSprite()
            l.contentsScale = 2.0
            l.zPosition = -18
        }
        for i in 0..<cometLayers.count {
            let l = cometLayers[i]
            if i < comets.count {
                let cm = comets[i]
                if l.isHidden { l.isHidden = false }
                l.position = CGPoint(x: cm.x, y: cm.y)
                var t = CATransform3DMakeRotation(cm.angle, 0, 0, 1)
                t = CATransform3DScale(t, cm.scale, cm.scale, 1.0)
                l.transform = t
                let fade = min(1.0, min(cm.age / 0.5, (cm.maxAge - cm.age) / 0.8))
                l.opacity = Float(max(0.0, fade) * 0.92)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 3. Fading Ion Engine Trails
        let dots = engine.ionDots
        syncPool(&ionLayers, count: dots.count, root: rootLayer) { l in l.zPosition = -4 }
        for i in 0..<ionLayers.count {
            let l = ionLayers[i]
            if i < dots.count {
                let d = dots[i]
                if l.isHidden { l.isHidden = false }
                if let img = SpaceEngine.cachedIonDotSprite(config: engine.config, useSecondary: d.useSecondary),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                let p = CGFloat(min(1.0, d.age / d.maxAge))
                let sz = d.size * (1.1 - 0.55 * p)
                l.bounds = CGRect(x: 0, y: 0, width: sz, height: sz)
                l.position = CGPoint(x: d.x, y: d.y)
                l.opacity = Float((1.0 - p) * 0.65)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4. Drifting Asteroids
        let asteroids = engine.asteroids
        syncPool(&asteroidLayers, count: asteroids.count, root: rootLayer) { l in
            l.bounds = CGRect(x: 0, y: 0, width: 44, height: 44)
            l.contentsScale = 2.0
            l.zPosition = -6
        }
        for i in 0..<asteroidLayers.count {
            let l = asteroidLayers[i]
            if i < asteroids.count {
                let ast = asteroids[i]
                if l.isHidden { l.isHidden = false }
                if let img = SpaceEngine.cachedAsteroidSprite(variant: ast.variant, config: engine.config),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: ast.x, y: ast.y)
                var t = CATransform3DMakeRotation(ast.angle, 0, 0, 1)
                t = CATransform3DScale(t, ast.scale, ast.scale, 1.0)
                l.transform = t
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 5. Shattered Asteroid Fragments
        let frags = engine.fragments
        syncPool(&fragmentLayers, count: frags.count, root: rootLayer) { l in
            l.bounds = CGRect(x: 0, y: 0, width: 16, height: 16)
            l.contents = SpaceEngine.cachedFragmentSprite()
            l.contentsScale = 2.0
            l.zPosition = 0.2
        }
        for i in 0..<fragmentLayers.count {
            let l = fragmentLayers[i]
            if i < frags.count {
                let f = frags[i]
                if l.isHidden { l.isHidden = false }
                l.position = CGPoint(x: f.x, y: f.y)
                var t = CATransform3DMakeRotation(f.angle, 0, 0, 1)
                t = CATransform3DScale(t, f.scale, f.scale, 1.0)
                l.transform = t
                l.opacity = Float(max(0.0, 1.0 - f.age / f.maxAge))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 6. All Starships (Rotated strictly by atan2 velocity angle, NO scaleX flip!)
        let ships = engine.ships
        syncPool(&shipLayers, count: ships.count, root: rootLayer) { l in
            l.contentsScale = 2.0
            l.minificationFilter = .linear
            l.magnificationFilter = .linear
        }
        for i in 0..<shipLayers.count {
            let l = shipLayers[i]
            if i < ships.count {
                let s = ships[i]
                let navOn = (Int(s.navTimer * 2.0) % 2 == 0)
                if let sprite = SpaceEngine.cachedShipSprite(kind: s.kind, config: engine.config, useSecondary: s.useSecondaryColor, navOn: navOn) {
                    if l.isHidden { l.isHidden = false }
                    if l.contents as AnyObject? !== sprite.image as AnyObject {
                        l.contents = sprite.image
                    }
                    l.bounds = CGRect(origin: .zero, size: sprite.size)
                    l.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                    l.position = CGPoint(x: s.x, y: s.y)
                    l.zPosition = s.depth

                    let depthAlpha = 0.86 + ((s.depth - 0.84) / 0.28) * 0.14
                    let warpAlpha = s.warpFadeIn > 0 ? max(0.15, 1.0 - s.warpFadeIn / 0.55) : 1.0
                    l.opacity = Float(depthAlpha * CGFloat(warpAlpha))

                    var t = CATransform3DMakeRotation(s.angle, 0, 0, 1)
                    t = CATransform3DScale(t, s.depth, s.depth, 1.0)
                    l.transform = t
                } else if !l.isHidden {
                    l.isHidden = true
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 7. Mining & Shatter Laser Beams
        let beams = engine.laserBeams
        syncPool(&laserLayers, count: beams.count, root: rootLayer) { l in
            l.anchorPoint = CGPoint(x: 0.0, y: 0.5)
            l.contentsScale = 2.0
            l.zPosition = 0.4
        }
        for i in 0..<laserLayers.count {
            let l = laserLayers[i]
            if i < beams.count {
                let b = beams[i]
                if l.isHidden { l.isHidden = false }
                if let img = SpaceEngine.cachedLaserSprite(config: engine.config), l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                let dx = b.x2 - b.x1, dy = b.y2 - b.y1
                let len = max(1, hypot(dx, dy))
                let ang = atan2(dy, dx)
                l.bounds = CGRect(x: 0, y: 0, width: len, height: b.isMining ? 3.0 : 4.2)
                l.position = CGPoint(x: b.x1, y: b.y1)
                l.transform = CATransform3DMakeRotation(ang, 0, 0, 1)
                l.opacity = Float(b.isMining ? 0.65 : max(0.0, 1.0 - b.age / b.duration))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 8. Skirmish Energy Pulse Bolts
        let bolts = engine.bolts
        syncPool(&boltLayers, count: bolts.count, root: rootLayer) { l in
            l.bounds = CGRect(x: 0, y: 0, width: 18, height: 6)
            l.contentsScale = 2.0
            l.zPosition = 0.5
        }
        for i in 0..<boltLayers.count {
            let l = boltLayers[i]
            if i < bolts.count {
                let b = bolts[i]
                if l.isHidden { l.isHidden = false }
                if let img = SpaceEngine.cachedBoltSprite(config: engine.config), l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: b.x, y: b.y)
                l.transform = CATransform3DMakeRotation(b.angle, 0, 0, 1)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 9. Warp Jump Gates
        let gates = engine.warpGates
        syncPool(&warpLayers, count: gates.count, root: rootLayer) { l in
            l.bounds = CGRect(x: 0, y: 0, width: 56, height: 56)
            l.contentsScale = 2.0
            l.zPosition = 1.4
        }
        for i in 0..<warpLayers.count {
            let l = warpLayers[i]
            if i < gates.count {
                let g = gates[i]
                if l.isHidden { l.isHidden = false }
                if let img = SpaceEngine.cachedWarpGateSprite(config: engine.config), l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                let p = CGFloat(min(1.0, g.age / g.duration))
                let sc = g.scale * (p < 0.35 ? (0.3 + (p / 0.35) * 0.9) : (1.2 - (p - 0.35) * 0.7))
                l.position = CGPoint(x: g.x, y: g.y)
                var t = CATransform3DMakeRotation(g.angle + p * 1.4, 0, 0, 1)
                t = CATransform3DScale(t, sc, sc, 1.0)
                l.transform = t
                l.opacity = Float(sin(p * .pi) * 0.96)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 10. Shockwaves & Shield Flashes
        let waves = engine.shockwaves
        syncPool(&shockwaveLayers, count: waves.count, root: rootLayer) { l in
            l.bounds = CGRect(x: 0, y: 0, width: 48, height: 48)
            l.contentsScale = 2.0
            l.zPosition = 1.2
        }
        for i in 0..<shockwaveLayers.count {
            let l = shockwaveLayers[i]
            if i < waves.count {
                let sw = waves[i]
                if l.isHidden { l.isHidden = false }
                if let img = SpaceEngine.cachedShockwaveSprite(isShield: sw.isShield), l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                let p = CGFloat(min(1.0, sw.age / sw.duration))
                let sc = 0.35 + (sw.maxScale - 0.35) * p
                l.position = CGPoint(x: sw.x, y: sw.y)
                l.transform = CATransform3DMakeScale(sc, sc, 1.0)
                l.opacity = Float((1.0 - p) * 0.90)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 11. Mining Sparks
        let sparks = engine.sparks
        syncPool(&sparkLayers, count: sparks.count, root: rootLayer) { l in l.zPosition = 1.3 }
        for i in 0..<sparkLayers.count {
            let l = sparkLayers[i]
            if i < sparks.count {
                let sp = sparks[i]
                if l.isHidden { l.isHidden = false }
                if let img = SpaceEngine.cachedIonDotSprite(config: engine.config, useSecondary: true), l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.bounds = CGRect(x: 0, y: 0, width: sp.size, height: sp.size)
                l.position = CGPoint(x: sp.x, y: sp.y)
                l.opacity = Float(max(0.0, 1.0 - sp.age / sp.maxAge))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        CATransaction.commit()
    }
}

// MARK: - Minimalist Vector Menu Bar Icon (Tilted Ringed Planet & Star)
func makeMenuBarSpaceIcon() -> NSImage {
    let size = NSSize(width: 18, height: 18)
    let img = NSImage(size: size, flipped: false) { _ in
        NSColor.black.setStroke()
        NSColor.black.setFill()

        let cx: CGFloat = 9.0, cy: CGFloat = 9.0
        let planet = NSBezierPath(ovalIn: NSRect(x: cx - 4.0, y: cy - 4.0, width: 8.0, height: 8.0))
        planet.lineWidth = 1.5
        planet.stroke()

        let ring = NSBezierPath()
        ring.lineWidth = 1.45
        ring.lineCapStyle = .round
        ring.move(to: NSPoint(x: 2.2, y: 6.4))
        ring.curve(to: NSPoint(x: 15.8, y: 11.6),
                   controlPoint1: NSPoint(x: 4.5, y: 2.8),
                   controlPoint2: NSPoint(x: 13.5, y: 15.2))
        ring.stroke()

        NSBezierPath(ovalIn: NSRect(x: 2.6, y: 13.2, width: 2.0, height: 2.0)).fill()
        return true
    }
    img.isTemplate = true
    return img
}

// MARK: - Flipped Helper View
final class FlippedView: NSView {
    override var isFlipped: Bool { return true }
}

// MARK: - Space Command Center Control Panel (1-Column, ~400x528pt, VI / EN)
final class SpaceControlController: NSWindowController {
    private var config: SpaceConfig
    private var onConfigChanged: (SpaceConfig, Bool) -> Void
    private var onCallWarpFleet: () -> Void
    private var getActiveCount: () -> (ships: Int, asteroids: Int)

    private var titleLabel: NSTextField!
    private var langSegment: NSSegmentedControl!
    private var enabledCheckbox: NSButton!

    private var displayHeader: NSTextField!
    private var layerLabel: NSTextField!
    private var layerPopup: NSPopUpButton!
    private var areaLabel: NSTextField!
    private var areaPopup: NSPopUpButton!
    private var clickLabel: NSTextField!
    private var clickPopup: NSPopUpButton!
    private var paceLabel: NSTextField!
    private var paceSegment: NSSegmentedControl!

    private var paletteHeader: NSTextField!
    private var paletteLabel: NSTextField!
    private var palettePopup: NSPopUpButton!
    private var customColorWell: NSColorWell!

    private var modulesHeader: NSTextField!
    private var fleetCheck: NSButton!
    private var orbitalCheck: NSButton!
    private var miningCheck: NSButton!
    private var skirmishCheck: NSButton!
    private var ambientCheck: NSButton!
    private var parallaxCheck: NSButton!

    private var warpBtn: NSButton!
    private var resetBtn: NSButton!
    private var footerLabel: NSTextField!

    init(config: SpaceConfig,
         onConfigChanged: @escaping (SpaceConfig, Bool) -> Void,
         onCallWarpFleet: @escaping () -> Void,
         getActiveCount: @escaping () -> (ships: Int, asteroids: Int)) {
        self.config = config
        self.onConfigChanged = onConfigChanged
        self.onCallWarpFleet = onCallWarpFleet
        self.getActiveCount = getActiveCount

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 404, height: 540),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacSpace"
        win.center()
        win.isReleasedWhenClosed = false
        super.init(window: win)

        setupUI()
        refreshUI()
    }

    required init?(coder: NSCoder) { fatalError() }

    func refreshStats() {
        let l = L10n(lang: config.language)
        let st = getActiveCount()
        footerLabel.stringValue = l.t(
            "Đang hoạt động: \(st.ships) tàu • \(st.asteroids) thiên thạch • Tự động lưu",
            "Active: \(st.ships) craft • \(st.asteroids) asteroids • Auto-saved"
        )
    }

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
        let fullW: CGFloat = 372

        // Header
        titleLabel = makeLabel("MacSpace", size: 15, bold: true)
        titleLabel.frame = NSRect(x: pad, y: 14, width: 210, height: 24)
        root.addSubview(titleLabel)

        langSegment = NSSegmentedControl(labels: ["Tiếng Việt", "English"], trackingMode: .selectOne, target: self, action: #selector(languageChanged))
        langSegment.frame = NSRect(x: 234, y: 13, width: 154, height: 26)
        root.addSubview(langSegment)

        let div1 = NSBox(frame: NSRect(x: pad, y: 46, width: fullW, height: 1))
        div1.boxType = .separator
        root.addSubview(div1)

        var y: CGFloat = 56
        enabledCheckbox = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        enabledCheckbox.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(enabledCheckbox)
        y += 28

        // Section 1: Display & Interaction
        displayHeader = makeLabel("", size: 12.5, bold: true)
        displayHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(displayHeader)
        y += 24

        let col1W: CGFloat = 134
        let col2X: CGFloat = 154
        let col2W: CGFloat = 234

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
        y += 30

        paceLabel = makeLabel("", size: 12)
        paceLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(paceLabel)
        paceSegment = NSSegmentedControl(labels: ["", "", ""], trackingMode: .selectOne, target: self, action: #selector(controlChanged))
        paceSegment.frame = NSRect(x: col2X, y: y, width: col2W, height: 24)
        root.addSubview(paceSegment)
        y += 32

        let div2 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div2.boxType = .separator
        root.addSubview(div2)
        y += 10

        // Section 2: Fleet Palette
        paletteHeader = makeLabel("", size: 12.5, bold: true)
        paletteHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(paletteHeader)
        y += 24

        paletteLabel = makeLabel("", size: 12)
        paletteLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(paletteLabel)
        palettePopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: 168, height: 24))
        palettePopup.target = self; palettePopup.action = #selector(paletteChanged)
        root.addSubview(palettePopup)

        customColorWell = NSColorWell(frame: NSRect(x: 330, y: y, width: 58, height: 24))
        customColorWell.target = self; customColorWell.action = #selector(paletteChanged)
        root.addSubview(customColorWell)
        y += 32

        let div3 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div3.boxType = .separator
        root.addSubview(div3)
        y += 10

        // Section 3: 6 Module Checkboxes
        modulesHeader = makeLabel("", size: 12.5, bold: true)
        modulesHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(modulesHeader)
        y += 24

        let checks: [(UnsafeMutablePointer<NSButton?>)] = []
        _ = checks
        fleetCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        fleetCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 19); root.addSubview(fleetCheck); y += 22

        orbitalCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        orbitalCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 19); root.addSubview(orbitalCheck); y += 22

        miningCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        miningCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 19); root.addSubview(miningCheck); y += 22

        skirmishCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        skirmishCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 19); root.addSubview(skirmishCheck); y += 22

        ambientCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        ambientCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 19); root.addSubview(ambientCheck); y += 22

        parallaxCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        parallaxCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 19); root.addSubview(parallaxCheck); y += 28

        let div4 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div4.boxType = .separator
        root.addSubview(div4)
        y += 10

        // Footer
        warpBtn = NSButton(title: "", target: self, action: #selector(warpClicked))
        warpBtn.bezelStyle = .rounded
        warpBtn.frame = NSRect(x: pad, y: y, width: 180, height: 28)
        root.addSubview(warpBtn)

        resetBtn = NSButton(title: "", target: self, action: #selector(resetClicked))
        resetBtn.bezelStyle = .rounded
        resetBtn.frame = NSRect(x: 208, y: y, width: 180, height: 28)
        root.addSubview(resetBtn)
        y += 34

        footerLabel = makeLabel("", size: 11, color: .secondaryLabelColor)
        footerLabel.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(footerLabel)
    }

    func refreshUI() {
        let l = L10n(lang: config.language)
        window?.title = l.t("MacSpace — Trạm Chỉ Huy Không Gian", "MacSpace — Space Command Center")
        titleLabel.stringValue = l.t("MacSpace — Trạm Chỉ Huy", "MacSpace — Command")
        langSegment.selectedSegment = (config.language == .vi) ? 0 : 1
        enabledCheckbox.title = l.t("Bật không gian ngoài màn hình", "Enable Desktop Space Simulation")
        enabledCheckbox.state = config.enabled ? .on : .off

        displayHeader.stringValue = l.t("Hiển thị & Tương tác", "Display & Interaction")
        layerLabel.stringValue = l.t("Lớp hiển thị:", "Window Layer:")
        layerPopup.removeAllItems()
        layerPopup.addItems(withTitles: [
            l.t("Nằm sát nền Desktop", "Desktop level (behind apps)"),
            l.t("Nổi trên cửa sổ (Floating)", "Float above windows")
        ])
        layerPopup.selectItem(at: config.windowLayerMode == .desktop ? 0 : 1)

        areaLabel.stringValue = l.t("Vùng không gian:", "Space Area:")
        areaPopup.removeAllItems()
        areaPopup.addItems(withTitles: [
            l.t("Toàn màn hình", "Full screen (above Dock)"),
            l.t("Dải quỹ đạo dưới (240px)", "Lower orbital strip (240px)")
        ])
        areaPopup.selectItem(at: config.spaceAreaMode == .fullScreen ? 0 : 1)

        clickLabel.stringValue = l.t("Khi click Desktop:", "Desktop Click:")
        clickPopup.removeAllItems()
        clickPopup.addItems(withTitles: [
            l.t("Phá thiên thạch / Gọi Warp", "Shatter Asteroid / Warp Gate"),
            l.t("Phóng Sao Chổi", "Launch Comet"),
            l.t("Chỉ quan sát (Tắt)", "Observe only (Off)")
        ])
        switch config.clickAction {
        case .smartSpaceAction: clickPopup.selectItem(at: 0)
        case .launchComet: clickPopup.selectItem(at: 1)
        case .none: clickPopup.selectItem(at: 2)
        }

        paceLabel.stringValue = l.t("Nhịp độ vũ trụ:", "Space Pace:")
        paceSegment.setLabel(l.t("Tĩnh lặng", "Calm"), forSegment: 0)
        paceSegment.setLabel(l.t("Cân bằng", "Balanced"), forSegment: 1)
        paceSegment.setLabel(l.t("Sôi động", "Lively"), forSegment: 2)
        switch config.pace {
        case .calm: paceSegment.selectedSegment = 0
        case .balanced: paceSegment.selectedSegment = 1
        case .lively: paceSegment.selectedSegment = 2
        }

        paletteHeader.stringValue = l.t("Bảng màu Hạm đội", "Fleet Palette")
        paletteLabel.stringValue = l.t("Phối màu:", "Color Theme:")
        palettePopup.removeAllItems()
        palettePopup.addItems(withTitles: [
            "Cyan Sci-Fi",
            l.t("Hoàng Kim Quỹ Đạo", "Orbital Gold"),
            l.t("Tím Tinh Vân", "Nebula Violet"),
            l.t("Tùy chỉnh", "Custom")
        ])
        switch config.fleetPalette {
        case .cyanSciFi: palettePopup.selectItem(at: 0)
        case .orbitalGold: palettePopup.selectItem(at: 1)
        case .nebulaViolet: palettePopup.selectItem(at: 2)
        case .custom: palettePopup.selectItem(at: 3)
        }
        customColorWell.color = NSColor(hex: config.customPrimaryHex)
        customColorWell.isHidden = (config.fleetPalette != .custom)

        modulesHeader.stringValue = l.t("Các Mô-đun Không Gian", "Space Modules")
        fleetCheck.title = l.t("Đoàn Hạm Đội & Hộ Tống chữ V", "Capital Fleet & V-Escort Transit")
        fleetCheck.state = config.enableFleetTransit ? .on : .off

        orbitalCheck.title = l.t("Vệ Tinh & Tàu Vận Tải theo đường cong hành tinh", "Satellites & Freighters along planet curve")
        orbitalCheck.state = config.enableOrbitalTraffic ? .on : .off

        miningCheck.title = l.t("Thiên Thạch & Tàu Khai Thác chiếu tia laser", "Asteroids & Laser Mining Ops")
        miningCheck.state = config.enableMiningOps ? .on : .off

        skirmishCheck.title = l.t("Pha Đánh Chặn & Tia Năng Lượng nhẹ", "Interceptor Skirmish & Energy Bolts")
        skirmishCheck.state = config.enableSkirmish ? .on : .off

        ambientCheck.title = l.t("Sao Chổi & Trường Sao sâu", "Comets & Deep Starfield")
        ambientCheck.state = config.enableAmbientSpace ? .on : .off

        parallaxCheck.title = l.t("Hiệu ứng Parallax chiều sâu theo chuột", "Mouse Depth Parallax Effect")
        parallaxCheck.state = config.enableMouseParallax ? .on : .off

        warpBtn.title = l.t("Gọi Hạm Đội Nhảy Warp", "Call Warp Fleet")
        resetBtn.title = l.t("Khôi phục mặc định", "Restore Defaults")

        refreshStats()
    }

    @objc private func languageChanged() {
        config.language = (langSegment.selectedSegment == 0) ? .vi : .en
        commit(rebuild: false)
        refreshUI()
    }

    @objc private func paletteChanged() {
        switch palettePopup.indexOfSelectedItem {
        case 0: config.fleetPalette = .cyanSciFi
        case 1: config.fleetPalette = .orbitalGold
        case 2: config.fleetPalette = .nebulaViolet
        default: config.fleetPalette = .custom
        }
        config.customPrimaryHex = customColorWell.color.hexString
        customColorWell.isHidden = (config.fleetPalette != .custom)
        commit(rebuild: false)
    }

    @objc private func controlChanged() {
        config.enabled = (enabledCheckbox.state == .on)
        config.windowLayerMode = (layerPopup.indexOfSelectedItem == 0) ? .desktop : .floating
        config.spaceAreaMode = (areaPopup.indexOfSelectedItem == 0) ? .fullScreen : .dockStrip
        switch clickPopup.indexOfSelectedItem {
        case 0: config.clickAction = .smartSpaceAction
        case 1: config.clickAction = .launchComet
        default: config.clickAction = .none
        }
        switch paceSegment.selectedSegment {
        case 0: config.pace = .calm
        case 2: config.pace = .lively
        default: config.pace = .balanced
        }
        config.enableFleetTransit = (fleetCheck.state == .on)
        config.enableOrbitalTraffic = (orbitalCheck.state == .on)
        config.enableMiningOps = (miningCheck.state == .on)
        config.enableSkirmish = (skirmishCheck.state == .on)
        config.enableAmbientSpace = (ambientCheck.state == .on)
        config.enableMouseParallax = (parallaxCheck.state == .on)
        commit(rebuild: false)
    }

    @objc private func warpClicked() {
        onCallWarpFleet()
    }

    @objc private func resetClicked() {
        let lang = config.language
        config = SpaceConfig.defaultConfig()
        config.language = lang
        commit(rebuild: true)
        refreshUI()
    }

    private func commit(rebuild: Bool) {
        config.save()
        onConfigChanged(config, rebuild)
        refreshStats()
    }
}

// MARK: - Main Application Delegate
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var config = SpaceConfig.load()
    private var statusItem: NSStatusItem!
    private var spaceWindow: NSWindow!
    private var spaceEngine: SpaceEngine!
    private var spaceView: SpaceView!
    private var animTimer: Timer?
    private var currentAnimFPS: Double = 0
    private var lastStepTime: CFTimeInterval = CACurrentMediaTime()
    private var screensAsleep: Bool = false
    private var mouseMonitor: Any?
    private var panelController: SpaceControlController?
    private var uiRefreshCounter = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupSpaceWindow()
        setupStatusBar()
        setupMouseMonitor()
        updateAnimationTimerState()

        NotificationCenter.default.addObserver(self, selector: #selector(screenParametersChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(screensDidSleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(screensDidWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        config.save()
        animTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        if let m = mouseMonitor { NSEvent.removeMonitor(m) }
    }

    private func computeSpaceFrame() -> NSRect {
        guard let screen = NSScreen.screens.first else {
            return NSRect(x: 0, y: 60, width: 1280, height: 240)
        }
        let vf = screen.visibleFrame
        switch config.spaceAreaMode {
        case .dockStrip:
            return NSRect(x: vf.minX, y: vf.minY, width: vf.width, height: min(240, vf.height))
        case .fullScreen:
            return vf
        }
    }

    private func applyWindowAttributes() {
        let frame = computeSpaceFrame()
        spaceWindow.setFrame(frame, display: true)
        spaceView.frame = NSRect(origin: .zero, size: frame.size)
        spaceEngine.bounds = spaceView.bounds

        switch config.windowLayerMode {
        case .floating:
            spaceWindow.level = .floating
        case .desktop:
            spaceWindow.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        }

        if config.enabled {
            spaceWindow.orderFrontRegardless()
            spaceEngine.rebuildAmbientIfNeeded()
            spaceView.syncVectorLayers()
        } else {
            spaceWindow.orderOut(nil)
        }
    }

    private func setupSpaceWindow() {
        let frame = computeSpaceFrame()
        spaceWindow = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        spaceWindow.isOpaque = false
        spaceWindow.backgroundColor = .clear
        spaceWindow.hasShadow = false
        spaceWindow.ignoresMouseEvents = true
        spaceWindow.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        spaceEngine = SpaceEngine(bounds: NSRect(origin: .zero, size: frame.size), config: config)
        spaceView = SpaceView(frame: NSRect(origin: .zero, size: frame.size), engine: spaceEngine)
        spaceWindow.contentView = spaceView
        applyWindowAttributes()
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = makeMenuBarSpaceIcon()
        statusItem.button?.imagePosition = .imageOnly
        rebuildStatusMenu()
    }

    private func rebuildStatusMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()

        let openItem = NSMenuItem(title: l.t("Mở Trạm Chỉ Huy...", "Open Command Center..."), action: #selector(openControlPanel), keyEquivalent: ",")
        openItem.target = self; menu.addItem(openItem)

        let warpItem = NSMenuItem(title: l.t("Gọi Hạm Đội Nhảy Warp", "Call Warp Fleet"), action: #selector(callWarpFleet), keyEquivalent: "w")
        warpItem.target = self; menu.addItem(warpItem)

        let cometItem = NSMenuItem(title: l.t("Phóng Sao Chổi", "Launch Comet"), action: #selector(launchCometNow), keyEquivalent: "c")
        cometItem.target = self; menu.addItem(cometItem)

        let toggleItem = NSMenuItem(
            title: config.enabled ? l.t("Tạm ẩn không gian", "Pause / Hide Space") : l.t("Hiện không gian", "Show Space"),
            action: #selector(toggleEnabled),
            keyEquivalent: "h"
        )
        toggleItem.target = self; menu.addItem(toggleItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: l.t("Thoát MacSpace", "Quit MacSpace"), action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self; menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func setupMouseMonitor() {
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            guard let self = self, self.config.enabled, self.config.clickAction != .none else { return }
            let clickLoc = NSEvent.mouseLocation
            if let panelWin = self.panelController?.window, panelWin.isVisible, panelWin.frame.contains(clickLoc) {
                return
            }
            let optionHeld = event.modifierFlags.contains(.option)
            if !optionHeld && !self.isClickOnEmptyDesktop(at: clickLoc) { return }

            guard let win = self.spaceWindow, let view = self.spaceView, win.frame.contains(clickLoc) else { return }
            let winPt = win.convertPoint(fromScreen: clickLoc)
            let local = view.convert(winPt, from: nil)
            if local.x >= 0 && local.x <= view.bounds.width && local.y >= 0 && local.y <= view.bounds.height {
                self.spaceEngine.handleDesktopClick(at: local)
                self.updateAnimationTimerState()
            }
        }
    }

    private func isClickOnEmptyDesktop(at globalAppKitPoint: NSPoint) -> Bool {
        if let panelWin = panelController?.window, panelWin.isVisible, panelWin.frame.contains(globalAppKitPoint) {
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

        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return true
        }
        let myPID = ProcessInfo.processInfo.processIdentifier
        let statusLevel = Int(CGWindowLevelForKey(.statusWindow))
        let ignoredOwners: Set<String> = [
            "MacWorld", "MacFish", "MacForest", "MacSpace", "MacZen", "MacCircuit", "MacRealm", "MacStorm", "MacPond",
            "Dock", "Window Server", "WindowManager", "Wallpaper", "WallpaperAgent",
            "WallpaperImageExtension", "WallpaperVideoExtension", "NotificationCenter",
            "ControlCenter", "Trung tâm điều khiển", "SystemUIServer", "Spotlight", "ScreenSaverEngine"
        ]

        for win in list {
            let pid = win[kCGWindowOwnerPID as String] as? Int32 ?? 0
            if pid == myPID { continue }
            let layer = win[kCGWindowLayer as String] as? Int ?? 0
            if layer < 0 || layer >= statusLevel || layer != 0 { continue }
            let alpha = win[kCGWindowAlpha as String] as? Double ?? 1.0
            if alpha <= 0.05 { continue }

            guard let bDict = win[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: bDict as CFDictionary) else { continue }
            if rect.width <= 1 || rect.height <= 1 { continue }
            if !rect.contains(quartzPoint) { continue }

            let owner = win[kCGWindowOwnerName as String] as? String ?? ""
            let name = win[kCGWindowName as String] as? String ?? ""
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

    private func desiredAnimationFPS() -> Double {
        if !spaceEngine.warpGates.isEmpty || !spaceEngine.laserBeams.isEmpty || !spaceEngine.fragments.isEmpty || !spaceEngine.bolts.isEmpty {
            return 30.0
        }
        if spaceEngine.ships.isEmpty && spaceEngine.asteroids.isEmpty && spaceEngine.comets.isEmpty {
            return 10.0
        }
        return 20.0
    }

    private func updateAnimationTimerState() {
        if screensAsleep || !config.enabled {
            animTimer?.invalidate()
            animTimer = nil
            currentAnimFPS = 0
            return
        }
        let targetFPS = desiredAnimationFPS()
        if animTimer != nil && abs(targetFPS - currentAnimFPS) < 0.1 { return }
        scheduleAnimationTimer(fps: targetFPS)
    }

    private func scheduleAnimationTimer(fps: Double) {
        animTimer?.invalidate()
        currentAnimFPS = fps
        let interval = 1.0 / fps
        lastStepTime = CACurrentMediaTime()
        let t = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self, self.config.enabled, !self.screensAsleep else { return }
            let now = CACurrentMediaTime()
            let dt = min(0.15, max(0.005, now - self.lastStepTime))
            self.lastStepTime = now

            var normMouse: CGPoint? = nil
            if self.config.enableMouseParallax, let scr = NSScreen.screens.first {
                let loc = NSEvent.mouseLocation
                let nx = min(1.0, max(0.0, (loc.x - scr.frame.minX) / max(1, scr.frame.width)))
                let ny = min(1.0, max(0.0, (loc.y - scr.frame.minY) / max(1, scr.frame.height)))
                normMouse = CGPoint(x: nx, y: ny)
            }

            self.spaceEngine.step(dt: dt, normalizedMouse: normMouse)
            self.spaceView.syncVectorLayers()
            self.updateAnimationTimerState()

            self.uiRefreshCounter += 1
            if self.uiRefreshCounter >= 15 {
                self.uiRefreshCounter = 0
                if self.panelController?.window?.isVisible == true {
                    self.panelController?.refreshStats()
                }
            }
        }
        t.tolerance = interval * 0.2
        RunLoop.main.add(t, forMode: .common)
        animTimer = t
    }

    @objc private func screensDidSleep() { screensAsleep = true; updateAnimationTimerState() }
    @objc private func screensDidWake() { screensAsleep = false; lastStepTime = CACurrentMediaTime(); spaceView.syncVectorLayers(); updateAnimationTimerState() }

    @objc private func screenParametersChanged() {
        applyWindowAttributes()
        spaceEngine.rebuildStarfield()
        spaceView.syncVectorLayers()
    }

    @objc private func openControlPanel() {
        if panelController == nil {
            panelController = SpaceControlController(
                config: config,
                onConfigChanged: { [weak self] newConfig, rebuild in
                    guard let self = self else { return }
                    self.config = newConfig
                    self.spaceEngine.updateConfig(newConfig, rebuild: rebuild)
                    self.applyWindowAttributes()
                    self.rebuildStatusMenu()
                    self.updateAnimationTimerState()
                },
                onCallWarpFleet: { [weak self] in
                    self?.callWarpFleet()
                },
                getActiveCount: { [weak self] in
                    guard let self = self else { return (0, 0) }
                    return (self.spaceEngine.ships.count, self.spaceEngine.asteroids.count)
                }
            )
        }
        panelController?.refreshStats()
        panelController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func callWarpFleet() {
        guard config.enabled else { return }
        spaceEngine.spawnFleetFormation()
        updateAnimationTimerState()
    }

    @objc private func launchCometNow() {
        guard config.enabled else { return }
        spaceEngine.spawnComet()
        updateAnimationTimerState()
    }

    @objc private func toggleEnabled() {
        config.enabled.toggle()
        config.save()
        applyWindowAttributes()
        rebuildStatusMenu()
        updateAnimationTimerState()
        panelController?.refreshUI()
    }

    @objc private func quitApp() { NSApp.terminate(nil) }
}

// MARK: - Entry Point
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
