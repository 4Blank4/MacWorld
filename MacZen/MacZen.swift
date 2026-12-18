import Cocoa
import QuartzCore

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

// MARK: - Zen Configuration Models
enum SeasonMode: String, Codable {
    case sakura
    case autumn
    case blend
}

enum WindStrength: String, Codable {
    case calm
    case breeze
    case monsoon

    var baseSpeedScale: CGFloat {
        switch self {
        case .calm: return 0.18
        case .breeze: return 1.0
        case .monsoon: return 2.15
        }
    }
}

enum WindowLayerMode: String, Codable {
    case desktop
    case floating
}

enum ZenAreaMode: String, Codable {
    case fullScreen
    case dockStrip
}

enum ZenClickAction: String, Codable {
    case zenTouch
    case releaseLantern
    case none
}

struct ZenConfig: Codable {
    var language: AppLanguage
    var enabled: Bool
    var seasonMode: SeasonMode
    var windStrength: WindStrength
    var petalDensity: Int
    var windowLayerMode: WindowLayerMode
    var areaMode: ZenAreaMode
    var clickAction: ZenClickAction
    var enableFurin: Bool
    var enablePondZone: Bool
    var enableLanterns: Bool
    var enableOrigamiBirds: Bool
    var enableMouseWindBrush: Bool

    static var appSupportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MacZen", isDirectory: true)
    }

    static var configURL: URL {
        return appSupportDir.appendingPathComponent("config.json")
    }

    static func defaultConfig() -> ZenConfig {
        return ZenConfig(
            language: .vi,
            enabled: true,
            seasonMode: .sakura,
            windStrength: .breeze,
            petalDensity: 26,
            windowLayerMode: .desktop,
            areaMode: .fullScreen,
            clickAction: .zenTouch,
            enableFurin: true,
            enablePondZone: true,
            enableLanterns: true,
            enableOrigamiBirds: true,
            enableMouseWindBrush: true
        )
    }

    init(language: AppLanguage,
         enabled: Bool,
         seasonMode: SeasonMode,
         windStrength: WindStrength,
         petalDensity: Int,
         windowLayerMode: WindowLayerMode,
         areaMode: ZenAreaMode,
         clickAction: ZenClickAction,
         enableFurin: Bool,
         enablePondZone: Bool,
         enableLanterns: Bool,
         enableOrigamiBirds: Bool,
         enableMouseWindBrush: Bool) {
        self.language = language
        self.enabled = enabled
        self.seasonMode = seasonMode
        self.windStrength = windStrength
        self.petalDensity = max(10, min(45, petalDensity))
        self.windowLayerMode = windowLayerMode
        self.areaMode = areaMode
        self.clickAction = clickAction
        self.enableFurin = enableFurin
        self.enablePondZone = enablePondZone
        self.enableLanterns = enableLanterns
        self.enableOrigamiBirds = enableOrigamiBirds
        self.enableMouseWindBrush = enableMouseWindBrush
    }

    init(from decoder: Decoder) throws {
        let def = ZenConfig.defaultConfig()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        self.seasonMode = try c.decodeIfPresent(SeasonMode.self, forKey: .seasonMode) ?? def.seasonMode
        self.windStrength = try c.decodeIfPresent(WindStrength.self, forKey: .windStrength) ?? def.windStrength
        let rawDens = try c.decodeIfPresent(Int.self, forKey: .petalDensity) ?? def.petalDensity
        self.petalDensity = max(10, min(45, rawDens))
        self.windowLayerMode = try c.decodeIfPresent(WindowLayerMode.self, forKey: .windowLayerMode) ?? def.windowLayerMode
        self.areaMode = try c.decodeIfPresent(ZenAreaMode.self, forKey: .areaMode) ?? def.areaMode
        self.clickAction = try c.decodeIfPresent(ZenClickAction.self, forKey: .clickAction) ?? def.clickAction
        self.enableFurin = try c.decodeIfPresent(Bool.self, forKey: .enableFurin) ?? true
        self.enablePondZone = try c.decodeIfPresent(Bool.self, forKey: .enablePondZone) ?? true
        self.enableLanterns = try c.decodeIfPresent(Bool.self, forKey: .enableLanterns) ?? true
        self.enableOrigamiBirds = try c.decodeIfPresent(Bool.self, forKey: .enableOrigamiBirds) ?? true
        self.enableMouseWindBrush = try c.decodeIfPresent(Bool.self, forKey: .enableMouseWindBrush) ?? true
    }

    static func load() -> ZenConfig {
        let url = configURL
        if let data = try? Data(contentsOf: url),
           let cfg = try? JSONDecoder().decode(ZenConfig.self, from: data) {
            return cfg
        }
        let def = defaultConfig()
        def.save()
        return def
    }

    func save() {
        try? FileManager.default.createDirectory(at: ZenConfig.appSupportDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(self) {
            try? data.write(to: ZenConfig.configURL, options: .atomic)
        }
    }
}

// MARK: - Zen Entities
enum FoliageKind: Hashable {
    case sakura
    case autumn
}

final class FallingPiece {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var rotX: CGFloat
    var rotY: CGFloat
    var rotZ: CGFloat
    var spinX: CGFloat
    var spinY: CGFloat
    var spinZ: CGFloat
    var depth: CGFloat
    var kind: FoliageKind
    var variant: Int
    var swayPhase: Double
    var willLandOnPond: Bool
    var pondLandingY: CGFloat
    var isFloatingOnPond: Bool = false
    var pondTimer: Double = 0
    var pondDuration: Double = 8.0
    var isTemporaryBurst: Bool
    var alive: Bool = true

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, depth: CGFloat, kind: FoliageKind, variant: Int, pondTop: CGFloat, isTemporaryBurst: Bool = false) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.rotX = CGFloat.random(in: 0...(CGFloat.pi * 2))
        self.rotY = CGFloat.random(in: 0...(CGFloat.pi * 2))
        self.rotZ = CGFloat.random(in: 0...(CGFloat.pi * 2))
        self.spinX = CGFloat.random(in: -2.6...2.6)
        self.spinY = CGFloat.random(in: -2.4...2.4)
        self.spinZ = CGFloat.random(in: -2.0...2.0)
        self.depth = depth
        self.kind = kind
        self.variant = variant
        self.swayPhase = Double.random(in: 0...(Double.pi * 2))
        self.willLandOnPond = Double.random(in: 0...1) < 0.35
        self.pondLandingY = CGFloat.random(in: 14...max(24, pondTop - 6))
        self.pondDuration = Double.random(in: 6.0...10.0)
        self.isTemporaryBurst = isTemporaryBurst
    }
}

enum RippleKind {
    case water
    case sound
    case wind
}

final class RippleFX {
    let x: CGFloat
    let y: CGFloat
    let kind: RippleKind
    var age: Double
    let duration: Double
    let maxRadius: CGFloat

    init(x: CGFloat, y: CGFloat, kind: RippleKind, duration: Double, maxRadius: CGFloat, delay: Double = 0) {
        self.x = x
        self.y = y
        self.kind = kind
        self.age = -delay
        self.duration = duration
        self.maxRadius = maxRadius
    }
}

enum LanternKind {
    case sky
    case water
}

final class LanternEntity {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let kind: LanternKind
    let scale: CGFloat
    var age: Double = 0
    let maxAge: Double
    var phase: Double = Double.random(in: 0...(Double.pi * 2))
    var alive: Bool = true

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, kind: LanternKind, scale: CGFloat, maxAge: Double) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.kind = kind
        self.scale = scale
        self.maxAge = maxAge
    }
}

enum BirdSpecies: Hashable {
    case origamiCrane
    case swallow
}

final class ZenBirdEntity {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let species: BirdSpecies
    let depth: CGFloat
    var animPhase: Double = Double.random(in: 0...8)
    var glideTimer: Double = Double.random(in: 0...(Double.pi * 2))
    var alive: Bool = true

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, species: BirdSpecies, depth: CGFloat) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.species = species
        self.depth = depth
    }
}

final class SunMote {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let size: CGFloat
    var phase: Double

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, size: CGFloat) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.size = size
        self.phase = Double.random(in: 0...(Double.pi * 2))
    }
}

// MARK: - Zen Garden Simulation Engine
final class ZenEngine {
    var pieces: [FallingPiece] = []
    var ripples: [RippleFX] = []
    var lanterns: [LanternEntity] = []
    var birds: [ZenBirdEntity] = []
    var motes: [SunMote] = []

    var bounds: NSRect
    var config: ZenConfig

    // Dynamic Wind Field
    var simTime: Double = 0
    var currentWindX: CGFloat = 0
    private var gustTimer: Double = 9.0
    private var gustForce: CGFloat = 0

    // Furin Wind Chime (Double Pendulum)
    var furinBellAngle: CGFloat = 0.04
    private var furinBellVel: CGFloat = 0
    var furinTanzakuAngle: CGFloat = -0.05
    private var furinTanzakuVel: CGFloat = 0
    private var soundCooldown: Double = 0

    private var lanternTimer: Double = 14.0
    private var birdTimer: Double = 16.0
    private var lastBounds: NSSize = .zero
    private var lastMousePt: NSPoint?

    // Static 2x Retina CGImage Caches
    private struct FoliageKey: Hashable {
        let kind: FoliageKind
        let variant: Int
    }
    private static var foliageCache: [FoliageKey: CGImage] = [:]
    private static var cachedSeasonSignature: String = ""
    private static var furinBellCache: CGImage?
    private static var furinTanzakuCache: CGImage?
    private static var furinSeasonKey: String = ""
    private static var skyLanternCache: CGImage?
    private static var waterLanternCache: CGImage?
    private static var craneFrames: [CGImage] = []
    private static var swallowFrames: [CGImage] = []
    private static var waterRippleCache: CGImage?
    private static var soundRippleCache: CGImage?
    private static var windRippleCache: CGImage?
    private static var moteCache: CGImage?

    private static let nativeCS: CGColorSpace = {
        return NSScreen.screens.first?.colorSpace?.cgColorSpace ?? CGColorSpaceCreateDeviceRGB()
    }()
    private static let bitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    var pondZoneTop: CGFloat {
        return bounds.height <= 260 ? 52.0 : 125.0
    }

    var furinAnchorPoint: NSPoint {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        return NSPoint(x: w * 0.09, y: h - 4.0)
    }

    init(bounds: NSRect, config: ZenConfig) {
        self.bounds = bounds
        self.config = config
        rebuildMotes()
        syncDensity(spreadAcrossScreen: true)
    }

    static func pruneSeasonalCachesIfNeeded(season: SeasonMode) {
        let sig = season.rawValue
        if cachedSeasonSignature != sig {
            cachedSeasonSignature = sig
            switch season {
            case .sakura:
                foliageCache = foliageCache.filter { $0.key.kind == .sakura }
                swallowFrames.removeAll()
            case .autumn:
                foliageCache = foliageCache.filter { $0.key.kind == .autumn }
                craneFrames.removeAll()
            case .blend:
                break
            }
            furinBellCache = nil
            furinTanzakuCache = nil
        }
    }

    private func pickFoliageKind() -> FoliageKind {
        switch config.seasonMode {
        case .sakura: return .sakura
        case .autumn: return .autumn
        case .blend: return Bool.random() ? .sakura : .autumn
        }
    }

    func rebuildMotes() {
        motes.removeAll()
        let w = max(bounds.width, 300)
        let h = max(bounds.height, 180)
        lastBounds = bounds.size
        for _ in 0..<24 {
            motes.append(SunMote(
                x: CGFloat.random(in: 0...w),
                y: CGFloat.random(in: 18...h),
                vx: CGFloat.random(in: -4...5),
                vy: CGFloat.random(in: 2...6),
                size: CGFloat.random(in: 5...10)
            ))
        }
    }

    func syncDensity(spreadAcrossScreen: Bool = false) {
        ZenEngine.pruneSeasonalCachesIfNeeded(season: config.seasonMode)
        let target = max(10, min(45, config.petalDensity))
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let pTop = pondZoneTop

        // Re-align existing non-temporary piece kinds cleanly when season changes
        for p in pieces where !p.isTemporaryBurst {
            switch config.seasonMode {
            case .sakura: p.kind = .sakura
            case .autumn: p.kind = .autumn
            case .blend: break
            }
        }

        let permanentCount = pieces.filter { !$0.isTemporaryBurst }.count
        if permanentCount < target {
            for i in 0..<(target - permanentCount) {
                let kind: FoliageKind
                if config.seasonMode == .blend {
                    kind = (i % 2 == 0) ? .sakura : .autumn
                } else {
                    kind = pickFoliageKind()
                }
                let depth = CGFloat.random(in: 0.65...1.25)
                let startY = spreadAcrossScreen ? CGFloat.random(in: (pTop * 0.6)...h) : (h + CGFloat.random(in: 10...60))
                let p = FallingPiece(
                    x: CGFloat.random(in: -20...(w + 20)),
                    y: startY,
                    vx: CGFloat.random(in: -8...12),
                    vy: -CGFloat.random(in: 22...38) * (0.75 + depth * 0.25),
                    depth: depth,
                    kind: kind,
                    variant: Int.random(in: 0..<3),
                    pondTop: pTop
                )
                pieces.append(p)
            }
        } else if permanentCount > target {
            var toRemove = permanentCount - target
            pieces.removeAll { p in
                if toRemove > 0 && !p.isTemporaryBurst {
                    toRemove -= 1
                    return true
                }
                return false
            }
        }
    }

    // MARK: - Quick Actions & Spawners
    func triggerSakuraGust() {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        gustForce = 92.0
        gustTimer = 6.5

        // Push Furin wind chime energetically
        furinBellVel += 2.6
        furinTanzakuVel -= 1.8

        let pTop = pondZoneTop
        let burstY = CGFloat.random(in: (h * 0.35)...(h * 0.85))
        let spawnX = CGFloat.random(in: (w * 0.08)...(w * 0.45))
        ripples.append(RippleFX(x: spawnX, y: burstY, kind: .wind, duration: 1.0, maxRadius: 56))
        for _ in 0..<8 {
            if pieces.count >= 66 { break }
            let depth = CGFloat.random(in: 0.72...1.22)
            let piece = FallingPiece(
                x: spawnX + CGFloat.random(in: -30...30),
                y: burstY + CGFloat.random(in: -24...24),
                vx: CGFloat.random(in: 45...105),
                vy: CGFloat.random(in: -26...18),
                depth: depth,
                kind: pickFoliageKind(),
                variant: Int.random(in: 0..<3),
                pondTop: pTop,
                isTemporaryBurst: true
            )
            pieces.append(piece)
        }
    }

    func spawnLantern(at point: NSPoint? = nil, forceKind: LanternKind? = nil) {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let pTop = pondZoneTop
        let kind: LanternKind
        if let fk = forceKind {
            kind = fk
        } else if let pt = point {
            kind = (pt.y < pTop && config.enablePondZone) ? .water : .sky
        } else {
            kind = (config.enablePondZone && Bool.random()) ? .water : .sky
        }

        if kind == .water {
            let dirRight = Bool.random()
            let sx = point?.x ?? (dirRight ? -24 : w + 24)
            let sy = point.map { min(max(18, $0.y), max(28, pTop - 10)) } ?? CGFloat.random(in: 22...max(34, pTop - 14))
            let vx = (point != nil ? (Bool.random() ? 1.0 : -1.0) : (dirRight ? 1.0 : -1.0)) * CGFloat.random(in: 12...20)
            lanterns.append(LanternEntity(x: sx, y: sy, vx: vx, vy: 0, kind: .water, scale: CGFloat.random(in: 0.90...1.12), maxAge: 28.0))
        } else {
            let sx = point?.x ?? CGFloat.random(in: (w * 0.14)...(w * 0.86))
            let sy = point?.y ?? CGFloat.random(in: 30...(h * 0.25))
            lanterns.append(LanternEntity(x: sx, y: sy, vx: CGFloat.random(in: -8...12), vy: CGFloat.random(in: 18...28), kind: .sky, scale: CGFloat.random(in: 0.88...1.12), maxAge: 24.0))
        }
    }

    func spawnBird() {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let species: BirdSpecies = (config.seasonMode == .autumn) ? .swallow : .origamiCrane
        let count = Int.random(in: 1...2)
        let fromLeft = Bool.random()
        let baseY = CGFloat.random(in: max(h * 0.42, pondZoneTop + 40)...max(h * 0.45, h * 0.86))
        let baseSpd: CGFloat = (species == .swallow) ? CGFloat.random(in: 82...110) : CGFloat.random(in: 54...76)

        for i in 0..<count {
            let sx = (fromLeft ? -40 : w + 40) + CGFloat(i) * (fromLeft ? -48 : 48)
            let sy = baseY + CGFloat(i) * CGFloat.random(in: -22...26)
            let vx = (fromLeft ? 1 : -1) * baseSpd
            let vy = CGFloat.random(in: -6...9)
            birds.append(ZenBirdEntity(x: sx, y: sy, vx: vx, vy: vy, species: species, depth: CGFloat.random(in: 0.88...1.12)))
        }
    }

    // MARK: - Desktop Click Handler
    func handleDesktopClick(at point: NSPoint) {
        switch config.clickAction {
        case .none:
            return
        case .releaseLantern:
            spawnLantern(at: point)
            return
        case .zenTouch:
            let pTop = pondZoneTop
            if point.y < pTop && config.enablePondZone {
                // Water drop: 2 staggered concentric pond ripples + gently scatter nearby floating petals
                if ripples.count >= 24 { ripples.removeFirst(ripples.count - 22) }
                ripples.append(RippleFX(x: point.x, y: point.y, kind: .water, duration: 1.5, maxRadius: 46, delay: 0.0))
                ripples.append(RippleFX(x: point.x, y: point.y, kind: .water, duration: 1.5, maxRadius: 34, delay: 0.22))
                for p in pieces where p.isFloatingOnPond {
                    let dx = p.x - point.x
                    let dy = p.y - point.y
                    let d = hypot(dx, dy)
                    if d < 110 && d > 1 {
                        let push = (1.0 - d / 110.0) * 18.0
                        p.vx += (dx / d) * push
                        p.vy += (dy / d) * push * 0.25
                    }
                }
            } else {
                // Upper/mid sky click: swirl wind ring + 7 freshly bursting 3D tumbling petals/leaves
                if ripples.count >= 24 { ripples.removeFirst(ripples.count - 23) }
                ripples.append(RippleFX(x: point.x, y: point.y, kind: .wind, duration: 0.95, maxRadius: 52))
                let burstCount = Int.random(in: 6...9)
                for i in 0..<burstCount {
                    if pieces.count >= 66 {
                        if let oldIdx = pieces.firstIndex(where: { $0.isTemporaryBurst }) {
                            pieces.remove(at: oldIdx)
                        } else {
                            break
                        }
                    }
                    let ang = (CGFloat(i) / CGFloat(burstCount)) * (.pi * 2) + CGFloat.random(in: -0.35...0.35)
                    let spd = CGFloat.random(in: 38...78)
                    let depth = CGFloat.random(in: 0.72...1.20)
                    let p = FallingPiece(
                        x: point.x, y: point.y,
                        vx: cos(ang) * spd + currentWindX * 0.6,
                        vy: sin(ang) * spd - 12,
                        depth: depth,
                        kind: pickFoliageKind(),
                        variant: Int.random(in: 0..<3),
                        pondTop: pTop,
                        isTemporaryBurst: true
                    )
                    pieces.append(p)
                }
            }
        }
    }

    // MARK: - Simulation Step
    func step(dt: Double, mouseLocal: NSPoint?) {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        if abs(w - lastBounds.width) > 40 || abs(h - lastBounds.height) > 40 {
            rebuildMotes()
        }

        simTime += dt

        // Mouse velocity calculation
        var mouseVel = NSPoint.zero
        if let mp = mouseLocal, let prev = lastMousePt, dt > 0.001 {
            mouseVel = NSPoint(x: (mp.x - prev.x) / CGFloat(dt), y: (mp.y - prev.y) / CGFloat(dt))
        }
        lastMousePt = mouseLocal

        // 1. Dynamic Seasonal Wind Field (two slow sine waves + seasonal gusts)
        let wScale = config.windStrength.baseSpeedScale
        if config.windStrength == .monsoon {
            gustTimer -= dt
            if gustTimer <= 0 {
                gustTimer = Double.random(in: 7.0...14.0)
                gustForce = CGFloat.random(in: 35...75) * (Bool.random() ? 1.0 : 0.6)
            }
        }
        gustForce *= CGFloat(pow(0.45, dt))
        let waveWind = 14.0 + 18.0 * CGFloat(sin(simTime * 0.24)) + 9.0 * CGFloat(sin(simTime * 0.61 + 1.3))
        currentWindX = (waveWind * wScale) + gustForce

        // 2. Furin Double Pendulum & Sound Wave Emission
        soundCooldown = max(0, soundCooldown - dt)
        if config.enableFurin {
            let anchor = furinAnchorPoint
            let bellCenter = NSPoint(x: anchor.x + sin(furinBellAngle) * 18, y: anchor.y - cos(furinBellAngle) * 18)

            var mousePush: CGFloat = 0
            if config.enableMouseWindBrush, let mp = mouseLocal {
                let md = hypot(mp.x - bellCenter.x, mp.y - bellCenter.y)
                let mspd = hypot(mouseVel.x, mouseVel.y)
                if md < 72 && mspd > 90 {
                    mousePush = max(-4.5, min(4.5, mouseVel.x * 0.012))
                }
            }

            let targetBellAngle = max(-0.42, min(0.42, currentWindX * 0.0032))
            let bellAccel = (targetBellAngle - furinBellAngle) * 16.0 - furinBellVel * 1.45 + mousePush * 3.0
            furinBellVel += bellAccel * CGFloat(dt)
            furinBellAngle = max(-0.55, min(0.55, furinBellAngle + furinBellVel * CGFloat(dt)))

            let targetTanzaku = furinBellAngle * 1.28 + currentWindX * 0.0028
            let tanzakuAccel = (targetTanzaku - furinTanzakuAngle) * 11.5 - furinTanzakuVel * 1.15 + mousePush * 2.2
            furinTanzakuVel += tanzakuAccel * CGFloat(dt)
            furinTanzakuAngle = max(-0.72, min(0.72, furinTanzakuAngle + furinTanzakuVel * CGFloat(dt)))

            if abs(furinBellAngle) > 0.16 && soundCooldown <= 0 {
                soundCooldown = 2.0
                ripples.append(RippleFX(x: bellCenter.x, y: bellCenter.y, kind: .sound, duration: 1.5, maxRadius: 46, delay: 0))
                ripples.append(RippleFX(x: bellCenter.x, y: bellCenter.y, kind: .sound, duration: 1.5, maxRadius: 34, delay: 0.28))
            }
        }

        // 3. Falling & Floating Petals / Leaves (3D Tumbling + Pond Surface Landing)
        let pTop = pondZoneTop
        let mSpd = hypot(mouseVel.x, mouseVel.y)
        for p in pieces {
            p.swayPhase += dt * (1.8 + Double(p.depth) * 0.6)

            if p.isFloatingOnPond {
                p.pondTimer += dt
                // Gentle water current drift & slight horizontal damping
                let waterFlow = 8.0 + currentWindX * 0.08
                p.vx += (waterFlow - p.vx) * CGFloat(min(1.0, dt * 1.6))
                p.vy *= CGFloat(pow(0.15, dt))
                p.x += p.vx * CGFloat(dt)
                p.y += p.vy * CGFloat(dt)
                p.rotZ += p.spinZ * 0.12 * CGFloat(dt)

                if p.pondTimer >= p.pondDuration || p.x < -30 || p.x > w + 30 {
                    if p.isTemporaryBurst {
                        p.alive = false
                    } else {
                        recyclePiece(p, w: w, h: h, pTop: pTop)
                    }
                }
                continue
            }

            // Air aerodynamics: flutter + seasonal wind + mouse wind brush
            let flutterX = CGFloat(sin(p.swayPhase)) * 16.0 * (0.7 + p.depth * 0.3)
            let targetVx = currentWindX * (0.75 + p.depth * 0.35) + flutterX
            let targetVy = -CGFloat(p.kind == .sakura ? 30.0 : 35.0) * (0.65 + p.depth * 0.42) + CGFloat(cos(p.swayPhase * 1.4)) * 6.0

            p.vx += (targetVx - p.vx) * CGFloat(min(1.0, dt * 2.4))
            p.vy += (targetVy - p.vy) * CGFloat(min(1.0, dt * 2.2))

            if config.enableMouseWindBrush, let mp = mouseLocal, mSpd > 65 {
                let dx = p.x - mp.x
                let dy = p.y - mp.y
                let dist = hypot(dx, dy)
                if dist < 140 && dist > 1 {
                    let influence = (1.0 - dist / 140.0)
                    let swirlX = (-dy / dist) * 42.0 * influence + max(-180, min(180, mouseVel.x * 0.28)) * influence
                    let liftY = (55.0 + max(-100, min(140, mouseVel.y * 0.22))) * influence
                    p.vx += swirlX * CGFloat(dt) * 3.8
                    p.vy += liftY * CGFloat(dt) * 3.8
                    p.rotX += CGFloat(dt) * 4.5 * influence
                    p.rotY += CGFloat(dt) * 4.0 * influence
                }
            }

            p.x += p.vx * CGFloat(dt)
            p.y += p.vy * CGFloat(dt)
            p.rotX += p.spinX * CGFloat(dt)
            p.rotY += p.spinY * CGFloat(dt)
            p.rotZ += p.spinZ * CGFloat(dt)

            // Pond landing check (~35% chance when Pond Zone enabled)
            if config.enablePondZone && p.willLandOnPond && p.y <= p.pondLandingY && p.vy < 0 && p.x > 16 && p.x < w - 16 {
                p.isFloatingOnPond = true
                p.pondTimer = 0
                p.rotX = 0
                p.rotY = 0
                p.vx = 9.0
                p.vy = 0
                ripples.append(RippleFX(x: p.x, y: p.y, kind: .water, duration: 1.4, maxRadius: 28))
                continue
            }

            // Wrap sideways softly if pushed horizontally by wind, recycle at top if fallen below bottom
            if p.x < -36 { p.x = w + 28 }
            else if p.x > w + 36 { p.x = -28 }

            if p.y < -28 || p.y > h + 90 {
                if p.isTemporaryBurst {
                    p.alive = false
                } else {
                    recyclePiece(p, w: w, h: h, pTop: pTop)
                }
            }
        }
        pieces.removeAll { !$0.alive }

        // 4. Water / Sound / Wind Ripples
        for r in ripples { r.age += dt }
        ripples.removeAll { $0.age >= $0.duration }

        // 5. Periodic Zen Lanterns
        if config.enableLanterns {
            lanternTimer -= dt
            if lanternTimer <= 0 {
                lanternTimer = Double.random(in: 22.0...44.0)
                spawnLantern()
                if Double.random(in: 0...1) < 0.35 {
                    spawnLantern()
                }
            }
        }
        for ln in lanterns {
            ln.age += dt
            ln.phase += dt * 1.4
            let sway = CGFloat(sin(ln.phase)) * (ln.kind == .sky ? 7.5 : 1.5)
            ln.x += (ln.vx + sway + (ln.kind == .sky ? currentWindX * 0.14 : 0)) * CGFloat(dt)
            ln.y += ln.vy * CGFloat(dt)
            if ln.age >= ln.maxAge || ln.x < -50 || ln.x > w + 50 || ln.y > h + 50 {
                ln.alive = false
            }
        }
        lanterns.removeAll { !$0.alive }

        // 6. Periodic Origami Cranes & Swallows
        if config.enableOrigamiBirds {
            birdTimer -= dt
            if birdTimer <= 0 {
                birdTimer = Double.random(in: 25.0...46.0)
                spawnBird()
            }
        }
        for b in birds {
            b.glideTimer += dt * 1.2
            b.animPhase += dt * (b.species == .swallow ? 8.5 : 5.2)
            b.x += b.vx * CGFloat(dt)
            b.y += (b.vy + CGFloat(sin(b.glideTimer)) * 8.5) * CGFloat(dt)
            if b.x < -90 || b.x > w + 90 || b.y < -50 || b.y > h + 60 {
                b.alive = false
            }
        }
        birds.removeAll { !$0.alive }

        // 7. Afternoon Sun Motes & Mist
        for m in motes {
            m.phase += dt * 0.9
            m.x += (m.vx + currentWindX * 0.08) * CGFloat(dt)
            m.y += m.vy * CGFloat(dt)
            if m.x < -12 { m.x = w + 10 } else if m.x > w + 12 { m.x = -10 }
            if m.y > h + 12 { m.y = 12; m.x = CGFloat.random(in: 0...w) }
        }
    }

    private func recyclePiece(_ p: FallingPiece, w: CGFloat, h: CGFloat, pTop: CGFloat) {
        p.x = CGFloat.random(in: -10...(w + 10))
        p.y = h + CGFloat.random(in: 8...42)
        p.vx = currentWindX * 0.5 + CGFloat.random(in: -8...10)
        p.vy = -CGFloat.random(in: 22...36) * (0.7 + p.depth * 0.3)
        p.kind = pickFoliageKind()
        p.variant = Int.random(in: 0..<3)
        p.isFloatingOnPond = false
        p.pondTimer = 0
        p.willLandOnPond = Double.random(in: 0...1) < 0.35
        p.pondLandingY = CGFloat.random(in: 14...max(24, pTop - 6))
        p.rotX = CGFloat.random(in: 0...(CGFloat.pi * 2))
        p.rotY = CGFloat.random(in: 0...(CGFloat.pi * 2))
    }

    // MARK: - Helper CGImage Renderer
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

    // MARK: - 2x Retina Vector Artwork Cache
    static func foliageSprite(kind: FoliageKind, variant: Int) -> (image: CGImage, size: CGSize)? {
        let key = FoliageKey(kind: kind, variant: variant % 3)
        let sz: CGSize = (kind == .sakura) ? CGSize(width: 18, height: 18) : CGSize(width: 24, height: 24)
        if let hit = foliageCache[key] { return (hit, sz) }

        let img = makeBitmapCGImage(widthPt: sz.width, heightPt: sz.height, scale: 2.0) { ctx in
            ctx.translateBy(x: sz.width * 0.5, y: sz.height * 0.5)
            if kind == .sakura {
                // 3 delicate sakura petal variations (pale blush, sakura white-pink, soft peach-pink)
                let colors: [(top: NSColor, bot: NSColor, rim: NSColor)] = [
                    (NSColor(srgbRed: 1.0, green: 0.91, blue: 0.95, alpha: 0.95),
                     NSColor(srgbRed: 0.98, green: 0.68, blue: 0.80, alpha: 0.95),
                     NSColor(srgbRed: 0.94, green: 0.48, blue: 0.66, alpha: 0.65)),
                    (NSColor(srgbRed: 1.0, green: 0.97, blue: 0.98, alpha: 0.96),
                     NSColor(srgbRed: 0.99, green: 0.82, blue: 0.89, alpha: 0.94),
                     NSColor(srgbRed: 0.93, green: 0.62, blue: 0.74, alpha: 0.58)),
                    (NSColor(srgbRed: 1.0, green: 0.84, blue: 0.89, alpha: 0.96),
                     NSColor(srgbRed: 0.96, green: 0.54, blue: 0.71, alpha: 0.95),
                     NSColor(srgbRed: 0.88, green: 0.36, blue: 0.56, alpha: 0.65))
                ]
                let pal = colors[variant % 3]

                let path = CGMutablePath()
                path.move(to: CGPoint(x: 0, y: -7.2))
                path.addCurve(to: CGPoint(x: 5.5, y: 3.8), control1: CGPoint(x: 6.2, y: -3.2), control2: CGPoint(x: 7.0, y: 1.2))
                path.addLine(to: CGPoint(x: 2.0, y: 6.8))
                path.addLine(to: CGPoint(x: 0, y: 4.1)) // Characteristic sakura V-notch
                path.addLine(to: CGPoint(x: -2.0, y: 6.8))
                path.addLine(to: CGPoint(x: -5.5, y: 3.8))
                path.addCurve(to: CGPoint(x: 0, y: -7.2), control1: CGPoint(x: -7.0, y: 1.2), control2: CGPoint(x: -6.2, y: -3.2))
                path.closeSubpath()

                ctx.saveGState()
                ctx.addPath(path)
                ctx.clip()
                if let g = CGGradient(colorsSpace: nativeCS, colors: [pal.top.cgColor, pal.bot.cgColor] as CFArray, locations: [0, 1]) {
                    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 7), end: CGPoint(x: 0, y: -7), options: [])
                }
                ctx.restoreGState()

                // Fine center vein
                ctx.beginPath()
                ctx.move(to: CGPoint(x: 0, y: -6.0))
                ctx.addLine(to: CGPoint(x: 0, y: 2.5))
                ctx.setStrokeColor(pal.rim.cgColor)
                ctx.setLineWidth(0.55)
                ctx.strokePath()

                ctx.addPath(path)
                ctx.setStrokeColor(pal.rim.cgColor)
                ctx.setLineWidth(0.65)
                ctx.strokePath()
            } else {
                // 3 Japanese Maple (Momiji) 5-7 lobed leaf variations: Crimson, Amber Orange, Honey Gold
                let colors: [(top: NSColor, bot: NSColor, vein: NSColor)] = [
                    (NSColor(srgbRed: 0.94, green: 0.25, blue: 0.21, alpha: 0.96),
                     NSColor(srgbRed: 0.68, green: 0.10, blue: 0.12, alpha: 0.96),
                     NSColor(srgbRed: 1.0, green: 0.72, blue: 0.58, alpha: 0.60)),
                    (NSColor(srgbRed: 0.98, green: 0.52, blue: 0.14, alpha: 0.96),
                     NSColor(srgbRed: 0.80, green: 0.26, blue: 0.06, alpha: 0.96),
                     NSColor(srgbRed: 1.0, green: 0.86, blue: 0.56, alpha: 0.60)),
                    (NSColor(srgbRed: 0.99, green: 0.80, blue: 0.18, alpha: 0.96),
                     NSColor(srgbRed: 0.84, green: 0.50, blue: 0.06, alpha: 0.96),
                     NSColor(srgbRed: 1.0, green: 0.95, blue: 0.72, alpha: 0.60))
                ]
                let pal = colors[variant % 3]

                let path = CGMutablePath()
                path.move(to: CGPoint(x: 0, y: -9.5)) // Stem tip
                path.addLine(to: CGPoint(x: -0.7, y: -5.4))
                path.addLine(to: CGPoint(x: -5.6, y: -6.2))
                path.addLine(to: CGPoint(x: -3.6, y: -2.8))
                path.addLine(to: CGPoint(x: -9.8, y: 0.6))
                path.addLine(to: CGPoint(x: -4.4, y: 2.2))
                path.addLine(to: CGPoint(x: -6.2, y: 7.2))
                path.addLine(to: CGPoint(x: -2.2, y: 4.8))
                path.addLine(to: CGPoint(x: 0, y: 10.6))
                path.addLine(to: CGPoint(x: 2.2, y: 4.8))
                path.addLine(to: CGPoint(x: 6.2, y: 7.2))
                path.addLine(to: CGPoint(x: 4.4, y: 2.2))
                path.addLine(to: CGPoint(x: 9.8, y: 0.6))
                path.addLine(to: CGPoint(x: 3.6, y: -2.8))
                path.addLine(to: CGPoint(x: 5.6, y: -6.2))
                path.addLine(to: CGPoint(x: 0.7, y: -5.4))
                path.closeSubpath()

                ctx.saveGState()
                ctx.addPath(path)
                ctx.clip()
                if let g = CGGradient(colorsSpace: nativeCS, colors: [pal.top.cgColor, pal.bot.cgColor] as CFArray, locations: [0, 1]) {
                    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 10), end: CGPoint(x: 0, y: -8), options: [])
                }
                ctx.restoreGState()

                ctx.addPath(path)
                ctx.setStrokeColor(pal.bot.cgColor)
                ctx.setLineWidth(0.55)
                ctx.setLineJoin(.round)
                ctx.strokePath()

                // Radiating Momiji leaf veins
                ctx.setStrokeColor(pal.vein.cgColor)
                ctx.setLineWidth(0.45)
                let tips = [CGPoint(x: 0, y: 8.6), CGPoint(x: -4.8, y: 5.8), CGPoint(x: 4.8, y: 5.8), CGPoint(x: -7.8, y: 0.5), CGPoint(x: 7.8, y: 0.5)]
                for tp in tips {
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: 0, y: -4.2))
                    ctx.addLine(to: tp)
                    ctx.strokePath()
                }
            }
        }
        if let cg = img {
            foliageCache[key] = cg
            return (cg, sz)
        }
        return nil
    }

    static func furinSprites(season: SeasonMode) -> (bell: CGImage?, tanzaku: CGImage?) {
        let sk = season.rawValue
        if furinSeasonKey == sk, let b = furinBellCache, let t = furinTanzakuCache {
            return (b, t)
        }
        furinSeasonKey = sk

        let isAutumn = (season == .autumn)
        let bellImg = makeBitmapCGImage(widthPt: 34, heightPt: 40, scale: 2.0) { ctx in
            let cx: CGFloat = 17.0
            // Hanging thread at top
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx, y: 40))
            ctx.addLine(to: CGPoint(x: cx, y: 31))
            ctx.setStrokeColor(NSColor(srgbRed: 0.90, green: 0.35, blue: 0.35, alpha: 0.9).cgColor)
            ctx.setLineWidth(1.2)
            ctx.strokePath()

            // Glass dome silhouette
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: cx - 12.5, y: 7))
            dome.addCurve(to: CGPoint(x: cx, y: 31.5), control1: CGPoint(x: cx - 14.5, y: 20), control2: CGPoint(x: cx - 8.5, y: 31.5))
            dome.addCurve(to: CGPoint(x: cx + 12.5, y: 7), control1: CGPoint(x: cx + 8.5, y: 31.5), control2: CGPoint(x: cx + 14.5, y: 20))
            dome.addQuadCurve(to: CGPoint(x: cx - 12.5, y: 7), control: CGPoint(x: cx, y: 9.2))
            dome.closeSubpath()

            ctx.saveGState()
            ctx.addPath(dome)
            ctx.clip()
            let glassColors: [CGColor] = isAutumn
                ? [NSColor(srgbRed: 1.0, green: 0.92, blue: 0.80, alpha: 0.48).cgColor,
                   NSColor(srgbRed: 0.95, green: 0.65, blue: 0.45, alpha: 0.24).cgColor]
                : [NSColor(srgbRed: 0.85, green: 0.95, blue: 1.0, alpha: 0.46).cgColor,
                   NSColor(srgbRed: 0.98, green: 0.78, blue: 0.88, alpha: 0.28).cgColor]
            if let g = CGGradient(colorsSpace: nativeCS, colors: glassColors as CFArray, locations: [0, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: cx - 10, y: 30), end: CGPoint(x: cx + 10, y: 8), options: [])
            }

            // Tiny painted seasonal motif on glass
            if isAutumn {
                ctx.setFillColor(NSColor(srgbRed: 0.92, green: 0.28, blue: 0.16, alpha: 0.82).cgColor)
                ctx.fillEllipse(in: CGRect(x: cx + 2, y: 15, width: 4.5, height: 4.5))
                ctx.setFillColor(NSColor(srgbRed: 0.98, green: 0.72, blue: 0.20, alpha: 0.80).cgColor)
                ctx.fillEllipse(in: CGRect(x: cx - 4, y: 12, width: 3.5, height: 3.5))
            } else {
                ctx.setFillColor(NSColor(srgbRed: 1.0, green: 0.74, blue: 0.85, alpha: 0.86).cgColor)
                ctx.fillEllipse(in: CGRect(x: cx + 1, y: 15, width: 4.2, height: 4.2))
                ctx.fillEllipse(in: CGRect(x: cx + 4.5, y: 12.5, width: 3.2, height: 3.2))
            }

            // Curved glass specular highlight on left
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx - 8.5, y: 13))
            ctx.addQuadCurve(to: CGPoint(x: cx - 3.5, y: 27.5), control: CGPoint(x: cx - 10, y: 22))
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.78).cgColor)
            ctx.setLineWidth(1.6)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            ctx.addPath(dome)
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.72).cgColor)
            ctx.setLineWidth(1.1)
            ctx.strokePath()

            // Inner brass/wooden clapper bead visible at bottom opening
            ctx.setFillColor(NSColor(srgbRed: 0.96, green: 0.82, blue: 0.42, alpha: 0.95).cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - 2.2, y: 6.2, width: 4.4, height: 4.4))
        }

        let tanzakuImg = makeBitmapCGImage(widthPt: 18, heightPt: 60, scale: 2.0) { ctx in
            let cx: CGFloat = 9.0
            // Connecting string
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx, y: 60))
            ctx.addLine(to: CGPoint(x: cx, y: 49))
            ctx.setStrokeColor(NSColor(srgbRed: 0.92, green: 0.35, blue: 0.35, alpha: 0.88).cgColor)
            ctx.setLineWidth(0.95)
            ctx.strokePath()

            // Paper slip (Tanzaku)
            let slipRect = CGRect(x: cx - 5.5, y: 3, width: 11, height: 46)
            let slipPath = CGPath(roundedRect: slipRect, cornerWidth: 1.5, cornerHeight: 1.5, transform: nil)
            ctx.saveGState()
            ctx.addPath(slipPath)
            ctx.clip()
            let paperColors: [CGColor] = isAutumn
                ? [NSColor(srgbRed: 1.0, green: 0.94, blue: 0.82, alpha: 0.95).cgColor,
                   NSColor(srgbRed: 0.98, green: 0.72, blue: 0.48, alpha: 0.95).cgColor]
                : [NSColor(srgbRed: 1.0, green: 0.96, blue: 0.97, alpha: 0.95).cgColor,
                   NSColor(srgbRed: 0.99, green: 0.78, blue: 0.87, alpha: 0.95).cgColor]
            if let g = CGGradient(colorsSpace: nativeCS, colors: paperColors as CFArray, locations: [0, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: cx, y: 49), end: CGPoint(x: cx, y: 3), options: [])
            }
            ctx.restoreGState()

            ctx.addPath(slipPath)
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.75).cgColor)
            ctx.setLineWidth(0.7)
            ctx.strokePath()

            // Minimalist ink brush vertical stroke motif
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx, y: 40))
            ctx.addLine(to: CGPoint(x: cx - 0.6, y: 24))
            ctx.move(to: CGPoint(x: cx + 1.2, y: 20))
            ctx.addLine(to: CGPoint(x: cx - 0.8, y: 12))
            ctx.setStrokeColor(NSColor(srgbRed: 0.25, green: 0.18, blue: 0.22, alpha: 0.52).cgColor)
            ctx.setLineWidth(1.0)
            ctx.setLineCap(.round)
            ctx.strokePath()
        }

        furinBellCache = bellImg
        furinTanzakuCache = tanzakuImg
        return (bellImg, tanzakuImg)
    }

    static func lanternSprite(kind: LanternKind) -> (image: CGImage, size: CGSize)? {
        if kind == .sky {
            let sz = CGSize(width: 34, height: 42)
            if let hit = skyLanternCache { return (hit, sz) }
            let img = makeBitmapCGImage(widthPt: sz.width, heightPt: sz.height, scale: 2.0) { ctx in
                let cx: CGFloat = 17, cy: CGFloat = 21
                // Richer warm candle aura
                if let g = CGGradient(colorsSpace: nativeCS, colors: [
                    NSColor(srgbRed: 1.0, green: 0.84, blue: 0.44, alpha: 0.72).cgColor,
                    NSColor(srgbRed: 1.0, green: 0.62, blue: 0.24, alpha: 0.26).cgColor,
                    NSColor.clear.cgColor
                ] as CFArray, locations: [0, 0.45, 1]) {
                    ctx.drawRadialGradient(g, startCenter: CGPoint(x: cx, y: cy - 2), startRadius: 2, endCenter: CGPoint(x: cx, y: cy - 2), endRadius: 17, options: [])
                }

                // Paper sky lantern body (wider top tapering to open base)
                let body = CGMutablePath()
                body.move(to: CGPoint(x: cx - 7, y: 9))
                body.addLine(to: CGPoint(x: cx - 10.5, y: 26))
                body.addQuadCurve(to: CGPoint(x: cx + 10.5, y: 26), control: CGPoint(x: cx, y: 34))
                body.addLine(to: CGPoint(x: cx + 7, y: 9))
                body.closeSubpath()

                ctx.saveGState()
                ctx.addPath(body)
                ctx.clip()
                if let lg = CGGradient(colorsSpace: nativeCS, colors: [
                    NSColor(srgbRed: 0.98, green: 0.46, blue: 0.22, alpha: 0.94).cgColor,
                    NSColor(srgbRed: 1.0, green: 0.84, blue: 0.44, alpha: 0.98).cgColor,
                    NSColor(srgbRed: 1.0, green: 0.96, blue: 0.82, alpha: 1.0).cgColor
                ] as CFArray, locations: [0, 0.55, 1]) {
                    ctx.drawLinearGradient(lg, start: CGPoint(x: cx, y: 34), end: CGPoint(x: cx, y: 9), options: [])
                }
                ctx.restoreGState()

                ctx.addPath(body)
                ctx.setStrokeColor(NSColor(srgbRed: 0.58, green: 0.24, blue: 0.10, alpha: 0.7).cgColor)
                ctx.setLineWidth(0.75)
                ctx.strokePath()

                // Tiny inner flame
                ctx.setFillColor(NSColor.white.cgColor)
                ctx.fillEllipse(in: CGRect(x: cx - 2.0, y: 9.5, width: 4.0, height: 4.0))
            }
            if let cg = img { skyLanternCache = cg; return (cg, sz) }
        } else {
            let sz = CGSize(width: 34, height: 34)
            if let hit = waterLanternCache { return (hit, sz) }
            let img = makeBitmapCGImage(widthPt: sz.width, heightPt: sz.height, scale: 2.0) { ctx in
                let cx: CGFloat = 17
                // Subtle shimmering reflection below on pond surface
                if let rg = CGGradient(colorsSpace: nativeCS, colors: [
                    NSColor(srgbRed: 1.0, green: 0.82, blue: 0.40, alpha: 0.62).cgColor,
                    NSColor.clear.cgColor
                ] as CFArray, locations: [0, 1]) {
                    ctx.drawRadialGradient(rg, startCenter: CGPoint(x: cx, y: 14), startRadius: 1, endCenter: CGPoint(x: cx, y: 14), endRadius: 15, options: [])
                }
                ctx.setFillColor(NSColor(srgbRed: 1.0, green: 0.86, blue: 0.48, alpha: 0.26).cgColor)
                ctx.fillEllipse(in: CGRect(x: cx - 8, y: 6, width: 16, height: 3))
                ctx.fillEllipse(in: CGRect(x: cx - 5, y: 3, width: 10, height: 2))

                // Wooden floating base
                ctx.setFillColor(NSColor(srgbRed: 0.42, green: 0.25, blue: 0.14, alpha: 0.95).cgColor)
                ctx.fill(CGRect(x: cx - 10.5, y: 12.5, width: 21, height: 3.0))

                // Translucent glowing rice-paper box
                let boxRect = CGRect(x: cx - 8.5, y: 15.5, width: 17, height: 14)
                ctx.saveGState()
                ctx.clip(to: boxRect)
                if let bg = CGGradient(colorsSpace: nativeCS, colors: [
                    NSColor(srgbRed: 1.0, green: 0.92, blue: 0.65, alpha: 0.96).cgColor,
                    NSColor(srgbRed: 0.99, green: 0.64, blue: 0.28, alpha: 0.94).cgColor
                ] as CFArray, locations: [0, 1]) {
                    ctx.drawLinearGradient(bg, start: CGPoint(x: cx, y: 16), end: CGPoint(x: cx, y: 29), options: [])
                }
                ctx.restoreGState()

                ctx.setStrokeColor(NSColor(srgbRed: 0.48, green: 0.26, blue: 0.12, alpha: 0.85).cgColor)
                ctx.setLineWidth(0.9)
                ctx.stroke(boxRect)
                // Center wooden strut
                ctx.beginPath()
                ctx.move(to: CGPoint(x: cx, y: 15.5))
                ctx.addLine(to: CGPoint(x: cx, y: 29.5))
                ctx.strokePath()
            }
            if let cg = img { waterLanternCache = cg; return (cg, sz) }
        }
        return nil
    }

    static func birdSprite(species: BirdSpecies, frameIdx: Int) -> (image: CGImage, size: CGSize)? {
        let count = 8
        let f = ((frameIdx % count) + count) % count
        let sz = (species == .origamiCrane) ? CGSize(width: 44, height: 34) : CGSize(width: 34, height: 24)

        if species == .origamiCrane {
            if craneFrames.isEmpty {
                for i in 0..<count {
                    let phase = Double(i) / Double(count) * Double.pi * 2.0
                    let flap = CGFloat(sin(phase))
                    if let cg = makeBitmapCGImage(widthPt: sz.width, heightPt: sz.height, scale: 2.0, draw: { ctx in
                        ctx.translateBy(x: sz.width * 0.5, y: sz.height * 0.48)
                        let paperLight = NSColor(srgbRed: 1.0, green: 0.97, blue: 0.97, alpha: 0.96).cgColor
                        let paperShade = NSColor(srgbRed: 0.96, green: 0.82, blue: 0.87, alpha: 0.95).cgColor
                        let foldEdge = NSColor(srgbRed: 0.78, green: 0.58, blue: 0.66, alpha: 0.75).cgColor

                        // Back folded wing
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: -5, y: 1))
                        ctx.addLine(to: CGPoint(x: 4, y: 2))
                        ctx.addLine(to: CGPoint(x: -6, y: 6 + flap * 9.5))
                        ctx.closePath()
                        ctx.setFillColor(paperShade)
                        ctx.setStrokeColor(foldEdge)
                        ctx.setLineWidth(0.75)
                        ctx.drawPath(using: .fillStroke)

                        // Folded diamond body + upright origami tail + crane neck/beak facing +X
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: -16, y: 8))   // Tail tip
                        ctx.addLine(to: CGPoint(x: -7, y: 0))    // Tail base
                        ctx.addLine(to: CGPoint(x: 6, y: -1))    // Chest
                        ctx.addLine(to: CGPoint(x: 13, y: 8))    // Head top
                        ctx.addLine(to: CGPoint(x: 18.5, y: 6.5))// Beak tip
                        ctx.addLine(to: CGPoint(x: 12, y: 4.5))  // Chin
                        ctx.addLine(to: CGPoint(x: 7, y: -3.5))  // Underchest
                        ctx.addLine(to: CGPoint(x: -4, y: -3.5)) // Belly
                        ctx.addLine(to: CGPoint(x: -10, y: 0.5)) // Back tail joint
                        ctx.closePath()
                        ctx.setFillColor(paperLight)
                        ctx.setStrokeColor(foldEdge)
                        ctx.setLineWidth(0.8)
                        ctx.setLineJoin(.round)
                        ctx.drawPath(using: .fillStroke)

                        // Front flapping origami wing
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: -5, y: -0.5))
                        ctx.addLine(to: CGPoint(x: 5.5, y: -0.5))
                        ctx.addLine(to: CGPoint(x: -2.5, y: 4 + flap * 11.5))
                        ctx.closePath()
                        ctx.setFillColor(paperLight)
                        ctx.setStrokeColor(foldEdge)
                        ctx.setLineWidth(0.8)
                        ctx.drawPath(using: .fillStroke)
                    }) {
                        craneFrames.append(cg)
                    }
                }
            }
            if f < craneFrames.count { return (craneFrames[f], sz) }
        } else {
            if swallowFrames.isEmpty {
                for i in 0..<count {
                    let phase = Double(i) / Double(count) * Double.pi * 2.0
                    let flap = CGFloat(sin(phase))
                    if let cg = makeBitmapCGImage(widthPt: sz.width, heightPt: sz.height, scale: 2.0, draw: { ctx in
                        ctx.translateBy(x: sz.width * 0.5, y: sz.height * 0.5)
                        let inkBlack = NSColor(srgbRed: 0.14, green: 0.14, blue: 0.18, alpha: 0.92).cgColor
                        let inkRusset = NSColor(srgbRed: 0.84, green: 0.34, blue: 0.22, alpha: 0.88).cgColor

                        // Back wing
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: -1, y: 1))
                        ctx.addQuadCurve(to: CGPoint(x: -8, y: 2 + flap * 8.5), control: CGPoint(x: 2, y: 4 + flap * 5.0))
                        ctx.addLine(to: CGPoint(x: -4, y: 0))
                        ctx.closePath()
                        ctx.setFillColor(inkBlack)
                        ctx.fillPath()

                        // Sleek swallow silhouette + forked tail
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: -14, y: 3.5))
                        ctx.addLine(to: CGPoint(x: -8, y: 0.2))
                        ctx.addLine(to: CGPoint(x: -14, y: -3.2))
                        ctx.addLine(to: CGPoint(x: -6, y: -1.4))
                        ctx.addQuadCurve(to: CGPoint(x: 11, y: 0.2), control: CGPoint(x: 3, y: -2.2))
                        ctx.addQuadCurve(to: CGPoint(x: 6, y: 2.4), control: CGPoint(x: 9, y: 2.5))
                        ctx.addLine(to: CGPoint(x: -6, y: 1.5))
                        ctx.closePath()
                        ctx.setFillColor(inkBlack)
                        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.32).cgColor)
                        ctx.setLineWidth(0.55)
                        ctx.drawPath(using: .fillStroke)

                        // Subtle autumn russet throat mark
                        ctx.setFillColor(inkRusset)
                        ctx.fillEllipse(in: CGRect(x: 4.5, y: -0.8, width: 3.6, height: 2.0))

                        // Front swept wing
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: -2, y: 0.5))
                        ctx.addQuadCurve(to: CGPoint(x: -6, y: 2.5 + flap * 9.5), control: CGPoint(x: 4, y: 3.5 + flap * 6.0))
                        ctx.addLine(to: CGPoint(x: 3.5, y: 0.2))
                        ctx.closePath()
                        ctx.setFillColor(inkBlack)
                        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.36).cgColor)
                        ctx.setLineWidth(0.6)
                        ctx.drawPath(using: .fillStroke)
                    }) {
                        swallowFrames.append(cg)
                    }
                }
            }
            if f < swallowFrames.count { return (swallowFrames[f], sz) }
        }
        return nil
    }

    static func rippleSprite(kind: RippleKind) -> CGImage? {
        switch kind {
        case .water:
            if let hit = waterRippleCache { return hit }
            waterRippleCache = makeBitmapCGImage(widthPt: 84, heightPt: 34, scale: 2.0) { ctx in
                ctx.setStrokeColor(NSColor(srgbRed: 0.78, green: 0.93, blue: 1.0, alpha: 0.88).cgColor)
                ctx.setLineWidth(1.3)
                ctx.strokeEllipse(in: CGRect(x: 3, y: 3, width: 78, height: 28))
                ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.55).cgColor)
                ctx.setLineWidth(0.75)
                ctx.strokeEllipse(in: CGRect(x: 13, y: 7, width: 58, height: 20))
            }
            return waterRippleCache
        case .sound:
            if let hit = soundRippleCache { return hit }
            soundRippleCache = makeBitmapCGImage(widthPt: 84, heightPt: 84, scale: 2.0) { ctx in
                ctx.setStrokeColor(NSColor(srgbRed: 1.0, green: 0.94, blue: 0.76, alpha: 0.75).cgColor)
                ctx.setLineWidth(1.1)
                ctx.strokeEllipse(in: CGRect(x: 5, y: 5, width: 74, height: 74))
            }
            return soundRippleCache
        case .wind:
            if let hit = windRippleCache { return hit }
            windRippleCache = makeBitmapCGImage(widthPt: 92, heightPt: 92, scale: 2.0) { ctx in
                ctx.setStrokeColor(NSColor(srgbRed: 1.0, green: 0.88, blue: 0.94, alpha: 0.72).cgColor)
                ctx.setLineWidth(1.2)
                ctx.setLineCap(.round)
                let arc = CGMutablePath()
                arc.addArc(center: CGPoint(x: 46, y: 46), radius: 38, startAngle: 0.3, endAngle: 4.9, clockwise: false)
                ctx.addPath(arc)
                ctx.strokePath()
            }
            return windRippleCache
        }
    }

    static func moteSprite() -> CGImage? {
        if let hit = moteCache { return hit }
        moteCache = makeBitmapCGImage(widthPt: 16, heightPt: 16, scale: 1.0) { ctx in
            if let g = CGGradient(colorsSpace: nativeCS, colors: [
                NSColor(srgbRed: 1.0, green: 0.94, blue: 0.82, alpha: 0.95).cgColor,
                NSColor(srgbRed: 1.0, green: 0.84, blue: 0.88, alpha: 0.35).cgColor,
                NSColor.clear.cgColor
            ] as CFArray, locations: [0, 0.45, 1]) {
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: 8, y: 8), startRadius: 0, endCenter: CGPoint(x: 8, y: 8), endRadius: 7.8, options: [])
            }
        }
        return moteCache
    }
}

// MARK: - ZenView (Pure Hardware CALayer Sprite Pooling)
final class ZenView: NSView {
    let engine: ZenEngine

    private var moteLayers: [CALayer] = []
    private var rippleLayers: [CALayer] = []
    private var lanternLayers: [CALayer] = []
    private var pieceLayers: [CALayer] = []
    private var birdLayers: [CALayer] = []
    private var furinBellLayer: CALayer?
    private var furinTanzakuLayer: CALayer?

    init(frame: NSRect, engine: ZenEngine) {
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

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // 1. Sun Motes & Mist
        let motes = engine.motes
        ensurePool(&moteLayers, count: motes.count, root: rootLayer) { l in
            l.zPosition = 2
            l.contents = ZenEngine.moteSprite()
        }
        for i in 0..<moteLayers.count {
            let l = moteLayers[i]
            if i < motes.count {
                let m = motes[i]
                l.isHidden = false
                l.contents = ZenEngine.moteSprite()
                l.bounds = CGRect(x: 0, y: 0, width: m.size, height: m.size)
                l.position = CGPoint(x: m.x, y: m.y)
                let breath = 0.34 + 0.18 * sin(m.phase)
                l.opacity = Float(max(0.16, min(0.55, breath)))
            } else {
                l.isHidden = true
            }
        }

        // 2. Water / Sound / Wind Ripples
        let ripples = engine.ripples
        ensurePool(&rippleLayers, count: ripples.count, root: rootLayer) { l in
            l.zPosition = 5
        }
        for i in 0..<rippleLayers.count {
            let l = rippleLayers[i]
            if i < ripples.count && ripples[i].age >= 0 {
                let r = ripples[i]
                let prog = max(0.0, min(1.0, r.age / r.duration))
                l.isHidden = false
                l.contents = ZenEngine.rippleSprite(kind: r.kind)
                if r.kind == .water {
                    let wDia = r.maxRadius * 2.0 * CGFloat(0.25 + prog * 0.75)
                    l.bounds = CGRect(x: 0, y: 0, width: wDia, height: wDia * 0.42)
                } else {
                    let dia = r.maxRadius * 2.0 * CGFloat(0.30 + prog * 0.70)
                    l.bounds = CGRect(x: 0, y: 0, width: dia, height: dia)
                }
                l.position = CGPoint(x: r.x, y: r.y)
                l.transform = (r.kind == .wind) ? CATransform3DMakeRotation(CGFloat(prog * 2.2), 0, 0, 1) : CATransform3DIdentity
                l.opacity = Float((1.0 - prog) * (r.kind == .water ? 0.72 : 0.56))
            } else {
                l.isHidden = true
            }
        }

        // 3. Sky & Water Lanterns
        let lanterns = engine.lanterns
        ensurePool(&lanternLayers, count: lanterns.count, root: rootLayer) { l in
            l.zPosition = 8
        }
        for i in 0..<lanternLayers.count {
            let l = lanternLayers[i]
            if i < lanterns.count, let sp = ZenEngine.lanternSprite(kind: lanterns[i].kind) {
                let ln = lanterns[i]
                l.isHidden = false
                l.contents = sp.image
                l.bounds = CGRect(x: 0, y: 0, width: sp.size.width, height: sp.size.height)
                l.position = CGPoint(x: ln.x, y: ln.y)
                let fadeIn = min(1.0, ln.age / 0.55)
                let fadeOut = max(0.0, min(1.0, (ln.maxAge - ln.age) / 3.2))
                let sc = ln.scale * (ln.kind == .sky ? CGFloat(max(0.65, 1.0 - (ln.age / ln.maxAge) * 0.30)) : 1.0)
                let swayRot = (ln.kind == .sky) ? CGFloat(sin(ln.phase)) * 0.06 : 0
                var t = CATransform3DMakeScale(sc, sc, 1)
                t = CATransform3DRotate(t, swayRot, 0, 0, 1)
                l.transform = t
                l.opacity = Float(fadeIn * fadeOut * 0.94)
            } else {
                l.isHidden = true
            }
        }

        // 4. 3D Tumbling Petals & Maple Leaves + Pond Floaters
        let pieces = engine.pieces
        ensurePool(&pieceLayers, count: pieces.count, root: rootLayer) { l in
            l.zPosition = 12
        }
        for i in 0..<pieceLayers.count {
            let l = pieceLayers[i]
            if i < pieces.count, let sp = ZenEngine.foliageSprite(kind: pieces[i].kind, variant: pieces[i].variant) {
                let p = pieces[i]
                l.isHidden = false
                l.contents = sp.image
                l.bounds = CGRect(x: 0, y: 0, width: sp.size.width, height: sp.size.height)
                l.position = CGPoint(x: p.x, y: p.y)
                l.zPosition = p.isFloatingOnPond ? 4 : (10 + p.depth * 8)

                if p.isFloatingOnPond {
                    let fadeOut = max(0.0, min(1.0, (p.pondDuration - p.pondTimer) / 2.2))
                    var t = CATransform3DMakeScale(p.depth, p.depth * 0.42, 1.0)
                    t = CATransform3DRotate(t, p.rotZ, 0, 0, 1)
                    l.transform = t
                    l.opacity = Float(fadeOut * Double(0.75 + p.depth * 0.15))
                } else {
                    var t = CATransform3DIdentity
                    t.m34 = -1.0 / 500.0
                    t = CATransform3DRotate(t, p.rotX, 1, 0, 0)
                    t = CATransform3DRotate(t, p.rotY, 0, 1, 0)
                    t = CATransform3DRotate(t, p.rotZ, 0, 0, 1)
                    t = CATransform3DScale(t, p.depth, p.depth, 1.0)
                    l.transform = t
                    l.opacity = Float(min(1.0, 0.56 + (p.depth - 0.65) * 0.72))
                }
            } else {
                l.isHidden = true
            }
        }

        // 5. Origami Cranes & Swallows
        let birds = engine.birds
        ensurePool(&birdLayers, count: birds.count, root: rootLayer) { l in
            l.zPosition = 20
        }
        for i in 0..<birdLayers.count {
            let l = birdLayers[i]
            if i < birds.count {
                let b = birds[i]
                if let sp = ZenEngine.birdSprite(species: b.species, frameIdx: Int(b.animPhase)) {
                    l.isHidden = false
                    l.contents = sp.image
                    l.bounds = CGRect(x: 0, y: 0, width: sp.size.width, height: sp.size.height)
                    l.position = CGPoint(x: b.x, y: b.y)
                    let facingRight = b.vx >= 0
                    let pitch = max(-0.35, min(0.35, atan2(b.vy, max(abs(b.vx), 40.0))))
                    let aff = CGAffineTransform(rotationAngle: facingRight ? pitch : -pitch)
                        .scaledBy(x: (facingRight ? 1.0 : -1.0) * b.depth, y: b.depth)
                    l.transform = CATransform3DMakeAffineTransform(aff)
                    l.opacity = Float(min(1.0, 0.78 + (b.depth - 0.88) * 0.8))
                } else {
                    l.isHidden = true
                }
            } else {
                l.isHidden = true
            }
        }

        // 6. Furin Glass Wind Chime (Top-Left Double Pendulum)
        if furinBellLayer == nil {
            let tanzaku = CALayer()
            tanzaku.anchorPoint = CGPoint(x: 0.5, y: 1.0)
            tanzaku.zPosition = 24
            rootLayer.addSublayer(tanzaku)
            furinTanzakuLayer = tanzaku

            let bell = CALayer()
            bell.anchorPoint = CGPoint(x: 0.5, y: 1.0)
            bell.zPosition = 25
            rootLayer.addSublayer(bell)
            furinBellLayer = bell
        }
        if engine.config.enableFurin, let bell = furinBellLayer, let tanzaku = furinTanzakuLayer {
            let sprites = ZenEngine.furinSprites(season: engine.config.seasonMode)
            let anchor = engine.furinAnchorPoint
            let stripScale: CGFloat = bounds.height <= 260 ? 0.78 : 1.0
            let bellDrop: CGFloat = 29.0 * stripScale

            bell.isHidden = false
            bell.contents = sprites.bell
            bell.bounds = CGRect(x: 0, y: 0, width: 34, height: 40)
            bell.position = anchor
            var bt = CATransform3DMakeRotation(engine.furinBellAngle, 0, 0, 1)
            bt = CATransform3DScale(bt, stripScale, stripScale, 1)
            bell.transform = bt
            bell.opacity = 0.96

            tanzaku.isHidden = false
            tanzaku.contents = sprites.tanzaku
            tanzaku.bounds = CGRect(x: 0, y: 0, width: 18, height: 60)
            tanzaku.position = CGPoint(
                x: anchor.x + sin(engine.furinBellAngle) * bellDrop,
                y: anchor.y - cos(engine.furinBellAngle) * bellDrop
            )
            var tt = CATransform3DMakeRotation(engine.furinTanzakuAngle, 0, 0, 1)
            tt = CATransform3DScale(tt, stripScale, stripScale, 1)
            tanzaku.transform = tt
            tanzaku.opacity = 0.96
        } else {
            furinBellLayer?.isHidden = true
            furinTanzakuLayer?.isHidden = true
        }

        CATransaction.commit()
    }
}

// MARK: - Minimalist Menu Bar Vector Icon (Sakura Petal & Furin)
func makeMenuBarZenIcon() -> NSImage {
    let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setStrokeColor(NSColor.black.cgColor)
        ctx.setLineWidth(1.45)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Minimalist Furin bell dome + tanzaku line at left + sakura petal curve
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 9, y: 16.5))
        ctx.addLine(to: CGPoint(x: 9, y: 14.5))
        ctx.strokePath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 4.0, y: 7.2))
        ctx.addCurve(to: CGPoint(x: 9.0, y: 14.5), control1: CGPoint(x: 3.4, y: 11.4), control2: CGPoint(x: 5.8, y: 14.5))
        ctx.addCurve(to: CGPoint(x: 14.0, y: 7.2), control1: CGPoint(x: 12.2, y: 14.5), control2: CGPoint(x: 14.6, y: 11.4))
        ctx.addQuadCurve(to: CGPoint(x: 4.0, y: 7.2), control: CGPoint(x: 9.0, y: 8.2))
        ctx.strokePath()

        // Hanging tanzaku strip below bell
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 9.0, y: 7.2))
        ctx.addLine(to: CGPoint(x: 9.0, y: 2.0))
        ctx.strokePath()
        ctx.stroke(CGRect(x: 7.4, y: 1.6, width: 3.2, height: 3.8))
        return true
    }
    img.isTemplate = true
    return img
}

// MARK: - Flipped Helper View
final class FlippedView: NSView {
    override var isFlipped: Bool { return true }
}

// MARK: - Zen Garden Control Panel (1-Column, 404 x 540pt, Bilingual VI/EN)
final class ZenControlController: NSWindowController {
    private var config: ZenConfig
    private var onConfigChanged: (ZenConfig, Bool) -> Void
    private var onTriggerGust: () -> Void
    private var onReleaseLantern: () -> Void
    private var getActiveCount: () -> (pieces: Int, lanterns: Int)

    private var titleLabel: NSTextField!
    private var langSegment: NSSegmentedControl!
    private var enabledCheck: NSButton!

    private var climateHeader: NSTextField!
    private var seasonLabel: NSTextField!
    private var seasonSegment: NSSegmentedControl!
    private var windLabel: NSTextField!
    private var windSegment: NSSegmentedControl!
    private var densityLabel: NSTextField!
    private var densitySlider: NSSlider!
    private var densityValLabel: NSTextField!

    private var displayHeader: NSTextField!
    private var layerLabel: NSTextField!
    private var layerPopup: NSPopUpButton!
    private var areaLabel: NSTextField!
    private var areaPopup: NSPopUpButton!
    private var clickLabel: NSTextField!
    private var clickPopup: NSPopUpButton!

    private var zenHeader: NSTextField!
    private var furinCheck: NSButton!
    private var pondCheck: NSButton!
    private var lanternCheck: NSButton!
    private var birdCheck: NSButton!
    private var mouseBrushCheck: NSButton!

    private var gustBtn: NSButton!
    private var lanternBtn: NSButton!
    private var resetBtn: NSButton!
    private var footerLabel: NSTextField!

    init(config: ZenConfig,
         onConfigChanged: @escaping (ZenConfig, Bool) -> Void,
         onTriggerGust: @escaping () -> Void,
         onReleaseLantern: @escaping () -> Void,
         getActiveCount: @escaping () -> (pieces: Int, lanterns: Int)) {
        self.config = config
        self.onConfigChanged = onConfigChanged
        self.onTriggerGust = onTriggerGust
        self.onReleaseLantern = onReleaseLantern
        self.getActiveCount = getActiveCount

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 428, height: 544),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacZen"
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
        titleLabel = makeLabel("MacZen", size: 15, bold: true)
        titleLabel.frame = NSRect(x: pad, y: 14, width: 230, height: 24)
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
        y += 27

        // Section 1: Season & Climate
        climateHeader = makeLabel("", size: 12.5, bold: true)
        climateHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(climateHeader)
        y += 23

        let col1W: CGFloat = 112
        let col2X: CGFloat = 130
        let col2W: CGFloat = 282

        seasonLabel = makeLabel("", size: 12)
        seasonLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(seasonLabel)
        seasonSegment = NSSegmentedControl(labels: ["", "", ""], trackingMode: .selectOne, target: self, action: #selector(controlChanged))
        seasonSegment.frame = NSRect(x: col2X, y: y, width: col2W, height: 24)
        root.addSubview(seasonSegment)
        y += 29

        windLabel = makeLabel("", size: 12)
        windLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(windLabel)
        windSegment = NSSegmentedControl(labels: ["", "", ""], trackingMode: .selectOne, target: self, action: #selector(controlChanged))
        windSegment.frame = NSRect(x: col2X, y: y, width: col2W, height: 24)
        root.addSubview(windSegment)
        y += 29

        densityLabel = makeLabel("", size: 12)
        densityLabel.frame = NSRect(x: pad, y: y + 2, width: col1W, height: 18)
        root.addSubview(densityLabel)
        densitySlider = NSSlider(value: 26, minValue: 10, maxValue: 45, target: self, action: #selector(controlChanged))
        densitySlider.frame = NSRect(x: col2X, y: y + 1, width: 210, height: 20)
        root.addSubview(densitySlider)
        densityValLabel = makeLabel("26", size: 11.5, color: .secondaryLabelColor)
        densityValLabel.alignment = .right
        densityValLabel.frame = NSRect(x: 344, y: y + 2, width: 68, height: 18)
        root.addSubview(densityValLabel)
        y += 29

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
        y += 30

        let div3 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div3.boxType = .separator
        root.addSubview(div3)
        y += 10

        // Section 3: Zen Details (5 Checkboxes)
        zenHeader = makeLabel("", size: 12.5, bold: true)
        zenHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(zenHeader)
        y += 22

        let checkH: CGFloat = 19
        let stepY: CGFloat = 22

        furinCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        furinCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(furinCheck); y += stepY

        pondCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        pondCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(pondCheck); y += stepY

        lanternCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        lanternCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(lanternCheck); y += stepY

        birdCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        birdCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(birdCheck); y += stepY

        mouseBrushCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        mouseBrushCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(mouseBrushCheck); y += 26

        let div4 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div4.boxType = .separator
        root.addSubview(div4)
        y += 10

        // Footer buttons
        gustBtn = NSButton(title: "", target: self, action: #selector(gustTapped))
        gustBtn.bezelStyle = .rounded
        gustBtn.frame = NSRect(x: pad, y: y, width: 146, height: 26)
        root.addSubview(gustBtn)

        lanternBtn = NSButton(title: "", target: self, action: #selector(lanternTapped))
        lanternBtn.bezelStyle = .rounded
        lanternBtn.frame = NSRect(x: pad + 152, y: y, width: 132, height: 26)
        root.addSubview(lanternBtn)

        resetBtn = NSButton(title: "", target: self, action: #selector(resetTapped))
        resetBtn.bezelStyle = .rounded
        resetBtn.frame = NSRect(x: pad + 290, y: y, width: 106, height: 26)
        root.addSubview(resetBtn)
        y += 32

        footerLabel = makeLabel("", size: 11, color: .secondaryLabelColor)
        footerLabel.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(footerLabel)
    }

    func updateStats() {
        let l = L10n(lang: config.language)
        let st = getActiveCount()
        footerLabel.stringValue = l.t(
            "Đang bay: \(st.pieces) cánh hoa/lá • \(st.lanterns) đèn lồng • Tự động lưu",
            "Active: \(st.pieces) petals/leaves • \(st.lanterns) lanterns • Auto-saved"
        )
    }

    func refreshUI() {
        let l = L10n(lang: config.language)
        window?.title = l.t("MacZen — Vườn Thiền Zen", "MacZen — Zen Garden")
        titleLabel.stringValue = l.t("MacZen — Vườn Thiền", "MacZen — Zen Garden")
        langSegment.selectedSegment = (config.language == .vi) ? 0 : 1
        enabledCheck.title = l.t("Bật Vườn Thiền ngoài màn hình", "Enable Desktop Zen Garden")
        enabledCheck.state = config.enabled ? .on : .off

        climateHeader.stringValue = l.t("Mùa & Khí Hậu", "Season & Climate")
        seasonLabel.stringValue = l.t("Mùa hiện tại:", "Season:")
        seasonSegment.setLabel(l.t("Xuân Sakura", "Sakura"), forSegment: 0)
        seasonSegment.setLabel(l.t("Thu Lá Phong", "Autumn"), forSegment: 1)
        seasonSegment.setLabel(l.t("Giao Mùa", "Blend"), forSegment: 2)
        switch config.seasonMode {
        case .sakura: seasonSegment.selectedSegment = 0
        case .autumn: seasonSegment.selectedSegment = 1
        case .blend: seasonSegment.selectedSegment = 2
        }

        windLabel.stringValue = l.t("Cường độ gió:", "Wind Force:")
        windSegment.setLabel(l.t("Tĩnh lặng", "Calm"), forSegment: 0)
        windSegment.setLabel(l.t("Gió nhẹ", "Breeze"), forSegment: 1)
        windSegment.setLabel(l.t("Gió mùa", "Monsoon"), forSegment: 2)
        switch config.windStrength {
        case .calm: windSegment.selectedSegment = 0
        case .breeze: windSegment.selectedSegment = 1
        case .monsoon: windSegment.selectedSegment = 2
        }

        densityLabel.stringValue = l.t("Mật độ cánh:", "Petal density:")
        densitySlider.integerValue = config.petalDensity
        densityValLabel.stringValue = l.t("\(config.petalDensity) cánh", "\(config.petalDensity) pcs")

        displayHeader.stringValue = l.t("Hiển thị & Tương tác", "Display & Interaction")
        layerLabel.stringValue = l.t("Lớp hiển thị:", "Window Layer:")
        layerPopup.removeAllItems()
        layerPopup.addItems(withTitles: [
            l.t("Nằm sát nền Desktop", "Desktop level (behind apps)"),
            l.t("Nổi trên cửa sổ (Floating)", "Float above windows")
        ])
        layerPopup.selectItem(at: config.windowLayerMode == .desktop ? 0 : 1)

        areaLabel.stringValue = l.t("Vùng hoạt động:", "Garden Area:")
        areaPopup.removeAllItems()
        areaPopup.addItems(withTitles: [
            l.t("Toàn màn hình (trên Dock)", "Full screen (above Dock)"),
            l.t("Dải sát Dock (240px)", "Dock strip (240px)")
        ])
        areaPopup.selectItem(at: config.areaMode == .fullScreen ? 0 : 1)

        clickLabel.stringValue = l.t("Khi click Desktop:", "Desktop Click:")
        clickPopup.removeAllItems()
        clickPopup.addItems(withTitles: [
            l.t("Gió bung hoa & Sóng hồ", "Wind burst & Pond ripple"),
            l.t("Thả Đèn Lồng / Hoa Đăng", "Release Sky / Water Lantern"),
            l.t("Chỉ quan sát (Tắt)", "Observe only (Off)")
        ])
        switch config.clickAction {
        case .zenTouch: clickPopup.selectItem(at: 0)
        case .releaseLantern: clickPopup.selectItem(at: 1)
        case .none: clickPopup.selectItem(at: 2)
        }

        zenHeader.stringValue = l.t("Chi tiết Thiền Vị", "Zen Elements")
        furinCheck.title = l.t("Chuông gió thủy tinh (Furin) góc trên", "Glass wind chime (Furin) at top-left")
        furinCheck.state = config.enableFurin ? .on : .off

        pondCheck.title = l.t("Mặt hồ gợn sóng & cánh hoa trôi nước", "Pond ripples & floating petals at bottom")
        pondCheck.state = config.enablePondZone ? .on : .off

        lanternCheck.title = l.t("Đèn trời & Hoa đăng trôi định kỳ", "Periodic sky lanterns & floating water lanterns")
        lanternCheck.state = config.enableLanterns ? .on : .off

        birdCheck.title = l.t("Hạc giấy Origami / Chim én lướt gió", "Origami cranes / ink swallows gliding")
        birdCheck.state = config.enableOrigamiBirds ? .on : .off

        mouseBrushCheck.title = l.t("Hiệu ứng Cọ Gió & Đẩy chuông theo chuột", "Mouse wind brush & chime push")
        mouseBrushCheck.state = config.enableMouseWindBrush ? .on : .off

        gustBtn.title = l.t("Thổi cơn gió hoa", "Blow Petal Gust")
        lanternBtn.title = l.t("Thả Đèn Lồng", "Release Lantern")
        resetBtn.title = l.t("Mặc định", "Defaults")

        updateStats()
    }

    func updateExternalConfig(_ newCfg: ZenConfig) {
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
        switch seasonSegment.selectedSegment {
        case 1: config.seasonMode = .autumn
        case 2: config.seasonMode = .blend
        default: config.seasonMode = .sakura
        }
        switch windSegment.selectedSegment {
        case 0: config.windStrength = .calm
        case 2: config.windStrength = .monsoon
        default: config.windStrength = .breeze
        }
        config.petalDensity = max(10, min(45, densitySlider.integerValue))
        densityValLabel.stringValue = L10n(lang: config.language).t("\(config.petalDensity) cánh", "\(config.petalDensity) pcs")

        config.windowLayerMode = (layerPopup.indexOfSelectedItem == 1) ? .floating : .desktop
        config.areaMode = (areaPopup.indexOfSelectedItem == 1) ? .dockStrip : .fullScreen
        switch clickPopup.indexOfSelectedItem {
        case 1: config.clickAction = .releaseLantern
        case 2: config.clickAction = .none
        default: config.clickAction = .zenTouch
        }

        config.enableFurin = (furinCheck.state == .on)
        config.enablePondZone = (pondCheck.state == .on)
        config.enableLanterns = (lanternCheck.state == .on)
        config.enableOrigamiBirds = (birdCheck.state == .on)
        config.enableMouseWindBrush = (mouseBrushCheck.state == .on)

        config.save()
        let windowNeedsRebuild = (oldLayer != config.windowLayerMode) || (oldArea != config.areaMode)
        onConfigChanged(config, windowNeedsRebuild)
        updateStats()
    }

    @objc private func gustTapped() {
        onTriggerGust()
    }

    @objc private func lanternTapped() {
        onReleaseLantern()
    }

    @objc private func resetTapped() {
        let lang = config.language
        var def = ZenConfig.defaultConfig()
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
    private var zenWindow: NSWindow!
    private var zenView: ZenView!
    private var engine: ZenEngine!
    private var config: ZenConfig = ZenConfig.load()
    private var controlPanel: ZenControlController?

    private var timer: Timer?
    private var currentInterval: TimeInterval = 1.0 / 20.0
    private var lastTickTime: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()
    private var isScreenAsleep: Bool = false
    private var statsTick: Int = 0
    private var clickMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let screenRect = computeWindowFrame()
        engine = ZenEngine(bounds: NSRect(origin: .zero, size: screenRect.size), config: config)
        buildZenWindow(rect: screenRect)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = makeMenuBarZenIcon()
            btn.imagePosition = .imageOnly
            btn.toolTip = "MacZen"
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

    private func buildZenWindow(rect: NSRect) {
        if zenWindow != nil {
            zenWindow.orderOut(nil)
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

        zenView = ZenView(frame: NSRect(origin: .zero, size: rect.size), engine: engine)
        zenView.autoresizingMask = [.width, .height]
        win.contentView = zenView
        if config.enabled {
            win.orderFront(nil)
        }
        zenWindow = win
        zenView.syncVectorLayers()
    }

    private func desiredFPS() -> Double {
        if !config.enabled || isScreenAsleep { return 0 }
        if !engine.ripples.isEmpty || config.windStrength == .monsoon {
            return 30.0
        }
        if config.windStrength == .calm && engine.birds.isEmpty && engine.lanterns.isEmpty {
            return 12.0
        }
        return 20.0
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
        if let f = zenWindow?.frame, f.contains(screenPt) {
            localPt = NSPoint(x: screenPt.x - f.origin.x, y: screenPt.y - f.origin.y)
        } else {
            localPt = nil
        }

        engine.step(dt: dt, mouseLocal: localPt)
        zenView.syncVectorLayers()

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
            guard let win = self.zenWindow, let view = self.zenView, win.frame.contains(screenPt) else { return }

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
        zenWindow.setFrame(newRect, display: true)
        engine.syncDensity(spreadAcrossScreen: false)
        zenView.syncVectorLayers()
    }

    private func rebuildMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()

        let openItem = NSMenuItem(title: l.t("Mở Bảng Điều Khiển Zen...", "Open Zen Control Panel..."), action: #selector(menuOpenPanel), keyEquivalent: ",")
        openItem.target = self
        menu.addItem(openItem)

        let gustItem = NSMenuItem(title: l.t("Thổi cơn gió hoa", "Blow Petal Gust"), action: #selector(menuBlowGust), keyEquivalent: "g")
        gustItem.target = self
        menu.addItem(gustItem)

        let lanternItem = NSMenuItem(title: l.t("Thả Đèn Lồng", "Release Lantern"), action: #selector(menuReleaseLantern), keyEquivalent: "l")
        lanternItem.target = self
        menu.addItem(lanternItem)

        let seasonCycleItem = NSMenuItem(title: l.t("Đổi nhanh mùa (Xuân / Thu / Giao Mùa)", "Cycle Season (Sakura / Autumn / Blend)"), action: #selector(menuCycleSeason), keyEquivalent: "s")
        seasonCycleItem.target = self
        menu.addItem(seasonCycleItem)

        menu.addItem(NSMenuItem.separator())

        let toggleTitle = config.enabled
            ? l.t("Tạm ẩn Vườn Thiền", "Pause Zen Garden")
            : l.t("Hiện lại Vườn Thiền", "Resume Zen Garden")
        let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(menuToggleEnabled), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let quitItem = NSMenuItem(title: l.t("Thoát MacZen", "Quit MacZen"), action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func menuOpenPanel() {
        if controlPanel == nil {
            controlPanel = ZenControlController(
                config: config,
                onConfigChanged: { [weak self] updated, rebuildWin in
                    self?.applyUpdatedConfig(updated, rebuildWindow: rebuildWin)
                },
                onTriggerGust: { [weak self] in
                    self?.menuBlowGust()
                },
                onReleaseLantern: { [weak self] in
                    self?.menuReleaseLantern()
                },
                getActiveCount: { [weak self] in
                    guard let self = self else { return (0, 0) }
                    return (self.engine.pieces.count, self.engine.lanterns.count)
                }
            )
        }
        controlPanel?.updateExternalConfig(config)
        controlPanel?.showWindow(nil)
        controlPanel?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func menuBlowGust() {
        engine.triggerSakuraGust()
        resetLoop(fps: desiredFPS())
    }

    @objc private func menuReleaseLantern() {
        engine.spawnLantern()
        resetLoop(fps: desiredFPS())
    }

    @objc private func menuCycleSeason() {
        switch config.seasonMode {
        case .sakura: config.seasonMode = .autumn
        case .autumn: config.seasonMode = .blend
        case .blend: config.seasonMode = .sakura
        }
        config.save()
        applyUpdatedConfig(config, rebuildWindow: false)
        controlPanel?.updateExternalConfig(config)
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

    private func applyUpdatedConfig(_ newCfg: ZenConfig, rebuildWindow: Bool) {
        self.config = newCfg
        engine.config = newCfg
        engine.syncDensity(spreadAcrossScreen: false)

        if rebuildWindow {
            let newRect = computeWindowFrame()
            engine.bounds = NSRect(origin: .zero, size: newRect.size)
            buildZenWindow(rect: newRect)
        } else {
            if newCfg.enabled {
                zenWindow.orderFront(nil)
            } else {
                zenWindow.orderOut(nil)
            }
            zenView.syncVectorLayers()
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
