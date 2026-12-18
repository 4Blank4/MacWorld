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
            r = 0.99; g = 0.88; b = 0.28
        }
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }

    var hexString: String {
        guard let rgb = self.usingColorSpace(.sRGB) else { return "#FDE047" }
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

    func lighter(by amount: CGFloat = 0.32) -> NSColor {
        return blended(with: .white, fraction: amount)
    }

    func darker(by amount: CGFloat = 0.28) -> NSColor {
        return blended(with: .black, fraction: amount)
    }

    func shiftedHue(byDegrees deg: CGFloat) -> NSColor {
        guard let hsb = self.usingColorSpace(.sRGB) else { return self }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        hsb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        let shifted = (h + deg / 360.0).truncatingRemainder(dividingBy: 1.0)
        let normH = shifted < 0 ? shifted + 1.0 : shifted
        return NSColor(hue: normH, saturation: max(0.35, s), brightness: b, alpha: a)
    }
}

// MARK: - Models & Configuration
enum AppLanguage: String, Codable {
    case vi
    case en
}

enum LureDropMode: String, Codable {
    case desktopClick
    case optionClick
    case manualOnly
}

enum WindowLayerMode: String, Codable {
    case floating
    case desktop
}

enum ForestAreaMode: String, Codable {
    case dockStrip
    case fullScreen
}

struct ForestSpeciesConfig: Codable {
    var id: String
    var nameVI: String
    var nameEN: String
    var colorHex: String
    var count: Int
    var size: Double
    var speed: Double
    var wakeHour: Int
    var sleepHour: Int

    enum CodingKeys: String, CodingKey {
        case id, nameVI, nameEN, colorHex, count, size, speed, wakeHour, sleepHour
    }

    init(id: String, nameVI: String, nameEN: String, colorHex: String, count: Int, size: Double, speed: Double, wakeHour: Int, sleepHour: Int) {
        self.id = id
        self.nameVI = nameVI
        self.nameEN = nameEN
        self.colorHex = colorHex
        self.count = count
        self.size = size
        self.speed = speed
        self.wakeHour = wakeHour
        self.sleepHour = sleepHour
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let id = try c.decodeIfPresent(String.self, forKey: .id) ?? "firefly"
        let std = ForestSpeciesConfig.standardMetrics(for: id)
        self.id = id
        self.nameVI = try c.decodeIfPresent(String.self, forKey: .nameVI) ?? std.nameVI
        self.nameEN = try c.decodeIfPresent(String.self, forKey: .nameEN) ?? std.nameEN
        self.colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? std.colorHex
        self.count = try c.decodeIfPresent(Int.self, forKey: .count) ?? 2
        self.size = std.size
        self.speed = std.speed
        self.wakeHour = try c.decodeIfPresent(Int.self, forKey: .wakeHour) ?? std.wakeHour
        self.sleepHour = try c.decodeIfPresent(Int.self, forKey: .sleepHour) ?? std.sleepHour
    }

    static func standardMetrics(for id: String) -> (nameVI: String, nameEN: String, colorHex: String, size: Double, speed: Double, wakeHour: Int, sleepHour: Int) {
        switch id {
        case "firefly":
            return ("Đom đóm vàng", "Golden Firefly", "#FDE047", 18, 1.45, 18, 6)
        case "luna_moth":
            return ("Bướm Mặt Trăng", "Luna Moth", "#5EEAD4", 48, 1.05, 19, 5)
        case "wisp":
            return ("Linh hồn rừng", "Forest Spirit Wisp", "#A78BFA", 40, 1.15, 18, 6)
        case "night_butterfly":
            return ("Bướm đêm xanh", "Midnight Butterfly", "#60A5FA", 30, 1.45, 18, 6)
        case "dragonfly":
            return ("Chuồn chuồn dạ quang", "Glowing Dragonfly", "#34D399", 36, 1.75, 6, 20)
        case "pixie_moth":
            return ("Bầy bướm li ti", "Luminous Pixie Swarm", "#F472B6", 20, 1.95, 19, 5)
        default:
            return ("Đom đóm vàng", "Golden Firefly", "#FDE047", 18, 1.45, 18, 6)
        }
    }

    func displayName(_ lang: AppLanguage) -> String {
        return lang == .vi ? nameVI : nameEN
    }

    func isResting(at hour: Int) -> Bool {
        if wakeHour == sleepHour { return false }
        if wakeHour < sleepHour {
            return !(hour >= wakeHour && hour < sleepHour)
        } else {
            return !(hour >= wakeHour || hour < sleepHour)
        }
    }
}

struct BayesianMemoryState: Codable {
    var zoneProbs: [Double]
    var appCounts: [String: Int]
    var appLastZone: [String: Int]
    var totalObservations: Int

    static func empty() -> BayesianMemoryState {
        let count = 8
        return BayesianMemoryState(
            zoneProbs: Array(repeating: 1.0 / Double(count), count: count),
            appCounts: [:],
            appLastZone: [:],
            totalObservations: 0
        )
    }

    var favoriteZoneIndex: Int {
        guard let maxVal = zoneProbs.max(), let idx = zoneProbs.firstIndex(of: maxVal) else { return 3 }
        return idx
    }

    var favoriteAppName: String? {
        return appCounts.max(by: { $0.value < $1.value })?.key
    }
}

struct AppConfig: Codable {
    var language: AppLanguage
    var enabled: Bool
    var lureDropMode: LureDropMode
    var windowLayerMode: WindowLayerMode
    var forestAreaMode: ForestAreaMode
    var enableBayesianHome: Bool
    var enableSleepSchedule: Bool
    var enableAmbientEffects: Bool
    var enableNaturalBehaviors: Bool
    var enableMouseReaction: Bool
    var sporeLanternCount: Int
    var hedgehogCount: Int
    var owlCount: Int
    var shootingStarCount: Int
    var sporeLanternColorHex: String
    var hedgehogColorHex: String
    var owlColorHex: String
    var shootingStarColorHex: String
    var species: [ForestSpeciesConfig]
    var memory: BayesianMemoryState

    enum CodingKeys: String, CodingKey {
        case language
        case enabled
        case lureDropMode
        case windowLayerMode
        case forestAreaMode
        case enableBayesianHome
        case enableSleepSchedule
        case enableAmbientEffects
        case enableNaturalBehaviors
        case enableMouseReaction
        case sporeLanternCount
        case hedgehogCount
        case owlCount
        case shootingStarCount
        case sporeLanternColorHex
        case hedgehogColorHex
        case owlColorHex
        case shootingStarColorHex
        case species
        case memory
    }

    init(language: AppLanguage,
         enabled: Bool,
         lureDropMode: LureDropMode,
         windowLayerMode: WindowLayerMode,
         forestAreaMode: ForestAreaMode,
         enableBayesianHome: Bool,
         enableSleepSchedule: Bool,
         enableAmbientEffects: Bool,
         enableNaturalBehaviors: Bool,
         enableMouseReaction: Bool,
         sporeLanternCount: Int,
         hedgehogCount: Int,
         owlCount: Int,
         shootingStarCount: Int,
         sporeLanternColorHex: String,
         hedgehogColorHex: String,
         owlColorHex: String,
         shootingStarColorHex: String,
         species: [ForestSpeciesConfig],
         memory: BayesianMemoryState) {
        self.language = language
        self.enabled = enabled
        self.lureDropMode = lureDropMode
        self.windowLayerMode = windowLayerMode
        self.forestAreaMode = forestAreaMode
        self.enableBayesianHome = enableBayesianHome
        self.enableSleepSchedule = enableSleepSchedule
        self.enableAmbientEffects = enableAmbientEffects
        self.enableNaturalBehaviors = enableNaturalBehaviors
        self.enableMouseReaction = enableMouseReaction
        self.sporeLanternCount = sporeLanternCount
        self.hedgehogCount = hedgehogCount
        self.owlCount = owlCount
        self.shootingStarCount = shootingStarCount
        self.sporeLanternColorHex = sporeLanternColorHex
        self.hedgehogColorHex = hedgehogColorHex
        self.owlColorHex = owlColorHex
        self.shootingStarColorHex = shootingStarColorHex
        self.species = species
        self.memory = memory
    }

    init(from decoder: Decoder) throws {
        let def = AppConfig.defaultConfig()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        self.enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        self.lureDropMode = try container.decodeIfPresent(LureDropMode.self, forKey: .lureDropMode) ?? def.lureDropMode
        self.windowLayerMode = try container.decodeIfPresent(WindowLayerMode.self, forKey: .windowLayerMode) ?? def.windowLayerMode
        self.forestAreaMode = try container.decodeIfPresent(ForestAreaMode.self, forKey: .forestAreaMode) ?? def.forestAreaMode
        self.enableBayesianHome = try container.decodeIfPresent(Bool.self, forKey: .enableBayesianHome) ?? def.enableBayesianHome
        self.enableSleepSchedule = try container.decodeIfPresent(Bool.self, forKey: .enableSleepSchedule) ?? def.enableSleepSchedule
        self.enableAmbientEffects = try container.decodeIfPresent(Bool.self, forKey: .enableAmbientEffects) ?? true
        self.enableNaturalBehaviors = try container.decodeIfPresent(Bool.self, forKey: .enableNaturalBehaviors) ?? true
        self.enableMouseReaction = try container.decodeIfPresent(Bool.self, forKey: .enableMouseReaction) ?? true
        self.sporeLanternCount = min(8, max(0, try container.decodeIfPresent(Int.self, forKey: .sporeLanternCount) ?? def.sporeLanternCount))
        self.hedgehogCount = min(3, max(0, try container.decodeIfPresent(Int.self, forKey: .hedgehogCount) ?? def.hedgehogCount))
        self.owlCount = min(3, max(0, try container.decodeIfPresent(Int.self, forKey: .owlCount) ?? def.owlCount))
        self.shootingStarCount = min(12, max(0, try container.decodeIfPresent(Int.self, forKey: .shootingStarCount) ?? def.shootingStarCount))
        self.sporeLanternColorHex = try container.decodeIfPresent(String.self, forKey: .sporeLanternColorHex) ?? def.sporeLanternColorHex
        self.hedgehogColorHex = try container.decodeIfPresent(String.self, forKey: .hedgehogColorHex) ?? def.hedgehogColorHex
        self.owlColorHex = try container.decodeIfPresent(String.self, forKey: .owlColorHex) ?? def.owlColorHex
        self.shootingStarColorHex = try container.decodeIfPresent(String.self, forKey: .shootingStarColorHex) ?? def.shootingStarColorHex
        let decodedSpecies = try container.decodeIfPresent([ForestSpeciesConfig].self, forKey: .species)
        self.species = (decodedSpecies?.isEmpty == false) ? decodedSpecies! : def.species
        self.memory = try container.decodeIfPresent(BayesianMemoryState.self, forKey: .memory) ?? def.memory
    }

    static func defaultConfig() -> AppConfig {
        return AppConfig(
            language: .vi,
            enabled: true,
            lureDropMode: .desktopClick,
            windowLayerMode: .desktop,
            forestAreaMode: .fullScreen,
            enableBayesianHome: true,
            enableSleepSchedule: false,
            enableAmbientEffects: true,
            enableNaturalBehaviors: true,
            enableMouseReaction: true,
            sporeLanternCount: 4,
            hedgehogCount: 2,
            owlCount: 1,
            shootingStarCount: 5,
            sporeLanternColorHex: "#67E8F9",
            hedgehogColorHex: "#D97706",
            owlColorHex: "#C4B5FD",
            shootingStarColorHex: "#E0F2FE",
            species: [
                ForestSpeciesConfig(
                    id: "firefly", nameVI: "Đom đóm vàng", nameEN: "Golden Firefly",
                    colorHex: "#FDE047", count: 10, size: 18, speed: 1.45,
                    wakeHour: 18, sleepHour: 6
                ),
                ForestSpeciesConfig(
                    id: "luna_moth", nameVI: "Bướm Mặt Trăng", nameEN: "Luna Moth",
                    colorHex: "#5EEAD4", count: 2, size: 48, speed: 1.05,
                    wakeHour: 19, sleepHour: 5
                ),
                ForestSpeciesConfig(
                    id: "wisp", nameVI: "Linh hồn rừng", nameEN: "Forest Spirit Wisp",
                    colorHex: "#A78BFA", count: 2, size: 40, speed: 1.15,
                    wakeHour: 18, sleepHour: 6
                ),
                ForestSpeciesConfig(
                    id: "night_butterfly", nameVI: "Bướm đêm xanh", nameEN: "Midnight Butterfly",
                    colorHex: "#60A5FA", count: 4, size: 30, speed: 1.45,
                    wakeHour: 18, sleepHour: 6
                ),
                ForestSpeciesConfig(
                    id: "dragonfly", nameVI: "Chuồn chuồn dạ quang", nameEN: "Glowing Dragonfly",
                    colorHex: "#34D399", count: 3, size: 36, speed: 1.75,
                    wakeHour: 6, sleepHour: 20
                ),
                ForestSpeciesConfig(
                    id: "pixie_moth", nameVI: "Bầy bướm li ti", nameEN: "Luminous Pixie Swarm",
                    colorHex: "#F472B6", count: 10, size: 20, speed: 1.95,
                    wakeHour: 19, sleepHour: 5
                )
            ],
            memory: BayesianMemoryState.empty()
        )
    }

    static var configURL: URL {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("MacForest", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("config.json")
    }

    static func load() -> AppConfig {
        guard let data = try? Data(contentsOf: configURL),
              let decoded = try? JSONDecoder().decode(AppConfig.self, from: data),
              !decoded.species.isEmpty else {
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
            try? data.write(to: AppConfig.configURL)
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

// MARK: - Simulation Entities
final class CreatureEntity {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var facingRight: Bool
    var visualFacingScale: CGFloat
    var speciesIndex: Int
    var animPhase: Double
    var targetX: CGFloat
    var targetY: CGFloat
    var wanderTimer: Double
    let depth: CGFloat
    var isSleeping: Bool = false
    var isAttractedToLure: Bool = false
    var scatterTimer: Double = 0
    var zTimer: Double = 0
    var homeFernIndex: Int = 0
    var excursionTimer: Double = 0
    var wavePhase: Double = Double.random(in: 0...6.28)
    var orbitSign: CGFloat = Bool.random() ? 1.0 : -1.0

    // Dragonfly mid-air hover state
    var hoverTimer: Double = 0
    var hoverCooldown: Double = Double.random(in: 3.0...7.0)

    // Night butterfly floor fern/mushroom rest state
    var restTimer: Double = 0
    var restCooldown: Double = Double.random(in: 6.0...14.0)

    init(x: CGFloat, y: CGFloat, speciesIndex: Int, speed: CGFloat, indexHint: Int) {
        self.x = x
        self.y = y
        let dir: CGFloat = Bool.random() ? 1.0 : -1.0
        self.vx = dir * speed
        self.vy = CGFloat.random(in: -8...8)
        self.facingRight = dir > 0
        self.visualFacingScale = dir
        self.speciesIndex = speciesIndex
        self.animPhase = Double.random(in: 0...6.28)
        self.targetX = x
        self.targetY = y
        self.wanderTimer = Double.random(in: 0.5...3.0)
        self.depth = CGFloat.random(in: 0.84...1.12)
        self.homeFernIndex = indexHint
    }
}

final class SpiritLure {
    var x: CGFloat
    var y: CGFloat
    var baseX: CGFloat
    var baseY: CGFloat
    var age: Double = 0
    var maxAge: Double
    var phase: Double

    init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
        self.baseX = x
        self.baseY = y
        self.maxAge = Double.random(in: 10.0...12.0)
        self.phase = Double.random(in: 0...6.28)
    }
}

final class LightSparkParticle {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var alpha: CGFloat = 1.0
    var symbol: String
    var fontSize: CGFloat
    var isGold: Bool

    init(x: CGFloat, y: CGFloat, vx: CGFloat = 0, vy: CGFloat = 18, symbol: String = "•", fontSize: CGFloat = 9, isGold: Bool = true) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.symbol = symbol
        self.fontSize = fontSize
        self.isGold = isGold
    }
}

// MARK: - Ambient Night Forest Ecosystem Entities
struct FernCluster {
    let x: CGFloat
    let width: CGFloat
    let height: CGFloat
    let variant: Int
    let phaseOffset: Int
    let opacity: Float
}

struct GlowingMushroomCluster {
    let x: CGFloat
    let y: CGFloat
    let variant: Int
    let scale: CGFloat
    let flipX: CGFloat
}

final class StreamReflection {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var phase: Double
    var scaleX: CGFloat

    init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
        self.vx = CGFloat.random(in: 2.5...5.5) * (Bool.random() ? 1 : -1)
        self.phase = Double.random(in: 0...6.28)
        self.scaleX = CGFloat.random(in: 0.78...1.25)
    }
}

final class ForestDustParticle {
    var x: CGFloat
    var y: CGFloat
    var originX: CGFloat
    var originY: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var size: CGFloat
    var phase: Double
    var isGold: Bool
    var isFernSpore: Bool
    var age: Double = 0
    var maxAge: Double = 6.0

    init(x: CGFloat, y: CGFloat, isGold: Bool, isFernSpore: Bool = false) {
        self.x = x
        self.y = y
        self.originX = x
        self.originY = y
        self.isGold = isGold
        self.isFernSpore = isFernSpore
        if isFernSpore {
            self.vx = CGFloat.random(in: -3.5...3.5)
            self.vy = CGFloat.random(in: 9.0...16.0)
            self.size = CGFloat.random(in: 4.0...6.5)
            self.maxAge = Double.random(in: 3.5...6.5)
            self.age = Double.random(in: 0...self.maxAge)
        } else {
            self.vx = CGFloat.random(in: 2.0...6.0)
            self.vy = CGFloat.random(in: 3.8...8.8)
            self.size = CGFloat.random(in: 4.0...8.5)
        }
        self.phase = Double.random(in: 0...6.28)
    }
}

final class FallingLeaf {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var angle: CGFloat
    var spinSpeed: CGFloat
    var swayPhase: Double
    var scale: CGFloat
    var windVx: CGFloat = 0

    init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
        self.vx = CGFloat.random(in: 12...24)
        self.vy = -CGFloat.random(in: 16...28)
        self.angle = CGFloat.random(in: -1.0...1.0)
        self.spinSpeed = CGFloat.random(in: -1.6...1.6)
        self.swayPhase = Double.random(in: 0...6.28)
        self.scale = CGFloat.random(in: 0.85...1.20)
    }
}

final class SporeLanternEntity {
    var x: CGFloat
    var y: CGFloat
    var baseX: CGFloat
    var variant: Int
    var scale: CGFloat
    var phase: Double
    var frameIndex: Int = 0
    var animAccum: Double = 0
    var isActive: Bool
    var respawnTimer: Double
    var opacity: CGFloat = 0
    var tilt: CGFloat = 0

    init(x: CGFloat, y: CGFloat, variant: Int, isActive: Bool, respawnTimer: Double) {
        self.x = x
        self.y = y
        self.baseX = x
        self.variant = variant
        self.scale = CGFloat.random(in: 0.85...1.15)
        self.phase = Double.random(in: 0...6.28)
        self.isActive = isActive
        self.respawnTimer = respawnTimer
    }
}

final class HedgehogEntity {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat = 0
    var dir: CGFloat = 1
    var bankIndex: Int // 0 = left moss bank (3%..26%), 1 = right moss bank (69%..96%)
    var scale: CGFloat
    var frameIndex: Int = 0
    var animAccum: Double = 0
    var stateTimer: Double
    var isPaused: Bool = false
    var curledTimer: Double = 0

    init(x: CGFloat, y: CGFloat, bankIndex: Int) {
        self.x = x
        self.y = y
        self.bankIndex = bankIndex
        self.dir = Bool.random() ? 1 : -1
        self.scale = CGFloat.random(in: 0.90...1.10)
        self.stateTimer = Double.random(in: 3.5...7.5)
        self.vx = dir * CGFloat.random(in: 20...30)
    }
}

final class OwlEntity {
    var x: CGFloat
    var y: CGFloat
    var scale: CGFloat
    var frameIndex: Int = 0 // 0: calm, 1: blink, 2: tilt L, 3: tilt R, 4: ruffle, 5: wide
    var stateTimer: Double
    var actionAge: Double = 0
    var isPerformingAction: Bool = false
    var sparkReleased: Bool = false

    init(x: CGFloat, y: CGFloat, initialDelay: Double) {
        self.x = x
        self.y = y
        self.scale = CGFloat.random(in: 0.92...1.08)
        self.stateTimer = initialDelay
    }
}

final class ShootingStarEntity {
    var x: CGFloat = 0
    var y: CGFloat = 0
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var angle: CGFloat = 0
    var lengthScale: CGFloat = 1.0
    var delay: Double = 0
    var active: Bool = false
    var opacity: CGFloat = 0
    var age: Double = 0
    var duration: Double = 0.85
}

// MARK: - Forest Simulation Engine (Vector CoreGraphics + Sprite Cache)
final class ForestEngine {
    var creatures: [CreatureEntity] = []
    var lures: [SpiritLure] = []
    var sparks: [LightSparkParticle] = []
    var ferns: [FernCluster] = []
    var mushrooms: [GlowingMushroomCluster] = []
    var streamReflections: [StreamReflection] = []
    var forestDust: [ForestDustParticle] = []
    var fallingLeaves: [FallingLeaf] = []
    var sporeLanterns: [SporeLanternEntity] = []
    var hedgehogs: [HedgehogEntity] = []
    var owls: [OwlEntity] = []
    var shootingStars: [ShootingStarEntity] = []
    var showerActive: Bool = false
    private var showerTimer: Double = 20.0

    private var pixieWaypoint: NSPoint = NSPoint(x: 400, y: 260)
    private var pixieWaypointZone: Int = 0
    private var pixieWaypointTimer: Double = 8.0
    var fernFrameIndex: Int = 0
    private var fernAnimAccum: Double = 0
    private var lastAmbientBounds: NSSize = .zero

    var bounds: NSRect
    var config: AppConfig
    var forceAwake: Bool = false

    private static var colorCache: [String: NSColor] = [:]
    private struct VectorPalette {
        let base: CGColor
        let dark: CGColor
        let light: CGColor
        let belly: CGColor
        let wing: CGColor
        let outline: CGColor
    }
    private static var paletteCache: [String: VectorPalette] = [:]
    private struct SpriteCacheKey: Hashable {
        let speciesId: String
        let colorHex: String
        let sizeKey: Int
        let phaseBucket: Int
        let sleeping: Bool
    }
    struct CachedCreatureSprite {
        let image: CGImage
        let drawRect: CGRect
        let anchorPoint: CGPoint
    }
    private static var spriteCache: [SpriteCacheKey: CachedCreatureSprite] = [:]
    private static var cachedLureCGImage: CGImage?
    private static var cachedSparkleCGImage: CGImage?
    private static var cachedZCGImages: [String: CGImage] = [:]
    private static var cachedFernFrames: [[CGImage]] = []
    private static var cachedMushroomImages: [CGImage] = []
    private static var cachedReflectionCGImage: CGImage?
    private static var cachedDustCGImages: [CGImage] = []
    private static var cachedLeafCGImage: CGImage?
    private static var cachedSporeFrames: [[CGImage]] = []
    private static var cachedSporeColorKey: String = ""
    private static var cachedHedgehogFrames: [CGImage] = []
    private static var cachedHedgehogColorKey: String = ""
    private static var cachedOwlFrames: [CGImage] = []
    private static var cachedOwlColorKey: String = ""
    private static var cachedStarCGImage: CGImage?
    private static var cachedStarColorKey: String = ""

    private static let nativeColorSpace: CGColorSpace = {
        return NSScreen.screens.first?.colorSpace?.cgColorSpace ?? CGColorSpaceCreateDeviceRGB()
    }()
    private static let nativeBitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    private static let shadowCGColor = NSColor.black.withAlphaComponent(0.20).cgColor
    private static let eyeScleraColor = NSColor(srgbRed: 0.98, green: 0.98, blue: 1.0, alpha: 0.96).cgColor
    private static let eyePupilColor = NSColor(srgbRed: 0.06, green: 0.08, blue: 0.14, alpha: 0.96).cgColor
    private static let eyeRimColor = NSColor(srgbRed: 0.12, green: 0.14, blue: 0.22, alpha: 0.65).cgColor
    private static let eyeHighlightColor = NSColor.white.cgColor

    init(bounds: NSRect, config: AppConfig) {
        self.bounds = bounds
        self.config = config
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        self.pixieWaypoint = NSPoint(x: w * 0.20, y: h * 0.5)
        rebuildAmbient()
        rebuildExtraLife()
        rebuildCreatures()
    }

    static func cachedColor(_ hex: String) -> NSColor {
        if let c = colorCache[hex] { return c }
        let c = NSColor(hex: hex)
        colorCache[hex] = c
        return c
    }

    private static func cachedPalette(_ hex: String) -> VectorPalette {
        if let p = paletteCache[hex] { return p }
        let baseNS = cachedColor(hex)
        let darkNS = baseNS.darker(by: 0.34)
        let lightNS = baseNS.lighter(by: 0.38)
        let bellyNS = baseNS.lighter(by: 0.66)
        let wingNS = baseNS.lighter(by: 0.24).withAlphaComponent(0.72)
        let outlineNS = baseNS.darker(by: 0.55).withAlphaComponent(0.72)
        let p = VectorPalette(
            base: baseNS.cgColor,
            dark: darkNS.cgColor,
            light: lightNS.cgColor,
            belly: bellyNS.cgColor,
            wing: wingNS.cgColor,
            outline: outlineNS.cgColor
        )
        paletteCache[hex] = p
        return p
    }

    func updateConfig(_ newConfig: AppConfig, rebuild: Bool = true) {
        let extraChanged =
            newConfig.sporeLanternCount != config.sporeLanternCount ||
            newConfig.hedgehogCount != config.hedgehogCount ||
            newConfig.owlCount != config.owlCount ||
            newConfig.shootingStarCount != config.shootingStarCount ||
            newConfig.enabled != config.enabled
        self.config = newConfig
        ForestEngine.pruneSpriteCache(for: newConfig)
        if rebuild {
            rebuildCreatures()
        }
        if rebuild || extraChanged {
            rebuildExtraLife()
        }
        if !newConfig.enableAmbientEffects {
            fallingLeaves.removeAll(keepingCapacity: true)
        } else if ferns.isEmpty || forestDust.isEmpty {
            rebuildAmbient()
        }
    }

    func rebuildAmbientIfNeeded() {
        if abs(bounds.width - lastAmbientBounds.width) > 4 || abs(bounds.height - lastAmbientBounds.height) > 4 {
            rebuildAmbient()
        }
    }

    func rebuildAmbient() {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        lastAmbientBounds = NSSize(width: w, height: h)

        let scaleFactor: CGFloat = h <= 260 ? 0.62 : 1.0
        // Ferns strictly placed along left (2%..27%) and right (68%..97%) moss banks, leaving center stream clear
        ferns = [
            FernCluster(x: w * 0.04, width: 126, height: 184 * scaleFactor, variant: 0, phaseOffset: 0, opacity: 0.92),
            FernCluster(x: w * 0.13, width: 112, height: 146 * scaleFactor, variant: 1, phaseOffset: 3, opacity: 0.86),
            FernCluster(x: w * 0.23, width: 96,  height: 108 * scaleFactor, variant: 1, phaseOffset: 5, opacity: 0.82),
            FernCluster(x: w * 0.72, width: 98,  height: 114 * scaleFactor, variant: 1, phaseOffset: 7, opacity: 0.82),
            FernCluster(x: w * 0.83, width: 116, height: 156 * scaleFactor, variant: 0, phaseOffset: 2, opacity: 0.88),
            FernCluster(x: w * 0.94, width: 128, height: 185 * scaleFactor, variant: 0, phaseOffset: 6, opacity: 0.94)
        ]

        streamReflections = (0..<5).map { i in
            let frac = 0.34 + CGFloat(i) * 0.072 + CGFloat.random(in: -0.015...0.015)
            return StreamReflection(x: w * frac, y: CGFloat.random(in: 7...26))
        }

        var dust: [ForestDustParticle] = (0..<40).map { i in
            ForestDustParticle(
                x: CGFloat.random(in: 12...(w - 12)),
                y: CGFloat.random(in: 12...(h - 12)),
                isGold: (i % 2 == 0),
                isFernSpore: false
            )
        }
        for fn in ferns {
            dust.append(ForestDustParticle(
                x: fn.x + CGFloat.random(in: -14...14),
                y: fn.height * 0.75,
                isGold: false,
                isFernSpore: true
            ))
        }
        forestDust = dust

        fallingLeaves = (0..<6).map { _ in
            FallingLeaf(
                x: CGFloat.random(in: 20...(w - 20)),
                y: CGFloat.random(in: (h * 0.15)...(h + 20))
            )
        }

        for hhg in hedgehogs {
            let minX = (hhg.bankIndex == 0) ? max(24, w * 0.03) : max(w * 0.69, 40)
            let maxX = (hhg.bankIndex == 0) ? max(minX + 20, w * 0.26) : max(minX + 20, w * 0.96)
            hhg.x = min(max(hhg.x, minX), maxX)
        }
        repositionOwlsAvoidingFerns(width: w)
        rebuildMushrooms(width: w)
    }

    private func clampBankX(width w: CGFloat, bankIndex: Int, preferredFracs: [CGFloat], attemptSeed: Int, avoidOwls: Bool) -> CGFloat {
        let bankMin = (bankIndex == 0) ? max(28, w * 0.04) : max(w * 0.70, 44)
        let bankMax = (bankIndex == 0) ? max(bankMin + 20, w * 0.25) : min(w - 28, w * 0.95)
        let pref = preferredFracs[attemptSeed % preferredFracs.count]
        for attempt in 0..<12 {
            let candidate = (attempt == 0)
                ? min(max(w * pref, bankMin), bankMax)
                : CGFloat.random(in: bankMin...bankMax)
            let hitsFern = ferns.contains { abs($0.x - candidate) < 42 }
            let hitsOwl = avoidOwls && owls.contains { abs($0.x - candidate) < 48 }
            let hitsMush = mushrooms.contains { abs($0.x - candidate) < 46 }
            if !hitsFern && !hitsOwl && !hitsMush {
                return candidate
            }
        }
        return min(max(w * pref, bankMin), bankMax)
    }

    private func repositionOwlsAvoidingFerns(width w: CGFloat) {
        let leftSpots: [CGFloat] = [0.09, 0.18]
        let rightSpots: [CGFloat] = [0.78, 0.89]
        for (i, o) in owls.enumerated() {
            let bank = i % 2
            let inLeft = (o.x >= w * 0.06 && o.x <= w * 0.24)
            let inRight = (o.x >= w * 0.72 && o.x <= w * 0.94)
            if ferns.contains(where: { abs($0.x - o.x) < 40 }) || (!inLeft && !inRight) {
                o.x = clampBankX(width: w, bankIndex: bank, preferredFracs: bank == 0 ? leftSpots : rightSpots, attemptSeed: i / 2, avoidOwls: false)
            }
        }
    }

    private func rebuildMushrooms(width w: CGFloat) {
        var next: [GlowingMushroomCluster] = []
        // 4 clusters strictly on Left (4%..26%) & Right (70%..95%) banks, picking clear spots away from owls & ferns
        let specs: [(bank: Int, frac: CGFloat, variant: Int)] = [
            (0, 0.085, 0),
            (0, 0.255, 1),
            (1, 0.775, 2),
            (1, 0.885, 0)
        ]
        for (i, sp) in specs.enumerated() {
            let bMin = sp.bank == 0 ? max(28, w * 0.04) : max(w * 0.70, 44)
            let bMax = sp.bank == 0 ? max(bMin + 16, w * 0.265) : min(w - 28, w * 0.95)
            var bestX = min(max(w * sp.frac, bMin), bMax)
            var bestScore: CGFloat = -1
            for attempt in 0..<24 {
                let candidate = (attempt == 0) ? bestX : CGFloat.random(in: bMin...bMax)
                let minFernDist = ferns.map { abs($0.x - candidate) }.min() ?? 999
                let minOwlDist = owls.map { abs($0.x - candidate) }.min() ?? 999
                let minOtherDist = next.map { abs($0.x - candidate) }.min() ?? 999
                if minFernDist >= 36 && minOwlDist >= 56 && minOtherDist >= 48 {
                    bestX = candidate
                    break
                }
                let score = min(minOwlDist * 1.4, min(minFernDist, minOtherDist))
                if score > bestScore {
                    bestScore = score
                    bestX = candidate
                }
            }
            next.append(GlowingMushroomCluster(
                x: bestX,
                y: CGFloat.random(in: 6...18),
                variant: sp.variant,
                scale: CGFloat.random(in: 0.90...1.12),
                flipX: (i % 2 == 1) ? -1.0 : 1.0
            ))
        }
        mushrooms = next
    }

    func rebuildExtraLife() {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)

        // 1. Spore Lanterns (0..8)
        let sTarget = min(8, max(0, config.sporeLanternCount))
        if sporeLanterns.count > sTarget {
            sporeLanterns.removeLast(sporeLanterns.count - sTarget)
        } else {
            while sporeLanterns.count < sTarget {
                let idx = sporeLanterns.count
                let startActive = idx < max(1, (sTarget + 1) / 2)
                let sx = CGFloat.random(in: max(40, w * 0.06)...max(60, w * 0.94))
                let sy = startActive ? CGFloat.random(in: (h * 0.16)...max(h * 0.22, h * 0.74)) : -24
                sporeLanterns.append(SporeLanternEntity(
                    x: sx,
                    y: sy,
                    variant: idx % 2,
                    isActive: startActive,
                    respawnTimer: startActive ? 0 : Double.random(in: 2.0...5.0)
                ))
            }
        }

        // 2. Forest Hedgehogs (0..3) — even index on left bank (3%..26%), odd on right bank (69%..96%)
        let hTarget = min(3, max(0, config.hedgehogCount))
        if hedgehogs.count > hTarget {
            hedgehogs.removeLast(hedgehogs.count - hTarget)
        } else {
            while hedgehogs.count < hTarget {
                let idx = hedgehogs.count
                let bank = idx % 2
                let bMin = (bank == 0) ? max(24, w * 0.03) : max(w * 0.69, 40)
                let bMax = (bank == 0) ? max(bMin + 20, w * 0.26) : max(bMin + 20, w * 0.96)
                let hx = CGFloat.random(in: bMin...bMax)
                let hy = CGFloat.random(in: 14...22)
                hedgehogs.append(HedgehogEntity(x: hx, y: hy, bankIndex: bank))
            }
        }

        // 3. Night Owls (0..3) — perched strictly on left (7%..23%) or right (73%..92%) moss bank
        let oTarget = min(3, max(0, config.owlCount))
        if owls.count > oTarget {
            owls.removeLast(owls.count - oTarget)
        } else {
            let leftSpots: [CGFloat] = [0.18, 0.09]
            let rightSpots: [CGFloat] = [0.78, 0.89]
            while owls.count < oTarget {
                let idx = owls.count
                let bank = idx % 2
                let ox = clampBankX(width: w, bankIndex: bank, preferredFracs: bank == 0 ? leftSpots : rightSpots, attemptSeed: idx / 2, avoidOwls: false)
                let oy = CGFloat.random(in: 18...34)
                let delay = (idx == 0) ? Double.random(in: 6.0...12.0) : Double.random(in: 12.0...28.0)
                owls.append(OwlEntity(x: ox, y: oy, initialDelay: delay))
            }
            rebuildMushrooms(width: w)
        }

        // 4. Shooting Stars (0..12 per shower)
        let stTarget = min(12, max(0, config.shootingStarCount))
        if stTarget == 0 {
            shootingStars.removeAll(keepingCapacity: true)
            showerActive = false
        } else if shootingStars.count != stTarget {
            shootingStars = (0..<stTarget).map { _ in ShootingStarEntity() }
            showerActive = false
            showerTimer = min(showerTimer, Double.random(in: 18.0...38.0))
        }
    }

    func launchShootingStarShowerNow() {
        guard !shootingStars.isEmpty else { return }
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        let dirSign: CGFloat = Bool.random() ? 1.0 : -1.0 // +1 = top-left to right, -1 = top-right to left
        showerActive = true

        for (i, star) in shootingStars.enumerated() {
            star.active = true
            star.age = 0
            star.delay = Double(i) * Double.random(in: 0.14...0.34)
            star.duration = Double.random(in: 0.72...1.05)
            star.lengthScale = CGFloat.random(in: 0.85...1.32)

            let startX = dirSign > 0
                ? CGFloat.random(in: (w * 0.04)...(w * 0.62))
                : CGFloat.random(in: (w * 0.38)...(w * 0.96))
            let startY = CGFloat.random(in: (h * 0.72)...max(h * 0.76, h * 0.96))
            let speed = CGFloat.random(in: 520...760)
            let dropAngle: CGFloat = dirSign > 0 ? -0.36 : (-CGFloat.pi + 0.36)

            star.x = startX
            star.y = startY
            star.vx = cos(dropAngle) * speed
            star.vy = sin(dropAngle) * speed
            star.angle = dropAngle
            star.opacity = 0
        }
    }

    static func pruneSpriteCache(for config: AppConfig) {
        var activeKeys = Set<String>()
        for sp in config.species where sp.count > 0 {
            let sizeKey = max(8, Int(round(sp.size)))
            activeKeys.insert("\(sp.id)|\(sp.colorHex)|\(sizeKey)")
        }
        spriteCache = spriteCache.filter { entry in
            let k = entry.key
            return activeKeys.contains("\(k.speciesId)|\(k.colorHex)|\(k.sizeKey)")
        }
        if config.sporeLanternColorHex != cachedSporeColorKey || config.sporeLanternCount == 0 {
            cachedSporeFrames.removeAll()
        }
        if config.hedgehogColorHex != cachedHedgehogColorKey || config.hedgehogCount == 0 {
            cachedHedgehogFrames.removeAll()
        }
        if config.owlColorHex != cachedOwlColorKey || config.owlCount == 0 {
            cachedOwlFrames.removeAll()
        }
        if config.shootingStarColorHex != cachedStarColorKey || config.shootingStarCount == 0 {
            cachedStarCGImage = nil
        }
    }

    func rebuildCreatures() {
        var next: [CreatureEntity] = []
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        let fnCount = max(1, ferns.count)
        for (idx, sp) in config.species.enumerated() {
            let existing = creatures.filter { $0.speciesIndex == idx }
            let targetCount = max(0, sp.count)
            for i in 0..<targetCount {
                if i < existing.count {
                    let c = existing[i]
                    c.x = min(max(c.x, 30), w - 30)
                    c.y = min(max(c.y, 24), h - 24)
                    c.homeFernIndex = i % fnCount
                    next.append(c)
                } else {
                    let cx = CGFloat.random(in: 40...(w - 40))
                    let cy: CGFloat
                    if sp.id == "luna_moth" || sp.id == "wisp" {
                        cy = CGFloat.random(in: (h * 0.45)...max(h * 0.52, h * 0.86))
                    } else if sp.id == "night_butterfly" && !ferns.isEmpty {
                        let fn = ferns[i % fnCount]
                        cy = CGFloat.random(in: 28...min(h - 28, max(44, fn.height + 40)))
                    } else {
                        cy = CGFloat.random(in: 28...(h - 28))
                    }
                    let baseSpeed = CGFloat(sp.speed) * 52.0
                    next.append(CreatureEntity(x: cx, y: cy, speciesIndex: idx, speed: baseSpeed, indexHint: i % fnCount))
                }
            }
        }
        self.creatures = next
    }

    func dropSpiritLure(at point: NSPoint, count: Int = 1) {
        let clampedX = min(max(point.x, 28), max(bounds.width - 28, 28))
        let clampedY = min(max(point.y, 32), max(bounds.height - 24, 32))
        for _ in 0..<count {
            let jx = count > 1 ? CGFloat.random(in: -48...48) : 0
            let jy = count > 1 ? CGFloat.random(in: -28...28) : 0
            let lx = min(max(clampedX + jx, 28), max(bounds.width - 28, 28))
            let ly = min(max(clampedY + jy, 32), max(bounds.height - 24, 32))
            lures.append(SpiritLure(x: lx, y: ly))
        }
        if lures.count > 12 {
            lures.removeFirst(lures.count - 12)
        }
    }

    private func sampleBayesianHomeX(width: CGFloat) -> CGFloat {
        let probs = config.memory.zoneProbs
        guard !probs.isEmpty else { return CGFloat.random(in: 40...max(41, width - 40)) }
        let n = Double(probs.count)
        let smoothed = probs.map { 0.55 * max(0.0, $0) + 0.45 * (1.0 / n) }
        let total = max(1e-9, smoothed.reduce(0, +))
        let r = Double.random(in: 0..<1)
        var acc = 0.0
        var chosenZone = smoothed.count - 1
        for (i, p) in smoothed.enumerated() {
            acc += p / total
            if r <= acc {
                chosenZone = i
                break
            }
        }
        let zoneWidth = width / CGFloat(probs.count)
        let minX = CGFloat(chosenZone) * zoneWidth + 16
        let maxX = min(width - 16, CGFloat(chosenZone + 1) * zoneWidth - 16)
        if minX >= maxX { return width * 0.5 }
        return CGFloat.random(in: minX...maxX)
    }

    private func pickWideTargetX(for c: CreatureEntity, width: CGFloat, margin: CGFloat = 36) -> CGFloat {
        let leftEdge = min(margin, width * 0.04)
        let rightEdge = max(leftEdge + 10, width - leftEdge)
        let spanLeft = max(leftEdge, width * 0.04)
        let spanRight = max(spanLeft + 10, width * 0.96)
        if config.enableBayesianHome && Double.random(in: 0..<1) < 0.25 {
            return sampleBayesianHomeX(width: width)
        }
        let mid = width * 0.5
        if Double.random(in: 0..<1) < 0.65 {
            if c.x < mid {
                return CGFloat.random(in: max(spanLeft, mid * 0.92)...spanRight)
            } else {
                return CGFloat.random(in: spanLeft...min(spanRight, mid * 1.08))
            }
        }
        return CGFloat.random(in: spanLeft...min(rightEdge, spanRight))
    }

    func step(dt: Double, mousePoint: NSPoint? = nil, mouseSpeed: CGFloat = 0) {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        let currentHour = Calendar.current.component(.hour, from: Date())
        let fastMouseActive = config.enableMouseReaction && mousePoint != nil && mouseSpeed > 320.0

        // 1. Update ambient ecosystem
        if config.enableAmbientEffects {
            if ferns.isEmpty || forestDust.isEmpty {
                rebuildAmbient()
            }
            fernAnimAccum += dt
            if fernAnimAccum >= 0.14 {
                fernAnimAccum = fernAnimAccum.truncatingRemainder(dividingBy: 0.14)
                fernFrameIndex = (fernFrameIndex + 1) % 10
            }

            for d in forestDust {
                d.phase += dt * 1.15
                if d.isFernSpore {
                    d.age += dt
                    d.x += (d.vx + sin(CGFloat(d.phase)) * 3.0) * CGFloat(dt)
                    d.y += d.vy * CGFloat(dt)
                    if d.age >= d.maxAge || d.y > h - 8 {
                        d.age = 0
                        d.x = d.originX + CGFloat.random(in: -14...14)
                        d.y = d.originY + CGFloat.random(in: -10...6)
                    }
                } else {
                    d.x += (d.vx + sin(CGFloat(d.phase)) * 2.2) * CGFloat(dt)
                    d.y += d.vy * CGFloat(dt)
                    if d.y > h + 6 {
                        d.y = -4
                        d.x = CGFloat.random(in: 8...(w - 8))
                    }
                    if d.x > w + 6 { d.x = -4 }
                    else if d.x < -6 { d.x = w + 4 }
                }
            }

            // Stream reflections gentle horizontal drift across center stream (32%..64%)
            let streamLeft = w * 0.32
            let streamRight = w * 0.64
            for ref in streamReflections {
                ref.phase += dt * 1.45
                ref.x += ref.vx * CGFloat(dt)
                if ref.x < streamLeft {
                    ref.x = streamLeft
                    ref.vx = abs(ref.vx)
                } else if ref.x > streamRight {
                    ref.x = streamRight
                    ref.vx = -abs(ref.vx)
                }
            }

            // Falling leaves + gentle cursor wind gust
            for leaf in fallingLeaves {
                leaf.swayPhase += dt * 2.1
                if fastMouseActive, let mp = mousePoint {
                    let dx = leaf.x - mp.x
                    let dy = leaf.y - mp.y
                    let dist = hypot(dx, dy)
                    if dist < 140 && dist > 1 {
                        leaf.windVx += (dx / dist) * 140.0 * CGFloat(dt)
                    }
                }
                leaf.windVx *= 0.94
                leaf.x += (leaf.vx + sin(CGFloat(leaf.swayPhase)) * 16.0 + leaf.windVx) * CGFloat(dt)
                leaf.y += leaf.vy * CGFloat(dt)
                leaf.angle += leaf.spinSpeed * CGFloat(dt)
                if leaf.y < -16 {
                    leaf.y = h + CGFloat.random(in: 8...36)
                    leaf.x = CGFloat.random(in: 16...(w - 16))
                    leaf.windVx = 0
                }
                if leaf.x > w + 24 { leaf.x = -16 }
                else if leaf.x < -24 { leaf.x = w + 16 }
            }
        }

        // Advance Pixie Swarm global waypoint across Left <-> Center <-> Right
        pixieWaypointTimer -= dt
        if pixieWaypointTimer <= 0 {
            pixieWaypointTimer = Double.random(in: 6.5...9.5)
            pixieWaypointZone = (pixieWaypointZone + 1) % 4
            let zoneFracs: [CGFloat] = [0.14, 0.52, 0.86, 0.48]
            pixieWaypoint = NSPoint(
                x: min(max(w * zoneFracs[pixieWaypointZone] + CGFloat.random(in: -w * 0.05...w * 0.05), 44), w - 44),
                y: CGFloat.random(in: (h * 0.24)...max(h * 0.34, h * 0.78))
            )
        }

        // 2. Update 4 Extra Night Forest Creatures
        if config.enabled {
            // Spore Lanterns
            for s in sporeLanterns {
                if !s.isActive {
                    s.respawnTimer -= dt
                    if s.respawnTimer <= 0 {
                        s.isActive = true
                        s.baseX = CGFloat.random(in: max(36, w * 0.05)...max(60, w * 0.95))
                        s.x = s.baseX
                        s.y = -24
                        s.phase = Double.random(in: 0...6.28)
                        s.frameIndex = 0
                        s.opacity = 0
                    }
                } else {
                    s.phase += dt * 1.9
                    s.animAccum += dt
                    if s.animAccum >= 0.125 {
                        s.animAccum = s.animAccum.truncatingRemainder(dividingBy: 0.125)
                        s.frameIndex = (s.frameIndex + 1) % 8
                    }
                    let vy = CGFloat(15.0 + sin(s.phase) * 4.0)
                    s.y += vy * CGFloat(dt)
                    s.x = s.baseX + sin(CGFloat(s.phase * 0.6)) * 22.0
                    s.tilt = sin(CGFloat(s.phase * 0.6)) * 0.12

                    let fadeIn = min(1.0, max(0.0, (s.y + 10.0) / 60.0))
                    let fadeOut = min(1.0, max(0.0, (h + 18.0 - s.y) / 72.0))
                    s.opacity = 0.88 * min(fadeIn, fadeOut)

                    if s.y > h + 28 {
                        s.isActive = false
                        s.respawnTimer = Double.random(in: 2.0...5.0)
                        s.opacity = 0
                    }
                }
            }

            // Hedgehogs on left (3%..26%) & right (69%..96%) moss banks (never crossing center stream)
            for hh in hedgehogs {
                let bankMinX = (hh.bankIndex == 0) ? max(24, w * 0.03) : max(w * 0.69, 40)
                let bankMaxX = (hh.bankIndex == 0) ? max(bankMinX + 24, w * 0.26) : max(bankMinX + 24, w * 0.96)

                if hh.curledTimer > 0 {
                    hh.curledTimer = max(0, hh.curledTimer - dt)
                    hh.frameIndex = 5 // curled
                    continue
                }
                if fastMouseActive, let mp = mousePoint, hypot(mp.x - hh.x, mp.y - hh.y) < 115.0 {
                    hh.curledTimer = 1.5
                    hh.frameIndex = 5
                    continue
                }

                hh.animAccum += dt
                if hh.animAccum >= 0.13 {
                    hh.animAccum = hh.animAccum.truncatingRemainder(dividingBy: 0.13)
                    if hh.isPaused {
                        hh.frameIndex = 4 // sniffing pause
                    } else {
                        hh.frameIndex = (hh.frameIndex + 1) % 4
                    }
                }

                hh.stateTimer -= dt
                if hh.isPaused {
                    if hh.stateTimer <= 0 {
                        hh.isPaused = false
                        hh.stateTimer = Double.random(in: 4.0...8.5)
                        if hh.x <= bankMinX + 4 {
                            hh.dir = 1
                        } else if hh.x >= bankMaxX - 4 {
                            hh.dir = -1
                        } else if Bool.random() {
                            hh.dir *= -1
                        }
                        hh.vx = hh.dir * CGFloat.random(in: 20...30)
                    }
                } else {
                    hh.x += hh.vx * CGFloat(dt)
                    if hh.x <= bankMinX {
                        hh.x = bankMinX
                        hh.dir = 1
                        hh.vx = abs(hh.vx)
                        hh.isPaused = true
                        hh.stateTimer = Double.random(in: 2.0...4.0)
                        hh.frameIndex = 4
                    } else if hh.x >= bankMaxX {
                        hh.x = bankMaxX
                        hh.dir = -1
                        hh.vx = -abs(hh.vx)
                        hh.isPaused = true
                        hh.stateTimer = Double.random(in: 2.0...4.0)
                        hh.frameIndex = 4
                    } else if hh.stateTimer <= 0 {
                        hh.isPaused = true
                        hh.stateTimer = Double.random(in: 2.0...4.0)
                        hh.frameIndex = 4
                    }
                }
            }

            // Night Owls perched silently on floor stumps
            for owl in owls {
                if !owl.isPerformingAction {
                    owl.frameIndex = 0
                    owl.stateTimer -= dt
                    if owl.stateTimer <= 0 {
                        owl.isPerformingAction = true
                        owl.actionAge = 0
                        owl.sparkReleased = false
                    }
                } else {
                    owl.actionAge += dt
                    let t = owl.actionAge
                    if t < 0.35 {
                        owl.frameIndex = 1 // blink
                    } else if t < 1.35 {
                        owl.frameIndex = 2 // tilt left
                    } else if t < 2.35 {
                        owl.frameIndex = 3 // tilt right
                    } else if t < 3.45 {
                        owl.frameIndex = 4 // ruffle wings
                        if !owl.sparkReleased {
                            owl.sparkReleased = true
                            for _ in 0..<Int.random(in: 1...2) {
                                sparks.append(LightSparkParticle(
                                    x: owl.x + CGFloat.random(in: -8...8),
                                    y: owl.y + 34,
                                    vx: CGFloat.random(in: -8...8),
                                    vy: CGFloat.random(in: 14...22),
                                    symbol: "✦",
                                    fontSize: 9,
                                    isGold: true
                                ))
                            }
                        }
                    } else if t < 4.2 {
                        owl.frameIndex = 5 // wide-eyed finish
                    } else {
                        owl.isPerformingAction = false
                        owl.frameIndex = 0
                        owl.stateTimer = Double.random(in: 12.0...28.0)
                    }
                }
            }

            // Shooting Star Showers
            if !shootingStars.isEmpty {
                if !showerActive {
                    showerTimer -= dt
                    if showerTimer <= 0 {
                        showerTimer = Double.random(in: 18.0...38.0)
                        launchShootingStarShowerNow()
                    }
                } else {
                    var anyAlive = false
                    for star in shootingStars where star.active {
                        anyAlive = true
                        if star.delay > 0 {
                            star.delay -= dt
                            star.opacity = 0
                            continue
                        }
                        star.age += dt
                        let p = star.age / star.duration
                        if p >= 1.0 {
                            star.active = false
                            star.opacity = 0
                            continue
                        }
                        star.x += star.vx * CGFloat(dt)
                        star.y += star.vy * CGFloat(dt)
                        star.opacity = CGFloat(sin(min(1.0, p) * .pi)) * 0.96
                        if Double.random(in: 0...1) < 0.16 && sparks.count < 60 {
                            sparks.append(LightSparkParticle(
                                x: star.x,
                                y: star.y,
                                vx: CGFloat.random(in: -10...10),
                                vy: CGFloat.random(in: -12...6),
                                symbol: "•",
                                fontSize: 6,
                                isGold: false
                            ))
                        }
                    }
                    if !anyAlive {
                        showerActive = false
                    }
                }
            }
        }

        // 3. Update Spirit Lures (hover 10-12s then burst into light dust)
        for lure in lures {
            lure.age += dt
            lure.phase += dt * 2.4
            lure.x = lure.baseX + sin(CGFloat(lure.phase * 0.7)) * 4.5
            lure.y = lure.baseY + cos(CGFloat(lure.phase)) * 5.0
            if lure.age >= lure.maxAge {
                for _ in 0..<6 {
                    sparks.append(LightSparkParticle(
                        x: lure.x + CGFloat.random(in: -8...8),
                        y: lure.y + CGFloat.random(in: -8...8),
                        vx: CGFloat.random(in: -22...22),
                        vy: CGFloat.random(in: 6...28),
                        symbol: Bool.random() ? "✦" : "•",
                        fontSize: CGFloat.random(in: 7...10),
                        isGold: true
                    ))
                }
            }
        }
        lures.removeAll { $0.age >= $0.maxAge }

        // 4. Update light sparks & sleep zZz
        for s in sparks {
            s.x += (s.vx + sin(s.y * 0.10) * 6.0) * CGFloat(dt)
            s.y += s.vy * CGFloat(dt)
            s.vx *= 0.96
            s.alpha -= CGFloat(dt * 0.56)
        }
        sparks.removeAll { $0.alpha <= 0.05 || $0.y > h + 24 }

        // 5. Update 6 Main Forest Creatures
        let turnFlipStep = CGFloat(dt / 0.09)
        let count = creatures.count
        for idx in 0..<count {
            let c = creatures[idx]
            guard c.speciesIndex < config.species.count else { continue }
            let sp = config.species[c.speciesIndex]
            let shouldRest = config.enableSleepSchedule && !forceAwake && sp.isResting(at: currentHour)
            c.isSleeping = shouldRest

            if c.scatterTimer > 0 { c.scatterTimer = max(0, c.scatterTimer - dt) }

            let baseSpeed = CGFloat(sp.speed) * 52.0
            let steerRate: CGFloat = sp.size >= 45 ? 1.25 : (sp.size < 24 ? 2.85 : 1.95)

            if shouldRest {
                c.isAttractedToLure = false
                c.hoverTimer = 0
                c.restTimer = 0
                c.vx *= 0.92
                c.vy *= 0.92
                if c.y > 26 {
                    c.vy -= 14.0 * CGFloat(dt)
                } else {
                    c.y = 26
                    c.vy = 0
                }
                c.x += c.vx * CGFloat(dt)
                c.animPhase += dt * 1.15
                c.zTimer += dt
                if c.zTimer >= 2.2 {
                    c.zTimer = 0
                    sparks.append(LightSparkParticle(
                        x: c.x + (c.facingRight ? 8 : -8),
                        y: c.y + 10,
                        vx: 3,
                        vy: 15,
                        symbol: Bool.random() ? "z" : "Z",
                        fontSize: 10,
                        isGold: false
                    ))
                }
            } else {
                // Find nearest Spirit Lure within 460pt
                var nearestLure: SpiritLure?
                var nearestDist: CGFloat = 460
                for l in lures {
                    let d = hypot(l.x - c.x, l.y - c.y)
                    if d < nearestDist {
                        nearestDist = d
                        nearestLure = l
                    }
                }

                if let lure = nearestLure {
                    c.isAttractedToLure = true
                    c.hoverTimer = 0
                    c.restTimer = 0
                    let dx = lure.x - c.x
                    let dy = lure.y - c.y
                    let dist = max(1.0, hypot(dx, dy))
                    let orbitRadius: CGFloat = sp.size >= 38 ? 64.0 : 38.0
                    let radialWeight = (dist - orbitRadius) / orbitRadius
                    let rx = dx / dist
                    let ry = dy / dist
                    let tx = -ry * c.orbitSign
                    let ty = rx * c.orbitSign
                    let danceSpeed = baseSpeed * 1.55
                    let targetVx = (rx * min(1.0, max(-0.4, radialWeight)) + tx * 0.92) * danceSpeed
                    let targetVy = (ry * min(1.0, max(-0.4, radialWeight)) + ty * 0.92) * danceSpeed
                    c.vx += (targetVx - c.vx) * CGFloat(dt) * 3.8
                    c.vy += (targetVy - c.vy) * CGFloat(dt) * 3.8
                    c.animPhase += dt * 9.5
                } else {
                    c.isAttractedToLure = false

                    // Fast cursor wind gust
                    if fastMouseActive, let mPt = mousePoint {
                        let mdx = c.x - mPt.x
                        let mdy = c.y - mPt.y
                        let mdSq = mdx * mdx + mdy * mdy
                        if sp.size <= 36 && mdSq > 1.0 && mdSq < (125.0 * 125.0) {
                            let md = sqrt(mdSq)
                            let burst = (1.0 - md / 125.0) * baseSpeed * 1.65
                            c.vx += (mdx / md) * burst * CGFloat(dt * 8.0)
                            c.vy += (mdy / md) * burst * CGFloat(dt * 8.0)
                            c.scatterTimer = 0.65
                            c.hoverTimer = 0
                            c.restTimer = 0
                        }
                    }

                    // Dragonfly signature mid-air hover (1.5-3.0s)
                    if config.enableNaturalBehaviors && sp.id == "dragonfly" && c.scatterTimer <= 0 {
                        if c.hoverTimer > 0 {
                            c.hoverTimer -= dt
                            c.vx *= 0.84
                            c.vy *= 0.84
                            c.animPhase += dt * 15.0 // wings shimmer rapidly while hovering!
                            c.x += c.vx * CGFloat(dt)
                            c.y += (c.vy + sin(CGFloat(c.animPhase * 0.3)) * 3.0) * CGFloat(dt)
                        } else {
                            c.hoverCooldown -= dt
                            if c.hoverCooldown <= 0 {
                                c.hoverTimer = Double.random(in: 1.5...3.0)
                                c.hoverCooldown = Double.random(in: 4.5...9.0)
                            }
                        }
                    }

                    // Night butterfly resting near fern/mushroom (3.0-5.0s)
                    if config.enableNaturalBehaviors && sp.id == "night_butterfly" && c.scatterTimer <= 0 && c.restTimer > 0 {
                        c.restTimer -= dt
                        c.vx *= 0.86
                        c.vy *= 0.86
                        c.animPhase += dt * 3.0
                    } else if c.hoverTimer <= 0 {
                        c.wanderTimer -= dt
                        if c.excursionTimer > 0 { c.excursionTimer -= dt }
                        if c.restCooldown > 0 { c.restCooldown -= dt }

                        if c.wanderTimer <= 0 || hypot(c.targetX - c.x, c.targetY - c.y) < 38 {
                            if config.enableNaturalBehaviors {
                                switch sp.id {
                                case "luna_moth":
                                    c.wanderTimer = Double.random(in: 14.0...22.0)
                                    let goRight = c.targetX < w * 0.5
                                    let loX = max(36, w * 0.08)
                                    let hiX = max(loX + 20, w * 0.92)
                                    c.targetX = goRight ? CGFloat.random(in: max(loX, w * 0.74)...hiX) : CGFloat.random(in: loX...min(hiX, w * 0.26))
                                    c.targetY = CGFloat.random(in: (h * 0.42)...max(h * 0.50, h * 0.88))

                                case "wisp":
                                    c.wanderTimer = Double.random(in: 14.0...22.0)
                                    let goRight = c.targetX < w * 0.5
                                    let loX = max(34, w * 0.08)
                                    let hiX = max(loX + 20, w * 0.92)
                                    c.targetX = goRight ? CGFloat.random(in: max(loX, w * 0.74)...hiX) : CGFloat.random(in: loX...min(hiX, w * 0.26))
                                    c.targetY = CGFloat.random(in: (h * 0.36)...max(h * 0.44, h * 0.84))

                                case "night_butterfly":
                                    if !ferns.isEmpty && c.restCooldown <= 0 && Double.random(in: 0...1) < 0.28 {
                                        let fn = ferns[abs(c.homeFernIndex) % ferns.count]
                                        c.targetX = min(max(fn.x + CGFloat.random(in: -35...35), 34), w - 34)
                                        c.targetY = CGFloat.random(in: 30...min(h - 32, max(48, fn.height * 0.65)))
                                        c.wanderTimer = 4.0
                                        if hypot(c.targetX - c.x, c.targetY - c.y) < 42 {
                                            c.restTimer = Double.random(in: 3.0...5.0)
                                            c.restCooldown = Double.random(in: 10.0...18.0)
                                        }
                                    } else {
                                        c.wanderTimer = Double.random(in: 4.5...8.5)
                                        c.targetX = pickWideTargetX(for: c, width: w)
                                        c.targetY = CGFloat.random(in: 32...max(60, h * 0.72))
                                    }

                                case "firefly":
                                    if !ferns.isEmpty && Double.random(in: 0...1) < 0.32 {
                                        let fn = ferns[abs(c.homeFernIndex) % ferns.count]
                                        c.wanderTimer = Double.random(in: 3.0...5.5)
                                        c.targetX = min(max(fn.x + CGFloat.random(in: -65...65), 30), w - 30)
                                        c.targetY = CGFloat.random(in: 24...min(h - 24, max(50, fn.height + 40)))
                                    } else {
                                        c.wanderTimer = Double.random(in: 5.0...9.5)
                                        c.targetX = pickWideTargetX(for: c, width: w)
                                        c.targetY = CGFloat.random(in: 28...(h - 28))
                                    }

                                case "pixie_moth":
                                    c.wanderTimer = Double.random(in: 1.5...3.2)
                                    c.targetX = min(max(pixieWaypoint.x + CGFloat.random(in: -75...75), 28), w - 28)
                                    c.targetY = min(max(pixieWaypoint.y + CGFloat.random(in: -44...44), 26), h - 26)

                                default:
                                    c.wanderTimer = Double.random(in: 4.5...8.5)
                                    c.targetX = pickWideTargetX(for: c, width: w)
                                    c.targetY = CGFloat.random(in: 30...(h - 28))
                                }
                            } else {
                                c.wanderTimer = Double.random(in: 3.5...7.5)
                                c.targetX = pickWideTargetX(for: c, width: w)
                                c.targetY = CGFloat.random(in: 28...(h - 28))
                            }
                        }

                        if sp.id == "night_butterfly" && c.restCooldown <= 0 && c.y < 140 && hypot(c.targetX - c.x, c.targetY - c.y) < 30 {
                            c.restTimer = Double.random(in: 3.0...5.0)
                            c.restCooldown = Double.random(in: 10.0...18.0)
                        }

                        let dx = c.targetX - c.x
                        let dy = c.targetY - c.y
                        let dist = max(1.0, hypot(dx, dy))
                        var desiredVx = (dx / dist) * baseSpeed
                        var desiredVy = (dy / dist) * baseSpeed * 0.58

                        if config.enableNaturalBehaviors && (sp.id == "wisp" || sp.id == "luna_moth") {
                            c.wavePhase += dt * 1.25
                            desiredVy += sin(CGFloat(c.wavePhase)) * baseSpeed * 0.30
                        }

                        if config.enableNaturalBehaviors && c.scatterTimer <= 0 {
                            let isPixie = (sp.id == "pixie_moth")
                            let isPairBug = (sp.id == "night_butterfly")
                            let isFirefly = (sp.id == "firefly")

                            var sepX: CGFloat = 0, sepY: CGFloat = 0
                            var alignVx: CGFloat = 0, alignVy: CGFloat = 0
                            var cohX: CGFloat = 0, cohY: CGFloat = 0
                            var pixieCount = 0

                            var pairX: CGFloat = 0, pairY: CGFloat = 0, pairCount = 0

                            for otherIdx in 0..<count where otherIdx != idx {
                                let other = creatures[otherIdx]
                                guard !other.isSleeping, other.speciesIndex < config.species.count else { continue }
                                let otherSp = config.species[other.speciesIndex]
                                let ox = c.x - other.x
                                let oy = c.y - other.y
                                let dSq = ox * ox + oy * oy

                                if isPixie && otherSp.id == "pixie_moth" && dSq < (140.0 * 140.0) && dSq > 0.5 {
                                    let d = sqrt(dSq)
                                    pixieCount += 1
                                    alignVx += other.vx
                                    alignVy += other.vy
                                    cohX += other.x
                                    cohY += other.y
                                    if d < 28.0 {
                                        let rep = (1.0 - d / 28.0) * baseSpeed * 1.15
                                        sepX += (ox / d) * rep
                                        sepY += (oy / d) * rep
                                    }
                                } else if isPairBug && otherSp.id == "night_butterfly" && dSq < (150.0 * 150.0) && dSq > (28.0 * 28.0) {
                                    pairX += other.x
                                    pairY += other.y
                                    pairCount += 1
                                } else if isFirefly && otherSp.id == "wisp" && dSq < (150.0 * 150.0) && dSq > (34.0 * 34.0) {
                                    let d = sqrt(dSq)
                                    desiredVx += ((other.x - c.x) / d) * baseSpeed * 0.25
                                    desiredVy += ((other.y - c.y) / d) * baseSpeed * 0.25
                                }
                            }

                            if isPixie && pixieCount > 0 {
                                let n = CGFloat(pixieCount)
                                let avgVx = alignVx / n
                                let avgVy = alignVy / n
                                let cx = (cohX / n) - c.x
                                let cy = (cohY / n) - c.y
                                let cd = max(1.0, hypot(cx, cy))
                                desiredVx = desiredVx * 0.42 + avgVx * 0.36 + (cx / cd) * baseSpeed * 0.32 + sepX
                                desiredVy = desiredVy * 0.42 + avgVy * 0.36 + (cy / cd) * baseSpeed * 0.28 + sepY
                            } else if isPairBug && pairCount > 0 {
                                let n = CGFloat(pairCount)
                                let cx = (pairX / n) - c.x
                                let cy = (pairY / n) - c.y
                                let cd = max(1.0, hypot(cx, cy))
                                desiredVx += (cx / cd) * baseSpeed * 0.28
                                desiredVy += (cy / cd) * baseSpeed * 0.22
                            }
                        }

                        c.vx += (desiredVx - c.vx) * CGFloat(dt) * steerRate
                        c.vy += (desiredVy - c.vy) * CGFloat(dt) * steerRate
                        c.animPhase += dt * (4.2 + sp.speed * 2.4)
                    }
                }

                if c.hoverTimer <= 0 {
                    c.x += c.vx * CGFloat(dt)
                    c.y += c.vy * CGFloat(dt)
                }
            }

            let flipThresh: CGFloat = sp.size >= 44 ? 5.5 : 3.0
            if c.vx > flipThresh { c.facingRight = true }
            else if c.vx < -flipThresh { c.facingRight = false }

            let targetSign: CGFloat = c.facingRight ? 1.0 : -1.0
            if c.visualFacingScale < targetSign {
                c.visualFacingScale = min(targetSign, c.visualFacingScale + turnFlipStep)
            } else if c.visualFacingScale > targetSign {
                c.visualFacingScale = max(targetSign, c.visualFacingScale - turnFlipStep)
            }

            let marginX: CGFloat = max(32, CGFloat(sp.size) * 0.45)
            let marginY: CGFloat = max(20, CGFloat(sp.size) * 0.26)
            if c.x < marginX {
                c.x = marginX
                c.vx = abs(c.vx)
                c.facingRight = true
            } else if c.x > w - marginX {
                c.x = w - marginX
                c.vx = -abs(c.vx)
                c.facingRight = false
            }
            if c.y < marginY {
                c.y = marginY
                c.vy = abs(c.vy) * 0.5
            } else if c.y > h - marginY {
                c.y = h - marginY
                c.vy = -abs(c.vy) * 0.5
            }
        }
    }

    // MARK: - Cached Vector CGImages (2x Retina)
    private static func localBoundsForSpecies(_ id: String) -> CGRect {
        switch id {
        case "luna_moth":
            return CGRect(x: -22, y: -17, width: 38, height: 34)
        case "wisp":
            return CGRect(x: -28, y: -16, width: 46, height: 32)
        case "dragonfly":
            return CGRect(x: -22, y: -14, width: 38, height: 28)
        case "night_butterfly":
            return CGRect(x: -18, y: -15, width: 34, height: 30)
        case "pixie_moth":
            return CGRect(x: -16, y: -13, width: 30, height: 26)
        case "firefly":
            return CGRect(x: -18, y: -12, width: 32, height: 24)
        default:
            return CGRect(x: -18, y: -13, width: 34, height: 26)
        }
    }

    static func cachedCreatureSpriteForLayer(creature c: CreatureEntity, species sp: ForestSpeciesConfig) -> CachedCreatureSprite? {
        return cachedCreatureSprite(
            speciesId: sp.id,
            colorHex: sp.colorHex,
            size: CGFloat(sp.size),
            animPhase: c.animPhase,
            sleeping: c.isSleeping
        )
    }

    private static func cachedCreatureSprite(
        speciesId: String,
        colorHex: String,
        size: CGFloat,
        animPhase: Double,
        sleeping: Bool
    ) -> CachedCreatureSprite? {
        let twoPi = Double.pi * 2.0
        let wrapped = (animPhase.truncatingRemainder(dividingBy: twoPi) + twoPi).truncatingRemainder(dividingBy: twoPi)
        let sizeKey = max(8, Int(round(size)))
        let bucketCount = sleeping ? 6 : (speciesId == "firefly" ? 12 : (speciesId == "pixie_moth" ? 6 : 10))
        let bucket = Int((wrapped / twoPi) * Double(bucketCount)) % bucketCount

        let key = SpriteCacheKey(
            speciesId: speciesId,
            colorHex: colorHex,
            sizeKey: sizeKey,
            phaseBucket: bucket,
            sleeping: sleeping
        )
        if let hit = spriteCache[key] {
            return hit
        }
        if spriteCache.count > 180 {
            spriteCache.removeAll(keepingCapacity: true)
        }

        let s = CGFloat(sizeKey) / 16.0
        let localRect = localBoundsForSpecies(speciesId)
        let drawRect = CGRect(
            x: localRect.minX * s,
            y: localRect.minY * s,
            width: localRect.width * s,
            height: localRect.height * s
        )
        let maxDrawDim = max(drawRect.width, drawRect.height)
        let backingScale: CGFloat = sizeKey <= 52 ? 2.0 : min(1.5, 240.0 / max(1.0, maxDrawDim))
        let pxW = max(8, Int(ceil(drawRect.width * backingScale)))
        let pxH = max(8, Int(ceil(drawRect.height * backingScale)))

        guard let offCtx = CGContext(
            data: nil, width: pxW, height: pxH,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }

        offCtx.setAllowsAntialiasing(true)
        offCtx.setShouldAntialias(true)
        offCtx.scaleBy(x: backingScale * s, y: backingScale * s)
        offCtx.translateBy(x: -localRect.minX, y: -localRect.minY)
        if sleeping { offCtx.setAlpha(0.72) }

        let palette = cachedPalette(colorHex)
        let quantizedPhase = CGFloat((Double(bucket) + 0.5) / Double(bucketCount) * twoPi)
        let amp: CGFloat = sleeping ? 0.22 : 1.0

        switch speciesId {
        case "firefly":
            drawFirefly(ctx: offCtx, colorHex: colorHex, palette: palette, phase: quantizedPhase, amp: amp, sleeping: sleeping)
        case "luna_moth":
            drawLunaMoth(ctx: offCtx, palette: palette, phase: quantizedPhase, amp: amp, sleeping: sleeping)
        case "wisp":
            drawForestWisp(ctx: offCtx, colorHex: colorHex, palette: palette, phase: quantizedPhase, amp: amp, sleeping: sleeping)
        case "night_butterfly":
            drawNightButterfly(ctx: offCtx, palette: palette, phase: quantizedPhase, amp: amp, sleeping: sleeping)
        case "dragonfly":
            drawDragonfly(ctx: offCtx, palette: palette, phase: quantizedPhase, amp: amp, sleeping: sleeping)
        case "pixie_moth":
            drawPixieMoth(ctx: offCtx, palette: palette, phase: quantizedPhase, amp: amp, sleeping: sleeping)
        default:
            drawFirefly(ctx: offCtx, colorHex: colorHex, palette: palette, phase: quantizedPhase, amp: amp, sleeping: sleeping)
        }

        guard let cgImg = offCtx.makeImage() else { return nil }
        let anchor = CGPoint(x: -localRect.minX / localRect.width, y: -localRect.minY / localRect.height)
        let entry = CachedCreatureSprite(image: cgImg, drawRect: drawRect, anchorPoint: anchor)
        spriteCache[key] = entry
        return entry
    }

    static func cachedLureSprite() -> CGImage? {
        if let img = cachedLureCGImage { return img }
        let scale: CGFloat = 2.0
        let size = 32
        guard let ctx = CGContext(
            data: nil, width: size * Int(scale), height: size * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let c = CGPoint(x: 16, y: 16)
        let colors = [
            NSColor.white.cgColor,
            NSColor(srgbRed: 1.0, green: 0.94, blue: 0.45, alpha: 0.92).cgColor,
            NSColor(srgbRed: 0.99, green: 0.78, blue: 0.22, alpha: 0.36).cgColor,
            NSColor(srgbRed: 0.99, green: 0.72, blue: 0.16, alpha: 0.0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: nativeColorSpace, colors: colors, locations: [0.0, 0.25, 0.58, 1.0]) {
            ctx.drawRadialGradient(grad, startCenter: c, startRadius: 0, endCenter: c, endRadius: 15, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        // Crisp 4-point inner star core
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 16, y: 8))
        ctx.addQuadCurve(to: CGPoint(x: 24, y: 16), control: CGPoint(x: 17.2, y: 14.8))
        ctx.addQuadCurve(to: CGPoint(x: 16, y: 24), control: CGPoint(x: 17.2, y: 17.2))
        ctx.addQuadCurve(to: CGPoint(x: 8, y: 16), control: CGPoint(x: 14.8, y: 17.2))
        ctx.addQuadCurve(to: CGPoint(x: 16, y: 8), control: CGPoint(x: 14.8, y: 14.8))
        ctx.closePath()
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillPath()
        cachedLureCGImage = ctx.makeImage()
        return cachedLureCGImage
    }

    static func cachedSparkleSprite() -> CGImage? {
        if let img = cachedSparkleCGImage { return img }
        let size = 16
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: size * Int(scale), height: size * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let c = CGPoint(x: 8, y: 8)
        if let glow = CGGradient(
            colorsSpace: nativeColorSpace,
            colors: [NSColor(srgbRed: 1.0, green: 0.96, blue: 0.72, alpha: 0.85).cgColor, NSColor.clear.cgColor] as CFArray,
            locations: [0.0, 1.0]
        ) {
            ctx.drawRadialGradient(glow, startCenter: c, startRadius: 0, endCenter: c, endRadius: 7.0, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 8, y: 1.5))
        ctx.addQuadCurve(to: CGPoint(x: 14.5, y: 8), control: CGPoint(x: 8.8, y: 7.2))
        ctx.addQuadCurve(to: CGPoint(x: 8, y: 14.5), control: CGPoint(x: 8.8, y: 8.8))
        ctx.addQuadCurve(to: CGPoint(x: 1.5, y: 8), control: CGPoint(x: 7.2, y: 8.8))
        ctx.addQuadCurve(to: CGPoint(x: 8, y: 1.5), control: CGPoint(x: 7.2, y: 7.2))
        ctx.closePath()
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillPath()
        cachedSparkleCGImage = ctx.makeImage()
        return cachedSparkleCGImage
    }

    static func cachedZSprite(_ symbol: String) -> CGImage? {
        if let img = cachedZCGImages[symbol] { return img }
        let scale: CGFloat = 2.0
        let w = 14, h = 16
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 10, weight: .bold),
            .foregroundColor: NSColor.white.withAlphaComponent(0.85)
        ]
        (symbol as NSString).draw(at: NSPoint(x: 2, y: 2), withAttributes: attrs)
        NSGraphicsContext.restoreGraphicsState()
        let img = ctx.makeImage()
        cachedZCGImages[symbol] = img
        return img
    }

    static func cachedDustSprite(isGold: Bool) -> CGImage? {
        if cachedDustCGImages.isEmpty {
            let size = 24
            let specs: [(NSColor, NSColor)] = [
                (NSColor(srgbRed: 1.0, green: 0.98, blue: 0.78, alpha: 0.98), NSColor(srgbRed: 0.99, green: 0.86, blue: 0.28, alpha: 0.65)),
                (NSColor(srgbRed: 0.88, green: 1.0, blue: 0.96, alpha: 0.98), NSColor(srgbRed: 0.42, green: 0.95, blue: 0.76, alpha: 0.65))
            ]
            for (core, halo) in specs {
                guard let ctx = CGContext(
                    data: nil, width: size, height: size,
                    bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                ) else { continue }
                let center = CGPoint(x: 12, y: 12)
                let colors = [core.cgColor, halo.cgColor, halo.withAlphaComponent(0.0).cgColor] as CFArray
                if let grad = CGGradient(colorsSpace: nativeColorSpace, colors: colors, locations: [0.0, 0.35, 1.0]) {
                    ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: 12, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.95).cgColor)
                ctx.fillEllipse(in: CGRect(x: 10.3, y: 10.3, width: 3.4, height: 3.4))
                if let img = ctx.makeImage() { cachedDustCGImages.append(img) }
            }
        }
        guard !cachedDustCGImages.isEmpty else { return nil }
        return cachedDustCGImages[isGold ? 0 : min(1, cachedDustCGImages.count - 1)]
    }

    static func cachedLeafSprite() -> CGImage? {
        if let img = cachedLeafCGImage { return img }
        let scale: CGFloat = 2.0
        let w = 18, h = 12
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)

        let leafPath = CGMutablePath()
        leafPath.move(to: CGPoint(x: 2.0, y: 6.0))
        leafPath.addQuadCurve(to: CGPoint(x: 16.0, y: 6.0), control: CGPoint(x: 9.0, y: 11.2))
        leafPath.addQuadCurve(to: CGPoint(x: 2.0, y: 6.0), control: CGPoint(x: 9.0, y: 0.8))
        leafPath.closeSubpath()

        ctx.saveGState()
        ctx.addPath(leafPath)
        ctx.clip()
        if let grad = CGGradient(
            colorsSpace: nativeColorSpace,
            colors: [
                NSColor(srgbRed: 0.16, green: 0.72, blue: 0.62, alpha: 0.90).cgColor,
                NSColor(srgbRed: 0.68, green: 0.95, blue: 0.78, alpha: 0.92).cgColor
            ] as CFArray,
            locations: [0.0, 1.0]
        ) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 2, y: 6), end: CGPoint(x: 16, y: 6), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 2.5, y: 6.0))
        ctx.addQuadCurve(to: CGPoint(x: 15.0, y: 6.0), control: CGPoint(x: 8.8, y: 6.6))
        ctx.setStrokeColor(NSColor(srgbRed: 0.90, green: 1.0, blue: 0.94, alpha: 0.72).cgColor)
        ctx.setLineWidth(0.7)
        ctx.strokePath()

        cachedLeafCGImage = ctx.makeImage()
        return cachedLeafCGImage
    }

    static func cachedFernSprite(variant: Int, frame: Int) -> CGImage? {
        if cachedFernFrames.isEmpty {
            let scale: CGFloat = 1.5
            let w: CGFloat = 136
            let h: CGFloat = 190
            let pxW = Int(ceil(w * scale))
            let pxH = Int(ceil(h * scale))

            let baseColor = NSColor(hex: "#064E3B").cgColor
            let midColor = NSColor(hex: "#10B981").cgColor
            let tipColor = NSColor(hex: "#6EE7B7").cgColor
            let rimColor = NSColor(hex: "#A7F3D0").withAlphaComponent(0.75).cgColor
            let gradient = CGGradient(
                colorsSpace: nativeColorSpace,
                colors: [baseColor, midColor, tipColor] as CFArray,
                locations: [0.0, 0.56, 1.0]
            )

            // Arched woodland fronds: (tipOffsetX, archHeight, leafletSpan, phaseOffset, pairCount)
            let configs: [[(tipX: CGFloat, archH: CGFloat, span: CGFloat, po: CGFloat, pairs: Int)]] = [
                [(-54, 96, 13, 0.0, 9), (-34, 146, 16, 0.9, 11), (-8, 174, 17, 1.8, 12), (22, 158, 16, 2.7, 11), (48, 112, 14, 3.6, 9), (58, 74, 11, 4.4, 7)],
                [(-48, 108, 14, 0.5, 9), (-20, 158, 16, 1.4, 11), (14, 164, 17, 2.4, 11), (44, 118, 14, 3.4, 9), (56, 80, 11, 4.2, 7)]
            ]

            for fronds in configs {
                var frames: [CGImage] = []
                for fIdx in 0..<10 {
                    let phase = CGFloat(fIdx) / 10.0 * CGFloat.pi * 2.0
                    guard let ctx = CGContext(
                        data: nil, width: pxW, height: pxH,
                        bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                    ) else { continue }
                    ctx.setAllowsAntialiasing(true)
                    ctx.scaleBy(x: scale, y: scale)

                    let originX = w * 0.5
                    for fr in fronds {
                        let sway = sin(phase + fr.po) * 6.5
                        let p0 = CGPoint(x: originX + fr.tipX * 0.06, y: 0)
                        let p1 = CGPoint(x: originX + fr.tipX * 0.24 + sway * 0.25, y: fr.archH * 0.72)
                        let p2 = CGPoint(x: originX + fr.tipX * 0.68 + sway * 0.65, y: fr.archH * 1.04)
                        let p3 = CGPoint(x: originX + fr.tipX + sway, y: fr.archH * 0.80)

                        let stemPath = CGMutablePath()
                        stemPath.move(to: p0)
                        stemPath.addCurve(to: p3, control1: p1, control2: p2)

                        let fernPath = CGMutablePath()
                        fernPath.move(to: CGPoint(x: p0.x - 1.5, y: 0))
                        fernPath.addLine(to: CGPoint(x: p0.x + 1.5, y: 0))

                        for p in 1...fr.pairs {
                            let t = 0.14 + (CGFloat(p) / CGFloat(fr.pairs + 1)) * 0.82
                            let omt = 1.0 - t
                            let sx = omt*omt*omt*p0.x + 3*omt*omt*t*p1.x + 3*omt*t*t*p2.x + t*t*t*p3.x
                            let sy = omt*omt*omt*p0.y + 3*omt*omt*t*p1.y + 3*omt*t*t*p2.y + t*t*t*p3.y

                            // Tangent along curve to orient pinnae perpendicular to arching rachis
                            let dx = 3*omt*omt*(p1.x - p0.x) + 6*omt*t*(p2.x - p1.x) + 3*t*t*(p3.x - p2.x)
                            let dy = 3*omt*omt*(p1.y - p0.y) + 6*omt*t*(p2.y - p1.y) + 3*t*t*(p3.y - p2.y)
                            let mag = max(1.0, hypot(dx, dy))
                            let tx = dx / mag, ty = dy / mag
                            let nx = -ty, ny = tx

                            let taper = sin(CGFloat(t) * .pi * 0.92)
                            let leafLen = fr.span * (0.45 + 0.65 * taper) * (1.0 - t * 0.38)
                            let leafW: CGFloat = max(2.2, 4.4 * (1.0 - t * 0.45))

                            for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                                let tipPt = CGPoint(
                                    x: sx + (nx * side * leafLen) + tx * (leafLen * 0.42),
                                    y: sy + (ny * side * leafLen) + ty * (leafLen * 0.42)
                                )
                                let c1 = CGPoint(
                                    x: sx + nx * side * (leafLen * 0.52) + tx * (leafW * 0.85),
                                    y: sy + ny * side * (leafLen * 0.52) + ty * (leafW * 0.85)
                                )
                                let c2 = CGPoint(
                                    x: sx + nx * side * (leafLen * 0.45) - tx * (leafW * 0.45),
                                    y: sy + ny * side * (leafLen * 0.45) - ty * (leafW * 0.45)
                                )
                                let lPath = CGMutablePath()
                                lPath.move(to: CGPoint(x: sx + tx * (leafW * 0.35), y: sy + ty * (leafW * 0.35)))
                                lPath.addQuadCurve(to: tipPt, control: c1)
                                lPath.addQuadCurve(to: CGPoint(x: sx - tx * (leafW * 0.35), y: sy - ty * (leafW * 0.35)), control: c2)
                                lPath.closeSubpath()
                                fernPath.addPath(lPath)
                            }
                        }

                        ctx.saveGState()
                        ctx.addPath(fernPath)
                        ctx.clip()
                        if let g = gradient {
                            ctx.drawLinearGradient(g, start: p0, end: p3, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                        }
                        ctx.restoreGState()

                        ctx.addPath(stemPath)
                        ctx.setStrokeColor(rimColor)
                        ctx.setLineWidth(1.3)
                        ctx.setLineCap(.round)
                        ctx.strokePath()
                    }

                    if let img = ctx.makeImage() { frames.append(img) }
                }
                cachedFernFrames.append(frames)
            }
        }
        guard !cachedFernFrames.isEmpty else { return nil }
        let frames = cachedFernFrames[abs(variant) % cachedFernFrames.count]
        guard !frames.isEmpty else { return nil }
        return frames[abs(frame) % frames.count]
    }

    static func cachedMushroomSprite(variant: Int) -> CGImage? {
        if cachedMushroomImages.isEmpty {
            let w = 52, h = 44
            let scale: CGFloat = 2.0
            let stemColor = NSColor(srgbRed: 0.78, green: 0.88, blue: 0.94, alpha: 0.92).cgColor
            let stemDark = NSColor(srgbRed: 0.32, green: 0.40, blue: 0.50, alpha: 0.86).cgColor
            let mossTuft = NSColor(srgbRed: 0.14, green: 0.62, blue: 0.46, alpha: 0.88).cgColor

            func drawSingleMushroom(ctx: CGContext, baseX: CGFloat, baseY: CGFloat, mh: CGFloat, cw: CGFloat, tilt: CGFloat, bend: CGFloat, capNS: NSColor, spotNS: NSColor) {
                let topX = baseX + tilt
                let topY = baseY + mh

                if let aura = CGGradient(
                    colorsSpace: nativeColorSpace,
                    colors: [capNS.withAlphaComponent(0.36).cgColor, NSColor.clear.cgColor] as CFArray,
                    locations: [0.0, 1.0]
                ) {
                    ctx.drawRadialGradient(aura, startCenter: CGPoint(x: topX, y: topY + 2), startRadius: 0, endCenter: CGPoint(x: topX, y: topY + 2), endRadius: cw * 0.98, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }

                // Curved organic stem
                let sw = max(1.4, cw * 0.14)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: baseX - sw * 1.15, y: baseY))
                ctx.addQuadCurve(to: CGPoint(x: topX - sw * 0.8, y: topY), control: CGPoint(x: baseX + bend - sw, y: baseY + mh * 0.52))
                ctx.addLine(to: CGPoint(x: topX + sw * 0.8, y: topY))
                ctx.addQuadCurve(to: CGPoint(x: baseX + sw * 1.15, y: baseY), control: CGPoint(x: baseX + bend + sw, y: baseY + mh * 0.52))
                ctx.closePath()
                ctx.setFillColor(stemColor)
                ctx.setStrokeColor(stemDark)
                ctx.setLineWidth(0.55)
                ctx.drawPath(using: .fillStroke)

                // Tilted arched cap
                ctx.saveGState()
                ctx.translateBy(x: topX, y: topY)
                ctx.rotate(by: -tilt * 0.025)
                let hw = cw * 0.5
                let capH = cw * 0.62
                ctx.beginPath()
                ctx.move(to: CGPoint(x: -hw, y: 0))
                ctx.addCurve(to: CGPoint(x: hw, y: 0), control1: CGPoint(x: -hw * 0.90, y: capH), control2: CGPoint(x: hw * 0.90, y: capH))
                ctx.addQuadCurve(to: CGPoint(x: -hw, y: 0), control: CGPoint(x: 0, y: -1.6))
                ctx.closePath()
                ctx.setFillColor(capNS.cgColor)
                ctx.setStrokeColor(capNS.darker(by: 0.38).cgColor)
                ctx.setLineWidth(0.75)
                ctx.drawPath(using: .fillStroke)

                // Soft glowing dots
                ctx.setFillColor(spotNS.cgColor)
                ctx.fillEllipse(in: CGRect(x: -cw * 0.22, y: capH * 0.30, width: 2.3, height: 1.9))
                ctx.fillEllipse(in: CGRect(x: cw * 0.08, y: capH * 0.42, width: 2.0, height: 1.7))
                ctx.fillEllipse(in: CGRect(x: -cw * 0.04, y: capH * 0.16, width: 1.6, height: 1.4))
                ctx.restoreGState()
            }

            // 3 distinct mushroom cluster variants (A, B, C)
            for v in 0..<3 {
                guard let ctx = CGContext(
                    data: nil, width: w * Int(scale), height: h * Int(scale),
                    bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                ) else { continue }
                ctx.scaleBy(x: scale, y: scale)

                ctx.setFillColor(shadowCGColor)
                ctx.fillEllipse(in: CGRect(x: 7, y: 2, width: 38, height: 6))

                if v == 0 {
                    // Variant A: 2 tilted mushrooms clustered at base (1 tall slender, 1 short plump) + mossy tufts
                    let capA = NSColor(srgbRed: 0.20, green: 0.88, blue: 0.84, alpha: 0.96)
                    let spotA = NSColor(srgbRed: 0.82, green: 1.0, blue: 0.98, alpha: 0.96)
                    drawSingleMushroom(ctx: ctx, baseX: 22, baseY: 5, mh: 26, cw: 14, tilt: -5.5, bend: -2.0, capNS: capA, spotNS: spotA)
                    drawSingleMushroom(ctx: ctx, baseX: 26, baseY: 5, mh: 14, cw: 15, tilt: 6.5, bend: 3.0, capNS: capA, spotNS: spotA)
                } else if v == 1 {
                    // Variant B: 3 tiered curved mushrooms (lavender-violet)
                    let capB = NSColor(srgbRed: 0.72, green: 0.56, blue: 0.98, alpha: 0.96)
                    let spotB = NSColor(srgbRed: 0.96, green: 0.90, blue: 1.0, alpha: 0.96)
                    drawSingleMushroom(ctx: ctx, baseX: 13, baseY: 5, mh: 17, cw: 12, tilt: -4.0, bend: -2.5, capNS: capB, spotNS: spotB)
                    drawSingleMushroom(ctx: ctx, baseX: 25, baseY: 5, mh: 28, cw: 16, tilt: 2.0, bend: 2.5, capNS: capB, spotNS: spotB)
                    drawSingleMushroom(ctx: ctx, baseX: 37, baseY: 5, mh: 11, cw: 9.5, tilt: 4.5, bend: 1.5, capNS: capB, spotNS: spotB)
                } else {
                    // Variant C: 1 wide curved giant mushroom + 2 tiny baby mushrooms with moss floor reflection
                    let capC = NSColor(srgbRed: 0.24, green: 0.92, blue: 0.76, alpha: 0.96)
                    let spotC = NSColor(srgbRed: 0.86, green: 1.0, blue: 0.94, alpha: 0.96)
                    if let floorGlow = CGGradient(
                        colorsSpace: nativeColorSpace,
                        colors: [capC.withAlphaComponent(0.35).cgColor, NSColor.clear.cgColor] as CFArray,
                        locations: [0.0, 1.0]
                    ) {
                        ctx.drawRadialGradient(floorGlow, startCenter: CGPoint(x: 26, y: 6), startRadius: 0, endCenter: CGPoint(x: 26, y: 6), endRadius: 20, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                    }
                    drawSingleMushroom(ctx: ctx, baseX: 22, baseY: 5, mh: 24, cw: 23, tilt: -3.5, bend: -2.0, capNS: capC, spotNS: spotC)
                    drawSingleMushroom(ctx: ctx, baseX: 34, baseY: 5, mh: 11, cw: 9, tilt: 3.0, bend: 1.2, capNS: capC, spotNS: spotC)
                    drawSingleMushroom(ctx: ctx, baseX: 40, baseY: 5, mh: 8, cw: 7, tilt: 4.0, bend: 1.0, capNS: capC, spotNS: spotC)
                }

                // Tiny moss blades at mushroom base
                ctx.setStrokeColor(mossTuft)
                ctx.setLineWidth(1.1)
                ctx.setLineCap(.round)
                for gx in [16.0 as CGFloat, 23.0, 31.0, 36.0] {
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: gx, y: 4.5))
                    ctx.addQuadCurve(to: CGPoint(x: gx + (gx < 26 ? -3.0 : 3.0), y: 9.5), control: CGPoint(x: gx, y: 7.5))
                    ctx.strokePath()
                }

                if let img = ctx.makeImage() { cachedMushroomImages.append(img) }
            }
        }
        guard !cachedMushroomImages.isEmpty else { return nil }
        return cachedMushroomImages[abs(variant) % cachedMushroomImages.count]
    }

    static func cachedReflectionSprite() -> CGImage? {
        if let img = cachedReflectionCGImage { return img }
        let w = 48, h = 6
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let oval = CGRect(x: 2, y: 1.2, width: 44, height: 3.6)
        ctx.saveGState()
        ctx.addEllipse(in: oval)
        ctx.clip()
        if let grad = CGGradient(
            colorsSpace: nativeColorSpace,
            colors: [
                NSColor.clear.cgColor,
                NSColor(hex: "#93C5FD").withAlphaComponent(0.70).cgColor,
                NSColor(hex: "#A5F3FC").withAlphaComponent(0.95).cgColor,
                NSColor(hex: "#93C5FD").withAlphaComponent(0.70).cgColor,
                NSColor.clear.cgColor
            ] as CFArray,
            locations: [0.0, 0.25, 0.50, 0.75, 1.0]
        ) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 2, y: 3), end: CGPoint(x: 46, y: 3), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()
        cachedReflectionCGImage = ctx.makeImage()
        return cachedReflectionCGImage
    }

    static func cachedSporeSprite(variant: Int, frame: Int, colorHex: String) -> CGImage? {
        if colorHex != cachedSporeColorKey {
            cachedSporeFrames.removeAll()
            cachedSporeColorKey = colorHex
        }
        if cachedSporeFrames.isEmpty {
            let w = 36, h = 50
            let scale: CGFloat = 2.0
            let cBase = cachedColor(colorHex)
            let cAlt = cBase.shiftedHue(byDegrees: 24.0)
            let palettes = [cBase, cAlt]

            for pal in palettes {
                var frames: [CGImage] = []
                let rimColor = pal.lighter(by: 0.42).withAlphaComponent(0.90).cgColor
                let coreColor = pal.lighter(by: 0.72).cgColor
                let auraColor = pal.withAlphaComponent(0.42).cgColor

                for f in 0..<8 {
                    guard let ctx = CGContext(
                        data: nil, width: w * Int(scale), height: h * Int(scale),
                        bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                    ) else { continue }
                    ctx.scaleBy(x: scale, y: scale)
                    let t = CGFloat(f) / 8.0 * CGFloat.pi * 2.0
                    let cx: CGFloat = 18.0
                    let headY: CGFloat = 34.0 + sin(t) * 1.2

                    // 3 gentle dangling silk threads
                    for i in 0..<3 {
                        let off = CGFloat(i - 1) * 3.5
                        let len: CGFloat = (i == 1 ? 26.0 : 20.0)
                        let w1 = sin(t + CGFloat(i)) * 3.8
                        let w2 = cos(t + CGFloat(i) * 1.2) * 4.2
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: cx + off * 0.4, y: headY - 3.0))
                        ctx.addCurve(
                            to: CGPoint(x: cx + off + w2 * 0.6, y: headY - len),
                            control1: CGPoint(x: cx + off + w1, y: headY - len * 0.4),
                            control2: CGPoint(x: cx + off - w2, y: headY - len * 0.75)
                        )
                        ctx.setStrokeColor(rimColor)
                        ctx.setLineWidth(0.9)
                        ctx.setLineCap(.round)
                        ctx.strokePath()
                    }

                    // Dandelion / Lantern spore radial halo
                    if let grad = CGGradient(
                        colorsSpace: nativeColorSpace,
                        colors: [coreColor, auraColor, NSColor.clear.cgColor] as CFArray,
                        locations: [0.0, 0.42, 1.0]
                    ) {
                        ctx.drawRadialGradient(grad, startCenter: CGPoint(x: cx, y: headY), startRadius: 0, endCenter: CGPoint(x: cx, y: headY), endRadius: 14.5, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                    }

                    // Delicate radiating spore crown filaments
                    ctx.setStrokeColor(rimColor)
                    ctx.setLineWidth(0.85)
                    for k in 0..<10 {
                        let ang = CGFloat(k) * (.pi * 2.0 / 10.0) + sin(t) * 0.08
                        let rIn: CGFloat = 3.0
                        let rOut: CGFloat = (k % 2 == 0) ? 10.5 : 8.5
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: cx + cos(ang) * rIn, y: headY + sin(ang) * rIn))
                        ctx.addLine(to: CGPoint(x: cx + cos(ang) * rOut, y: headY + sin(ang) * rOut))
                        ctx.strokePath()
                        ctx.setFillColor(coreColor)
                        ctx.fillEllipse(in: CGRect(x: cx + cos(ang) * rOut - 0.8, y: headY + sin(ang) * rOut - 0.8, width: 1.6, height: 1.6))
                    }

                    // Glowing white-tinted spore seed core
                    ctx.setFillColor(NSColor.white.cgColor)
                    ctx.fillEllipse(in: CGRect(x: cx - 2.6, y: headY - 2.6, width: 5.2, height: 5.2))

                    if let img = ctx.makeImage() { frames.append(img) }
                }
                cachedSporeFrames.append(frames)
            }
        }
        guard !cachedSporeFrames.isEmpty else { return nil }
        let frames = cachedSporeFrames[abs(variant) % cachedSporeFrames.count]
        guard !frames.isEmpty else { return nil }
        return frames[abs(frame) % frames.count]
    }

    static func cachedHedgehogSprite(frame: Int, colorHex: String) -> CGImage? {
        if colorHex != cachedHedgehogColorKey {
            cachedHedgehogFrames.removeAll()
            cachedHedgehogColorKey = colorHex
        }
        if cachedHedgehogFrames.isEmpty {
            let w = 44, h = 32
            let scale: CGFloat = 2.0
            let quillNS = cachedColor(colorHex)
            let quillDark = quillNS.darker(by: 0.45).cgColor
            let quillMid = quillNS.darker(by: 0.15).cgColor
            let quillTip = quillNS.lighter(by: 0.35).cgColor
            let faceCream = NSColor(srgbRed: 0.96, green: 0.88, blue: 0.74, alpha: 1.0).cgColor
            let pawColor = NSColor(srgbRed: 0.36, green: 0.24, blue: 0.16, alpha: 1.0).cgColor

            for f in 0..<6 {
                guard let ctx = CGContext(
                    data: nil, width: w * Int(scale), height: h * Int(scale),
                    bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                ) else { continue }
                ctx.scaleBy(x: scale, y: scale)
                let cx: CGFloat = 22.0
                let baseY: CGFloat = 5.0

                // Soft shadow
                ctx.setFillColor(shadowCGColor)
                ctx.fillEllipse(in: CGRect(x: cx - 15, y: baseY - 2.5, width: 30, height: 5.5))

                if f == 5 {
                    // Curled defensive ball
                    ctx.setFillColor(quillMid)
                    ctx.fillEllipse(in: CGRect(x: cx - 12, y: baseY, width: 24, height: 20))
                    ctx.setStrokeColor(quillDark)
                    ctx.setLineWidth(1.2)
                    for i in 0..<11 {
                        let ang = CGFloat(i) * (.pi / 10.0)
                        let px = cx - cos(ang) * 11.5
                        let py = baseY + 10.0 + sin(ang) * 9.5
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: px, y: py))
                        ctx.addLine(to: CGPoint(x: px - cos(ang) * 3.8, y: py + sin(ang) * 3.8))
                        ctx.strokePath()
                    }
                    ctx.setFillColor(faceCream)
                    ctx.fillEllipse(in: CGRect(x: cx + 2, y: baseY + 2.5, width: 6.5, height: 5.0))
                } else {
                    let isPause = (f == 4)
                    let bob: CGFloat = isPause ? 0.5 : sin(CGFloat(f) * .pi * 0.5) * 0.8

                    // 4 cute short waddling legs
                    ctx.setFillColor(pawColor)
                    for i in 0..<4 {
                        let phase = CGFloat(f) * .pi * 0.5 + CGFloat(i) * 1.6
                        let stride = isPause ? 0 : sin(phase) * 2.2
                        let lx = cx - 9.0 + CGFloat(i) * 5.8 + stride
                        let ly = baseY + (isPause ? 0 : max(0, cos(phase)) * 1.4)
                        ctx.fillEllipse(in: CGRect(x: lx - 2.0, y: ly, width: 4.0, height: 4.6))
                    }

                    // Warm cream face & belly extending toward +X
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: cx - 6, y: baseY + 3.5 + bob))
                    ctx.addCurve(
                        to: CGPoint(x: cx + 15.5, y: baseY + 6.5 + bob + (isPause ? 1.8 : 0)),
                        control1: CGPoint(x: cx + 4, y: baseY + 2.2 + bob),
                        control2: CGPoint(x: cx + 13, y: baseY + 3.5 + bob)
                    )
                    ctx.addCurve(
                        to: CGPoint(x: cx + 4, y: baseY + 15.0 + bob),
                        control1: CGPoint(x: cx + 14.5, y: baseY + 12.5 + bob),
                        control2: CGPoint(x: cx + 9, y: baseY + 15.5 + bob)
                    )
                    ctx.closePath()
                    ctx.setFillColor(faceCream)
                    ctx.setStrokeColor(quillDark)
                    ctx.setLineWidth(0.85)
                    ctx.drawPath(using: .fillStroke)

                    // Rounded spiky quill dome on back (-X to top)
                    let qPath = CGMutablePath()
                    qPath.move(to: CGPoint(x: cx - 14.5, y: baseY + 5.0 + bob))
                    let spikes = 9
                    for s in 0...spikes {
                        let t = CGFloat(s) / CGFloat(spikes)
                        let ang = CGFloat.pi * (0.98 - t * 0.78)
                        let baseR: CGFloat = 12.5
                        let rx = cx - 2.5 + cos(ang) * baseR
                        let ry = baseY + 7.5 + bob + sin(ang) * baseR * 0.92
                        let tipX = cx - 2.5 + cos(ang) * (baseR + 3.4)
                        let tipY = baseY + 7.5 + bob + sin(ang) * (baseR + 3.4) * 0.92
                        if s == 0 {
                            qPath.addLine(to: CGPoint(x: tipX, y: tipY))
                        } else {
                            qPath.addLine(to: CGPoint(x: rx, y: ry))
                            qPath.addLine(to: CGPoint(x: tipX, y: tipY))
                        }
                    }
                    qPath.addQuadCurve(
                        to: CGPoint(x: cx - 14.5, y: baseY + 5.0 + bob),
                        control: CGPoint(x: cx - 2.0, y: baseY + 4.5 + bob)
                    )
                    qPath.closeSubpath()

                    ctx.saveGState()
                    ctx.addPath(qPath)
                    ctx.clip()
                    if let grad = CGGradient(colorsSpace: nativeColorSpace, colors: [quillDark, quillMid, quillTip] as CFArray, locations: [0.0, 0.55, 1.0]) {
                        ctx.drawLinearGradient(grad, start: CGPoint(x: cx - 15, y: baseY + 5), end: CGPoint(x: cx + 6, y: baseY + 22), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                    }
                    ctx.restoreGState()

                    ctx.addPath(qPath)
                    ctx.setStrokeColor(quillDark)
                    ctx.setLineWidth(0.85)
                    ctx.strokePath()

                    // Cute round ear, dark nose & bright eye
                    ctx.setFillColor(faceCream)
                    ctx.fillEllipse(in: CGRect(x: cx + 4.0, y: baseY + 12.2 + bob, width: 3.4, height: 3.8))
                    ctx.setFillColor(eyePupilColor)
                    ctx.fillEllipse(in: CGRect(x: cx + 14.2, y: baseY + 5.8 + bob + (isPause ? 1.8 : 0), width: 2.6, height: 2.4))
                    drawEye(ctx: ctx, x: cx + 9.2, y: baseY + 9.8 + bob, radius: 1.75, sleeping: false)
                }

                if let img = ctx.makeImage() { cachedHedgehogFrames.append(img) }
            }
        }
        guard !cachedHedgehogFrames.isEmpty else { return nil }
        return cachedHedgehogFrames[abs(frame) % cachedHedgehogFrames.count]
    }

    static func cachedOwlSprite(frame: Int, colorHex: String) -> CGImage? {
        if colorHex != cachedOwlColorKey {
            cachedOwlFrames.removeAll()
            cachedOwlColorKey = colorHex
        }
        if cachedOwlFrames.isEmpty {
            let w = 52, h = 56
            let scale: CGFloat = 2.0
            let tintNS = cachedColor(colorHex)
            let featherDark = NSColor(srgbRed: 0.22, green: 0.20, blue: 0.30, alpha: 0.98).blended(with: tintNS, fraction: 0.16).cgColor
            let featherMid = NSColor(srgbRed: 0.38, green: 0.35, blue: 0.48, alpha: 0.98).blended(with: tintNS, fraction: 0.24).cgColor
            let bellyLight = NSColor(srgbRed: 0.86, green: 0.84, blue: 0.92, alpha: 0.96).blended(with: tintNS, fraction: 0.22).cgColor
            let amberEye = NSColor(srgbRed: 0.99, green: 0.78, blue: 0.20, alpha: 1.0).cgColor
            let beakGold = NSColor(srgbRed: 0.96, green: 0.66, blue: 0.18, alpha: 1.0).cgColor
            let rockColor = NSColor(srgbRed: 0.18, green: 0.26, blue: 0.24, alpha: 0.96).cgColor
            let mossColor = NSColor(srgbRed: 0.12, green: 0.56, blue: 0.42, alpha: 0.92).cgColor

            for f in 0..<6 {
                guard let ctx = CGContext(
                    data: nil, width: w * Int(scale), height: h * Int(scale),
                    bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                ) else { continue }
                ctx.scaleBy(x: scale, y: scale)
                let cx: CGFloat = 26.0
                let baseY: CGFloat = 11.0
                let headTilt: CGFloat = (f == 2 ? 0.14 : (f == 3 ? -0.14 : 0.0))
                let wingSpread: CGFloat = (f == 4 ? 3.2 : (f == 5 ? 1.8 : 0.0))
                let blinking = (f == 1)

                // Mossy rock / gnarled wood perch right under owl claws
                ctx.setFillColor(shadowCGColor)
                ctx.fillEllipse(in: CGRect(x: cx - 21, y: baseY - 7, width: 42, height: 9))
                ctx.beginPath()
                ctx.move(to: CGPoint(x: cx - 19, y: baseY - 2))
                ctx.addCurve(to: CGPoint(x: cx + 19, y: baseY - 2), control1: CGPoint(x: cx - 15, y: baseY + 8.5), control2: CGPoint(x: cx + 15, y: baseY + 8.5))
                ctx.closePath()
                ctx.setFillColor(rockColor)
                ctx.setStrokeColor(NSColor(srgbRed: 0.10, green: 0.16, blue: 0.16, alpha: 0.85).cgColor)
                ctx.setLineWidth(0.9)
                ctx.drawPath(using: .fillStroke)

                // Lush green moss cap & tufts on rock perch
                ctx.beginPath()
                ctx.move(to: CGPoint(x: cx - 14, y: baseY + 3.2))
                ctx.addQuadCurve(to: CGPoint(x: cx + 14, y: baseY + 3.2), control: CGPoint(x: cx, y: baseY + 7.4))
                ctx.setStrokeColor(mossColor)
                ctx.setLineWidth(2.6)
                ctx.setLineCap(.round)
                ctx.strokePath()
                for mx in [-11.0 as CGFloat, -3.0, 5.0, 11.0] {
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: cx + mx, y: baseY + 4.0))
                    ctx.addLine(to: CGPoint(x: cx + mx + (mx < 0 ? -1.5 : 1.5), y: baseY + 7.2))
                    ctx.setStrokeColor(NSColor(srgbRed: 0.20, green: 0.78, blue: 0.56, alpha: 0.88).cgColor)
                    ctx.setLineWidth(1.1)
                    ctx.strokePath()
                }

                // Folded / Ruffled side wings
                for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: cx + side * 9, y: baseY + 25))
                    ctx.addCurve(
                        to: CGPoint(x: cx + side * (11 + wingSpread), y: baseY + 8),
                        control1: CGPoint(x: cx + side * (17 + wingSpread * 1.4), y: baseY + 22),
                        control2: CGPoint(x: cx + side * (17 + wingSpread * 1.4), y: baseY + 12)
                    )
                    ctx.closePath()
                    ctx.setFillColor(featherDark)
                    ctx.fillPath()
                }

                // Plump owl torso
                let bodyRect = CGRect(x: cx - 12.5, y: baseY + 4, width: 25, height: 24)
                ctx.setFillColor(featherMid)
                ctx.fillEllipse(in: bodyRect)

                // Soft multi-layered scalloped chest feathers
                ctx.setFillColor(bellyLight)
                ctx.fillEllipse(in: CGRect(x: cx - 8.5, y: baseY + 5.5, width: 17, height: 15.5))
                ctx.setStrokeColor(featherMid)
                ctx.setLineWidth(0.75)
                for row in 0..<3 {
                    let cols = row == 1 ? [-1, 0, 1] : [-1, 1]
                    let xShift: CGFloat = row == 1 ? 0 : 0.8
                    for col in cols {
                        let sx = cx + CGFloat(col) * (3.6 + xShift)
                        let sy = baseY + 9.2 + CGFloat(row) * 3.6
                        ctx.beginPath()
                        ctx.addArc(center: CGPoint(x: sx, y: sy), radius: 2.1, startAngle: .pi, endAngle: .pi * 2.0, clockwise: false)
                        ctx.strokePath()
                    }
                }

                // Tiny golden claws gripping perch
                ctx.setStrokeColor(beakGold)
                ctx.setLineWidth(1.5)
                for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                    let fx = cx + side * 5.0
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: fx - 1.5, y: baseY + 4.5))
                    ctx.addLine(to: CGPoint(x: fx - 2.0, y: baseY + 2.2))
                    ctx.move(to: CGPoint(x: fx + 1.5, y: baseY + 4.5))
                    ctx.addLine(to: CGPoint(x: fx + 2.0, y: baseY + 2.2))
                    ctx.strokePath()
                }

                // Head (rotatable for tilt frames 2 & 3)
                ctx.saveGState()
                let headCenter = CGPoint(x: cx, y: baseY + 31.0)
                ctx.translateBy(x: headCenter.x, y: headCenter.y)
                ctx.rotate(by: headTilt)

                // Expressive feathered ear tufts (tufted ears)
                for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: side * 7.2, y: 6.8))
                    ctx.addQuadCurve(to: CGPoint(x: side * 14.5, y: 15.8), control: CGPoint(x: side * 13.5, y: 10.5))
                    ctx.addQuadCurve(to: CGPoint(x: side * 3.2, y: 10.0), control: CGPoint(x: side * 7.8, y: 13.2))
                    ctx.closePath()
                    ctx.setFillColor(featherDark)
                    ctx.setStrokeColor(bellyLight)
                    ctx.setLineWidth(0.55)
                    ctx.drawPath(using: .fillStroke)
                }

                // Rounded head dome
                ctx.setFillColor(featherMid)
                ctx.fillEllipse(in: CGRect(x: -12.5, y: -9.5, width: 25, height: 21))

                // Facial discs
                for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                    ctx.setFillColor(bellyLight)
                    ctx.fillEllipse(in: CGRect(x: side * 5.2 - 5.2, y: -4.2, width: 10.4, height: 10.4))
                }

                // Big luminous amber eyes (or sleepy blink)
                for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                    let ex = side * 5.2
                    let ey: CGFloat = 1.0
                    if blinking {
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: ex - 3.2, y: ey))
                        ctx.addQuadCurve(to: CGPoint(x: ex + 3.2, y: ey), control: CGPoint(x: ex, y: ey - 2.4))
                        ctx.setStrokeColor(eyePupilColor)
                        ctx.setLineWidth(1.3)
                        ctx.setLineCap(.round)
                        ctx.strokePath()
                    } else {
                        let er: CGFloat = (f == 5 ? 4.0 : 3.6)
                        ctx.setFillColor(amberEye)
                        ctx.fillEllipse(in: CGRect(x: ex - er, y: ey - er, width: er * 2, height: er * 2))
                        ctx.setFillColor(eyePupilColor)
                        ctx.fillEllipse(in: CGRect(x: ex - er * 0.55, y: ey - er * 0.55, width: er * 1.1, height: er * 1.1))
                        ctx.setFillColor(eyeHighlightColor)
                        ctx.fillEllipse(in: CGRect(x: ex - 1.5, y: ey + 0.8, width: 1.5, height: 1.5))
                    }
                }

                // Tiny crisp golden beak
                ctx.beginPath()
                ctx.move(to: CGPoint(x: -2.0, y: -0.5))
                ctx.addLine(to: CGPoint(x: 2.0, y: -0.5))
                ctx.addLine(to: CGPoint(x: 0.0, y: -4.2))
                ctx.closePath()
                ctx.setFillColor(beakGold)
                ctx.fillPath()

                ctx.restoreGState()

                if let img = ctx.makeImage() { cachedOwlFrames.append(img) }
            }
        }
        guard !cachedOwlFrames.isEmpty else { return nil }
        return cachedOwlFrames[abs(frame) % cachedOwlFrames.count]
    }

    static func cachedShootingStarSprite(colorHex: String) -> CGImage? {
        if colorHex != cachedStarColorKey {
            cachedStarCGImage = nil
            cachedStarColorKey = colorHex
        }
        if let img = cachedStarCGImage { return img }
        let w = 80, h = 16
        let scale: CGFloat = 2.0
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)

        let baseNS = cachedColor(colorHex)
        let cy: CGFloat = 8.0
        let headX: CGFloat = 71.0

        // Tapering luminous meteor tail along -X -> headX
        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: 2.0, y: cy))
        tailPath.addLine(to: CGPoint(x: headX, y: cy + 2.4))
        tailPath.addLine(to: CGPoint(x: headX, y: cy - 2.4))
        tailPath.closeSubpath()

        ctx.saveGState()
        ctx.addPath(tailPath)
        ctx.clip()
        let tailColors = [
            NSColor.clear.cgColor,
            baseNS.withAlphaComponent(0.35).cgColor,
            baseNS.lighter(by: 0.5).withAlphaComponent(0.88).cgColor,
            NSColor.white.cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: nativeColorSpace, colors: tailColors, locations: [0.0, 0.45, 0.85, 1.0]) {
            ctx.drawLinearGradient(grad, start: CGPoint(x: 2, y: cy), end: CGPoint(x: headX, y: cy), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        // Star head halo
        let haloColors = [
            NSColor.white.cgColor,
            baseNS.withAlphaComponent(0.62).cgColor,
            NSColor.clear.cgColor
        ] as CFArray
        if let hGrad = CGGradient(colorsSpace: nativeColorSpace, colors: haloColors, locations: [0.0, 0.40, 1.0]) {
            ctx.drawRadialGradient(hGrad, startCenter: CGPoint(x: headX, y: cy), startRadius: 0, endCenter: CGPoint(x: headX, y: cy), endRadius: 7.5, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }

        // Crisp 4-point star head
        ctx.beginPath()
        ctx.move(to: CGPoint(x: headX, y: cy + 6.2))
        ctx.addQuadCurve(to: CGPoint(x: headX + 6.2, y: cy), control: CGPoint(x: headX + 1.0, y: cy + 1.0))
        ctx.addQuadCurve(to: CGPoint(x: headX, y: cy - 6.2), control: CGPoint(x: headX + 1.0, y: cy - 1.0))
        ctx.addQuadCurve(to: CGPoint(x: headX - 6.2, y: cy), control: CGPoint(x: headX - 1.0, y: cy - 1.0))
        ctx.addQuadCurve(to: CGPoint(x: headX, y: cy + 6.2), control: CGPoint(x: headX - 1.0, y: cy + 1.0))
        ctx.closePath()
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillPath()

        cachedStarCGImage = ctx.makeImage()
        return cachedStarCGImage
    }

    // MARK: - 6 Main Forest Creature Vector Drawings
    private static func drawEye(ctx: CGContext, x: CGFloat, y: CGFloat, radius: CGFloat, sleeping: Bool) {
        if sleeping {
            ctx.beginPath()
            ctx.move(to: CGPoint(x: x - radius * 0.9, y: y + 0.2))
            ctx.addQuadCurve(to: CGPoint(x: x + radius * 0.9, y: y + 0.2), control: CGPoint(x: x, y: y - radius * 0.85))
            ctx.setStrokeColor(eyePupilColor)
            ctx.setLineWidth(1.0)
            ctx.setLineCap(.round)
            ctx.strokePath()
            return
        }
        ctx.setFillColor(eyeScleraColor)
        ctx.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
        ctx.setFillColor(eyePupilColor)
        ctx.fillEllipse(in: CGRect(x: x - radius * 0.55, y: y - radius * 0.55, width: radius * 1.1, height: radius * 1.1))
        ctx.setFillColor(eyeHighlightColor)
        ctx.fillEllipse(in: CGRect(x: x + radius * 0.1, y: y + radius * 0.15, width: max(0.55, radius * 0.28), height: max(0.55, radius * 0.28)))
    }

    private static func drawFirefly(ctx: CGContext, colorHex: String, palette: VectorPalette, phase: CGFloat, amp: CGFloat, sleeping: Bool) {
        let glowPulse: CGFloat = sleeping ? 0.35 : (0.55 + 0.45 * sin(phase))
        let wingLift = sin(phase * 3.0) * 3.2 * amp
        let baseNS = cachedColor(colorHex)

        // Pulsing lantern abdomen radial glow (-X end)
        let glowCenter = CGPoint(x: -5.5, y: -0.4)
        let haloR = 5.5 + glowPulse * 4.5
        let glowColors = [
            NSColor.white.withAlphaComponent(0.95 * glowPulse + 0.1).cgColor,
            baseNS.withAlphaComponent(0.85 * glowPulse + 0.1).cgColor,
            baseNS.withAlphaComponent(0.0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: nativeColorSpace, colors: glowColors, locations: [0.0, 0.42, 1.0]) {
            ctx.drawRadialGradient(grad, startCenter: glowCenter, startRadius: 0, endCenter: glowCenter, endRadius: haloR, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }

        // Translucent fluttering wings
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 1.5, y: 1.2))
        ctx.addCurve(to: CGPoint(x: -9.5, y: 5.5 + wingLift), control1: CGPoint(x: -2.0, y: 8.5 + wingLift), control2: CGPoint(x: -8.0, y: 9.0 + wingLift))
        ctx.addQuadCurve(to: CGPoint(x: 1.5, y: 1.2), control: CGPoint(x: -5.0, y: 2.0))
        ctx.closePath()
        ctx.setFillColor(NSColor(srgbRed: 0.85, green: 0.96, blue: 1.0, alpha: 0.46).cgColor)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.55).cgColor)
        ctx.setLineWidth(0.5)
        ctx.drawPath(using: .fillStroke)

        // Slender dark thorax & head
        ctx.setFillColor(NSColor(srgbRed: 0.16, green: 0.14, blue: 0.18, alpha: 0.95).cgColor)
        ctx.fillEllipse(in: CGRect(x: -2.5, y: -1.8, width: 8.5, height: 3.8))
        ctx.fillEllipse(in: CGRect(x: 4.5, y: -1.4, width: 3.5, height: 3.2))

        // Tiny antennae
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 7.4, y: 1.2))
        ctx.addQuadCurve(to: CGPoint(x: 10.5, y: 3.6), control: CGPoint(x: 8.8, y: 3.2))
        ctx.setStrokeColor(NSColor(srgbRed: 0.25, green: 0.24, blue: 0.28, alpha: 0.85).cgColor)
        ctx.setLineWidth(0.55)
        ctx.strokePath()

        // Glowing abdomen lantern bulb
        ctx.setFillColor(baseNS.lighter(by: 0.35 * glowPulse).cgColor)
        ctx.fillEllipse(in: CGRect(x: -9.5, y: -2.4, width: 7.5, height: 4.2))
        drawEye(ctx: ctx, x: 6.4, y: 0.4, radius: 1.0, sleeping: sleeping)
    }

    private static func drawLunaMoth(ctx: CGContext, palette: VectorPalette, phase: CGFloat, amp: CGFloat, sleeping: Bool) {
        let flap = sin(phase) * 5.2 * amp
        let flapB = cos(phase) * 2.8 * amp

        // Subtle soft aura behind moth
        ctx.setFillColor(shadowCGColor)
        ctx.fillEllipse(in: CGRect(x: -10, y: -8, width: 20, height: 14))

        // Back/Lower Hindwing with graceful long swallowtail
        let backWing = CGMutablePath()
        backWing.move(to: CGPoint(x: 1.0, y: -0.5))
        backWing.addCurve(to: CGPoint(x: -14.0, y: -10.5 - flapB * 0.4), control1: CGPoint(x: -4.0, y: -8.5 - flapB * 0.3), control2: CGPoint(x: -10.0, y: -10.0))
        backWing.addCurve(to: CGPoint(x: -20.5, y: -13.5 + flap * 0.25), control1: CGPoint(x: -17.5, y: -12.5), control2: CGPoint(x: -19.5, y: -14.5))
        backWing.addQuadCurve(to: CGPoint(x: -8.0, y: -2.0), control: CGPoint(x: -13.5, y: -6.5))
        backWing.closeSubpath()

        ctx.addPath(backWing)
        ctx.setFillColor(palette.dark)
        ctx.setStrokeColor(palette.light)
        ctx.setLineWidth(0.75)
        ctx.drawPath(using: .fillStroke)

        // Upper Sweeping Forewing + Trailing Tail
        let topWing = CGMutablePath()
        topWing.move(to: CGPoint(x: 4.5, y: 1.2))
        topWing.addCurve(
            to: CGPoint(x: -6.5, y: 11.5 + flap),
            control1: CGPoint(x: 6.0, y: 11.0 + flap),
            control2: CGPoint(x: -2.0, y: 14.5 + flap)
        )
        topWing.addCurve(
            to: CGPoint(x: -19.5, y: 2.0 + flap * 0.4),
            control1: CGPoint(x: -12.0, y: 9.0 + flap * 0.6),
            control2: CGPoint(x: -16.0, y: 5.5 + flap * 0.5)
        )
        topWing.addQuadCurve(to: CGPoint(x: -6.0, y: 0.2), control: CGPoint(x: -12.5, y: -1.5))
        topWing.closeSubpath()

        ctx.addPath(topWing)
        ctx.setFillColor(palette.wing)
        ctx.setStrokeColor(palette.light)
        ctx.setLineWidth(0.85)
        ctx.drawPath(using: .fillStroke)

        // Luminous moon eye-spot on upper wing
        let spotY = 5.5 + flap * 0.55
        ctx.setFillColor(palette.belly)
        ctx.fillEllipse(in: CGRect(x: -3.2, y: spotY - 1.5, width: 3.2, height: 2.6))
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.6)
        ctx.strokeEllipse(in: CGRect(x: -3.2, y: spotY - 1.5, width: 3.2, height: 2.6))

        // Cream fuzzy moth body & head
        ctx.setFillColor(palette.belly)
        ctx.fillEllipse(in: CGRect(x: -4.5, y: -2.2, width: 12.0, height: 4.6))
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.6)
        ctx.strokeEllipse(in: CGRect(x: -4.5, y: -2.2, width: 12.0, height: 4.6))

        // Feathered antennae
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 7.0, y: 1.5))
        ctx.addQuadCurve(to: CGPoint(x: 11.2, y: 5.2), control: CGPoint(x: 8.8, y: 4.5))
        ctx.setStrokeColor(palette.light)
        ctx.setLineWidth(0.95)
        ctx.strokePath()

        drawEye(ctx: ctx, x: 5.4, y: 0.6, radius: 1.3, sleeping: sleeping)
    }

    private static func drawForestWisp(ctx: CGContext, colorHex: String, palette: VectorPalette, phase: CGFloat, amp: CGFloat, sleeping: Bool) {
        let baseNS = cachedColor(colorHex)
        let coreCenter = CGPoint(x: 5.5, y: 0.0)
        let pulse: CGFloat = sleeping ? 0.65 : (0.88 + 0.14 * sin(phase))

        // 1. Ethereal translucent mist/smoke trail tapering gently behind (-X) via gradient fade
        let wave1 = sin(phase) * 3.2 * amp
        let wave2 = cos(phase * 0.9) * 3.8 * amp
        let mistPath = CGMutablePath()
        mistPath.move(to: CGPoint(x: 6.0, y: 4.8))
        mistPath.addCurve(
            to: CGPoint(x: -25.0, y: wave2 * 0.6),
            control1: CGPoint(x: -4.0, y: 5.6 + wave1),
            control2: CGPoint(x: -16.0, y: 2.0 - wave2 * 0.5)
        )
        mistPath.addCurve(
            to: CGPoint(x: 6.0, y: -4.8),
            control1: CGPoint(x: -16.0, y: -2.0 - wave2 * 0.5),
            control2: CGPoint(x: -4.0, y: -5.6 + wave1)
        )
        mistPath.closeSubpath()

        ctx.saveGState()
        ctx.addPath(mistPath)
        ctx.clip()
        let mistColors = [
            NSColor.clear.cgColor,
            baseNS.withAlphaComponent(0.18).cgColor,
            baseNS.lighter(by: 0.25).withAlphaComponent(0.52).cgColor
        ] as CFArray
        if let mistGrad = CGGradient(colorsSpace: nativeColorSpace, colors: mistColors, locations: [0.0, 0.45, 1.0]) {
            ctx.drawLinearGradient(mistGrad, start: CGPoint(x: -25, y: 0), end: CGPoint(x: 7, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        // 2. Multi-layered soft radial aura around celestial core
        let auraColors = [
            NSColor.white.withAlphaComponent(0.95).cgColor,
            baseNS.lighter(by: 0.45).withAlphaComponent(0.68).cgColor,
            baseNS.withAlphaComponent(0.24).cgColor,
            baseNS.withAlphaComponent(0.0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: nativeColorSpace, colors: auraColors, locations: [0.0, 0.28, 0.62, 1.0]) {
            ctx.drawRadialGradient(grad, startCenter: coreCenter, startRadius: 0, endCenter: coreCenter, endRadius: 12.0 * pulse, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }

        // 3. Soft 4-point diamond spirit star core (pure luminous white)
        let rOut: CGFloat = 7.4 * pulse
        let rCtrl: CGFloat = 1.5 * pulse
        ctx.beginPath()
        ctx.move(to: CGPoint(x: coreCenter.x, y: coreCenter.y + rOut))
        ctx.addQuadCurve(to: CGPoint(x: coreCenter.x + rOut * 1.12, y: coreCenter.y), control: CGPoint(x: coreCenter.x + rCtrl, y: coreCenter.y + rCtrl))
        ctx.addQuadCurve(to: CGPoint(x: coreCenter.x, y: coreCenter.y - rOut), control: CGPoint(x: coreCenter.x + rCtrl, y: coreCenter.y - rCtrl))
        ctx.addQuadCurve(to: CGPoint(x: coreCenter.x - rOut * 1.12, y: coreCenter.y), control: CGPoint(x: coreCenter.x - rCtrl, y: coreCenter.y - rCtrl))
        ctx.addQuadCurve(to: CGPoint(x: coreCenter.x, y: coreCenter.y + rOut), control: CGPoint(x: coreCenter.x - rCtrl, y: coreCenter.y + rCtrl))
        ctx.closePath()
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillPath()

        // 4. 3-4 tiny luminous dust motes orbiting gently around core
        for k in 0..<4 {
            let ang = phase * (k % 2 == 0 ? 1.0 : -0.8) + CGFloat(k) * (.pi * 0.52)
            let rad: CGFloat = (k % 2 == 0) ? 9.5 : 12.2
            let mx = coreCenter.x + cos(ang) * rad - (k == 2 ? 4.0 : 0)
            let my = coreCenter.y + sin(ang) * (rad * 0.85)
            let mr: CGFloat = (k % 2 == 0) ? 1.15 : 0.85
            ctx.setFillColor(k == 0 ? NSColor.white.withAlphaComponent(0.92).cgColor : palette.belly)
            ctx.fillEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2))
        }
    }

    private static func drawNightButterfly(ctx: CGContext, palette: VectorPalette, phase: CGFloat, amp: CGFloat, sleeping: Bool) {
        let flap = sin(phase) * 4.8 * amp

        // Back rounded wing
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0.5, y: -0.5))
        ctx.addCurve(to: CGPoint(x: -12.5, y: -6.5 - flap * 0.25), control1: CGPoint(x: -3.0, y: -9.5), control2: CGPoint(x: -11.0, y: -10.5))
        ctx.addQuadCurve(to: CGPoint(x: -4.0, y: 0.0), control: CGPoint(x: -12.0, y: -1.5))
        ctx.closePath()
        ctx.setFillColor(palette.dark)
        ctx.setStrokeColor(palette.light)
        ctx.setLineWidth(0.75)
        ctx.drawPath(using: .fillStroke)

        // Foreground rounded wing with luminous rim
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 3.5, y: 1.0))
        ctx.addCurve(to: CGPoint(x: -13.5, y: 5.0 + flap * 0.7), control1: CGPoint(x: 4.5, y: 11.5 + flap), control2: CGPoint(x: -7.5, y: 12.8 + flap))
        ctx.addQuadCurve(to: CGPoint(x: -4.5, y: 0.0), control: CGPoint(x: -12.5, y: 0.5 + flap * 0.2))
        ctx.closePath()
        ctx.setFillColor(palette.base)
        ctx.setStrokeColor(palette.belly)
        ctx.setLineWidth(0.95)
        ctx.drawPath(using: .fillStroke)

        // Bright spots near wing margin
        ctx.setFillColor(palette.belly)
        ctx.fillEllipse(in: CGRect(x: -7.5, y: 4.0 + flap * 0.55, width: 2.2, height: 2.0))
        ctx.fillEllipse(in: CGRect(x: -3.0, y: 5.5 + flap * 0.65, width: 1.8, height: 1.6))

        // Slender dark body + antennae
        ctx.setFillColor(palette.outline)
        ctx.fillEllipse(in: CGRect(x: -4.5, y: -1.8, width: 11.0, height: 3.6))
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 6.2, y: 1.0))
        ctx.addQuadCurve(to: CGPoint(x: 9.8, y: 4.2), control: CGPoint(x: 7.8, y: 3.8))
        ctx.setStrokeColor(palette.light)
        ctx.setLineWidth(0.7)
        ctx.strokePath()

        drawEye(ctx: ctx, x: 4.8, y: 0.5, radius: 1.2, sleeping: sleeping)
    }

    private static func drawDragonfly(ctx: CGContext, palette: VectorPalette, phase: CGFloat, amp: CGFloat, sleeping: Bool) {
        let wingOsc = sin(phase * 2.0) * 3.8 * amp
        let wingOsc2 = cos(phase * 2.0) * 3.2 * amp

        // 2 pairs of crisp translucent fluttering wings
        for (xOff, lift) in [(1.5 as CGFloat, wingOsc), (-1.5 as CGFloat, wingOsc2)] {
            ctx.beginPath()
            ctx.move(to: CGPoint(x: xOff, y: 1.2))
            ctx.addCurve(to: CGPoint(x: xOff - 10.5, y: 8.5 + lift), control1: CGPoint(x: xOff - 1.5, y: 9.8 + lift), control2: CGPoint(x: xOff - 8.5, y: 11.2 + lift))
            ctx.addQuadCurve(to: CGPoint(x: xOff, y: 1.2), control: CGPoint(x: xOff - 4.5, y: 3.0))
            ctx.closePath()
            ctx.setFillColor(NSColor(srgbRed: 0.80, green: 0.99, blue: 0.94, alpha: 0.52).cgColor)
            ctx.setStrokeColor(palette.light)
            ctx.setLineWidth(0.6)
            ctx.drawPath(using: .fillStroke)
        }

        // Long segmented glowing emerald tail extending to -X
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0.0, y: 0.0))
        ctx.addLine(to: CGPoint(x: -18.5, y: 0.2))
        ctx.setStrokeColor(palette.dark)
        ctx.setLineWidth(2.6)
        ctx.setLineCap(.round)
        ctx.strokePath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0.0, y: 0.2))
        ctx.addLine(to: CGPoint(x: -17.5, y: 0.4))
        ctx.setStrokeColor(palette.light)
        ctx.setLineWidth(1.2)
        ctx.strokePath()

        // Muscular thorax + crisp compound eyes head
        ctx.setFillColor(palette.base)
        ctx.fillEllipse(in: CGRect(x: -1.5, y: -2.4, width: 7.5, height: 4.8))
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.65)
        ctx.strokeEllipse(in: CGRect(x: -1.5, y: -2.4, width: 7.5, height: 4.8))

        ctx.setFillColor(palette.dark)
        ctx.fillEllipse(in: CGRect(x: 5.0, y: -2.0, width: 4.2, height: 4.0))
        drawEye(ctx: ctx, x: 7.2, y: 0.6, radius: 1.65, sleeping: sleeping)
    }

    private static func drawPixieMoth(ctx: CGContext, palette: VectorPalette, phase: CGFloat, amp: CGFloat, sleeping: Bool) {
        let flap = sin(phase) * 3.8 * amp

        // Swept glowing mini wings
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 2.5, y: 0.6))
        ctx.addCurve(to: CGPoint(x: -10.5, y: 4.2 + flap), control1: CGPoint(x: 2.0, y: 8.8 + flap), control2: CGPoint(x: -6.5, y: 9.2 + flap))
        ctx.addQuadCurve(to: CGPoint(x: -3.0, y: 0.0), control: CGPoint(x: -8.5, y: 0.5))
        ctx.closePath()
        ctx.setFillColor(palette.wing)
        ctx.setStrokeColor(palette.belly)
        ctx.setLineWidth(0.7)
        ctx.drawPath(using: .fillStroke)

        // Luminous tiny body
        ctx.setFillColor(palette.belly)
        ctx.fillEllipse(in: CGRect(x: -3.5, y: -1.6, width: 8.5, height: 3.2))
        ctx.setFillColor(palette.light)
        ctx.fillEllipse(in: CGRect(x: -6.0, y: -1.0, width: 3.5, height: 2.0))
        drawEye(ctx: ctx, x: 3.5, y: 0.3, radius: 1.0, sleeping: sleeping)
    }
}

// MARK: - ForestView (Pure Hardware CALayer Sprite Pooling)
final class ForestView: NSView {
    let engine: ForestEngine
    private var creatureLayers: [CALayer] = []
    private var lureLayers: [CALayer] = []
    private var lureSparkLayers: [CALayer] = []
    private var sparkLayers: [CALayer] = []
    private var fernLayers: [CALayer] = []
    private var mushroomLayers: [CALayer] = []
    private var reflectionLayers: [CALayer] = []
    private var dustLayers: [CALayer] = []
    private var leafLayers: [CALayer] = []
    private var sporeLayers: [CALayer] = []
    private var hedgehogLayers: [CALayer] = []
    private var owlLayers: [CALayer] = []
    private var starLayers: [CALayer] = []
    private var lastFernFrame: Int = -1

    init(frame: NSRect, engine: ForestEngine) {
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

    func syncVectorLayers() {
        guard let rootLayer = self.layer else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let showAmbient = engine.config.enableAmbientEffects

        // 1. Forest night dust & fern spores
        let dust = showAmbient ? engine.forestDust : []
        while dustLayers.count < dust.count {
            let l = CALayer()
            l.zPosition = -25
            rootLayer.addSublayer(l)
            dustLayers.append(l)
        }
        for i in 0..<dustLayers.count {
            let l = dustLayers[i]
            if i < dust.count {
                let d = dust[i]
                if l.isHidden { l.isHidden = false }
                if let img = ForestEngine.cachedDustSprite(isGold: d.isGold),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                let sz = d.size * 1.5
                l.bounds = CGRect(x: 0, y: 0, width: sz, height: sz)
                l.position = CGPoint(x: d.x, y: d.y)
                if d.isFernSpore {
                    let lifeFrac = CGFloat(min(1.0, d.age / max(0.1, d.maxAge)))
                    l.opacity = Float(0.20 + sin(lifeFrac * .pi) * 0.58)
                } else {
                    l.opacity = Float(0.55 + 0.25 * sin(d.phase * 1.4))
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 2. Swaying Ferns & Forest Grass (~7 FPS)
        let ferns = showAmbient ? engine.ferns : []
        let fernFrameChanged = (engine.fernFrameIndex != lastFernFrame) || (fernLayers.count != ferns.count)
        while fernLayers.count < ferns.count {
            let l = CALayer()
            l.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            l.zPosition = -20
            l.contentsScale = 1.5
            rootLayer.addSublayer(l)
            fernLayers.append(l)
        }
        for i in 0..<fernLayers.count {
            let l = fernLayers[i]
            if i < ferns.count {
                let fn = ferns[i]
                if l.isHidden { l.isHidden = false }
                l.bounds = CGRect(x: 0, y: 0, width: fn.width, height: fn.height)
                l.position = CGPoint(x: fn.x, y: 0)
                l.opacity = fn.opacity
                if fernFrameChanged {
                    let fIdx = (engine.fernFrameIndex + fn.phaseOffset) % 10
                    let img = ForestEngine.cachedFernSprite(variant: fn.variant, frame: fIdx)
                    if l.contents as AnyObject? !== img as AnyObject {
                        l.contents = img
                    }
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }
        if showAmbient { lastFernFrame = engine.fernFrameIndex }

        // 3. Static Glowing Mushrooms (3 distinct variants on two moss banks, 0% CPU)
        let mushrooms = showAmbient ? engine.mushrooms : []
        while mushroomLayers.count < mushrooms.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 52, height: 44)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.14)
            l.contentsScale = 2.0
            l.zPosition = -19
            rootLayer.addSublayer(l)
            mushroomLayers.append(l)
        }
        for i in 0..<mushroomLayers.count {
            let l = mushroomLayers[i]
            if i < mushrooms.count {
                let m = mushrooms[i]
                if l.isHidden { l.isHidden = false }
                if let img = ForestEngine.cachedMushroomSprite(variant: m.variant),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: m.x, y: m.y)
                l.transform = CATransform3DMakeScale(m.flipX * m.scale, m.scale, 1.0)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 3b. Subtle Moonlit Stream Water Reflections (32%..64% center stream, ~0% CPU)
        let reflections = showAmbient ? engine.streamReflections : []
        while reflectionLayers.count < reflections.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 48, height: 6)
            l.contents = ForestEngine.cachedReflectionSprite()
            l.contentsScale = 2.0
            l.zPosition = -24
            rootLayer.addSublayer(l)
            reflectionLayers.append(l)
        }
        for i in 0..<reflectionLayers.count {
            let l = reflectionLayers[i]
            if i < reflections.count {
                let r = reflections[i]
                if l.isHidden { l.isHidden = false }
                l.position = CGPoint(x: r.x, y: r.y)
                l.transform = CATransform3DMakeScale(r.scaleX, 1.0, 1.0)
                l.opacity = Float(0.20 + 0.12 * sin(r.phase))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4. Gentle Falling Leaves
        let leaves = showAmbient ? engine.fallingLeaves : []
        while leafLayers.count < leaves.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 18, height: 12)
            l.contents = ForestEngine.cachedLeafSprite()
            l.contentsScale = 2.0
            l.zPosition = -8
            rootLayer.addSublayer(l)
            leafLayers.append(l)
        }
        for i in 0..<leafLayers.count {
            let l = leafLayers[i]
            if i < leaves.count {
                let lf = leaves[i]
                if l.isHidden { l.isHidden = false }
                l.position = CGPoint(x: lf.x, y: lf.y)
                var t = CATransform3DMakeScale(lf.scale, lf.scale, 1.0)
                t = CATransform3DRotate(t, lf.angle, 0, 0, 1)
                l.transform = t
                l.opacity = 0.85
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4b. Night Owls perched on bottom rocks
        let activeLife = engine.config.enabled
        let owls = activeLife ? engine.owls : []
        while owlLayers.count < owls.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 52, height: 56)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.16)
            l.contentsScale = 2.0
            l.zPosition = -16
            rootLayer.addSublayer(l)
            owlLayers.append(l)
        }
        for i in 0..<owlLayers.count {
            let l = owlLayers[i]
            if i < owls.count {
                let owl = owls[i]
                if l.isHidden { l.isHidden = false }
                if let img = ForestEngine.cachedOwlSprite(frame: owl.frameIndex, colorHex: engine.config.owlColorHex),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: owl.x, y: owl.y)
                l.transform = CATransform3DMakeScale(owl.scale, owl.scale, 1.0)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4c. Forest Hedgehogs on mossy floor
        let hedgehogs = activeLife ? engine.hedgehogs : []
        while hedgehogLayers.count < hedgehogs.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 40, height: 29)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.18)
            l.contentsScale = 2.0
            l.zPosition = -12
            rootLayer.addSublayer(l)
            hedgehogLayers.append(l)
        }
        for i in 0..<hedgehogLayers.count {
            let l = hedgehogLayers[i]
            if i < hedgehogs.count {
                let hh = hedgehogs[i]
                if l.isHidden { l.isHidden = false }
                if let img = ForestEngine.cachedHedgehogSprite(frame: hh.frameIndex, colorHex: engine.config.hedgehogColorHex),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: hh.x, y: hh.y)
                l.transform = CATransform3DMakeScale(hh.dir * hh.scale, hh.scale, 1.0)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4d. Floating Spore Lanterns
        let spores = activeLife ? engine.sporeLanterns : []
        while sporeLayers.count < spores.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 34, height: 48)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.65)
            l.contentsScale = 2.0
            l.zPosition = -4
            rootLayer.addSublayer(l)
            sporeLayers.append(l)
        }
        for i in 0..<sporeLayers.count {
            let l = sporeLayers[i]
            if i < spores.count {
                let s = spores[i]
                if s.isActive && s.opacity > 0.01 {
                    if l.isHidden { l.isHidden = false }
                    if let img = ForestEngine.cachedSporeSprite(variant: s.variant, frame: s.frameIndex, colorHex: engine.config.sporeLanternColorHex),
                       l.contents as AnyObject? !== img as AnyObject {
                        l.contents = img
                    }
                    l.position = CGPoint(x: s.x, y: s.y)
                    var t = CATransform3DMakeScale(s.scale, s.scale, 1.0)
                    t = CATransform3DRotate(t, s.tilt, 0, 0, 1)
                    l.transform = t
                    l.opacity = Float(s.opacity)
                } else if !l.isHidden {
                    l.isHidden = true
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4e. Shooting Star Showers
        let stars = (activeLife && engine.showerActive) ? engine.shootingStars : []
        while starLayers.count < engine.shootingStars.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 80, height: 16)
            l.anchorPoint = CGPoint(x: 0.88, y: 0.5)
            l.contentsScale = 2.0
            l.zPosition = -2
            rootLayer.addSublayer(l)
            starLayers.append(l)
        }
        for i in 0..<starLayers.count {
            let l = starLayers[i]
            if i < stars.count {
                let st = stars[i]
                if st.active && st.delay <= 0 && st.opacity > 0.01 {
                    if l.isHidden { l.isHidden = false }
                    if let img = ForestEngine.cachedShootingStarSprite(colorHex: engine.config.shootingStarColorHex),
                       l.contents as AnyObject? !== img as AnyObject {
                        l.contents = img
                    }
                    l.position = CGPoint(x: st.x, y: st.y)
                    var t = CATransform3DMakeRotation(st.angle, 0, 0, 1)
                    t = CATransform3DScale(t, st.lengthScale, 1.0, 1.0)
                    l.transform = t
                    l.opacity = Float(st.opacity)
                } else if !l.isHidden {
                    l.isHidden = true
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 5. Spirit Lures + rotating orbiting sparkles
        let lures = engine.lures
        while lureLayers.count < lures.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 32, height: 32)
            l.contents = ForestEngine.cachedLureSprite()
            l.contentsScale = 2.0
            l.zPosition = 0.5
            rootLayer.addSublayer(l)
            lureLayers.append(l)
        }
        let needOrbitSparks = lures.count * 2
        while lureSparkLayers.count < needOrbitSparks {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 10, height: 10)
            l.contents = ForestEngine.cachedSparkleSprite()
            l.contentsScale = 2.0
            l.zPosition = 0.6
            rootLayer.addSublayer(l)
            lureSparkLayers.append(l)
        }
        for i in 0..<lureLayers.count {
            let l = lureLayers[i]
            if i < lures.count {
                let lure = lures[i]
                if l.isHidden { l.isHidden = false }
                l.position = CGPoint(x: lure.x, y: lure.y)
                let fade = min(1.0, min(lure.age / 0.35, (lure.maxAge - lure.age) / 0.9))
                let pulse = 0.92 + 0.14 * sin(lure.phase * 1.6)
                l.transform = CATransform3DMakeScale(CGFloat(pulse), CGFloat(pulse), 1.0)
                l.opacity = Float(max(0.0, fade))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }
        for i in 0..<lureSparkLayers.count {
            let l = lureSparkLayers[i]
            let lIdx = i / 2
            let sub = i % 2
            if lIdx < lures.count {
                let lure = lures[lIdx]
                if l.isHidden { l.isHidden = false }
                let ang = lure.phase * 1.35 + Double(sub) * .pi
                let rad: CGFloat = 15.0 + CGFloat(sub) * 3.5
                l.position = CGPoint(x: lure.x + cos(CGFloat(ang)) * rad, y: lure.y + sin(CGFloat(ang)) * rad)
                let fade = min(1.0, min(lure.age / 0.35, (lure.maxAge - lure.age) / 0.9))
                l.opacity = Float(max(0.0, fade) * (0.55 + 0.45 * sin(lure.phase * 2.5 + Double(sub))))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 6. Dissolve light sparks & sleep zZz
        let sparks = engine.sparks
        while sparkLayers.count < sparks.count {
            let l = CALayer()
            l.contentsScale = 2.0
            l.zPosition = 1.5
            rootLayer.addSublayer(l)
            sparkLayers.append(l)
        }
        for i in 0..<sparkLayers.count {
            let l = sparkLayers[i]
            if i < sparks.count {
                let s = sparks[i]
                if l.isHidden { l.isHidden = false }
                if s.symbol == "z" || s.symbol == "Z" {
                    let img = ForestEngine.cachedZSprite(s.symbol)
                    if l.contents as AnyObject? !== img as AnyObject { l.contents = img }
                    l.bounds = CGRect(x: 0, y: 0, width: 14, height: 16)
                    l.anchorPoint = CGPoint(x: 0.15, y: 0.15)
                    l.position = CGPoint(x: s.x, y: s.y)
                } else {
                    let img = s.symbol == "✦" ? ForestEngine.cachedSparkleSprite() : ForestEngine.cachedDustSprite(isGold: s.isGold)
                    if l.contents as AnyObject? !== img as AnyObject { l.contents = img }
                    let d = max(7.0, min(14.0, s.fontSize * 1.2))
                    l.bounds = CGRect(x: 0, y: 0, width: d, height: d)
                    l.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                    l.position = CGPoint(x: s.x, y: s.y)
                }
                l.opacity = Float(max(0.0, min(1.0, s.alpha)))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 7. 6 Main Forest Creatures (3D depth layering + smooth turn flip)
        let creatures = engine.creatures
        while creatureLayers.count < creatures.count {
            let l = CALayer()
            l.contentsScale = 2.0
            l.minificationFilter = .linear
            l.magnificationFilter = .linear
            rootLayer.addSublayer(l)
            creatureLayers.append(l)
        }
        for i in 0..<creatureLayers.count {
            let l = creatureLayers[i]
            if i < creatures.count {
                let c = creatures[i]
                guard c.speciesIndex < engine.config.species.count else {
                    if !l.isHidden { l.isHidden = true }
                    continue
                }
                let sp = engine.config.species[c.speciesIndex]
                if let sprite = ForestEngine.cachedCreatureSpriteForLayer(creature: c, species: sp) {
                    if l.isHidden { l.isHidden = false }
                    if l.contents as AnyObject? !== sprite.image as AnyObject {
                        l.contents = sprite.image
                    }
                    let bobY = (sp.id == "dragonfly" && c.hoverTimer > 0)
                        ? sin(CGFloat(c.animPhase * 0.25)) * 1.2
                        : sin(CGFloat(c.animPhase)) * (c.isSleeping ? 0.5 : 1.8)
                    l.bounds = CGRect(origin: .zero, size: sprite.drawRect.size)
                    l.anchorPoint = sprite.anchorPoint
                    l.position = CGPoint(x: c.x, y: c.y + bobY)
                    l.zPosition = c.depth
                    l.opacity = Float(0.86 + ((c.depth - 0.84) / 0.28) * 0.14)

                    let pitch: CGFloat = (c.isSleeping || (sp.id == "dragonfly" && c.hoverTimer > 0))
                        ? 0
                        : max(-0.36, min(0.36, atan2(c.vy, max(abs(c.vx), 28.0))))
                    var t = CATransform3DMakeScale(c.visualFacingScale * c.depth, c.depth, 1.0)
                    if pitch != 0 {
                        t = CATransform3DRotate(t, pitch, 0, 0, 1)
                    }
                    l.transform = t
                } else if !l.isHidden {
                    l.isHidden = true
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        CATransaction.commit()
    }
}

// MARK: - Bayesian Home Tracker
final class BayesianHomeTracker {
    private var timer: Timer?
    private var saveCounter = 0
    var onUpdate: (() -> Void)?

    func start(configProvider: @escaping () -> AppConfig, configUpdater: @escaping (BayesianMemoryState) -> Void) {
        timer?.invalidate()
        let t = Timer(timeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let cfg = configProvider()
            guard cfg.enableBayesianHome else { return }
            guard let app = NSWorkspace.shared.frontmostApplication else { return }
            let myPID = ProcessInfo.processInfo.processIdentifier
            if app.processIdentifier == myPID { return }

            let appName = app.localizedName ?? "Desktop"
            guard let primaryScreen = NSScreen.screens.first else { return }
            let screenW = primaryScreen.frame.width
            let screenX = primaryScreen.frame.minX

            var centerX = NSEvent.mouseLocation.x
            if let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] {
                for win in list {
                    let pid = win[kCGWindowOwnerPID as String] as? Int32 ?? 0
                    let layer = win[kCGWindowLayer as String] as? Int ?? 1
                    if pid == app.processIdentifier && layer == 0,
                       let bDict = win[kCGWindowBounds as String] as? [String: Any],
                       let rect = CGRect(dictionaryRepresentation: bDict as CFDictionary),
                       rect.width > 80 && rect.height > 80 {
                        centerX = rect.midX
                        break
                    }
                }
            }

            let ratio = max(0.0, min(0.999, Double((centerX - screenX) / max(1.0, screenW))))
            var mem = cfg.memory
            let n = mem.zoneProbs.count
            if n == 0 { mem = BayesianMemoryState.empty() }
            let obsZone = min(mem.zoneProbs.count - 1, max(0, Int(ratio * Double(mem.zoneProbs.count))))

            let decay = 0.985
            let uniform = 1.0 / Double(mem.zoneProbs.count)
            var unnormalized = [Double](repeating: 0, count: mem.zoneProbs.count)
            var sum = 0.0
            for i in 0..<mem.zoneProbs.count {
                let prior = mem.zoneProbs[i] * decay + uniform * (1.0 - decay)
                let d = Double(i - obsZone)
                let likelihood = exp(-(d * d) / 1.8) + 0.15
                let post = prior * likelihood
                unnormalized[i] = post
                sum += post
            }
            if sum > 0 {
                mem.zoneProbs = unnormalized.map { $0 / sum }
            }
            mem.appCounts[appName, default: 0] += 1
            mem.appLastZone[appName] = obsZone
            mem.totalObservations += 1

            configUpdater(mem)
            self.saveCounter += 1
            if self.saveCounter >= 12 {
                self.saveCounter = 0
                configProvider().save()
            }
            self.onUpdate?()
        }
        t.tolerance = 1.0
        RunLoop.main.add(t, forMode: .common)
        self.timer = t
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Minimalist Vector Menu Bar Icon (Crescent Moon & Firefly)
func makeMenuBarForestIcon() -> NSImage {
    let size = NSSize(width: 18, height: 18)
    let img = NSImage(size: size, flipped: false) { _ in
        NSColor.black.setStroke()
        NSColor.black.setFill()

        // Minimalist continuous line-art crescent moon
        let moon = NSBezierPath()
        moon.lineWidth = 1.55
        moon.lineCapStyle = .round
        moon.lineJoinStyle = .round
        moon.move(to: NSPoint(x: 10.6, y: 15.2))
        moon.curve(to: NSPoint(x: 10.6, y: 2.8),
                   controlPoint1: NSPoint(x: 2.4, y: 14.2),
                   controlPoint2: NSPoint(x: 2.4, y: 3.8))
        moon.curve(to: NSPoint(x: 10.6, y: 15.2),
                   controlPoint1: NSPoint(x: 6.4, y: 5.4),
                   controlPoint2: NSPoint(x: 6.4, y: 12.6))
        moon.stroke()

        // Minimalist delicate firefly / starlight sparkle beside crescent
        let sparkle = NSBezierPath()
        sparkle.lineWidth = 1.35
        sparkle.lineCapStyle = .round
        sparkle.move(to: NSPoint(x: 13.5, y: 13.2))
        sparkle.line(to: NSPoint(x: 13.5, y: 8.8))
        sparkle.move(to: NSPoint(x: 11.3, y: 11.0))
        sparkle.line(to: NSPoint(x: 15.7, y: 11.0))
        sparkle.stroke()

        // Small glowing firefly orb dot lower-right
        NSBezierPath(ovalIn: NSRect(x: 12.5, y: 4.0, width: 2.2, height: 2.2)).fill()

        return true
    }
    img.isTemplate = true
    return img
}

// MARK: - Flipped Helper View for Top-Down Layout
final class FlippedView: NSView {
    override var isFlipped: Bool { return true }
}

// MARK: - Clean Single-Column Control Panel (VI / EN)
final class ControlPanelController: NSWindowController {
    private var config: AppConfig
    private var onConfigChanged: (AppConfig, Bool) -> Void
    private var onDropSpiritLure: () -> Void
    private var selectedSpeciesKey: String = "main:0"

    // UI Elements
    private var titleLabel: NSTextField!
    private var langSegment: NSSegmentedControl!
    private var enabledCheckbox: NSButton!

    private var generalHeader: NSTextField!
    private var lureModeLabel: NSTextField!
    private var lureModePopup: NSPopUpButton!
    private var layerModeLabel: NSTextField!
    private var layerModePopup: NSPopUpButton!
    private var areaModeLabel: NSTextField!
    private var areaModePopup: NSPopUpButton!
    private var bayesCheckbox: NSButton!
    private var sleepCheckbox: NSButton!
    private var ambientCheckbox: NSButton!
    private var behaviorCheckbox: NSButton!
    private var mouseReactionCheckbox: NSButton!
    private var bayesStatusLabel: NSTextField!
    private var resetBayesBtn: NSButton!

    private var speciesHeader: NSTextField!
    private var speciesPopup: NSPopUpButton!
    private var countLabel: NSTextField!
    private var countSlider: NSSlider!
    private var colorLabel: NSTextField!
    private var colorWell: NSColorWell!
    private var scheduleLabel: NSTextField!
    private var wakePopup: NSPopUpButton!
    private var sleepPopup: NSPopUpButton!
    private var scheduleNoteLabel: NSTextField!

    private var dropLureBtn: NSButton!
    private var resetDefaultBtn: NSButton!
    private var footerStatsLabel: NSTextField!

    init(config: AppConfig,
         onConfigChanged: @escaping (AppConfig, Bool) -> Void,
         onDropSpiritLure: @escaping () -> Void) {
        self.config = config
        self.onConfigChanged = onConfigChanged
        self.onDropSpiritLure = onDropSpiritLure

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 636),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacForest"
        win.center()
        win.isReleasedWhenClosed = false
        super.init(window: win)

        setupUI()
        refreshAllTextAndValues()
    }

    required init?(coder: NSCoder) { fatalError() }

    func syncExternalConfig(_ newConfig: AppConfig) {
        self.config = newConfig
        updateBayesianLabel()
        updateFooterStats()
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

        let pad: CGFloat = 18
        let fullW: CGFloat = 384

        // Header Bar
        titleLabel = makeLabel("MacForest", size: 15.5, bold: true)
        titleLabel.frame = NSRect(x: pad, y: 15, width: 222, height: 24)
        root.addSubview(titleLabel)

        langSegment = NSSegmentedControl(labels: ["Tiếng Việt", "English"], trackingMode: .selectOne, target: self, action: #selector(languageChanged))
        langSegment.frame = NSRect(x: 246, y: 14, width: 156, height: 26)
        root.addSubview(langSegment)

        let topDivider = NSBox(frame: NSRect(x: pad, y: 48, width: fullW, height: 1))
        topDivider.boxType = .separator
        root.addSubview(topDivider)

        var y: CGFloat = 58

        enabledCheckbox = NSButton(checkboxWithTitle: "", target: self, action: #selector(generalChanged))
        enabledCheckbox.frame = NSRect(x: pad, y: y, width: fullW, height: 22)
        root.addSubview(enabledCheckbox)
        y += 28

        generalHeader = makeLabel("", size: 13, bold: true)
        generalHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(generalHeader)
        y += 24

        lureModeLabel = makeLabel("", size: 12)
        lureModeLabel.frame = NSRect(x: pad, y: y + 4, width: 136, height: 18)
        root.addSubview(lureModeLabel)
        lureModePopup = NSPopUpButton(frame: NSRect(x: 156, y: y, width: 246, height: 24))
        lureModePopup.target = self
        lureModePopup.action = #selector(generalChanged)
        root.addSubview(lureModePopup)
        y += 30

        layerModeLabel = makeLabel("", size: 12)
        layerModeLabel.frame = NSRect(x: pad, y: y + 4, width: 136, height: 18)
        root.addSubview(layerModeLabel)
        layerModePopup = NSPopUpButton(frame: NSRect(x: 156, y: y, width: 246, height: 24))
        layerModePopup.target = self
        layerModePopup.action = #selector(generalChanged)
        root.addSubview(layerModePopup)
        y += 30

        areaModeLabel = makeLabel("", size: 12)
        areaModeLabel.frame = NSRect(x: pad, y: y + 4, width: 136, height: 18)
        root.addSubview(areaModeLabel)
        areaModePopup = NSPopUpButton(frame: NSRect(x: 156, y: y, width: 246, height: 24))
        areaModePopup.target = self
        areaModePopup.action = #selector(generalChanged)
        root.addSubview(areaModePopup)
        y += 32

        bayesCheckbox = NSButton(checkboxWithTitle: "", target: self, action: #selector(generalChanged))
        bayesCheckbox.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(bayesCheckbox)
        y += 23

        sleepCheckbox = NSButton(checkboxWithTitle: "", target: self, action: #selector(generalChanged))
        sleepCheckbox.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(sleepCheckbox)
        y += 23

        ambientCheckbox = NSButton(checkboxWithTitle: "", target: self, action: #selector(generalChanged))
        ambientCheckbox.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(ambientCheckbox)
        y += 23

        behaviorCheckbox = NSButton(checkboxWithTitle: "", target: self, action: #selector(generalChanged))
        behaviorCheckbox.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(behaviorCheckbox)
        y += 23

        mouseReactionCheckbox = NSButton(checkboxWithTitle: "", target: self, action: #selector(generalChanged))
        mouseReactionCheckbox.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(mouseReactionCheckbox)
        y += 26

        bayesStatusLabel = makeLabel("", size: 11, color: .secondaryLabelColor)
        bayesStatusLabel.frame = NSRect(x: pad, y: y, width: 268, height: 32)
        bayesStatusLabel.lineBreakMode = .byWordWrapping
        root.addSubview(bayesStatusLabel)

        resetBayesBtn = NSButton(title: "", target: self, action: #selector(resetBayesClicked))
        resetBayesBtn.bezelStyle = .rounded
        resetBayesBtn.controlSize = .small
        resetBayesBtn.frame = NSRect(x: 294, y: y + 2, width: 108, height: 22)
        root.addSubview(resetBayesBtn)
        y += 38

        let midSep = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        midSep.boxType = .separator
        root.addSubview(midSep)
        y += 10

        // Unified 10-Species Customization section
        speciesHeader = makeLabel("", size: 13, bold: true)
        speciesHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(speciesHeader)
        y += 24

        speciesPopup = NSPopUpButton(frame: NSRect(x: pad, y: y, width: fullW, height: 26))
        speciesPopup.autoenablesItems = false
        speciesPopup.target = self
        speciesPopup.action = #selector(speciesSelected)
        root.addSubview(speciesPopup)
        y += 34

        countLabel = makeLabel("", size: 12)
        countLabel.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(countLabel)
        y += 20
        countSlider = NSSlider(value: 2, minValue: 0, maxValue: 15, target: self, action: #selector(speciesEdited))
        countSlider.numberOfTickMarks = 16
        countSlider.allowsTickMarkValuesOnly = true
        countSlider.isContinuous = true
        countSlider.frame = NSRect(x: pad, y: y, width: fullW, height: 22)
        root.addSubview(countSlider)
        y += 28

        colorLabel = makeLabel("", size: 12)
        colorLabel.frame = NSRect(x: pad, y: y + 4, width: 136, height: 18)
        root.addSubview(colorLabel)
        colorWell = NSColorWell(frame: NSRect(x: 156, y: y, width: 70, height: 24))
        colorWell.target = self
        colorWell.action = #selector(speciesEdited)
        root.addSubview(colorWell)
        y += 32

        scheduleLabel = makeLabel("", size: 12)
        scheduleLabel.frame = NSRect(x: pad, y: y + 4, width: 136, height: 18)
        root.addSubview(scheduleLabel)
        wakePopup = NSPopUpButton(frame: NSRect(x: 156, y: y, width: 108, height: 24))
        sleepPopup = NSPopUpButton(frame: NSRect(x: 294, y: y, width: 108, height: 24))
        for h in 0..<24 {
            let label = String(format: "%02d:00", h)
            wakePopup.addItem(withTitle: label)
            sleepPopup.addItem(withTitle: label)
        }
        wakePopup.target = self; wakePopup.action = #selector(speciesEdited)
        sleepPopup.target = self; sleepPopup.action = #selector(speciesEdited)
        root.addSubview(wakePopup)
        let arrowLbl = makeLabel("→", size: 12, bold: true)
        arrowLbl.frame = NSRect(x: 270, y: y + 3, width: 18, height: 18)
        root.addSubview(arrowLbl)
        root.addSubview(sleepPopup)
        y += 26

        scheduleNoteLabel = makeLabel("", size: 10.5, color: .secondaryLabelColor)
        scheduleNoteLabel.frame = NSRect(x: 156, y: y, width: 246, height: 15)
        scheduleNoteLabel.isHidden = true
        root.addSubview(scheduleNoteLabel)
        y += 20

        let botSep = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        botSep.boxType = .separator
        root.addSubview(botSep)
        y += 10

        dropLureBtn = NSButton(title: "", target: self, action: #selector(dropLureClicked))
        dropLureBtn.bezelStyle = .rounded
        dropLureBtn.frame = NSRect(x: pad, y: y, width: 186, height: 28)
        root.addSubview(dropLureBtn)

        resetDefaultBtn = NSButton(title: "", target: self, action: #selector(resetDefaultClicked))
        resetDefaultBtn.bezelStyle = .rounded
        resetDefaultBtn.frame = NSRect(x: 216, y: y, width: 186, height: 28)
        root.addSubview(resetDefaultBtn)
        y += 34

        footerStatsLabel = makeLabel("", size: 11, color: .secondaryLabelColor)
        footerStatsLabel.frame = NSRect(x: pad, y: y, width: fullW, height: 20)
        root.addSubview(footerStatsLabel)
    }

    private func popupDisplayTitle(forKey key: String) -> String {
        let l = L10n(lang: config.language)
        if key.hasPrefix("main:"), let idx = Int(key.dropFirst(5)), idx < config.species.count {
            let sp = config.species[idx]
            return "\(sp.displayName(config.language))  (x\(sp.count))"
        }
        switch key {
        case "extra:spore_lantern":
            return l.t("Bào tử đèn lồng  (x\(config.sporeLanternCount))", "Floating Spore Lantern  (x\(config.sporeLanternCount))")
        case "extra:hedgehog":
            return l.t("Nhím rừng nhỏ  (x\(config.hedgehogCount))", "Forest Hedgehog  (x\(config.hedgehogCount))")
        case "extra:owl":
            return l.t("Cú mèo đêm  (x\(config.owlCount))", "Night Owl  (x\(config.owlCount))")
        case "extra:shooting_star":
            return l.t("Mưa sao băng  (x\(config.shootingStarCount))", "Shooting Stars  (x\(config.shootingStarCount))")
        default:
            return ""
        }
    }

    private func rebuildSpeciesMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()
        menu.autoenablesItems = false

        let mainHeaderItem = NSMenuItem(title: l.t("— Sinh vật bay & Linh hồn —", "— Night Flyers & Spirits —"), action: nil, keyEquivalent: "")
        mainHeaderItem.isEnabled = false
        menu.addItem(mainHeaderItem)

        for i in 0..<config.species.count {
            let key = "main:\(i)"
            let item = NSMenuItem(title: popupDisplayTitle(forKey: key), action: nil, keyEquivalent: "")
            item.representedObject = key
            menu.addItem(item)
        }

        menu.addItem(NSMenuItem.separator())

        let extraHeaderItem = NSMenuItem(title: l.t("— Sinh vật & Hiện tượng bổ sung —", "— Extra Forest Life —"), action: nil, keyEquivalent: "")
        extraHeaderItem.isEnabled = false
        menu.addItem(extraHeaderItem)

        for key in ["extra:spore_lantern", "extra:hedgehog", "extra:owl", "extra:shooting_star"] {
            let item = NSMenuItem(title: popupDisplayTitle(forKey: key), action: nil, keyEquivalent: "")
            item.representedObject = key
            menu.addItem(item)
        }

        speciesPopup.menu = menu
        selectSpeciesKeyInPopup(selectedSpeciesKey)
    }

    private func selectSpeciesKeyInPopup(_ key: String) {
        for item in speciesPopup.itemArray {
            if let obj = item.representedObject as? String, obj == key {
                speciesPopup.select(item)
                return
            }
        }
        if let first = speciesPopup.itemArray.first(where: { $0.isEnabled && $0.representedObject != nil }) {
            selectedSpeciesKey = (first.representedObject as? String) ?? "main:0"
            speciesPopup.select(first)
        }
    }

    func refreshAllTextAndValues() {
        let l = L10n(lang: config.language)
        window?.title = l.t("MacForest — Rừng Đêm & Đom Đóm", "MacForest — Mystic Night Forest")
        titleLabel.stringValue = l.t("MacForest — Rừng Đêm", "MacForest — Night Forest")
        enabledCheckbox.title = l.t("Bật rừng đêm ngoài màn hình", "Enable Desktop Night Forest")
        enabledCheckbox.state = config.enabled ? .on : .off
        langSegment.selectedSegment = (config.language == .vi) ? 0 : 1

        generalHeader.stringValue = l.t("Cài đặt chung", "General Settings")
        lureModeLabel.stringValue = l.t("Thả đốm sáng:", "Spirit Lure:")
        lureModePopup.removeAllItems()
        lureModePopup.addItems(withTitles: [
            l.t("Click thẳng Desktop", "Click directly on Desktop"),
            l.t("Giữ Option (⌥) + Click", "Hold Option (⌥) + Click"),
            l.t("Chỉ thả thủ công", "Manual button only")
        ])
        switch config.lureDropMode {
        case .desktopClick: lureModePopup.selectItem(at: 0)
        case .optionClick: lureModePopup.selectItem(at: 1)
        case .manualOnly: lureModePopup.selectItem(at: 2)
        }

        layerModeLabel.stringValue = l.t("Lớp hiển thị:", "Window Layer:")
        layerModePopup.removeAllItems()
        layerModePopup.addItems(withTitles: [
            l.t("Nổi trên cửa sổ (Floating)", "Float above windows"),
            l.t("Nằm sát nền Desktop", "Desktop level (behind apps)")
        ])
        layerModePopup.selectItem(at: config.windowLayerMode == .floating ? 0 : 1)

        areaModeLabel.stringValue = l.t("Vùng hoạt động:", "Forest Area:")
        areaModePopup.removeAllItems()
        areaModePopup.addItems(withTitles: [
            l.t("Dải sát mép trên Dock (240px)", "Strip above Dock (240px)"),
            l.t("Toàn màn hình (trên Dock)", "Full screen (above Dock)")
        ])
        areaModePopup.selectItem(at: config.forestAreaMode == .dockStrip ? 0 : 1)

        bayesCheckbox.title = l.t("Sinh vật nhớ \"nhà\" theo cửa sổ hay mở (Bayes)", "Bayesian \"home\" memory (favorite apps)")
        bayesCheckbox.state = config.enableBayesianHome ? .on : .off

        sleepCheckbox.title = l.t("Bật lịch ngủ / thức riêng theo từng loài", "Enable per-species active/rest schedule")
        sleepCheckbox.state = config.enableSleepSchedule ? .on : .off

        ambientCheckbox.title = l.t("Cảnh vật nền (Dương xỉ, nấm sáng, bụi sáng, lá rơi)", "Ambient forest (Ferns, mushrooms, dust, leaves)")
        ambientCheckbox.state = config.enableAmbientEffects ? .on : .off

        behaviorCheckbox.title = l.t("Hành vi tự nhiên theo từng loài", "Natural species behaviors")
        behaviorCheckbox.state = config.enableNaturalBehaviors ? .on : .off

        mouseReactionCheckbox.title = l.t("Phản ứng gió nhẹ khi lia chuột nhanh", "Wind gust reaction on fast cursor movement")
        mouseReactionCheckbox.state = config.enableMouseReaction ? .on : .off

        resetBayesBtn.title = l.t("Xóa trí nhớ", "Reset Memory")

        speciesHeader.stringValue = l.t("Tùy chỉnh từng loài", "Species Customization")
        rebuildSpeciesMenu()

        colorLabel.stringValue = l.t("Màu sắc:", "Color:")
        scheduleLabel.stringValue = l.t("Giờ thức → nghỉ:", "Active → Rest:")
        scheduleNoteLabel.stringValue = l.t("(hoạt động theo chu kỳ tự nhiên)", "(natural cycle)")

        dropLureBtn.title = l.t("Thả đốm sáng ngay", "Drop Spirit Light Now")
        resetDefaultBtn.title = l.t("Khôi phục mặc định", "Restore Defaults")

        loadSelectedSpeciesIntoControls()
        updateBayesianLabel()
        updateFooterStats()
    }

    private func loadSelectedSpeciesIntoControls() {
        let l = L10n(lang: config.language)
        if selectedSpeciesKey.hasPrefix("main:"), let idx = Int(selectedSpeciesKey.dropFirst(5)), idx < config.species.count {
            let sp = config.species[idx]
            countSlider.minValue = 0
            countSlider.maxValue = 15
            countSlider.numberOfTickMarks = 16
            countSlider.allowsTickMarkValuesOnly = true
            countSlider.integerValue = sp.count
            countLabel.stringValue = l.t("Số lượng: \(sp.count) con", "Count: \(sp.count)")

            colorWell.color = NSColor(hex: sp.colorHex)
            wakePopup.isEnabled = true
            sleepPopup.isEnabled = true
            wakePopup.selectItem(at: max(0, min(23, sp.wakeHour)))
            sleepPopup.selectItem(at: max(0, min(23, sp.sleepHour)))
            scheduleNoteLabel.isHidden = true
        } else {
            wakePopup.isEnabled = false
            sleepPopup.isEnabled = false
            scheduleNoteLabel.isHidden = false

            switch selectedSpeciesKey {
            case "extra:spore_lantern":
                countSlider.minValue = 0
                countSlider.maxValue = 8
                countSlider.numberOfTickMarks = 9
                countSlider.allowsTickMarkValuesOnly = true
                countSlider.integerValue = config.sporeLanternCount
                countLabel.stringValue = l.t("Mật độ tối đa: \(config.sporeLanternCount) hạt", "Max density: \(config.sporeLanternCount)")
                colorWell.color = NSColor(hex: config.sporeLanternColorHex)
            case "extra:hedgehog":
                countSlider.minValue = 0
                countSlider.maxValue = 3
                countSlider.numberOfTickMarks = 4
                countSlider.allowsTickMarkValuesOnly = true
                countSlider.integerValue = config.hedgehogCount
                countLabel.stringValue = l.t("Số lượng: \(config.hedgehogCount) con", "Count: \(config.hedgehogCount)")
                colorWell.color = NSColor(hex: config.hedgehogColorHex)
            case "extra:owl":
                countSlider.minValue = 0
                countSlider.maxValue = 3
                countSlider.numberOfTickMarks = 4
                countSlider.allowsTickMarkValuesOnly = true
                countSlider.integerValue = config.owlCount
                countLabel.stringValue = l.t("Số lượng: \(config.owlCount) con", "Count: \(config.owlCount)")
                colorWell.color = NSColor(hex: config.owlColorHex)
            case "extra:shooting_star":
                countSlider.minValue = 0
                countSlider.maxValue = 12
                countSlider.numberOfTickMarks = 13
                countSlider.allowsTickMarkValuesOnly = true
                countSlider.integerValue = config.shootingStarCount
                countLabel.stringValue = l.t("Số sao mỗi đợt: \(config.shootingStarCount) sao", "Stars per shower: \(config.shootingStarCount)")
                colorWell.color = NSColor(hex: config.shootingStarColorHex)
            default:
                break
            }
        }
    }

    private func updateBayesianLabel() {
        let l = L10n(lang: config.language)
        let mem = config.memory
        let favZone = mem.favoriteZoneIndex + 1
        let probPct = Int(round((mem.zoneProbs[safe: mem.favoriteZoneIndex] ?? 0.125) * 100))
        if let app = mem.favoriteAppName, mem.totalObservations > 0 {
            bayesStatusLabel.stringValue = l.t(
                "Nhà ưa thích: \(app) • Vùng \(favZone)/8 (\(probPct)%) • \(mem.totalObservations) mẫu",
                "Favorite home: \(app) • Zone \(favZone)/8 (\(probPct)%) • \(mem.totalObservations) obs"
            )
        } else {
            bayesStatusLabel.stringValue = l.t(
                "Đang học thói quen cửa sổ của bạn (8 vùng màn hình)...",
                "Learning your active window habits (8 screen zones)..."
            )
        }
    }

    private func updateFooterStats() {
        let l = L10n(lang: config.language)
        let total = config.species.reduce(0) { $0 + $1.count }
        let currentHour = Calendar.current.component(.hour, from: Date())
        let restingCount = config.enableSleepSchedule
            ? config.species.reduce(0) { $0 + ($1.isResting(at: currentHour) ? $1.count : 0) }
            : 0
        footerStatsLabel.stringValue = l.t(
            "Tổng sinh vật chính: \(total) • Đang nghỉ: \(restingCount) • Tự động lưu",
            "Total creatures: \(total) • Resting: \(restingCount) • Auto-saved"
        )
    }

    // MARK: Actions
    @objc private func languageChanged() {
        config.language = (langSegment.selectedSegment == 0) ? .vi : .en
        commitConfig(rebuildCreatures: false)
        refreshAllTextAndValues()
    }

    @objc private func generalChanged() {
        config.enabled = (enabledCheckbox.state == .on)
        switch lureModePopup.indexOfSelectedItem {
        case 0: config.lureDropMode = .desktopClick
        case 1: config.lureDropMode = .optionClick
        default: config.lureDropMode = .manualOnly
        }
        config.windowLayerMode = (layerModePopup.indexOfSelectedItem == 0) ? .floating : .desktop
        config.forestAreaMode = (areaModePopup.indexOfSelectedItem == 0) ? .dockStrip : .fullScreen
        config.enableBayesianHome = (bayesCheckbox.state == .on)
        config.enableSleepSchedule = (sleepCheckbox.state == .on)
        config.enableAmbientEffects = (ambientCheckbox.state == .on)
        config.enableNaturalBehaviors = (behaviorCheckbox.state == .on)
        config.enableMouseReaction = (mouseReactionCheckbox.state == .on)
        commitConfig(rebuildCreatures: false)
    }

    @objc private func speciesSelected() {
        if let key = speciesPopup.selectedItem?.representedObject as? String {
            selectedSpeciesKey = key
        }
        loadSelectedSpeciesIntoControls()
    }

    @objc private func speciesEdited() {
        let hex = colorWell.color.hexString
        var needRebuild = false
        if selectedSpeciesKey.hasPrefix("main:"), let idx = Int(selectedSpeciesKey.dropFirst(5)), idx < config.species.count {
            config.species[idx].count = countSlider.integerValue
            config.species[idx].colorHex = hex
            config.species[idx].wakeHour = wakePopup.indexOfSelectedItem
            config.species[idx].sleepHour = sleepPopup.indexOfSelectedItem
            needRebuild = true
        } else {
            switch selectedSpeciesKey {
            case "extra:spore_lantern":
                config.sporeLanternCount = countSlider.integerValue
                config.sporeLanternColorHex = hex
            case "extra:hedgehog":
                config.hedgehogCount = countSlider.integerValue
                config.hedgehogColorHex = hex
            case "extra:owl":
                config.owlCount = countSlider.integerValue
                config.owlColorHex = hex
            case "extra:shooting_star":
                config.shootingStarCount = countSlider.integerValue
                config.shootingStarColorHex = hex
            default:
                break
            }
        }

        speciesPopup.selectedItem?.title = popupDisplayTitle(forKey: selectedSpeciesKey)
        loadSelectedSpeciesIntoControls()
        commitConfig(rebuildCreatures: needRebuild)
    }

    @objc private func dropLureClicked() {
        onDropSpiritLure()
    }

    @objc private func resetBayesClicked() {
        config.memory = BayesianMemoryState.empty()
        commitConfig(rebuildCreatures: false)
        updateBayesianLabel()
    }

    @objc private func resetDefaultClicked() {
        let currentLang = config.language
        config = AppConfig.defaultConfig()
        config.language = currentLang
        commitConfig(rebuildCreatures: true)
        refreshAllTextAndValues()
    }

    private func commitConfig(rebuildCreatures: Bool) {
        config.save()
        onConfigChanged(config, rebuildCreatures)
        updateFooterStats()
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Main Application Delegate
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var config = AppConfig.load()
    private var statusItem: NSStatusItem!
    private var forestWindow: NSWindow!
    private var forestEngine: ForestEngine!
    private var forestView: ForestView!
    private var animTimer: Timer?
    private var currentAnimFPS: Double = 0
    private var lastStepTime: CFTimeInterval = CACurrentMediaTime()
    private var lastMouseScreenLoc: NSPoint = NSEvent.mouseLocation
    private var screensAsleep: Bool = false
    private var mouseMonitor: Any?
    private var homeTracker = BayesianHomeTracker()
    private var panelController: ControlPanelController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupForestWindow()
        setupStatusBar()
        setupMouseMonitor()
        setupBayesianTracker()
        updateAnimationTimerState()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(screensDidSleep),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(screensDidWake),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        config.save()
        animTimer?.invalidate()
        homeTracker.stop()
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        if let m = mouseMonitor {
            NSEvent.removeMonitor(m)
        }
    }

    private func computeForestFrame() -> NSRect {
        guard let screen = NSScreen.screens.first else {
            return NSRect(x: 0, y: 60, width: 1280, height: 240)
        }
        let vf = screen.visibleFrame
        switch config.forestAreaMode {
        case .dockStrip:
            return NSRect(x: vf.minX, y: vf.minY, width: vf.width, height: min(240, vf.height))
        case .fullScreen:
            return vf
        }
    }

    private func applyWindowAttributes() {
        let frame = computeForestFrame()
        forestWindow.setFrame(frame, display: true)
        forestView.frame = NSRect(origin: .zero, size: frame.size)
        forestEngine.bounds = forestView.bounds

        switch config.windowLayerMode {
        case .floating:
            forestWindow.level = .floating
        case .desktop:
            forestWindow.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        }

        if config.enabled {
            forestWindow.orderFrontRegardless()
            forestEngine.rebuildAmbientIfNeeded()
            forestView.syncVectorLayers()
        } else {
            forestWindow.orderOut(nil)
        }
    }

    private func setupForestWindow() {
        let frame = computeForestFrame()
        forestWindow = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        forestWindow.isOpaque = false
        forestWindow.backgroundColor = .clear
        forestWindow.hasShadow = false
        forestWindow.ignoresMouseEvents = true
        forestWindow.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        forestEngine = ForestEngine(bounds: NSRect(origin: .zero, size: frame.size), config: config)
        forestView = ForestView(frame: NSRect(origin: .zero, size: frame.size), engine: forestEngine)
        forestWindow.contentView = forestView

        applyWindowAttributes()
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = makeMenuBarForestIcon()
        statusItem.button?.imagePosition = .imageOnly
        rebuildStatusMenu()
    }

    private func rebuildStatusMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()

        let openItem = NSMenuItem(
            title: l.t("Mở Bảng Điều Khiển...", "Open Control Panel..."),
            action: #selector(openControlPanel),
            keyEquivalent: ","
        )
        openItem.target = self
        menu.addItem(openItem)

        let lureItem = NSMenuItem(
            title: l.t("Thả đốm sáng ngay", "Drop Spirit Light Now"),
            action: #selector(dropRandomLure),
            keyEquivalent: "f"
        )
        lureItem.target = self
        menu.addItem(lureItem)

        let toggleItem = NSMenuItem(
            title: config.enabled ? l.t("Tạm ẩn rừng đêm", "Pause / Hide Forest") : l.t("Hiện rừng đêm", "Show Forest"),
            action: #selector(toggleEnabled),
            keyEquivalent: "h"
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: l.t("Thoát MacForest", "Quit MacForest"),
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func setupMouseMonitor() {
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            guard let self = self, self.config.enabled else { return }
            let clickLoc = NSEvent.mouseLocation
            if let panelWin = self.panelController?.window, panelWin.isVisible, panelWin.frame.contains(clickLoc) {
                return
            }

            switch self.config.lureDropMode {
            case .manualOnly:
                return
            case .optionClick:
                guard event.modifierFlags.contains(.option) else { return }
            case .desktopClick:
                guard self.isClickOnEmptyDesktop(at: clickLoc) else { return }
            }

            guard let win = self.forestWindow, let view = self.forestView, win.frame.contains(clickLoc) else { return }
            let winPt = win.convertPoint(fromScreen: clickLoc)
            let local = view.convert(winPt, from: nil)
            let localY = min(max(local.y, 26), view.bounds.height - 14)
            if local.x >= 0 && local.x <= view.bounds.width {
                self.forestEngine.dropSpiritLure(at: NSPoint(x: local.x, y: localY), count: 1)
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

    private func setupBayesianTracker() {
        homeTracker.start(
            configProvider: { [weak self] in self?.config ?? AppConfig.defaultConfig() },
            configUpdater: { [weak self] newMem in
                guard let self = self else { return }
                self.config.memory = newMem
                self.forestEngine.config.memory = newMem
            }
        )
        homeTracker.onUpdate = { [weak self] in
            guard let self = self else { return }
            self.panelController?.syncExternalConfig(self.config)
        }
    }

    private func desiredAnimationFPS() -> Double {
        if !forestEngine.lures.isEmpty || forestEngine.creatures.contains(where: { $0.isAttractedToLure }) {
            return 30.0
        }
        if !forestEngine.creatures.isEmpty && forestEngine.creatures.allSatisfy({ $0.isSleeping }) && forestEngine.sparks.isEmpty && !forestEngine.showerActive {
            return 8.0
        }
        if forestEngine.showerActive || forestEngine.config.species.contains(where: { sp in
            guard sp.count > 0 && sp.speed >= 1.7 else { return false }
            return forestEngine.creatures.contains(where: { !$0.isSleeping && $0.speciesIndex < forestEngine.config.species.count && forestEngine.config.species[$0.speciesIndex].id == sp.id })
        }) {
            return 22.0
        }
        return 18.0
    }

    private func updateAnimationTimerState() {
        if screensAsleep || !config.enabled {
            animTimer?.invalidate()
            animTimer = nil
            currentAnimFPS = 0
            return
        }
        let targetFPS = desiredAnimationFPS()
        if animTimer != nil && abs(targetFPS - currentAnimFPS) < 0.1 {
            return
        }
        scheduleAnimationTimer(fps: targetFPS)
    }

    private func scheduleAnimationTimer(fps: Double) {
        animTimer?.invalidate()
        currentAnimFPS = fps
        let interval = 1.0 / fps
        lastStepTime = CACurrentMediaTime()
        lastMouseScreenLoc = NSEvent.mouseLocation
        let t = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self, self.config.enabled, !self.screensAsleep else { return }
            let now = CACurrentMediaTime()
            let dt = min(0.15, max(0.005, now - self.lastStepTime))
            self.lastStepTime = now

            var localMouse: NSPoint? = nil
            var mouseSpeed: CGFloat = 0
            if self.config.enableMouseReaction {
                let mouseLoc = NSEvent.mouseLocation
                let mdx = mouseLoc.x - self.lastMouseScreenLoc.x
                let mdy = mouseLoc.y - self.lastMouseScreenLoc.y
                mouseSpeed = hypot(mdx, mdy) / CGFloat(dt)
                self.lastMouseScreenLoc = mouseLoc
                let wf = self.forestWindow.frame
                let lx = mouseLoc.x - wf.minX
                let ly = mouseLoc.y - wf.minY
                if lx >= 0 && lx <= wf.width && ly >= 0 && ly <= wf.height {
                    localMouse = NSPoint(x: lx, y: ly)
                }
            }

            self.forestEngine.step(dt: dt, mousePoint: localMouse, mouseSpeed: mouseSpeed)
            self.forestView.syncVectorLayers()
            self.updateAnimationTimerState()
        }
        t.tolerance = interval * 0.2
        RunLoop.main.add(t, forMode: .common)
        animTimer = t
    }

    @objc private func screensDidSleep() {
        screensAsleep = true
        updateAnimationTimerState()
    }

    @objc private func screensDidWake() {
        screensAsleep = false
        lastStepTime = CACurrentMediaTime()
        forestView.syncVectorLayers()
        updateAnimationTimerState()
    }

    @objc private func screenParametersChanged() {
        applyWindowAttributes()
        forestEngine.rebuildAmbient()
        forestEngine.rebuildExtraLife()
        forestEngine.rebuildCreatures()
        forestView.syncVectorLayers()
    }

    @objc private func openControlPanel() {
        if panelController == nil {
            panelController = ControlPanelController(
                config: config,
                onConfigChanged: { [weak self] newConfig, rebuild in
                    guard let self = self else { return }
                    self.config = newConfig
                    self.forestEngine.updateConfig(newConfig, rebuild: rebuild)
                    self.applyWindowAttributes()
                    self.rebuildStatusMenu()
                    self.updateAnimationTimerState()
                },
                onDropSpiritLure: { [weak self] in
                    self?.dropRandomLure()
                }
            )
        }
        panelController?.syncExternalConfig(config)
        panelController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func dropRandomLure() {
        guard config.enabled else { return }
        let w = max(forestView.bounds.width, 200)
        let h = max(forestView.bounds.height, 140)
        forestEngine.dropSpiritLure(at: NSPoint(x: CGFloat.random(in: 80...(w - 80)), y: CGFloat.random(in: (h * 0.35)...(h * 0.78))), count: 1)
        updateAnimationTimerState()
    }

    @objc private func toggleEnabled() {
        config.enabled.toggle()
        config.save()
        applyWindowAttributes()
        rebuildStatusMenu()
        updateAnimationTimerState()
        panelController?.syncExternalConfig(config)
        panelController?.refreshAllTextAndValues()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}

// MARK: - Entry Point
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
