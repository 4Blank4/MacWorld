import Cocoa

// MARK: - Color Helpers
private extension NSColor {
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
            r = 0.2; g = 0.7; b = 0.6
        }
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }
}

private func clamp<T: Comparable>(_ v: T, _ lo: T, _ hi: T) -> T {
    return max(lo, min(hi, v))
}

// MARK: - Enums & Localization
enum AppLanguage: String, Codable {
    case vi
    case en
}

struct L10n {
    let lang: AppLanguage
    func t(_ vi: String, _ en: String) -> String { lang == .vi ? vi : en }
}

enum WeatherMode: String, Codable {
    case calm
    case breeze
    case drizzle

    var rainRateRange: ClosedRange<Double>? {
        switch self {
        case .calm: return nil
        case .breeze: return nil
        case .drizzle: return 0.35...0.85
        }
    }
}

enum PondPalette: String, Codable {
    case jade
    case moonlight
    case autumn

    var padColors: (centerHex: String, edgeHex: String, veinHex: String) {
        switch self {
        case .jade: return ("#34A876", "#165B40", "#6EE7B7")
        case .moonlight: return ("#2C6E7A", "#123847", "#7DD3FC")
        case .autumn: return ("#467D59", "#1B4635", "#A7F3D0")
        }
    }

    var flowerColors: (outerHex: String, innerHex: String) {
        switch self {
        case .jade: return ("#F472B6", "#FCE7F3")
        case .moonlight: return ("#A78BFA", "#F5F3FF")
        case .autumn: return ("#FDE68A", "#FFFBEB")
        }
    }
}

enum PondLayerMode: String, Codable {
    case desktop
    case floating
}

enum PondAreaMode: String, Codable {
    case fullScreen
    case dockStrip
}

enum PondClickAction: String, Codable {
    case feedAndRipple
    case zenRipple
    case none
}

enum KoiVariety: Int, CaseIterable {
    case kohaku = 0
    case sanke = 1
    case yamabuki = 2
    case platinum = 3
    case showa = 4
}

// MARK: - Config Persistence (~/Library/Application Support/MacPond/config.json)
struct PondConfig: Codable {
    var language: AppLanguage
    var enabled: Bool
    var weatherMode: WeatherMode
    var koiCount: Int
    var palette: PondPalette
    var windowLayerMode: PondLayerMode
    var areaMode: PondAreaMode
    var clickAction: PondClickAction
    var enableKoi: Bool
    var enableLotus: Bool
    var enableMinnowsAndPetals: Bool
    var enableDragonfly: Bool
    var enableMouseRipple: Bool

    static var appSupportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MacPond", isDirectory: true)
    }

    static var configURL: URL {
        return appSupportDir.appendingPathComponent("config.json")
    }

    static func defaultConfig() -> PondConfig {
        return PondConfig(
            language: .vi,
            enabled: true,
            weatherMode: .drizzle,
            koiCount: 8,
            palette: .jade,
            windowLayerMode: .desktop,
            areaMode: .fullScreen,
            clickAction: .feedAndRipple,
            enableKoi: true,
            enableLotus: true,
            enableMinnowsAndPetals: true,
            enableDragonfly: true,
            enableMouseRipple: true
        )
    }

    init(language: AppLanguage,
         enabled: Bool,
         weatherMode: WeatherMode,
         koiCount: Int,
         palette: PondPalette,
         windowLayerMode: PondLayerMode,
         areaMode: PondAreaMode,
         clickAction: PondClickAction,
         enableKoi: Bool,
         enableLotus: Bool,
         enableMinnowsAndPetals: Bool,
         enableDragonfly: Bool,
         enableMouseRipple: Bool) {
        self.language = language
        self.enabled = enabled
        self.weatherMode = weatherMode
        self.koiCount = clamp(koiCount, 4, 14)
        self.palette = palette
        self.windowLayerMode = windowLayerMode
        self.areaMode = areaMode
        self.clickAction = clickAction
        self.enableKoi = enableKoi
        self.enableLotus = enableLotus
        self.enableMinnowsAndPetals = enableMinnowsAndPetals
        self.enableDragonfly = enableDragonfly
        self.enableMouseRipple = enableMouseRipple
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let def = PondConfig.defaultConfig()
        language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        weatherMode = try c.decodeIfPresent(WeatherMode.self, forKey: .weatherMode) ?? def.weatherMode
        let rawCount = try c.decodeIfPresent(Int.self, forKey: .koiCount) ?? def.koiCount
        koiCount = clamp(rawCount, 4, 14)
        palette = try c.decodeIfPresent(PondPalette.self, forKey: .palette) ?? def.palette
        windowLayerMode = try c.decodeIfPresent(PondLayerMode.self, forKey: .windowLayerMode) ?? def.windowLayerMode
        areaMode = try c.decodeIfPresent(PondAreaMode.self, forKey: .areaMode) ?? def.areaMode
        clickAction = try c.decodeIfPresent(PondClickAction.self, forKey: .clickAction) ?? def.clickAction
        enableKoi = try c.decodeIfPresent(Bool.self, forKey: .enableKoi) ?? def.enableKoi
        enableLotus = try c.decodeIfPresent(Bool.self, forKey: .enableLotus) ?? def.enableLotus
        enableMinnowsAndPetals = try c.decodeIfPresent(Bool.self, forKey: .enableMinnowsAndPetals) ?? def.enableMinnowsAndPetals
        enableDragonfly = try c.decodeIfPresent(Bool.self, forKey: .enableDragonfly) ?? def.enableDragonfly
        enableMouseRipple = try c.decodeIfPresent(Bool.self, forKey: .enableMouseRipple) ?? def.enableMouseRipple
    }

    static func load() -> PondConfig {
        if let data = try? Data(contentsOf: configURL),
           let cfg = try? JSONDecoder().decode(PondConfig.self, from: data) {
            return cfg
        }
        let def = defaultConfig()
        def.save()
        return def
    }

    func save() {
        try? FileManager.default.createDirectory(at: PondConfig.appSupportDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(self) {
            try? data.write(to: PondConfig.configURL, options: .atomic)
        }
    }
}

// MARK: - Pond Entities
final class KoiEntity {
    var variety: KoiVariety
    var x: CGFloat
    var y: CGFloat
    var heading: CGFloat
    var targetHeading: CGFloat
    var angularVelocity: CGFloat = 0
    var speed: CGFloat
    var baseSpeed: CGFloat
    var lengthPt: CGFloat
    var depth: CGFloat // 0.30 (deep) -> 1.0 (water surface)
    var targetDepth: CGFloat
    var swimPhase: Double
    var wanderTimer: Double = 0
    var surfaceTimer: Double = 0
    var bendFrame: Int = 7
    var isChasingFood: Bool = false

    init(variety: KoiVariety, x: CGFloat, y: CGFloat, heading: CGFloat, lengthPt: CGFloat, speed: CGFloat, depth: CGFloat) {
        self.variety = variety
        self.x = x; self.y = y
        self.heading = heading; self.targetHeading = heading
        self.lengthPt = lengthPt
        self.baseSpeed = speed; self.speed = speed
        self.depth = depth; self.targetDepth = depth
        self.swimPhase = Double.random(in: 0...(Double.pi * 2))
        self.wanderTimer = Double.random(in: 1.5...4.5)
        self.surfaceTimer = Double.random(in: 6.0...18.0)
    }
}

final class LotusPadEntity {
    var baseX: CGFloat
    var baseY: CGFloat
    var x: CGFloat
    var y: CGFloat
    let diameter: CGFloat
    let variant: Int
    var baseAngle: CGFloat
    var angle: CGFloat
    var swayPhase: Double
    var rippleTilt: CGFloat = 0

    init(x: CGFloat, y: CGFloat, diameter: CGFloat, variant: Int, angle: CGFloat) {
        self.baseX = x; self.baseY = y
        self.x = x; self.y = y
        self.diameter = diameter; self.variant = variant
        self.baseAngle = angle; self.angle = angle
        self.swayPhase = Double.random(in: 0...(Double.pi * 2))
    }
}

final class LotusFlowerEntity {
    var padIndex: Int
    var x: CGFloat = 0
    var y: CGFloat = 0
    let diameter: CGFloat
    let variant: Int
    var angle: CGFloat

    init(padIndex: Int, diameter: CGFloat, variant: Int, angle: CGFloat) {
        self.padIndex = padIndex
        self.diameter = diameter
        self.variant = variant
        self.angle = angle
    }
}

final class MedakaMinnow {
    var x: CGFloat
    var y: CGFloat
    var heading: CGFloat
    var speed: CGFloat
    var burstTimer: Double
    let lengthPt: CGFloat
    var phase: Double

    init(x: CGFloat, y: CGFloat, lengthPt: CGFloat) {
        self.x = x; self.y = y
        self.heading = CGFloat.random(in: 0...(CGFloat.pi * 2))
        self.speed = CGFloat.random(in: 24...42)
        self.burstTimer = Double.random(in: 0.4...1.8)
        self.lengthPt = lengthPt
        self.phase = Double.random(in: 0...(Double.pi * 2))
    }
}

final class FloatingPetal {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var angle: CGFloat
    var spinSpeed: CGFloat
    let variant: Int
    let sizePt: CGFloat

    init(x: CGFloat, y: CGFloat, variant: Int, sizePt: CGFloat) {
        self.x = x; self.y = y
        self.vx = CGFloat.random(in: 3.5...8.5)
        self.vy = CGFloat.random(in: -3.5...2.0)
        self.angle = CGFloat.random(in: 0...(CGFloat.pi * 2))
        self.spinSpeed = CGFloat.random(in: -0.25...0.25)
        self.variant = variant; self.sizePt = sizePt
    }
}

enum DragonflyState {
    case skimming
    case perching
    case leaving
}

final class DragonflyEntity {
    var isActive: Bool = false
    var isCrimson: Bool = false
    var state: DragonflyState = .skimming
    var x: CGFloat = 0
    var y: CGFloat = 0
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var heading: CGFloat = 0
    var targetX: CGFloat = 0
    var targetY: CGFloat = 0
    var altitude: CGFloat = 1.0 // 1.0 high, 0.0 perched on lotus
    var wingPhase: Double = 0
    var stateTimer: Double = 0
    var dipCooldown: Double = 2.0
    var targetPadIdx: Int?
}

final class RippleFX {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var age: Double = 0
    var maxLife: Double = 1.6
    var minRadius: CGFloat = 6
    var maxRadius: CGFloat = 68
    var startAlpha: Float = 0.45
}

final class FoodPellet {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var age: Double = 0
    var maxLife: Double = 22.0
}

// MARK: - Top-Down Zen Koi Pond Simulation Engine
final class PondEngine {
    var kois: [KoiEntity] = []
    var lotusPads: [LotusPadEntity] = []
    var lotusFlowers: [LotusFlowerEntity] = []
    var minnows: [MedakaMinnow] = []
    var petals: [FloatingPetal] = []
    var dragonflies: [DragonflyEntity] = (0..<2).map { _ in DragonflyEntity() }
    var ripples: [RippleFX] = (0..<36).map { _ in RippleFX() }
    var pellets: [FoodPellet] = (0..<18).map { _ in FoodPellet() }

    var bounds: NSRect
    var config: PondConfig

    var simTime: Double = 0
    private var rainTimer: Double = 0.5
    private var breezeRippleTimer: Double = 5.5
    private var dragonflySpawnTimer: Double = 14.0
    private var lastMousePt: NSPoint?
    private var lastRippleMousePt: NSPoint?
    private var mouseRippleCooldown: Double = 0
    private var lastBounds: NSSize = .zero

    // Static 2x / 1.5x Retina CGImage Caches
    private static var cachedPaletteKey: String = ""
    private static var koiFrames: [[CGImage]] = [] // 5 varieties x 15 bend frames
    private static var koiShadowFrames: [CGImage] = [] // 15 shared soft black silhouettes
    private static var padSprites: [CGImage] = [] // 3 variants
    private static var padShadowSprites: [CGImage] = [] // 3 variants
    private static var flowerSprites: [CGImage] = [] // 2 variants
    private static var minnowSpriteCache: CGImage?
    private static var minnowShadowCache: CGImage?
    private static var petalSprites: [CGImage] = [] // 3 variants
    private static var dragonflyWingSprites: [[CGImage]] = [] // 2 colors x 2 wing frames
    private static var dragonflyShadowCache: CGImage?
    private static var rippleCache: CGImage?
    private static var pelletCache: CGImage?

    private static let nativeCS: CGColorSpace = {
        return NSScreen.screens.first?.colorSpace?.cgColorSpace ?? CGColorSpaceCreateDeviceRGB()
    }()
    private static let bitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    init(bounds: NSRect, config: PondConfig) {
        self.bounds = bounds
        self.config = config
        rebuildLotusAndFlora()
        syncKoiPopulation()
    }

    static func invalidatePaletteCacheIfNeeded(palette: PondPalette) {
        if cachedPaletteKey != palette.rawValue {
            cachedPaletteKey = palette.rawValue
            padSprites.removeAll()
            flowerSprites.removeAll()
            petalSprites.removeAll()
        }
    }

    func rebuildLotusAndFlora() {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        lastBounds = bounds.size

        lotusPads.removeAll()
        lotusFlowers.removeAll()

        if h <= 260 {
            // Dock strip layout (3 clusters tucked neatly at edges)
            lotusPads.append(LotusPadEntity(x: w * 0.14, y: h * 0.34, diameter: 76, variant: 0, angle: 0.4))
            lotusPads.append(LotusPadEntity(x: w * 0.20, y: h * 0.24, diameter: 58, variant: 1, angle: 2.1))
            lotusPads.append(LotusPadEntity(x: w * 0.48, y: h * 0.78, diameter: 68, variant: 2, angle: -1.1))
            lotusPads.append(LotusPadEntity(x: w * 0.73, y: h * 0.32, diameter: 82, variant: 0, angle: 1.5))
            lotusPads.append(LotusPadEntity(x: w * 0.79, y: h * 0.22, diameter: 60, variant: 1, angle: 3.4))

            lotusFlowers.append(LotusFlowerEntity(padIndex: 0, diameter: 36, variant: 0, angle: 0.2))
            lotusFlowers.append(LotusFlowerEntity(padIndex: 3, diameter: 38, variant: 1, angle: 1.4))
        } else {
            // Full screen: 3 tasteful corner clusters (bottom-left, top-left, bottom-right, keeping right icon margin x > 86% clear)
            // Cluster 1: bottom-left rocky bank
            lotusPads.append(LotusPadEntity(x: w * 0.15, y: h * 0.16, diameter: 108, variant: 0, angle: 0.55))
            lotusPads.append(LotusPadEntity(x: w * 0.22, y: h * 0.11, diameter: 78, variant: 1, angle: 2.25))
            lotusPads.append(LotusPadEntity(x: w * 0.11, y: h * 0.25, diameter: 64, variant: 2, angle: -0.95))

            // Cluster 2: top-left overhanging corner
            lotusPads.append(LotusPadEntity(x: w * 0.13, y: h * 0.81, diameter: 96, variant: 1, angle: -1.75))
            lotusPads.append(LotusPadEntity(x: w * 0.20, y: h * 0.87, diameter: 68, variant: 2, angle: 1.15))

            // Cluster 3: bottom-right edge (leaving macOS icon column clean)
            lotusPads.append(LotusPadEntity(x: w * 0.74, y: h * 0.14, diameter: 112, variant: 2, angle: 1.45))
            lotusPads.append(LotusPadEntity(x: w * 0.67, y: h * 0.11, diameter: 72, variant: 0, angle: 3.85))

            lotusFlowers.append(LotusFlowerEntity(padIndex: 0, diameter: 48, variant: 0, angle: 0.35))
            lotusFlowers.append(LotusFlowerEntity(padIndex: 3, diameter: 42, variant: 1, angle: 1.85))
            lotusFlowers.append(LotusFlowerEntity(padIndex: 5, diameter: 46, variant: 0, angle: 2.95))
        }

        for fl in lotusFlowers {
            if fl.padIndex < lotusPads.count {
                let p = lotusPads[fl.padIndex]
                fl.x = p.x + p.diameter * 0.24
                fl.y = p.y + p.diameter * 0.16
            }
        }

        // Minnows (7 nimble Medaka near edges & lotus clusters)
        minnows.removeAll()
        for i in 0..<7 {
            let pad = lotusPads[i % max(1, lotusPads.count)]
            minnows.append(MedakaMinnow(
                x: clamp(pad.x + CGFloat.random(in: -70...90), 30, w - 40),
                y: clamp(pad.y + CGFloat.random(in: -60...70), 30, h - 30),
                lengthPt: CGFloat.random(in: 18...24)
            ))
        }

        // Floating petals / autumn leaves (9 pieces)
        petals.removeAll()
        for i in 0..<9 {
            petals.append(FloatingPetal(
                x: CGFloat.random(in: 20...(w - 20)),
                y: CGFloat.random(in: 20...(h - 20)),
                variant: i % 3,
                sizePt: CGFloat.random(in: 9...14)
            ))
        }
    }

    func syncKoiPopulation() {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let target = clamp(config.koiCount, 4, 14)

        while kois.count < target {
            let idx = kois.count
            let variety = KoiVariety.allCases[idx % KoiVariety.allCases.count]
            let len = CGFloat.random(in: 86...118)
            let spd = CGFloat.random(in: 32...50)
            let dep = CGFloat.random(in: 0.40...0.95)
            kois.append(KoiEntity(
                variety: variety,
                x: CGFloat.random(in: (w * 0.12)...(w * 0.85)),
                y: CGFloat.random(in: (h * 0.15)...(h * 0.85)),
                heading: CGFloat.random(in: 0...(CGFloat.pi * 2)),
                lengthPt: len,
                speed: spd,
                depth: dep
            ))
        }
        if kois.count > target {
            kois.removeLast(kois.count - target)
        }
    }

    // MARK: - Bounded Pool Spawners
    @discardableResult
    func spawnRipple(x: CGFloat, y: CGFloat, minR: CGFloat = 6, maxR: CGFloat = 68, maxLife: Double = 1.6, startAlpha: Float = 0.44) -> RippleFX {
        let slot = ripples.first(where: { !$0.isActive })
            ?? ripples.max(by: { $0.age < $1.age })
            ?? ripples[0]
        slot.isActive = true
        slot.x = x
        slot.y = y
        slot.age = 0
        slot.maxLife = maxLife
        slot.minRadius = minR
        slot.maxRadius = maxR
        slot.startAlpha = startAlpha
        return slot
    }

    @discardableResult
    func spawnPellet(x: CGFloat, y: CGFloat) -> FoodPellet {
        let slot = pellets.first(where: { !$0.isActive })
            ?? pellets.max(by: { $0.age < $1.age })
            ?? pellets[0]
        slot.isActive = true
        slot.x = x
        slot.y = y
        slot.vx = CGFloat.random(in: -8...8)
        slot.vy = CGFloat.random(in: -8...8)
        slot.age = 0
        slot.maxLife = 22.0
        return slot
    }

    func scatterFood(at point: NSPoint? = nil) {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let center = point ?? NSPoint(x: CGFloat.random(in: (w * 0.25)...(w * 0.75)),
                                      y: CGFloat.random(in: (h * 0.25)...(h * 0.75)))
        // 2 concentric ripples + 2-3 floating pellets
        spawnRipple(x: center.x, y: center.y, minR: 6, maxR: 72, maxLife: 1.5, startAlpha: 0.48)
        spawnRipple(x: center.x, y: center.y, minR: 14, maxR: 105, maxLife: 1.9, startAlpha: 0.30)

        let count = Int.random(in: 2...3)
        for _ in 0..<count {
            spawnPellet(
                x: clamp(center.x + CGFloat.random(in: -18...18), 20, w - 20),
                y: clamp(center.y + CGFloat.random(in: -18...18), 20, h - 20)
            )
        }
    }

    func triggerZenRipples(at point: NSPoint? = nil) {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let pt = point ?? NSPoint(x: CGFloat.random(in: (w * 0.28)...(w * 0.72)),
                                  y: CGFloat.random(in: (h * 0.28)...(h * 0.72)))
        spawnRipple(x: pt.x, y: pt.y, minR: 12, maxR: 100, maxLife: 1.8, startAlpha: 0.50)
        spawnRipple(x: pt.x, y: pt.y, minR: 16, maxR: 124, maxLife: 2.2, startAlpha: 0.38)
        spawnRipple(x: pt.x, y: pt.y, minR: 20, maxR: 140, maxLife: 2.6, startAlpha: 0.26)

        // Gently push nearby floating petals and tilt nearby lotus pads
        for petal in petals {
            let dx = petal.x - pt.x, dy = petal.y - pt.y
            let dist = hypot(dx, dy)
            if dist > 1 && dist < 160 {
                let push = (1.0 - dist / 160.0) * 18.0
                petal.vx += (dx / dist) * push
                petal.vy += (dy / dist) * push
            }
        }
        for pad in lotusPads {
            let dist = hypot(pad.x - pt.x, pad.y - pt.y)
            if dist < 170 {
                pad.rippleTilt += (1.0 - dist / 170.0) * 0.08
            }
        }
    }

    func spawnDragonfly() {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let slot = dragonflies.first(where: { !$0.isActive })
            ?? dragonflies.max(by: { $0.stateTimer < $1.stateTimer })
            ?? dragonflies[0]

        let fromLeft = Bool.random()
        slot.isActive = true
        slot.isCrimson = Bool.random()
        slot.state = .skimming
        slot.x = fromLeft ? -30 : (w + 30)
        slot.y = CGFloat.random(in: (h * 0.20)...(h * 0.85))
        slot.targetX = CGFloat.random(in: (w * 0.22)...(w * 0.78))
        slot.targetY = CGFloat.random(in: (h * 0.20)...(h * 0.82))
        slot.heading = atan2(slot.targetY - slot.y, slot.targetX - slot.x)
        slot.vx = cos(slot.heading) * 115
        slot.vy = sin(slot.heading) * 115
        slot.altitude = 1.0
        slot.stateTimer = Double.random(in: 5.0...8.5)
        slot.dipCooldown = Double.random(in: 1.5...3.2)
        slot.targetPadIdx = (config.enableLotus && !lotusPads.isEmpty && Double.random(in: 0...1) < 0.72)
            ? Int.random(in: 0..<lotusPads.count)
            : nil
    }

    func handleDesktopClick(at point: NSPoint) {
        switch config.clickAction {
        case .none:
            return
        case .zenRipple:
            triggerZenRipples(at: point)
        case .feedAndRipple:
            scatterFood(at: point)
        }
    }

    // MARK: - Simulation Step
    func step(dt: Double, mouseLocal: NSPoint?) {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        if abs(w - lastBounds.width) > 40 || abs(h - lastBounds.height) > 40 {
            rebuildLotusAndFlora()
        }

        simTime += dt

        var mouseVel = NSPoint.zero
        if let mp = mouseLocal, let prev = lastMousePt, dt > 0.001 {
            mouseVel = NSPoint(x: (mp.x - prev.x) / CGFloat(dt), y: (mp.y - prev.y) / CGFloat(dt))
        }
        lastMousePt = mouseLocal
        let mouseSpeed = hypot(mouseVel.x, mouseVel.y)

        // 1. Mouse Water-Skim Ripples (~max 4/sec when moved >= 42pt)
        mouseRippleCooldown = max(0, mouseRippleCooldown - dt)
        if config.enableMouseRipple, let mp = mouseLocal {
            let movedDist: CGFloat = lastRippleMousePt.map { hypot(mp.x - $0.x, mp.y - $0.y) } ?? 100
            if movedDist >= 42 && mouseRippleCooldown <= 0 {
                lastRippleMousePt = mp
                mouseRippleCooldown = 0.25
                spawnRipple(x: mp.x, y: mp.y, minR: 6, maxR: 54, maxLife: 1.35, startAlpha: 0.42)
            }
        }

        // 2. Weather Effects (Drizzle raindrop ripples & Breeze streaks)
        if let rainRange = config.weatherMode.rainRateRange {
            rainTimer -= dt
            if rainTimer <= 0 {
                rainTimer = Double.random(in: rainRange)
                let rx = CGFloat.random(in: 24...(w - 24))
                let ry = CGFloat.random(in: 24...(h - 24))
                spawnRipple(x: rx, y: ry, minR: 4, maxR: 42, maxLife: 1.25, startAlpha: 0.38)
            }
        } else if config.weatherMode == .breeze {
            breezeRippleTimer -= dt
            if breezeRippleTimer <= 0 {
                breezeRippleTimer = Double.random(in: 4.5...8.0)
                let rx = CGFloat.random(in: 40...(w - 40))
                let ry = CGFloat.random(in: 40...(h - 40))
                spawnRipple(x: rx, y: ry, minR: 10, maxR: 84, maxLife: 2.0, startAlpha: 0.24)
            }
        }

        // 3. Koi Top-Down Steering & Curvature Physics
        let activePellets = pellets.filter { $0.isActive }
        var chasingCount = 0
        if config.enableKoi {
            let margin: CGFloat = min(90, min(w, h) * 0.20)
            for koi in kois {
                koi.wanderTimer -= dt
                koi.surfaceTimer -= dt

                // Find nearest pellet if available (up to 3 Koi chase)
                var chosenPellet: FoodPellet?
                if chasingCount < 3, !activePellets.isEmpty {
                    var bestDist: CGFloat = 340
                    for p in activePellets {
                        let d = hypot(p.x - koi.x, p.y - koi.y)
                        if d < bestDist {
                            bestDist = d
                            chosenPellet = p
                        }
                    }
                }

                if let pellet = chosenPellet {
                    chasingCount += 1
                    koi.isChasingFood = true
                    koi.targetHeading = atan2(pellet.y - koi.y, pellet.x - koi.x)
                    koi.targetDepth = 1.0
                    let targetSpd = koi.baseSpeed * 1.65
                    koi.speed += (targetSpd - koi.speed) * CGFloat(min(1.0, dt * 3.5))

                    if hypot(pellet.x - koi.x, pellet.y - koi.y) < 24 {
                        pellet.isActive = false
                        spawnRipple(x: pellet.x, y: pellet.y, minR: 6, maxR: 56, maxLife: 1.4, startAlpha: 0.50)
                    }
                } else {
                    koi.isChasingFood = false
                    koi.speed += (koi.baseSpeed - koi.speed) * CGFloat(min(1.0, dt * 2.0))

                    // Gentle wide arc boundary avoidance (no sharp wall bounces)
                    if koi.x < margin || koi.x > w - margin || koi.y < margin || koi.y > h - margin {
                        let centerAngle = atan2(h * 0.5 - koi.y, w * 0.5 - koi.x)
                        koi.targetHeading = centerAngle + CGFloat.random(in: -0.45...0.45)
                        koi.wanderTimer = Double.random(in: 1.8...3.4)
                    } else if koi.wanderTimer <= 0 {
                        koi.wanderTimer = Double.random(in: 2.2...5.2)
                        koi.targetHeading = koi.heading + CGFloat.random(in: -0.95...0.95)
                    }

                    // Occasional graceful surfacing for a subtle water ripple
                    if koi.surfaceTimer <= 0 {
                        koi.surfaceTimer = Double.random(in: 10.0...22.0)
                        if koi.depth < 0.85 {
                            koi.targetDepth = 1.0
                        } else {
                            koi.targetDepth = CGFloat.random(in: 0.36...0.78)
                        }
                    } else if koi.depth > 0.96 && koi.surfaceTimer < 16.0 && Double.random(in: 0...1) < 0.04 {
                        spawnRipple(x: koi.x + cos(koi.heading) * (koi.lengthPt * 0.32),
                                    y: koi.y + sin(koi.heading) * (koi.lengthPt * 0.32),
                                    minR: 4, maxR: 42, maxLife: 1.35, startAlpha: 0.36)
                        koi.targetDepth = CGFloat.random(in: 0.38...0.75)
                    }
                }

                // Mouse reaction: scatter slightly on fast cursor flick, calm otherwise
                if config.enableMouseRipple, let mp = mouseLocal {
                    let dx = koi.x - mp.x, dy = koi.y - mp.y
                    let dist = hypot(dx, dy)
                    if mouseSpeed > 340 && dist < 125 && !koi.isChasingFood {
                        koi.targetHeading = atan2(dy, dx)
                        koi.speed = max(koi.speed, koi.baseSpeed * 1.55)
                    }
                }

                // Smooth angular steering -> curvature spine frame selection
                var deltaAngle = koi.targetHeading - koi.heading
                while deltaAngle > .pi { deltaAngle -= .pi * 2 }
                while deltaAngle < -.pi { deltaAngle += .pi * 2 }

                let maxTurnRate: CGFloat = koi.isChasingFood ? 2.6 : 1.35
                let desiredAngVel = clamp(deltaAngle * 2.2, -maxTurnRate, maxTurnRate)
                koi.angularVelocity += (desiredAngVel - koi.angularVelocity) * CGFloat(min(1.0, dt * 5.0))
                koi.heading += koi.angularVelocity * CGFloat(dt)

                // Depth interpolation
                koi.depth += (koi.targetDepth - koi.depth) * CGFloat(min(1.0, dt * 1.1))

                // Swim cadence & curvature frame (0..14)
                let cadence = Double(koi.speed / 36.0) * 5.4
                koi.swimPhase += dt * cadence
                let bend = clamp(koi.angularVelocity * 0.55 + CGFloat(sin(koi.swimPhase)) * 0.28, -1.0, 1.0)
                let normalized = (bend + 1.0) * 0.5
                koi.bendFrame = clamp(Int(round(normalized * 14.0)), 0, 14)

                koi.x += cos(koi.heading) * koi.speed * CGFloat(dt)
                koi.y += sin(koi.heading) * koi.speed * CGFloat(dt)
            }
        }

        // 4. Lotus Pads Gentle Sway & Ripple Tilt
        if config.enableLotus {
            let swayFactor: CGFloat = (config.weatherMode == .calm) ? 0.55 : (config.weatherMode == .breeze ? 1.35 : 1.0)
            for pad in lotusPads {
                pad.swayPhase += dt * 0.85
                pad.rippleTilt *= CGFloat(pow(0.12, dt))
                pad.x = pad.baseX + CGFloat(sin(pad.swayPhase)) * 2.4 * swayFactor
                pad.y = pad.baseY + CGFloat(cos(pad.swayPhase * 0.75)) * 1.8 * swayFactor
                pad.angle = pad.baseAngle + CGFloat(sin(pad.swayPhase * 0.6)) * 0.04 * swayFactor + pad.rippleTilt
            }
            for fl in lotusFlowers {
                if fl.padIndex < lotusPads.count {
                    let p = lotusPads[fl.padIndex]
                    fl.x = p.x + cos(p.angle) * (p.diameter * 0.22)
                    fl.y = p.y + sin(p.angle) * (p.diameter * 0.16)
                }
            }
        }

        // 5. Medaka Minnows & Floating Petals
        if config.enableMinnowsAndPetals {
            for m in minnows {
                m.phase += dt * 12.0
                m.burstTimer -= dt
                if m.burstTimer <= 0 {
                    m.burstTimer = Double.random(in: 0.55...1.9)
                    m.heading += CGFloat.random(in: -0.9...0.9)
                    m.speed = CGFloat.random(in: 22...48)
                }
                if m.x < 36 || m.x > w - 36 || m.y < 36 || m.y > h - 36 {
                    m.heading = atan2(h * 0.5 - m.y, w * 0.5 - m.x)
                }
                // Evade nearby Koi or fast cursor
                if config.enableKoi {
                    for k in kois {
                        let dx = m.x - k.x, dy = m.y - k.y
                        if hypot(dx, dy) < 78 {
                            m.heading = atan2(dy, dx)
                            m.speed = 68
                            break
                        }
                    }
                }
                if let mp = mouseLocal, mouseSpeed > 260, hypot(m.x - mp.x, m.y - mp.y) < 88 {
                    m.heading = atan2(m.y - mp.y, m.x - mp.x)
                    m.speed = 76
                }
                m.x += cos(m.heading) * m.speed * CGFloat(dt)
                m.y += sin(m.heading) * m.speed * CGFloat(dt)
                m.speed += (24 - m.speed) * CGFloat(min(1.0, dt * 2.5))
            }

            let driftMult: CGFloat = (config.weatherMode == .breeze) ? 1.8 : 1.0
            for pt in petals {
                pt.vx += (4.5 * driftMult - pt.vx) * CGFloat(min(1.0, dt * 0.4))
                pt.vy += (-1.5 * driftMult - pt.vy) * CGFloat(min(1.0, dt * 0.4))
                pt.x += pt.vx * CGFloat(dt)
                pt.y += pt.vy * CGFloat(dt)
                pt.angle += pt.spinSpeed * CGFloat(dt)
                if pt.x > w + 24 { pt.x = -20; pt.y = CGFloat.random(in: 20...(h - 20)) }
                if pt.y < -24 { pt.y = h + 20 }
                if pt.y > h + 24 { pt.y = -20 }
            }
        }

        // 6. Dragonflies (Skim -> Dip Water / Perch on Lotus -> Leave)
        if config.enableDragonfly {
            dragonflySpawnTimer -= dt
            if dragonflySpawnTimer <= 0 {
                dragonflySpawnTimer = Double.random(in: 16.0...32.0)
                if dragonflies.filter({ $0.isActive }).count < 2 {
                    spawnDragonfly()
                }
            }
            for df in dragonflies where df.isActive {
                df.stateTimer -= dt
                switch df.state {
                case .skimming:
                    df.wingPhase += dt * 28.0
                    df.dipCooldown -= dt
                    if let pIdx = df.targetPadIdx, config.enableLotus, pIdx < lotusPads.count {
                        let pad = lotusPads[pIdx]
                        df.targetX = pad.x - cos(pad.angle) * (pad.diameter * 0.30)
                        df.targetY = pad.y - sin(pad.angle) * (pad.diameter * 0.30)
                        if hypot(df.targetX - df.x, df.targetY - df.y) < 16 {
                            df.state = .perching
                            df.stateTimer = Double.random(in: 3.0...5.0)
                            df.vx = 0; df.vy = 0
                            df.altitude = 0.0
                            continue
                        }
                    } else if hypot(df.targetX - df.x, df.targetY - df.y) < 35 {
                        df.targetX = CGFloat.random(in: (w * 0.16)...(w * 0.84))
                        df.targetY = CGFloat.random(in: (h * 0.16)...(h * 0.84))
                    }

                    let desiredAng = atan2(df.targetY - df.y, df.targetX - df.x)
                    var dAng = desiredAng - df.heading
                    while dAng > .pi { dAng -= .pi * 2 }
                    while dAng < -.pi { dAng += .pi * 2 }
                    df.heading += clamp(dAng * 3.5, -2.8, 2.8) * CGFloat(dt)
                    let spd: CGFloat = (df.targetPadIdx != nil && hypot(df.targetX - df.x, df.targetY - df.y) < 90) ? 72 : 120
                    df.vx = cos(df.heading) * spd
                    df.vy = sin(df.heading) * spd
                    df.x += df.vx * CGFloat(dt)
                    df.y += df.vy * CGFloat(dt)
                    df.altitude = (df.dipCooldown < 0.25) ? 0.25 : 0.92 + CGFloat(sin(simTime * 2.5)) * 0.08

                    if df.dipCooldown <= 0 {
                        df.dipCooldown = Double.random(in: 2.8...5.0)
                        spawnRipple(x: df.x, y: df.y, minR: 4, maxR: 46, maxLife: 1.35, startAlpha: 0.45)
                    }
                    if df.stateTimer <= 0 {
                        df.state = .leaving
                        df.heading = CGFloat.random(in: -0.5...0.5) + (df.x > w * 0.5 ? 0 : .pi)
                    }

                case .perching:
                    df.altitude = 0.0
                    if let pIdx = df.targetPadIdx, config.enableLotus, pIdx < lotusPads.count {
                        let pad = lotusPads[pIdx]
                        df.x = pad.x - cos(pad.angle) * (pad.diameter * 0.30)
                        df.y = pad.y - sin(pad.angle) * (pad.diameter * 0.30)
                    }
                    if df.stateTimer <= 0 {
                        df.state = .leaving
                        df.altitude = 0.9
                        df.heading = CGFloat.random(in: 0...(CGFloat.pi * 2))
                    }

                case .leaving:
                    df.wingPhase += dt * 32.0
                    df.altitude = 1.0
                    df.x += cos(df.heading) * 165 * CGFloat(dt)
                    df.y += sin(df.heading) * 165 * CGFloat(dt)
                    if df.x < -60 || df.x > w + 60 || df.y < -60 || df.y > h + 60 {
                        df.isActive = false
                    }
                }
            }
        }

        // 7. Ripples & Pellets
        for r in ripples where r.isActive {
            r.age += dt
            if r.age >= r.maxLife { r.isActive = false }
        }
        for p in pellets where p.isActive {
            p.age += dt
            p.vx *= CGFloat(pow(0.45, dt))
            p.vy *= CGFloat(pow(0.45, dt))
            p.x += p.vx * CGFloat(dt)
            p.y += p.vy * CGFloat(dt)
            if p.age >= p.maxLife { p.isActive = false }
        }
    }

    // MARK: - Top-Down Vector Sprite Cache Builders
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

    // Spine helper: canvas 140x72pt, nose toward +X, tail toward -X
    private static func koiSpinePoint(s: CGFloat, bend: CGFloat) -> CGPoint {
        let x0: CGFloat = 116.0
        let bodyLen: CGFloat = 72.0 // nose s=0 at x=116, peduncle s=1 at x=44, tail extends beyond
        let x = x0 - s * bodyLen
        let curveAmt = bend * 21.0 * pow(max(0, s - 0.12) / 0.88, 1.55)
        let y = 36.0 - curveAmt
        return CGPoint(x: x, y: y)
    }

    private static func koiHalfWidth(s: CGFloat) -> CGFloat {
        if s < 0.18 {
            return 2.5 + 9.2 * sin((s / 0.18) * (.pi * 0.5))
        }
        if s <= 1.0 {
            let t = (s - 0.18) / 0.82
            return max(2.2, 11.7 * pow(1.0 - t * 0.84, 0.82))
        }
        return 2.2
    }

    private static func buildKoiPaths(bend: CGFloat) -> (body: CGPath, leftPec: CGPath, rightPec: CGPath, tail: CGPath, dorsal: CGPath, spinePts: [(pt: CGPoint, nx: CGFloat, ny: CGFloat, hw: CGFloat)]) {
        let steps = 32
        var spinePts: [(pt: CGPoint, nx: CGFloat, ny: CGFloat, hw: CGFloat)] = []
        for i in 0...steps {
            let s = CGFloat(i) / CGFloat(steps)
            let pt = koiSpinePoint(s: s, bend: bend)
            let pPrev = koiSpinePoint(s: max(0, s - 0.02), bend: bend)
            let pNext = koiSpinePoint(s: min(1, s + 0.02), bend: bend)
            let dx = pNext.x - pPrev.x, dy = pNext.y - pPrev.y
            let len = max(0.001, hypot(dx, dy))
            let nx = -dy / len, ny = dx / len
            spinePts.append((pt, nx, ny, koiHalfWidth(s: s)))
        }

        let body = CGMutablePath()
        body.move(to: CGPoint(x: spinePts[0].pt.x + 2.5, y: spinePts[0].pt.y))
        for item in spinePts {
            body.addLine(to: CGPoint(x: item.pt.x + item.nx * item.hw, y: item.pt.y + item.ny * item.hw))
        }
        for item in spinePts.reversed() {
            body.addLine(to: CGPoint(x: item.pt.x - item.nx * item.hw, y: item.pt.y - item.ny * item.hw))
        }
        body.closeSubpath()

        // Pectoral fan fins anchored around s=0.25
        let pecIdx = 8
        let pecItem = spinePts[pecIdx]
        func makePectoral(side: CGFloat) -> CGPath {
            let base = CGPoint(x: pecItem.pt.x + pecItem.nx * pecItem.hw * 0.72 * side,
                               y: pecItem.pt.y + pecItem.ny * pecItem.hw * 0.72 * side)
            let outX = pecItem.nx * side * 12.5 - 6.0
            let outY = pecItem.ny * side * 12.5
            let p = CGMutablePath()
            p.move(to: base)
            p.addCurve(to: CGPoint(x: base.x + outX - 6.0, y: base.y + outY * 1.15),
                       control1: CGPoint(x: base.x + pecItem.nx * side * 9.0 + 1.5, y: base.y + pecItem.ny * side * 9.0),
                       control2: CGPoint(x: base.x + outX + 1.0, y: base.y + outY * 1.25))
            p.addQuadCurve(to: CGPoint(x: base.x - 10.5, y: base.y + pecItem.ny * side * 2.0),
                           control: CGPoint(x: base.x + outX * 0.3 - 10.0, y: base.y + outY * 0.55))
            p.closeSubpath()
            return p
        }

        // Flowing forked veil tail from s=0.95 extending backward along tail tangent
        let tailAnchor = koiSpinePoint(s: 0.96, bend: bend)
        let tailPrev = koiSpinePoint(s: 0.84, bend: bend)
        let tdx = tailAnchor.x - tailPrev.x, tdy = tailAnchor.y - tailPrev.y
        let tlen = max(0.001, hypot(tdx, tdy))
        let tx = tdx / tlen, ty = tdy / tlen
        let tnx = -ty, tny = tx
        let tailLen: CGFloat = 24.0
        let tailSpread: CGFloat = 11.5
        let tailSwing = -bend * 6.0

        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: tailAnchor.x + tnx * 2.2, y: tailAnchor.y + tny * 2.2))
        tail.addQuadCurve(
            to: CGPoint(x: tailAnchor.x + tx * tailLen + tnx * tailSpread, y: tailAnchor.y + ty * tailLen + tny * tailSpread + tailSwing),
            control: CGPoint(x: tailAnchor.x + tx * (tailLen * 0.55) + tnx * (tailSpread * 0.85), y: tailAnchor.y + ty * (tailLen * 0.55) + tny * (tailSpread * 0.85) + tailSwing * 0.4)
        )
        tail.addQuadCurve(
            to: CGPoint(x: tailAnchor.x + tx * (tailLen * 0.58), y: tailAnchor.y + ty * (tailLen * 0.58) + tailSwing * 0.5),
            control: CGPoint(x: tailAnchor.x + tx * (tailLen * 0.82) + tnx * 3.0, y: tailAnchor.y + ty * (tailLen * 0.82) + tny * 3.0 + tailSwing * 0.6)
        )
        tail.addQuadCurve(
            to: CGPoint(x: tailAnchor.x + tx * tailLen - tnx * tailSpread, y: tailAnchor.y + ty * tailLen - tny * tailSpread + tailSwing),
            control: CGPoint(x: tailAnchor.x + tx * (tailLen * 0.82) - tnx * 3.0, y: tailAnchor.y + ty * (tailLen * 0.82) - tny * 3.0 + tailSwing * 0.6)
        )
        tail.addQuadCurve(
            to: CGPoint(x: tailAnchor.x - tnx * 2.2, y: tailAnchor.y - tny * 2.2),
            control: CGPoint(x: tailAnchor.x + tx * (tailLen * 0.55) - tnx * (tailSpread * 0.85), y: tailAnchor.y + ty * (tailLen * 0.55) - tny * (tailSpread * 0.85) + tailSwing * 0.4)
        )
        tail.closeSubpath()

        // Dorsal fin ridge along spine s=0.31...0.66
        let dorsal = CGMutablePath()
        let dStart = spinePts[10]
        dorsal.move(to: dStart.pt)
        for idx in 11...21 {
            let item = spinePts[idx]
            let off = sin(CGFloat(idx - 10) / 11.0 * .pi) * (2.5 + bend * 2.2)
            dorsal.addLine(to: CGPoint(x: item.pt.x + item.nx * off, y: item.pt.y + item.ny * off))
        }

        return (body, makePectoral(side: 1), makePectoral(side: -1), tail, dorsal, spinePts)
    }

    static func koiSprite(variety: KoiVariety, frameIdx: Int) -> CGImage? {
        if koiFrames.isEmpty {
            for v in KoiVariety.allCases {
                var frames: [CGImage] = []
                for f in 0..<15 {
                    let bend = -1.0 + 2.0 * CGFloat(f) / 14.0
                    let paths = buildKoiPaths(bend: bend)
                    let img = makeBitmapCGImage(widthPt: 140, heightPt: 72, scale: 1.5) { ctx in
                        let finCol: NSColor
                        let baseTop: NSColor
                        let baseEdge: NSColor
                        switch v {
                        case .kohaku, .sanke:
                            finCol = NSColor(srgbRed: 0.96, green: 0.98, blue: 1.0, alpha: 0.68)
                            baseTop = NSColor(srgbRed: 0.98, green: 0.99, blue: 1.0, alpha: 1.0)
                            baseEdge = NSColor(srgbRed: 0.82, green: 0.87, blue: 0.92, alpha: 1.0)
                        case .yamabuki:
                            finCol = NSColor(srgbRed: 0.99, green: 0.92, blue: 0.54, alpha: 0.68)
                            baseTop = NSColor(srgbRed: 0.99, green: 0.88, blue: 0.28, alpha: 1.0)
                            baseEdge = NSColor(srgbRed: 0.79, green: 0.54, blue: 0.04, alpha: 1.0)
                        case .platinum:
                            finCol = NSColor(srgbRed: 0.95, green: 0.97, blue: 1.0, alpha: 0.72)
                            baseTop = NSColor(srgbRed: 0.99, green: 1.0, blue: 1.0, alpha: 1.0)
                            baseEdge = NSColor(srgbRed: 0.76, green: 0.82, blue: 0.88, alpha: 1.0)
                        case .showa:
                            finCol = NSColor(srgbRed: 0.88, green: 0.92, blue: 0.98, alpha: 0.58)
                            baseTop = NSColor(srgbRed: 0.16, green: 0.20, blue: 0.27, alpha: 1.0)
                            baseEdge = NSColor(srgbRed: 0.08, green: 0.10, blue: 0.14, alpha: 1.0)
                        }

                        // 1. Translucent pectoral fins & forked veil tail
                        ctx.setFillColor(finCol.cgColor)
                        ctx.addPath(paths.leftPec); ctx.fillPath()
                        ctx.addPath(paths.rightPec); ctx.fillPath()
                        ctx.addPath(paths.tail); ctx.fillPath()

                        // Delicate fin ray lines
                        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.28).cgColor)
                        ctx.setLineWidth(0.65)
                        ctx.addPath(paths.leftPec); ctx.strokePath()
                        ctx.addPath(paths.rightPec); ctx.strokePath()
                        ctx.addPath(paths.tail); ctx.strokePath()

                        // 2. Clipped body shading + traditional Koi markings
                        ctx.saveGState()
                        ctx.addPath(paths.body)
                        ctx.clip()

                        ctx.setFillColor(baseEdge.cgColor)
                        ctx.fill(CGRect(x: 0, y: 0, width: 140, height: 72))

                        // Dorsal 3D rounded sheen along spine
                        for item in paths.spinePts {
                            let r = item.hw * 0.72
                            ctx.setFillColor(baseTop.withAlphaComponent(0.55).cgColor)
                            ctx.fillEllipse(in: CGRect(x: item.pt.x - r, y: item.pt.y - r, width: r * 2, height: r * 2))
                        }

                        // Markings bent along spine!
                        func spot(at s: CGFloat, rx: CGFloat, ry: CGFloat, offN: CGFloat = 0, color: NSColor) {
                            let pt = koiSpinePoint(s: s, bend: bend)
                            let pNext = koiSpinePoint(s: min(1, s + 0.02), bend: bend)
                            let pPrev = koiSpinePoint(s: max(0, s - 0.02), bend: bend)
                            let ang = atan2(pNext.y - pPrev.y, pNext.x - pPrev.x)
                            let nx = -sin(ang), ny = cos(ang)
                            ctx.saveGState()
                            ctx.translateBy(x: pt.x + nx * offN, y: pt.y + ny * offN)
                            ctx.rotate(by: ang)
                            ctx.setFillColor(color.cgColor)
                            ctx.fillEllipse(in: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2))
                            ctx.restoreGState()
                        }

                        switch v {
                        case .kohaku:
                            let red = NSColor(srgbRed: 0.90, green: 0.14, blue: 0.18, alpha: 0.96)
                            spot(at: 0.17, rx: 11.5, ry: 8.5, offN: 1.5, color: red)
                            spot(at: 0.44, rx: 14.5, ry: 9.8, offN: -2.0, color: red)
                            spot(at: 0.74, rx: 9.0, ry: 5.5, offN: 1.0, color: red)
                        case .sanke:
                            let red = NSColor(srgbRed: 0.93, green: 0.24, blue: 0.15, alpha: 0.96)
                            let sumi = NSColor(srgbRed: 0.10, green: 0.10, blue: 0.13, alpha: 0.95)
                            spot(at: 0.20, rx: 11.0, ry: 8.0, offN: -1.5, color: red)
                            spot(at: 0.50, rx: 12.0, ry: 8.5, offN: 2.0, color: red)
                            spot(at: 0.34, rx: 5.5, ry: 4.0, offN: 4.0, color: sumi)
                            spot(at: 0.64, rx: 6.0, ry: 4.0, offN: -2.5, color: sumi)
                            spot(at: 0.80, rx: 4.5, ry: 3.0, offN: 1.5, color: sumi)
                        case .yamabuki:
                            let goldHi = NSColor(srgbRed: 1.0, green: 0.96, blue: 0.68, alpha: 0.55)
                            spot(at: 0.25, rx: 16.0, ry: 6.0, offN: 0, color: goldHi)
                            spot(at: 0.55, rx: 16.0, ry: 4.5, offN: 0, color: goldHi)
                        case .platinum:
                            let sheen = NSColor.white.withAlphaComponent(0.60)
                            spot(at: 0.30, rx: 18.0, ry: 6.5, offN: 0, color: sheen)
                        case .showa:
                            let orangeRed = NSColor(srgbRed: 0.95, green: 0.32, blue: 0.14, alpha: 0.95)
                            let white = NSColor(srgbRed: 0.96, green: 0.98, blue: 1.0, alpha: 0.92)
                            spot(at: 0.22, rx: 12.5, ry: 8.5, offN: 1.0, color: orangeRed)
                            spot(at: 0.48, rx: 10.0, ry: 8.5, offN: -1.5, color: white)
                            spot(at: 0.68, rx: 10.5, ry: 6.5, offN: 1.2, color: orangeRed)
                        }

                        // Soft glossy top-spine highlight
                        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.32).cgColor)
                        ctx.setLineWidth(2.2)
                        ctx.setLineCap(.round)
                        ctx.beginPath()
                        ctx.move(to: koiSpinePoint(s: 0.08, bend: bend))
                        for s in stride(from: CGFloat(0.14), through: 0.72, by: 0.08) {
                            ctx.addLine(to: koiSpinePoint(s: s, bend: bend))
                        }
                        ctx.strokePath()
                        ctx.restoreGState()

                        // 3. Dorsal fin translucent crest
                        ctx.addPath(paths.dorsal)
                        ctx.setStrokeColor(finCol.withAlphaComponent(0.85).cgColor)
                        ctx.setLineWidth(2.8)
                        ctx.setLineCap(.round)
                        ctx.strokePath()

                        // 4. Two dark glossy temple eyes
                        let eyeItem = paths.spinePts[3]
                        let eyeOff = eyeItem.hw * 0.78
                        ctx.setFillColor(NSColor(srgbRed: 0.06, green: 0.07, blue: 0.10, alpha: 0.95).cgColor)
                        ctx.fillEllipse(in: CGRect(x: eyeItem.pt.x + eyeItem.nx * eyeOff - 1.8, y: eyeItem.pt.y + eyeItem.ny * eyeOff - 1.8, width: 3.6, height: 3.6))
                        ctx.fillEllipse(in: CGRect(x: eyeItem.pt.x - eyeItem.nx * eyeOff - 1.8, y: eyeItem.pt.y - eyeItem.ny * eyeOff - 1.8, width: 3.6, height: 3.6))
                    }
                    if let cg = img { frames.append(cg) }
                }
                koiFrames.append(frames)
            }
        }
        let vIdx = clamp(variety.rawValue, 0, max(0, koiFrames.count - 1))
        let frames = koiFrames[vIdx]
        return frames.isEmpty ? nil : frames[clamp(frameIdx, 0, frames.count - 1)]
    }

    static func koiShadowSprite(frameIdx: Int) -> CGImage? {
        if koiShadowFrames.isEmpty {
            for f in 0..<15 {
                let bend = -1.0 + 2.0 * CGFloat(f) / 14.0
                let paths = buildKoiPaths(bend: bend)
                let img = makeBitmapCGImage(widthPt: 140, heightPt: 72, scale: 1.0) { ctx in
                    ctx.setFillColor(NSColor.black.withAlphaComponent(0.28).cgColor)
                    ctx.addPath(paths.body); ctx.fillPath()
                    ctx.addPath(paths.tail); ctx.fillPath()
                    ctx.addPath(paths.leftPec); ctx.fillPath()
                    ctx.addPath(paths.rightPec); ctx.fillPath()
                    // Soft diffused outer edge
                    ctx.setStrokeColor(NSColor.black.withAlphaComponent(0.14).cgColor)
                    ctx.setLineWidth(3.0)
                    ctx.addPath(paths.body); ctx.strokePath()
                }
                if let cg = img { koiShadowFrames.append(cg) }
            }
        }
        return koiShadowFrames.isEmpty ? nil : koiShadowFrames[clamp(frameIdx, 0, koiShadowFrames.count - 1)]
    }

    static func lotusPadSprite(variant: Int, palette: PondPalette) -> CGImage? {
        invalidatePaletteCacheIfNeeded(palette: palette)
        if padSprites.isEmpty {
            let cols = palette.padColors
            let cIn = NSColor(hex: cols.centerHex)
            let cOut = NSColor(hex: cols.edgeHex)
            let cVein = NSColor(hex: cols.veinHex)
            for idx in 0..<3 {
                let img = makeBitmapCGImage(widthPt: 120, heightPt: 120, scale: 2.0) { ctx in
                    let center = CGPoint(x: 60, y: 60)
                    let r: CGFloat = 54
                    let notchStart: CGFloat = 0.12 + CGFloat(idx) * 0.25
                    let notchWidth: CGFloat = 0.36
                    let path = CGMutablePath()
                    path.move(to: center)
                    path.addArc(center: center, radius: r, startAngle: notchStart + notchWidth, endAngle: notchStart + .pi * 2, clockwise: false)
                    path.closeSubpath()

                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.clip()
                    if let rg = CGGradient(colorsSpace: nativeCS, colors: [
                        cIn.withAlphaComponent(0.96).cgColor,
                        cOut.withAlphaComponent(0.98).cgColor
                    ] as CFArray, locations: [0.0, 1.0]) {
                        ctx.drawRadialGradient(rg, startCenter: center, startRadius: 2, endCenter: center, endRadius: r, options: [])
                    }
                    // Delicate radiating leaf veins (no hard cartoon outline!)
                    ctx.setStrokeColor(cVein.withAlphaComponent(0.32).cgColor)
                    ctx.setLineWidth(0.9)
                    let veinCount = 11
                    for k in 0..<veinCount {
                        let a = notchStart + notchWidth + 0.15 + CGFloat(k) * ((.pi * 2 - notchWidth - 0.30) / CGFloat(veinCount - 1))
                        ctx.beginPath()
                        ctx.move(to: center)
                        ctx.addQuadCurve(to: CGPoint(x: center.x + cos(a) * r * 0.92, y: center.y + sin(a) * r * 0.92),
                                         control: CGPoint(x: center.x + cos(a + 0.08) * r * 0.50, y: center.y + sin(a + 0.08) * r * 0.50))
                        ctx.strokePath()
                    }
                    // Tiny sparkling water dew droplets
                    ctx.setFillColor(NSColor.white.withAlphaComponent(0.55).cgColor)
                    ctx.fillEllipse(in: CGRect(x: 42, y: 74, width: 4.5, height: 4.5))
                    ctx.fillEllipse(in: CGRect(x: 72, y: 44, width: 3.2, height: 3.2))
                    ctx.restoreGState()
                }
                if let cg = img { padSprites.append(cg) }
            }
        }
        return padSprites.isEmpty ? nil : padSprites[variant % padSprites.count]
    }

    static func lotusPadShadowSprite(variant: Int) -> CGImage? {
        if padShadowSprites.isEmpty {
            for idx in 0..<3 {
                let img = makeBitmapCGImage(widthPt: 120, heightPt: 120, scale: 1.0) { ctx in
                    let center = CGPoint(x: 60, y: 60)
                    let notchStart: CGFloat = 0.12 + CGFloat(idx) * 0.25
                    let path = CGMutablePath()
                    path.move(to: center)
                    path.addArc(center: center, radius: 52, startAngle: notchStart + 0.36, endAngle: notchStart + .pi * 2, clockwise: false)
                    path.closeSubpath()
                    ctx.setFillColor(NSColor.black.withAlphaComponent(0.24).cgColor)
                    ctx.addPath(path); ctx.fillPath()
                    ctx.setStrokeColor(NSColor.black.withAlphaComponent(0.10).cgColor)
                    ctx.setLineWidth(4.0)
                    ctx.addPath(path); ctx.strokePath()
                }
                if let cg = img { padShadowSprites.append(cg) }
            }
        }
        return padShadowSprites.isEmpty ? nil : padShadowSprites[variant % padShadowSprites.count]
    }

    static func lotusFlowerSprite(variant: Int, palette: PondPalette) -> CGImage? {
        invalidatePaletteCacheIfNeeded(palette: palette)
        if flowerSprites.isEmpty {
            let fCols = palette.flowerColors
            let cOuter = NSColor(hex: fCols.outerHex)
            let cInner = NSColor(hex: fCols.innerHex)
            for idx in 0..<2 {
                let img = makeBitmapCGImage(widthPt: 60, heightPt: 60, scale: 2.0) { ctx in
                    let c = CGPoint(x: 30, y: 30)
                    let layers: [(count: Int, len: CGFloat, w: CGFloat, col: NSColor, rot: CGFloat)] = [
                        (idx == 0 ? 8 : 10, 26, 8.5, cOuter.withAlphaComponent(0.92), 0),
                        (idx == 0 ? 8 : 10, 20, 7.2, cInner.withAlphaComponent(0.95), 0.35),
                        (6, 13, 5.5, NSColor.white.withAlphaComponent(0.92), 0.18)
                    ]
                    for layer in layers {
                        for k in 0..<layer.count {
                            let a = layer.rot + CGFloat(k) / CGFloat(layer.count) * .pi * 2
                            ctx.saveGState()
                            ctx.translateBy(x: c.x, y: c.y)
                            ctx.rotate(by: a)
                            let p = CGMutablePath()
                            p.move(to: .zero)
                            p.addQuadCurve(to: CGPoint(x: layer.len, y: 0), control: CGPoint(x: layer.len * 0.52, y: layer.w))
                            p.addQuadCurve(to: .zero, control: CGPoint(x: layer.len * 0.52, y: -layer.w))
                            p.closeSubpath()
                            ctx.setFillColor(layer.col.cgColor)
                            ctx.addPath(p); ctx.fillPath()
                            ctx.restoreGState()
                        }
                    }
                    // Warm golden stamen center
                    if let rg = CGGradient(colorsSpace: nativeCS, colors: [
                        NSColor(srgbRed: 1.0, green: 0.90, blue: 0.30, alpha: 1.0).cgColor,
                        NSColor(srgbRed: 0.92, green: 0.58, blue: 0.08, alpha: 1.0).cgColor
                    ] as CFArray, locations: [0, 1]) {
                        ctx.drawRadialGradient(rg, startCenter: c, startRadius: 0, endCenter: c, endRadius: 5.5, options: [])
                    }
                }
                if let cg = img { flowerSprites.append(cg) }
            }
        }
        return flowerSprites.isEmpty ? nil : flowerSprites[variant % flowerSprites.count]
    }

    static func minnowSprite() -> CGImage? {
        if let hit = minnowSpriteCache { return hit }
        minnowSpriteCache = makeBitmapCGImage(widthPt: 28, heightPt: 14, scale: 2.0) { ctx in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 24, y: 7))
            p.addQuadCurve(to: CGPoint(x: 6, y: 7), control: CGPoint(x: 16, y: 11))
            p.addLine(to: CGPoint(x: 2, y: 10.5))
            p.addLine(to: CGPoint(x: 4, y: 7))
            p.addLine(to: CGPoint(x: 2, y: 3.5))
            p.addLine(to: CGPoint(x: 6, y: 7))
            p.addQuadCurve(to: CGPoint(x: 24, y: 7), control: CGPoint(x: 16, y: 3))
            p.closeSubpath()
            ctx.setFillColor(NSColor(srgbRed: 0.78, green: 0.88, blue: 0.94, alpha: 0.82).cgColor)
            ctx.addPath(p); ctx.fillPath()
        }
        return minnowSpriteCache
    }

    static func minnowShadowSprite() -> CGImage? {
        if let hit = minnowShadowCache { return hit }
        minnowShadowCache = makeBitmapCGImage(widthPt: 28, heightPt: 14, scale: 1.0) { ctx in
            ctx.setFillColor(NSColor.black.withAlphaComponent(0.22).cgColor)
            ctx.fillEllipse(in: CGRect(x: 6, y: 4, width: 18, height: 6))
        }
        return minnowShadowCache
    }

    static func petalSprite(variant: Int, palette: PondPalette) -> CGImage? {
        invalidatePaletteCacheIfNeeded(palette: palette)
        if petalSprites.isEmpty {
            let colors: [NSColor]
            switch palette {
            case .jade:
                colors = [NSColor(hex: "#F9A8D4"), NSColor(hex: "#FBCFE8"), NSColor(hex: "#FCE7F3")]
            case .moonlight:
                colors = [NSColor(hex: "#C4B5FD"), NSColor(hex: "#E0E7FF"), NSColor(hex: "#F5F3FF")]
            case .autumn:
                colors = [NSColor(hex: "#F59E0B"), NSColor(hex: "#EF4444"), NSColor(hex: "#FCD34D")]
            }
            for idx in 0..<3 {
                let col = colors[idx]
                let img = makeBitmapCGImage(widthPt: 18, heightPt: 18, scale: 2.0) { ctx in
                    let p = CGMutablePath()
                    if palette == .autumn {
                        // Delicate maple leaf silhouette
                        p.move(to: CGPoint(x: 9, y: 2))
                        p.addLine(to: CGPoint(x: 11, y: 6))
                        p.addLine(to: CGPoint(x: 16, y: 7))
                        p.addLine(to: CGPoint(x: 12, y: 10))
                        p.addLine(to: CGPoint(x: 14, y: 15))
                        p.addLine(to: CGPoint(x: 9, y: 12))
                        p.addLine(to: CGPoint(x: 4, y: 15))
                        p.addLine(to: CGPoint(x: 6, y: 10))
                        p.addLine(to: CGPoint(x: 2, y: 7))
                        p.addLine(to: CGPoint(x: 7, y: 6))
                        p.closeSubpath()
                    } else {
                        // Soft lotus petal
                        p.move(to: CGPoint(x: 3, y: 9))
                        p.addQuadCurve(to: CGPoint(x: 15, y: 9), control: CGPoint(x: 9, y: 16))
                        p.addQuadCurve(to: CGPoint(x: 3, y: 9), control: CGPoint(x: 9, y: 2))
                        p.closeSubpath()
                    }
                    ctx.setFillColor(col.withAlphaComponent(0.86).cgColor)
                    ctx.addPath(p); ctx.fillPath()
                }
                if let cg = img { petalSprites.append(cg) }
            }
        }
        return petalSprites.isEmpty ? nil : petalSprites[variant % petalSprites.count]
    }

    static func dragonflySprite(isCrimson: Bool, frame: Int) -> CGImage? {
        if dragonflyWingSprites.isEmpty {
            let bodyCols = [NSColor(hex: "#06B6D4"), NSColor(hex: "#F43F5E")]
            for bIdx in 0..<2 {
                var frames: [CGImage] = []
                for f in 0..<2 {
                    let spread: CGFloat = (f == 0) ? 1.0 : 0.72
                    let img = makeBitmapCGImage(widthPt: 40, heightPt: 42, scale: 2.0) { ctx in
                        // 4 translucent veined wings (nose +X at x=34, tail -X at x=4)
                        ctx.setFillColor(NSColor(srgbRed: 0.90, green: 0.97, blue: 1.0, alpha: 0.42).cgColor)
                        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.35).cgColor)
                        ctx.setLineWidth(0.6)
                        let wingPairs: [(x: CGFloat, yLen: CGFloat, tilt: CGFloat)] = [
                            (23, 15 * spread, 0.25),
                            (18, 12.5 * spread, -0.20)
                        ]
                        for wp in wingPairs {
                            for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                                ctx.saveGState()
                                ctx.translateBy(x: wp.x, y: 21)
                                ctx.rotate(by: side * wp.tilt)
                                let rect = CGRect(x: -2.4, y: side > 0 ? 1 : -wp.yLen - 1, width: 4.8, height: wp.yLen)
                                ctx.fillEllipse(in: rect)
                                ctx.strokeEllipse(in: rect)
                                ctx.restoreGState()
                            }
                        }
                        // Slender segmented body + thorax + eyes
                        ctx.setStrokeColor(bodyCols[bIdx].cgColor)
                        ctx.setLineWidth(2.0)
                        ctx.setLineCap(.round)
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: 5, y: 21))
                        ctx.addLine(to: CGPoint(x: 27, y: 21))
                        ctx.strokePath()
                        ctx.setFillColor(bodyCols[bIdx].cgColor)
                        ctx.fillEllipse(in: CGRect(x: 21, y: 18.8, width: 7.5, height: 4.4))
                        ctx.setFillColor(NSColor(srgbRed: 0.08, green: 0.12, blue: 0.18, alpha: 0.95).cgColor)
                        ctx.fillEllipse(in: CGRect(x: 27.5, y: 19.2, width: 3.4, height: 3.6))
                    }
                    if let cg = img { frames.append(cg) }
                }
                dragonflyWingSprites.append(frames)
            }
        }
        let colorIdx = isCrimson ? 1 : 0
        let fIdx = clamp(frame, 0, 1)
        return dragonflyWingSprites[colorIdx][fIdx]
    }

    static func dragonflyShadowSprite() -> CGImage? {
        if let hit = dragonflyShadowCache { return hit }
        dragonflyShadowCache = makeBitmapCGImage(widthPt: 40, heightPt: 42, scale: 1.0) { ctx in
            ctx.setFillColor(NSColor.black.withAlphaComponent(0.22).cgColor)
            ctx.fillEllipse(in: CGRect(x: 18, y: 6, width: 6, height: 30))
            ctx.fillEllipse(in: CGRect(x: 6, y: 19.5, width: 24, height: 3))
        }
        return dragonflyShadowCache
    }

    static func rippleSprite() -> CGImage? {
        if let hit = rippleCache { return hit }
        rippleCache = makeBitmapCGImage(widthPt: 128, heightPt: 128, scale: 2.0) { ctx in
            // Outer crisp white-cyan water ring
            ctx.setStrokeColor(NSColor(srgbRed: 0.86, green: 0.98, blue: 1.0, alpha: 0.90).cgColor)
            ctx.setLineWidth(1.6)
            ctx.strokeEllipse(in: CGRect(x: 6, y: 6, width: 116, height: 116))
            // Subtle inner shadow/secondary echo ring
            ctx.setStrokeColor(NSColor(srgbRed: 0.65, green: 0.92, blue: 0.96, alpha: 0.42).cgColor)
            ctx.setLineWidth(1.0)
            ctx.strokeEllipse(in: CGRect(x: 14, y: 14, width: 100, height: 100))
        }
        return rippleCache
    }

    static func pelletSprite() -> CGImage? {
        if let hit = pelletCache { return hit }
        pelletCache = makeBitmapCGImage(widthPt: 10, heightPt: 10, scale: 2.0) { ctx in
            ctx.setFillColor(NSColor(srgbRed: 0.85, green: 0.58, blue: 0.22, alpha: 0.96).cgColor)
            ctx.fillEllipse(in: CGRect(x: 2, y: 2, width: 6, height: 6))
            ctx.setFillColor(NSColor(srgbRed: 1.0, green: 0.88, blue: 0.56, alpha: 0.90).cgColor)
            ctx.fillEllipse(in: CGRect(x: 3, y: 4.5, width: 2.5, height: 2.0))
        }
        return pelletCache
    }
}

// MARK: - PondView (5-Layer Top-Down Z-Order + CALayer Pooling)
final class PondView: NSView {
    let engine: PondEngine

    private var koiShadowLayers: [CALayer] = []
    private var koiBodyLayers: [CALayer] = []
    private var minnowShadowLayers: [CALayer] = []
    private var minnowLayers: [CALayer] = []
    private var rippleLayers: [CALayer] = []
    private var pelletLayers: [CALayer] = []
    private var petalLayers: [CALayer] = []
    private var lotusShadowLayers: [CALayer] = []
    private var lotusPadLayers: [CALayer] = []
    private var lotusFlowerLayers: [CALayer] = []
    private var dragonflyShadowLayers: [CALayer] = []
    private var dragonflyLayers: [CALayer] = []

    init(frame: NSRect, engine: PondEngine) {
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
        syncPondLayers()
    }

    private func ensurePool(_ layers: inout [CALayer], count: Int, root: CALayer, zPos: CGFloat) {
        while layers.count < count {
            let l = CALayer()
            l.zPosition = zPos
            root.addSublayer(l)
            layers.append(l)
        }
    }

    func syncPondLayers() {
        guard let root = self.layer else { return }
        let palette = engine.config.palette

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // 1. Koi & Bottom Shadows (zPosition: Shadows = -30, Bodies = -10...0)
        let kois = engine.kois
        ensurePool(&koiShadowLayers, count: kois.count, root: root, zPos: -30)
        ensurePool(&koiBodyLayers, count: kois.count, root: root, zPos: -5)
        for i in 0..<koiBodyLayers.count {
            let sh = koiShadowLayers[i]
            let bd = koiBodyLayers[i]
            if engine.config.enableKoi && i < kois.count {
                let k = kois[i]
                let scaleW = k.lengthPt / 96.0
                let boundsRect = CGRect(x: 0, y: 0, width: 140 * scaleW, height: 72 * scaleW)
                let rot = CATransform3DMakeRotation(k.heading, 0, 0, 1)

                // Body in water column (-10...0)
                bd.isHidden = false
                bd.contents = PondEngine.koiSprite(variety: k.variety, frameIdx: k.bendFrame)
                bd.bounds = boundsRect
                let depthScale = 0.88 + 0.14 * k.depth
                bd.position = CGPoint(x: k.x, y: k.y)
                bd.transform = CATransform3DScale(rot, depthScale, depthScale, 1)
                bd.zPosition = -10.0 + k.depth * 9.0
                bd.opacity = Float(0.84 + 0.16 * k.depth)

                // Cast bottom shadow at zPosition = -30
                sh.isHidden = false
                sh.contents = PondEngine.koiShadowSprite(frameIdx: k.bendFrame)
                sh.bounds = boundsRect
                let shadowOffset = 7.0 + k.depth * 11.0
                sh.position = CGPoint(x: k.x + shadowOffset, y: k.y - shadowOffset * 1.12)
                sh.transform = rot
                sh.opacity = Float(0.80 - 0.15 * (1.0 - k.depth))
            } else {
                bd.isHidden = true
                sh.isHidden = true
            }
        }

        // 2. Medaka Minnows & Shadows
        let minnows = engine.minnows
        ensurePool(&minnowShadowLayers, count: minnows.count, root: root, zPos: -30)
        ensurePool(&minnowLayers, count: minnows.count, root: root, zPos: -3)
        let mImg = PondEngine.minnowSprite()
        let mShImg = PondEngine.minnowShadowSprite()
        for i in 0..<minnowLayers.count {
            let l = minnowLayers[i]
            let sh = minnowShadowLayers[i]
            if engine.config.enableMinnowsAndPetals && i < minnows.count {
                let m = minnows[i]
                let bRect = CGRect(x: 0, y: 0, width: m.lengthPt, height: m.lengthPt * 0.5)
                let rot = CATransform3DMakeRotation(m.heading + CGFloat(sin(m.phase)) * 0.12, 0, 0, 1)
                l.isHidden = false
                l.contents = mImg
                l.bounds = bRect
                l.position = CGPoint(x: m.x, y: m.y)
                l.transform = rot
                l.opacity = 0.88

                sh.isHidden = false
                sh.contents = mShImg
                sh.bounds = bRect
                sh.position = CGPoint(x: m.x + 10, y: m.y - 12)
                sh.transform = rot
                sh.opacity = 0.65
            } else {
                l.isHidden = true
                sh.isHidden = true
            }
        }

        // 3. Water Surface (zPosition = 12): Ripples & Floating Food Pellets
        let ripples = engine.ripples
        ensurePool(&rippleLayers, count: ripples.count, root: root, zPos: 12)
        let rImg = PondEngine.rippleSprite()
        for i in 0..<rippleLayers.count {
            let l = rippleLayers[i]
            if i < ripples.count && ripples[i].isActive {
                let r = ripples[i]
                let prog = CGFloat(clamp(r.age / max(0.01, r.maxLife), 0, 1))
                let eased = 1.0 - pow(1.0 - prog, 1.8)
                let diameter = (r.minRadius + (r.maxRadius - r.minRadius) * eased) * 2.0
                l.isHidden = false
                l.contents = rImg
                l.bounds = CGRect(x: 0, y: 0, width: diameter, height: diameter)
                l.position = CGPoint(x: r.x, y: r.y)
                l.opacity = r.startAlpha * Float(max(0.0, 1.0 - prog))
            } else {
                l.isHidden = true
            }
        }

        let pellets = engine.pellets
        ensurePool(&pelletLayers, count: pellets.count, root: root, zPos: 13)
        let pImg = PondEngine.pelletSprite()
        for i in 0..<pelletLayers.count {
            let l = pelletLayers[i]
            if i < pellets.count && pellets[i].isActive {
                let p = pellets[i]
                l.isHidden = false
                l.contents = pImg
                l.bounds = CGRect(x: 0, y: 0, width: 6, height: 6)
                l.position = CGPoint(x: p.x, y: p.y)
                l.opacity = Float(min(1.0, (p.maxLife - p.age) / 1.5))
            } else {
                l.isHidden = true
            }
        }

        // 4. Floating Layer (zPosition = 20...26 -> Strictly ABOVE Koi so Koi swim underneath!)
        let petals = engine.petals
        ensurePool(&petalLayers, count: petals.count, root: root, zPos: 20)
        for i in 0..<petalLayers.count {
            let l = petalLayers[i]
            if engine.config.enableMinnowsAndPetals && i < petals.count {
                let pt = petals[i]
                l.isHidden = false
                l.contents = PondEngine.petalSprite(variant: pt.variant, palette: palette)
                l.bounds = CGRect(x: 0, y: 0, width: pt.sizePt, height: pt.sizePt)
                l.position = CGPoint(x: pt.x, y: pt.y)
                l.transform = CATransform3DMakeRotation(pt.angle, 0, 0, 1)
                l.opacity = 0.88
            } else {
                l.isHidden = true
            }
        }

        let pads = engine.lotusPads
        ensurePool(&lotusShadowLayers, count: pads.count, root: root, zPos: -30)
        ensurePool(&lotusPadLayers, count: pads.count, root: root, zPos: 24)
        for i in 0..<lotusPadLayers.count {
            let l = lotusPadLayers[i]
            let sh = lotusShadowLayers[i]
            if engine.config.enableLotus && i < pads.count {
                let p = pads[i]
                let bRect = CGRect(x: 0, y: 0, width: p.diameter, height: p.diameter)
                let rot = CATransform3DMakeRotation(p.angle, 0, 0, 1)

                l.isHidden = false
                l.contents = PondEngine.lotusPadSprite(variant: p.variant, palette: palette)
                l.bounds = bRect
                l.position = CGPoint(x: p.x, y: p.y)
                l.transform = rot
                l.opacity = 0.96

                sh.isHidden = false
                sh.contents = PondEngine.lotusPadShadowSprite(variant: p.variant)
                sh.bounds = bRect
                sh.position = CGPoint(x: p.x + 15, y: p.y - 17)
                sh.transform = rot
                sh.opacity = 0.85
            } else {
                l.isHidden = true
                sh.isHidden = true
            }
        }

        let flowers = engine.lotusFlowers
        ensurePool(&lotusFlowerLayers, count: flowers.count, root: root, zPos: 26)
        for i in 0..<lotusFlowerLayers.count {
            let l = lotusFlowerLayers[i]
            if engine.config.enableLotus && i < flowers.count {
                let fl = flowers[i]
                l.isHidden = false
                l.contents = PondEngine.lotusFlowerSprite(variant: fl.variant, palette: palette)
                l.bounds = CGRect(x: 0, y: 0, width: fl.diameter, height: fl.diameter)
                l.position = CGPoint(x: fl.x, y: fl.y)
                l.transform = CATransform3DMakeRotation(fl.angle, 0, 0, 1)
                l.opacity = 0.98
            } else {
                l.isHidden = true
            }
        }

        // 5. Air Layer Above Pond (zPosition = 30 Shadow, 40 Dragonfly)
        let dfs = engine.dragonflies
        ensurePool(&dragonflyShadowLayers, count: dfs.count, root: root, zPos: 30)
        ensurePool(&dragonflyLayers, count: dfs.count, root: root, zPos: 40)
        let dfShImg = PondEngine.dragonflyShadowSprite()
        for i in 0..<dragonflyLayers.count {
            let l = dragonflyLayers[i]
            let sh = dragonflyShadowLayers[i]
            if engine.config.enableDragonfly && i < dfs.count && dfs[i].isActive {
                let df = dfs[i]
                let frame = (df.state == .perching) ? 1 : (Int(df.wingPhase) % 2)
                let scale = 0.92 + 0.14 * df.altitude
                let bRect = CGRect(x: 0, y: 0, width: 36, height: 38)
                let rot = CATransform3DMakeRotation(df.heading, 0, 0, 1)

                l.isHidden = false
                l.contents = PondEngine.dragonflySprite(isCrimson: df.isCrimson, frame: frame)
                l.bounds = bRect
                l.position = CGPoint(x: df.x, y: df.y)
                l.transform = CATransform3DScale(rot, scale, scale, 1)
                l.opacity = 0.96

                sh.isHidden = false
                sh.contents = dfShImg
                sh.bounds = bRect
                sh.position = CGPoint(x: df.x + 18 * df.altitude + 2, y: df.y - 22 * df.altitude - 2)
                sh.transform = rot
                sh.opacity = Float(0.32 + 0.35 * (1.0 - df.altitude))
            } else {
                l.isHidden = true
                sh.isHidden = true
            }
        }

        CATransaction.commit()
    }
}

// MARK: - Minimalist Menu Bar Vector Icon (Top-Down Curved Koi)
func makeMenuBarKoiIcon() -> NSImage {
    let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.setStrokeColor(NSColor.black.cgColor)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Minimalist curved top-down Koi silhouette
        let body = CGMutablePath()
        body.move(to: CGPoint(x: 13.5, y: 14.5))
        body.addCurve(to: CGPoint(x: 8.5, y: 7.5), control1: CGPoint(x: 15.8, y: 11.5), control2: CGPoint(x: 12.8, y: 8.5))
        body.addCurve(to: CGPoint(x: 4.5, y: 4.2), control1: CGPoint(x: 6.2, y: 6.6), control2: CGPoint(x: 5.0, y: 5.6))
        body.addLine(to: CGPoint(x: 2.2, y: 5.8))
        body.addLine(to: CGPoint(x: 3.4, y: 3.2))
        body.addLine(to: CGPoint(x: 5.8, y: 2.2))
        body.addCurve(to: CGPoint(x: 6.8, y: 9.8), control1: CGPoint(x: 5.6, y: 4.8), control2: CGPoint(x: 5.5, y: 7.5))
        body.addCurve(to: CGPoint(x: 13.5, y: 14.5), control1: CGPoint(x: 8.8, y: 12.5), control2: CGPoint(x: 11.5, y: 15.8))
        body.closeSubpath()
        ctx.addPath(body)
        ctx.fillPath()

        // Delicate concentric water ripple arc around head
        ctx.setLineWidth(1.1)
        ctx.beginPath()
        ctx.addArc(center: CGPoint(x: 12.8, y: 13.5), radius: 3.6, startAngle: -0.3, endAngle: 1.9, clockwise: false)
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

// MARK: - Pond Control Panel (1-Column 410 x 545pt, Bilingual VI/EN)
final class PondControlController: NSWindowController {
    private var config: PondConfig
    private var onConfigChanged: (PondConfig, Bool) -> Void
    private var onFeedNow: () -> Void
    private var onZenRippleNow: () -> Void
    private var getActiveStats: () -> (koi: Int, lotus: Int, ripples: Int)

    private var titleLabel: NSTextField!
    private var langSegment: NSSegmentedControl!
    private var enabledCheck: NSButton!

    private var spaceHeader: NSTextField!
    private var weatherLabel: NSTextField!
    private var weatherSegment: NSSegmentedControl!
    private var koiCountLabel: NSTextField!
    private var koiSlider: NSSlider!
    private var koiValueLabel: NSTextField!
    private var paletteLabel: NSTextField!
    private var palettePopup: NSPopUpButton!

    private var displayHeader: NSTextField!
    private var layerLabel: NSTextField!
    private var layerPopup: NSPopUpButton!
    private var areaLabel: NSTextField!
    private var areaPopup: NSPopUpButton!
    private var clickLabel: NSTextField!
    private var clickPopup: NSPopUpButton!

    private var modulesHeader: NSTextField!
    private var koiCheck: NSButton!
    private var lotusCheck: NSButton!
    private var minnowsCheck: NSButton!
    private var dragonflyCheck: NSButton!
    private var mouseCheck: NSButton!

    private var feedBtn: NSButton!
    private var zenBtn: NSButton!
    private var resetBtn: NSButton!
    private var footerLabel: NSTextField!

    init(config: PondConfig,
         onConfigChanged: @escaping (PondConfig, Bool) -> Void,
         onFeedNow: @escaping () -> Void,
         onZenRippleNow: @escaping () -> Void,
         getActiveStats: @escaping () -> (koi: Int, lotus: Int, ripples: Int)) {
        self.config = config
        self.onConfigChanged = onConfigChanged
        self.onFeedNow = onFeedNow
        self.onZenRippleNow = onZenRippleNow
        self.getActiveStats = getActiveStats

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 416, height: 552),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacPond"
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
        let fullW: CGFloat = 384

        titleLabel = makeLabel("MacPond", size: 15, bold: true)
        titleLabel.frame = NSRect(x: pad, y: 14, width: 224, height: 24)
        root.addSubview(titleLabel)

        langSegment = NSSegmentedControl(labels: ["Tiếng Việt", "English"], trackingMode: .selectOne, target: self, action: #selector(languageChanged))
        langSegment.frame = NSRect(x: 246, y: 13, width: 154, height: 26)
        root.addSubview(langSegment)

        let div1 = NSBox(frame: NSRect(x: pad, y: 46, width: fullW, height: 1))
        div1.boxType = .separator
        root.addSubview(div1)

        var y: CGFloat = 55
        enabledCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        enabledCheck.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(enabledCheck)
        y += 26

        // Section 1: Space & Weather
        spaceHeader = makeLabel("", size: 12.5, bold: true)
        spaceHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(spaceHeader)
        y += 23

        let col1W: CGFloat = 122
        let col2X: CGFloat = 142
        let col2W: CGFloat = 258

        weatherLabel = makeLabel("", size: 12)
        weatherLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(weatherLabel)
        weatherSegment = NSSegmentedControl(labels: ["", "", ""], trackingMode: .selectOne, target: self, action: #selector(controlChanged))
        weatherSegment.frame = NSRect(x: col2X, y: y, width: col2W, height: 24)
        root.addSubview(weatherSegment)
        y += 29

        koiCountLabel = makeLabel("", size: 12)
        koiCountLabel.frame = NSRect(x: pad, y: y + 2, width: col1W, height: 18)
        root.addSubview(koiCountLabel)
        koiSlider = NSSlider(value: 8, minValue: 4, maxValue: 14, target: self, action: #selector(controlChanged))
        koiSlider.numberOfTickMarks = 11
        koiSlider.allowsTickMarkValuesOnly = true
        koiSlider.frame = NSRect(x: col2X, y: y + 1, width: 206, height: 20)
        root.addSubview(koiSlider)
        koiValueLabel = makeLabel("8", size: 12, bold: true)
        koiValueLabel.alignment = .right
        koiValueLabel.frame = NSRect(x: col2X + 212, y: y + 2, width: 46, height: 18)
        root.addSubview(koiValueLabel)
        y += 28

        paletteLabel = makeLabel("", size: 12)
        paletteLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(paletteLabel)
        palettePopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        palettePopup.target = self; palettePopup.action = #selector(controlChanged)
        root.addSubview(palettePopup)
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

        // Section 3: Pond Modules (5 Checkboxes)
        modulesHeader = makeLabel("", size: 12.5, bold: true)
        modulesHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(modulesHeader)
        y += 22

        let checkH: CGFloat = 19
        let stepY: CGFloat = 22

        koiCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        koiCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(koiCheck); y += stepY

        lotusCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        lotusCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(lotusCheck); y += stepY

        minnowsCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        minnowsCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(minnowsCheck); y += stepY

        dragonflyCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        dragonflyCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(dragonflyCheck); y += stepY

        mouseCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        mouseCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(mouseCheck); y += 26

        let div4 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div4.boxType = .separator
        root.addSubview(div4)
        y += 10

        // Footer buttons
        feedBtn = NSButton(title: "", target: self, action: #selector(feedTapped))
        feedBtn.bezelStyle = .rounded
        feedBtn.frame = NSRect(x: pad, y: y, width: 128, height: 26)
        root.addSubview(feedBtn)

        zenBtn = NSButton(title: "", target: self, action: #selector(zenTapped))
        zenBtn.bezelStyle = .rounded
        zenBtn.frame = NSRect(x: pad + 134, y: y, width: 156, height: 26)
        root.addSubview(zenBtn)

        resetBtn = NSButton(title: "", target: self, action: #selector(resetTapped))
        resetBtn.bezelStyle = .rounded
        resetBtn.frame = NSRect(x: pad + 296, y: y, width: 88, height: 26)
        root.addSubview(resetBtn)
        y += 32

        footerLabel = makeLabel("", size: 11, color: .secondaryLabelColor)
        footerLabel.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(footerLabel)
    }

    func updateStats() {
        let l = L10n(lang: config.language)
        let st = getActiveStats()
        footerLabel.stringValue = l.t(
            "Cá Koi: \(st.koi) • Lá sen: \(st.lotus) • Sóng: \(st.ripples) • Tự động lưu",
            "Koi: \(st.koi) • Lotus: \(st.lotus) • Ripples: \(st.ripples) • Auto-saved"
        )
    }

    func refreshUI() {
        let l = L10n(lang: config.language)
        window?.title = l.t("MacPond — Bảng Điều Khiển Hồ", "MacPond — Koi Pond Control")
        titleLabel.stringValue = l.t("MacPond — Hồ Cá Koi", "MacPond — Zen Koi Pond")
        langSegment.selectedSegment = (config.language == .vi) ? 0 : 1
        enabledCheck.title = l.t("Bật Hồ Cá ngoài màn hình", "Enable Desktop Koi Pond")
        enabledCheck.state = config.enabled ? .on : .off

        spaceHeader.stringValue = l.t("Không Gian & Thời Tiết", "Atmosphere & Weather")
        weatherLabel.stringValue = l.t("Thời tiết mặt hồ:", "Pond weather:")
        weatherSegment.setLabel(l.t("Nắng Tĩnh", "Calm"), forSegment: 0)
        weatherSegment.setLabel(l.t("Gió Nhẹ", "Breeze"), forSegment: 1)
        weatherSegment.setLabel(l.t("Mưa Lất Phất", "Drizzle"), forSegment: 2)
        switch config.weatherMode {
        case .calm: weatherSegment.selectedSegment = 0
        case .breeze: weatherSegment.selectedSegment = 1
        case .drizzle: weatherSegment.selectedSegment = 2
        }

        koiCountLabel.stringValue = l.t("Mật độ Cá Koi:", "Koi density:")
        koiSlider.integerValue = config.koiCount
        koiValueLabel.stringValue = l.t("\(config.koiCount) con", "\(config.koiCount)")

        paletteLabel.stringValue = l.t("Tông hồ & Hoa:", "Pond palette:")
        palettePopup.removeAllItems()
        palettePopup.addItems(withTitles: [
            l.t("Hồ Ngọc Bích (Sen Hồng)", "Jade Pond (Pink Lotus)"),
            l.t("Đêm Trăng Súng Tím", "Moonlit Violet Lily"),
            l.t("Thu Vàng Tĩnh Lặng", "Quiet Golden Autumn")
        ])
        switch config.palette {
        case .jade: palettePopup.selectItem(at: 0)
        case .moonlight: palettePopup.selectItem(at: 1)
        case .autumn: palettePopup.selectItem(at: 2)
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
            l.t("Rải mồi & Gợn sóng", "Feed Pellets & Ripple"),
            l.t("Chạm tạo sóng Zen", "Zen Concentric Ripple"),
            l.t("Chỉ quan sát (Tắt)", "Observe only (Off)")
        ])
        switch config.clickAction {
        case .feedAndRipple: clickPopup.selectItem(at: 0)
        case .zenRipple: clickPopup.selectItem(at: 1)
        case .none: clickPopup.selectItem(at: 2)
        }

        modulesHeader.stringValue = l.t("Các Mô-đun Hồ Cá", "Pond Modules")
        koiCheck.title = l.t("Đàn Cá Koi uốn thân & Bóng đáy nước", "Curving Koi & Underwater cast shadows")
        koiCheck.state = config.enableKoi ? .on : .off

        lotusCheck.title = l.t("Lá sen & Hoa sen nổi (cá bơi luồn bên dưới)", "Floating lotus pads & flowers (Koi swim under)")
        lotusCheck.state = config.enableLotus ? .on : .off

        minnowsCheck.title = l.t("Cá nhỏ Medaka & Cánh hoa trôi mặt nước", "Medaka minnows & drifting petals")
        minnowsCheck.state = config.enableMinnowsAndPetals ? .on : .off

        dragonflyCheck.title = l.t("Chuồn chuồn lướt mặt hồ & đậu lá sen", "Skimming dragonflies & lotus perching")
        dragonflyCheck.state = config.enableDragonfly ? .on : .off

        mouseCheck.title = l.t("Tạo gợn sóng khi rê chuột (Lướt mặt nước)", "Mouse water-skim ripples")
        mouseCheck.state = config.enableMouseRipple ? .on : .off

        feedBtn.title = l.t("Rải mồi ngay", "Feed Koi")
        zenBtn.title = l.t("Tạo đợt sóng Zen", "Zen Ripple")
        resetBtn.title = l.t("Mặc định", "Defaults")

        updateStats()
    }

    func updateExternalConfig(_ newCfg: PondConfig) {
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
        switch weatherSegment.selectedSegment {
        case 0: config.weatherMode = .calm
        case 1: config.weatherMode = .breeze
        default: config.weatherMode = .drizzle
        }
        config.koiCount = clamp(koiSlider.integerValue, 4, 14)
        koiValueLabel.stringValue = L10n(lang: config.language).t("\(config.koiCount) con", "\(config.koiCount)")

        switch palettePopup.indexOfSelectedItem {
        case 1: config.palette = .moonlight
        case 2: config.palette = .autumn
        default: config.palette = .jade
        }

        config.windowLayerMode = (layerPopup.indexOfSelectedItem == 1) ? .floating : .desktop
        config.areaMode = (areaPopup.indexOfSelectedItem == 1) ? .dockStrip : .fullScreen
        switch clickPopup.indexOfSelectedItem {
        case 1: config.clickAction = .zenRipple
        case 2: config.clickAction = .none
        default: config.clickAction = .feedAndRipple
        }

        config.enableKoi = (koiCheck.state == .on)
        config.enableLotus = (lotusCheck.state == .on)
        config.enableMinnowsAndPetals = (minnowsCheck.state == .on)
        config.enableDragonfly = (dragonflyCheck.state == .on)
        config.enableMouseRipple = (mouseCheck.state == .on)

        config.save()
        let windowNeedsRebuild = (oldLayer != config.windowLayerMode) || (oldArea != config.areaMode)
        onConfigChanged(config, windowNeedsRebuild)
        updateStats()
    }

    @objc private func feedTapped() { onFeedNow() }
    @objc private func zenTapped() { onZenRippleNow() }

    @objc private func resetTapped() {
        let lang = config.language
        var def = PondConfig.defaultConfig()
        def.language = lang
        config = def
        config.save()
        refreshUI()
        onConfigChanged(config, true)
    }
}

// MARK: - AppDelegate (Window Management, Menu Bar, Adaptive FPS, Desktop Clicks)
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var config = PondConfig.load()
    private var pondWindow: NSWindow!
    private var pondView: PondView!
    private var engine: PondEngine!
    private var statusItem: NSStatusItem!
    private var controlPanel: PondControlController?
    private var timer: Timer?
    private var currentInterval: Double = 1.0 / 22.0
    private var lastStepTime: TimeInterval = ProcessInfo.processInfo.systemUptime
    private var clickMonitor: Any?
    private var isScreenAsleep = false
    private var statsTick = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let rect = computeWindowFrame()
        engine = PondEngine(bounds: NSRect(origin: .zero, size: rect.size), config: config)
        buildPondWindow(rect: rect)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = makeMenuBarKoiIcon()
            btn.toolTip = "MacPond"
        }
        rebuildMenu()

        installGlobalClickMonitor()

        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(screensDidSleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(screensDidWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        resetLoop(fps: desiredFPS())
    }

    private func computeWindowFrame() -> NSRect {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else {
            return NSRect(x: 0, y: 0, width: 1440, height: 900)
        }
        let vf = screen.visibleFrame
        let full = screen.frame
        let dockBottomHeight = max(0, vf.minY - full.minY)
        switch config.areaMode {
        case .fullScreen:
            return NSRect(x: full.minX, y: full.minY + dockBottomHeight, width: full.width, height: full.height - dockBottomHeight)
        case .dockStrip:
            return NSRect(x: full.minX, y: full.minY + dockBottomHeight, width: full.width, height: min(240, full.height - dockBottomHeight))
        }
    }

    private func buildPondWindow(rect: NSRect) {
        pondWindow?.orderOut(nil)
        let win = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = false
        win.ignoresMouseEvents = true
        win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        win.level = (config.windowLayerMode == .floating)
            ? .floating
            : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)

        let view = PondView(frame: NSRect(origin: .zero, size: rect.size), engine: engine)
        win.contentView = view
        self.pondWindow = win
        self.pondView = view

        if config.enabled {
            win.orderFront(nil)
            view.syncPondLayers()
        }
    }

    private func desiredFPS() -> Double {
        if !config.enabled || isScreenAsleep { return 0 }
        let hasActiveRipples = engine.ripples.contains(where: { $0.isActive })
        let hasFoodOrChase = engine.pellets.contains(where: { $0.isActive }) || engine.kois.contains(where: { $0.isChasingFood })
        let hasSkimmingDragonfly = engine.dragonflies.contains(where: { $0.isActive && $0.state != .perching })
        if hasFoodOrChase || hasActiveRipples || hasSkimmingDragonfly { return 30.0 }
        if config.weatherMode == .calm && !engine.config.enableMinnowsAndPetals { return 14.0 }
        return 22.0
    }

    private func resetLoop(fps: Double) {
        timer?.invalidate()
        timer = nil
        guard fps > 0 else { return }
        let interval = 1.0 / fps
        currentInterval = interval
        lastStepTime = ProcessInfo.processInfo.systemUptime
        let t = Timer(timeInterval: interval, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        t.tolerance = interval * 0.20
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    @objc private func tick() {
        guard config.enabled, !isScreenAsleep else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let dt = clamp(now - lastStepTime, 0.005, 0.08)
        lastStepTime = now

        var localPt: NSPoint?
        if let winFrame = pondWindow?.frame {
            let mouseScreen = NSEvent.mouseLocation
            if winFrame.contains(mouseScreen) {
                localPt = NSPoint(x: mouseScreen.x - winFrame.origin.x, y: mouseScreen.y - winFrame.origin.y)
            }
        }

        engine.step(dt: dt, mouseLocal: localPt)
        pondView.syncPondLayers()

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
            guard let win = self.pondWindow, let view = self.pondView, win.frame.contains(screenPt) else { return }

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
        engine.rebuildLotusAndFlora()
        pondWindow.setFrame(newRect, display: true)
        pondView.syncPondLayers()
    }

    private func rebuildMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()

        let openItem = NSMenuItem(title: l.t("Mở Bảng Điều Khiển Hồ...", "Open Pond Control Panel..."), action: #selector(menuOpenPanel), keyEquivalent: ",")
        openItem.target = self
        menu.addItem(openItem)

        let feedItem = NSMenuItem(title: l.t("Rải mồi ngay", "Feed Koi Now"), action: #selector(menuFeedNow), keyEquivalent: "f")
        feedItem.target = self
        menu.addItem(feedItem)

        let zenItem = NSMenuItem(title: l.t("Tạo đợt sóng Zen", "Trigger Zen Ripple"), action: #selector(menuZenNow), keyEquivalent: "z")
        zenItem.target = self
        menu.addItem(zenItem)

        let weatherItem = NSMenuItem(title: l.t("Đổi nhanh thời tiết", "Cycle Pond Weather"), action: #selector(menuCycleWeather), keyEquivalent: "w")
        weatherItem.target = self
        menu.addItem(weatherItem)

        menu.addItem(NSMenuItem.separator())

        let toggleTitle = config.enabled
            ? l.t("Tạm ẩn Hồ Cá", "Pause Koi Pond")
            : l.t("Hiện lại Hồ Cá", "Resume Koi Pond")
        let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(menuToggleEnabled), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let quitItem = NSMenuItem(title: l.t("Thoát MacPond", "Quit MacPond"), action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func menuOpenPanel() {
        if controlPanel == nil {
            controlPanel = PondControlController(
                config: config,
                onConfigChanged: { [weak self] updated, rebuildWin in
                    self?.applyUpdatedConfig(updated, rebuildWindow: rebuildWin)
                },
                onFeedNow: { [weak self] in
                    self?.menuFeedNow()
                },
                onZenRippleNow: { [weak self] in
                    self?.menuZenNow()
                },
                getActiveStats: { [weak self] in
                    guard let self = self else { return (0, 0, 0) }
                    return (
                        self.config.enableKoi ? self.engine.kois.count : 0,
                        self.config.enableLotus ? self.engine.lotusPads.count : 0,
                        self.engine.ripples.filter { $0.isActive }.count
                    )
                }
            )
        }
        controlPanel?.updateExternalConfig(config)
        controlPanel?.showWindow(nil)
        controlPanel?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func menuFeedNow() {
        engine.scatterFood()
        resetLoop(fps: desiredFPS())
    }

    @objc private func menuZenNow() {
        engine.triggerZenRipples()
        resetLoop(fps: desiredFPS())
    }

    @objc private func menuCycleWeather() {
        switch config.weatherMode {
        case .calm: config.weatherMode = .breeze
        case .breeze: config.weatherMode = .drizzle
        case .drizzle: config.weatherMode = .calm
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

    private func applyUpdatedConfig(_ newCfg: PondConfig, rebuildWindow: Bool) {
        self.config = newCfg
        engine.config = newCfg
        engine.syncKoiPopulation()

        if rebuildWindow {
            let newRect = computeWindowFrame()
            engine.bounds = NSRect(origin: .zero, size: newRect.size)
            engine.rebuildLotusAndFlora()
            buildPondWindow(rect: newRect)
        } else {
            if newCfg.enabled {
                pondWindow.orderFront(nil)
            } else {
                pondWindow.orderOut(nil)
            }
            pondView.syncPondLayers()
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
