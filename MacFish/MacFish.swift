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
            r = 1.0; g = 0.7; b = 0.2
        }
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }

    var hexString: String {
        guard let rgb = self.usingColorSpace(.sRGB) else { return "#FF9F1C" }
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

enum FoodDropMode: String, Codable {
    case desktopClick
    case optionClick
    case manualOnly
}

enum WindowLayerMode: String, Codable {
    case floating
    case desktop
}

enum TankAreaMode: String, Codable {
    case dockStrip
    case fullScreen
}

struct FishSpeciesConfig: Codable {
    var id: String
    var nameVI: String
    var nameEN: String
    var colorHex: String
    var count: Int
    var fontSize: Double
    var speed: Double
    var wakeHour: Int
    var sleepHour: Int

    enum CodingKeys: String, CodingKey {
        case id, nameVI, nameEN, colorHex, count, fontSize, speed, wakeHour, sleepHour
    }

    init(id: String, nameVI: String, nameEN: String, colorHex: String, count: Int, fontSize: Double, speed: Double, wakeHour: Int, sleepHour: Int) {
        self.id = id
        self.nameVI = nameVI
        self.nameEN = nameEN
        self.colorHex = colorHex
        self.count = count
        self.fontSize = fontSize
        self.speed = speed
        self.wakeHour = wakeHour
        self.sleepHour = sleepHour
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let id = try c.decodeIfPresent(String.self, forKey: .id) ?? "goldfish"
        let std = FishSpeciesConfig.standardMetrics(for: id)
        self.id = id
        self.nameVI = try c.decodeIfPresent(String.self, forKey: .nameVI) ?? std.nameVI
        self.nameEN = try c.decodeIfPresent(String.self, forKey: .nameEN) ?? std.nameEN
        self.colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? std.colorHex
        self.count = try c.decodeIfPresent(Int.self, forKey: .count) ?? 2
        // Always normalize size & speed to balanced biological standard
        self.fontSize = std.size
        self.speed = std.speed
        self.wakeHour = try c.decodeIfPresent(Int.self, forKey: .wakeHour) ?? std.wakeHour
        self.sleepHour = try c.decodeIfPresent(Int.self, forKey: .sleepHour) ?? std.sleepHour
    }

    static func standardMetrics(for id: String) -> (nameVI: String, nameEN: String, colorHex: String, size: Double, speed: Double, wakeHour: Int, sleepHour: Int) {
        switch id {
        case "arowana":
            return ("Cá Rồng", "Arowana", "#FF4D6D", 72, 1.15, 8, 23)
        case "manta":
            return ("Cá Đuối", "Manta Ray", "#9B5DE5", 58, 0.95, 14, 4)
        case "puffer":
            return ("Cá Nóc", "Pufferfish", "#AACC00", 38, 1.05, 18, 6)
        case "goldfish":
            return ("Cá Vàng", "Goldfish", "#FFB703", 36, 1.35, 6, 22)
        case "clownfish":
            return ("Cá Hề", "Clownfish", "#FB5607", 26, 1.55, 7, 21)
        case "neon":
            return ("Cá Neon", "Neon Tetra", "#00F5D4", 22, 2.0, 9, 1)
        default:
            return ("Cá Vàng", "Goldfish", "#FFB703", 36, 1.35, 6, 22)
        }
    }

    func displayName(_ lang: AppLanguage) -> String {
        return lang == .vi ? nameVI : nameEN
    }

    func isSleeping(at hour: Int) -> Bool {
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
    var foodDropMode: FoodDropMode
    var windowLayerMode: WindowLayerMode
    var tankAreaMode: TankAreaMode
    var enableBayesianHome: Bool
    var enableSleepSchedule: Bool
    var enableAmbientEffects: Bool
    var enableNaturalBehaviors: Bool
    var enableMouseReaction: Bool
    var jellyfishCount: Int
    var crabCount: Int
    var clamCount: Int
    var baitfishSchoolSize: Int
    var jellyfishColorHex: String
    var crabColorHex: String
    var clamColorHex: String
    var baitfishColorHex: String
    var species: [FishSpeciesConfig]
    var memory: BayesianMemoryState

    enum CodingKeys: String, CodingKey {
        case language
        case enabled
        case foodDropMode
        case windowLayerMode
        case tankAreaMode
        case enableBayesianHome
        case enableSleepSchedule
        case enableAmbientEffects
        case enableNaturalBehaviors
        case enableMouseReaction
        case jellyfishCount
        case crabCount
        case clamCount
        case baitfishSchoolSize
        case jellyfishColorHex
        case crabColorHex
        case clamColorHex
        case baitfishColorHex
        case species
        case memory
    }

    init(language: AppLanguage,
         enabled: Bool,
         foodDropMode: FoodDropMode,
         windowLayerMode: WindowLayerMode,
         tankAreaMode: TankAreaMode,
         enableBayesianHome: Bool,
         enableSleepSchedule: Bool,
         enableAmbientEffects: Bool,
         enableNaturalBehaviors: Bool,
         enableMouseReaction: Bool,
         jellyfishCount: Int,
         crabCount: Int,
         clamCount: Int,
         baitfishSchoolSize: Int,
         jellyfishColorHex: String,
         crabColorHex: String,
         clamColorHex: String,
         baitfishColorHex: String,
         species: [FishSpeciesConfig],
         memory: BayesianMemoryState) {
        self.language = language
        self.enabled = enabled
        self.foodDropMode = foodDropMode
        self.windowLayerMode = windowLayerMode
        self.tankAreaMode = tankAreaMode
        self.enableBayesianHome = enableBayesianHome
        self.enableSleepSchedule = enableSleepSchedule
        self.enableAmbientEffects = enableAmbientEffects
        self.enableNaturalBehaviors = enableNaturalBehaviors
        self.enableMouseReaction = enableMouseReaction
        self.jellyfishCount = jellyfishCount
        self.crabCount = crabCount
        self.clamCount = clamCount
        self.baitfishSchoolSize = baitfishSchoolSize
        self.jellyfishColorHex = jellyfishColorHex
        self.crabColorHex = crabColorHex
        self.clamColorHex = clamColorHex
        self.baitfishColorHex = baitfishColorHex
        self.species = species
        self.memory = memory
    }

    init(from decoder: Decoder) throws {
        let def = AppConfig.defaultConfig()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        self.enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        self.foodDropMode = try container.decodeIfPresent(FoodDropMode.self, forKey: .foodDropMode) ?? def.foodDropMode
        self.windowLayerMode = try container.decodeIfPresent(WindowLayerMode.self, forKey: .windowLayerMode) ?? def.windowLayerMode
        self.tankAreaMode = try container.decodeIfPresent(TankAreaMode.self, forKey: .tankAreaMode) ?? def.tankAreaMode
        self.enableBayesianHome = try container.decodeIfPresent(Bool.self, forKey: .enableBayesianHome) ?? def.enableBayesianHome
        self.enableSleepSchedule = try container.decodeIfPresent(Bool.self, forKey: .enableSleepSchedule) ?? def.enableSleepSchedule
        self.enableAmbientEffects = try container.decodeIfPresent(Bool.self, forKey: .enableAmbientEffects) ?? true
        self.enableNaturalBehaviors = try container.decodeIfPresent(Bool.self, forKey: .enableNaturalBehaviors) ?? true
        self.enableMouseReaction = try container.decodeIfPresent(Bool.self, forKey: .enableMouseReaction) ?? true
        self.jellyfishCount = min(8, max(0, try container.decodeIfPresent(Int.self, forKey: .jellyfishCount) ?? def.jellyfishCount))
        self.crabCount = min(4, max(0, try container.decodeIfPresent(Int.self, forKey: .crabCount) ?? def.crabCount))
        self.clamCount = min(4, max(0, try container.decodeIfPresent(Int.self, forKey: .clamCount) ?? def.clamCount))
        self.baitfishSchoolSize = min(30, max(0, try container.decodeIfPresent(Int.self, forKey: .baitfishSchoolSize) ?? def.baitfishSchoolSize))
        self.jellyfishColorHex = try container.decodeIfPresent(String.self, forKey: .jellyfishColorHex) ?? def.jellyfishColorHex
        self.crabColorHex = try container.decodeIfPresent(String.self, forKey: .crabColorHex) ?? def.crabColorHex
        self.clamColorHex = try container.decodeIfPresent(String.self, forKey: .clamColorHex) ?? def.clamColorHex
        self.baitfishColorHex = try container.decodeIfPresent(String.self, forKey: .baitfishColorHex) ?? def.baitfishColorHex
        let decodedSpecies = try container.decodeIfPresent([FishSpeciesConfig].self, forKey: .species)
        self.species = (decodedSpecies?.isEmpty == false) ? decodedSpecies! : def.species
        self.memory = try container.decodeIfPresent(BayesianMemoryState.self, forKey: .memory) ?? def.memory
    }

    static func defaultConfig() -> AppConfig {
        return AppConfig(
            language: .vi,
            enabled: true,
            foodDropMode: .desktopClick,
            windowLayerMode: .desktop,
            tankAreaMode: .fullScreen,
            enableBayesianHome: true,
            enableSleepSchedule: true,
            enableAmbientEffects: true,
            enableNaturalBehaviors: true,
            enableMouseReaction: true,
            jellyfishCount: 3,
            crabCount: 2,
            clamCount: 2,
            baitfishSchoolSize: 14,
            jellyfishColorHex: "#38BDF8",
            crabColorHex: "#F97316",
            clamColorHex: "#C084FC",
            baitfishColorHex: "#7DD3FC",
            species: [
                FishSpeciesConfig(
                    id: "goldfish", nameVI: "Cá Vàng", nameEN: "Goldfish",
                    colorHex: "#FFB703", count: 3, fontSize: 36, speed: 1.35,
                    wakeHour: 6, sleepHour: 22
                ),
                FishSpeciesConfig(
                    id: "clownfish", nameVI: "Cá Hề", nameEN: "Clownfish",
                    colorHex: "#FB5607", count: 3, fontSize: 26, speed: 1.55,
                    wakeHour: 7, sleepHour: 21
                ),
                FishSpeciesConfig(
                    id: "neon", nameVI: "Cá Neon", nameEN: "Neon Tetra",
                    colorHex: "#00F5D4", count: 8, fontSize: 22, speed: 2.0,
                    wakeHour: 9, sleepHour: 1
                ),
                FishSpeciesConfig(
                    id: "manta", nameVI: "Cá Đuối", nameEN: "Manta Ray",
                    colorHex: "#9B5DE5", count: 1, fontSize: 58, speed: 0.95,
                    wakeHour: 14, sleepHour: 4
                ),
                FishSpeciesConfig(
                    id: "arowana", nameVI: "Cá Rồng", nameEN: "Arowana",
                    colorHex: "#FF4D6D", count: 1, fontSize: 72, speed: 1.15,
                    wakeHour: 8, sleepHour: 23
                ),
                FishSpeciesConfig(
                    id: "puffer", nameVI: "Cá Nóc", nameEN: "Pufferfish",
                    colorHex: "#AACC00", count: 2, fontSize: 38, speed: 1.05,
                    wakeHour: 18, sleepHour: 6
                )
            ],
            memory: BayesianMemoryState.empty()
        )
    }

    static var configURL: URL {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("MacFish", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent("config.json")
    }

    static func load() -> AppConfig {
        guard let data = try? Data(contentsOf: configURL),
              let decoded = try? JSONDecoder().decode(AppConfig.self, from: data),
              !decoded.species.isEmpty else {
            return defaultConfig()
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
final class FishEntity {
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
    var isChasingFood: Bool = false
    var puffTimer: Double = 0
    var puffCooldown: Double = 0
    var scatterTimer: Double = 0
    var zTimer: Double = 0
    var homeSeaweedIndex: Int = 0
    var excursionTimer: Double = 0
    var nextGulpTimer: Double = Double.random(in: 22...48)
    var gulpState: Int = 0 // 0: normal, 1: surfacing, 2: pausing at surface
    var gulpPauseTimer: Double = 0
    var wavePhase: Double = Double.random(in: 0...6.28)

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
        self.homeSeaweedIndex = indexHint
    }
}

final class FoodPellet {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var age: Double = 0
    var eaten: Bool = false

    init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
        self.vx = CGFloat.random(in: -12...12)
        self.vy = CGFloat.random(in: -34 ... -20)
    }
}

final class BubbleParticle {
    var x: CGFloat
    var y: CGFloat
    var vy: CGFloat
    var alpha: CGFloat
    var symbol: String
    var fontSize: CGFloat

    init(x: CGFloat, y: CGFloat, symbol: String, fontSize: CGFloat = 11) {
        self.x = x
        self.y = y
        self.vy = CGFloat.random(in: 18...32)
        self.alpha = 0.9
        self.symbol = symbol
        self.fontSize = fontSize
    }
}

// MARK: - Ambient Underwater Ecosystem Entities
struct SeaweedCluster {
    var x: CGFloat
    var width: CGFloat
    var height: CGFloat
    var variant: Int
    var phaseOffset: Int
    var opacity: Float
}

final class AmbientBubble {
    var x: CGFloat
    var y: CGFloat
    var vy: CGFloat
    var scale: CGFloat
    var alpha: CGFloat
    var swayPhase: CGFloat

    init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
        self.vy = CGFloat.random(in: 18...32)
        self.scale = CGFloat.random(in: 0.55...0.95)
        self.alpha = CGFloat.random(in: 0.45...0.78)
        self.swayPhase = CGFloat.random(in: 0...6.28)
    }
}

final class MarineSnowParticle {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var size: CGFloat
    var phase: Double
    var isSeaweedSpore: Bool
    var originX: CGFloat
    var originY: CGFloat
    var age: Double = 0
    var maxAge: Double = 4.0

    init(x: CGFloat, y: CGFloat, isSeaweedSpore: Bool = false) {
        self.x = x
        self.y = y
        self.originX = x
        self.originY = y
        self.isSeaweedSpore = isSeaweedSpore
        if isSeaweedSpore {
            self.vx = CGFloat.random(in: -3.0...3.0)
            self.vy = CGFloat.random(in: 8.0...14.0)
            self.size = CGFloat.random(in: 3.0...4.8)
            self.maxAge = Double.random(in: 2.8...4.6)
            self.age = Double.random(in: 0...self.maxAge)
        } else {
            self.vx = CGFloat.random(in: 2.0...6.5)
            self.vy = CGFloat.random(in: 4.5...10.5)
            self.size = CGFloat.random(in: 4.0...9.0)
        }
        self.phase = Double.random(in: 0...6.28)
    }
}

final class SurfaceRipple {
    var x: CGFloat
    var y: CGFloat
    var age: Double = 0
    let duration: Double = 1.2

    init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
    }
}

final class JellyfishEntity {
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
        self.scale = CGFloat.random(in: 0.80...1.15)
        self.phase = Double.random(in: 0...6.28)
        self.isActive = isActive
        self.respawnTimer = respawnTimer
    }
}

final class CrabEntity {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat = 0
    var dir: CGFloat = 1
    var scale: CGFloat
    var frameIndex: Int = 0
    var animAccum: Double = 0
    var stateTimer: Double
    var isPaused: Bool = false
    var scaredTimer: Double = 0

    init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
        self.dir = Bool.random() ? 1 : -1
        self.scale = CGFloat.random(in: 0.88...1.12)
        self.stateTimer = Double.random(in: 3.0...7.0)
        self.vx = dir * CGFloat.random(in: 24...34)
    }
}

final class ClamEntity {
    var x: CGFloat
    var y: CGFloat
    var scale: CGFloat
    var openProgress: Double = 0
    var state: Int = 0 // 0: closed, 1: opening, 2: open, 3: closing
    var timer: Double
    var bubbleReleased: Bool = false
    var sparklePhase: Double = Double.random(in: 0...6.28)

    init(x: CGFloat, y: CGFloat, initialDelay: Double) {
        self.x = x
        self.y = y
        self.scale = CGFloat.random(in: 0.92...1.08)
        self.timer = initialDelay
    }
}

final class StarfishEntity {
    let x: CGFloat
    let y: CGFloat
    let variant: Int
    let scale: CGFloat
    let rotation: CGFloat

    init(x: CGFloat, y: CGFloat, variant: Int) {
        self.x = x
        self.y = y
        self.variant = variant
        self.scale = CGFloat.random(in: 0.86...1.08)
        self.rotation = CGFloat.random(in: -0.45...0.45)
    }
}

final class BaitfishEntity {
    var x: CGFloat = 0
    var y: CGFloat = 0
    var offsetX: CGFloat
    var offsetY: CGFloat
    var phase: Double
    var scale: CGFloat
    var frameOffset: Int

    init(offsetX: CGFloat, offsetY: CGFloat, frameOffset: Int) {
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.phase = Double.random(in: 0...6.28)
        self.scale = CGFloat.random(in: 0.88...1.14)
        self.frameOffset = frameOffset
    }
}

// MARK: - Aquarium Simulation Engine (Vector CoreGraphics + Sprite Cache)
final class AquariumEngine {
    var fishes: [FishEntity] = []
    var pellets: [FoodPellet] = []
    var bubbles: [BubbleParticle] = []
    var seaweeds: [SeaweedCluster] = []
    var ambientBubbles: [AmbientBubble] = []
    var marineSnow: [MarineSnowParticle] = []
    var ripples: [SurfaceRipple] = []
    var jellyfishes: [JellyfishEntity] = []
    var crabs: [CrabEntity] = []
    var clams: [ClamEntity] = []
    var baitfish: [BaitfishEntity] = []
    var starfishes: [StarfishEntity] = []
    var baitfishActive: Bool = false
    var baitfishDir: CGFloat = 1
    var baitfishFrameIndex: Int = 0
    private var baitfishHeadX: CGFloat = 0
    private var baitfishBaseY: CGFloat = 200
    private var baitfishSpeed: CGFloat = 175
    private var baitfishTimer: Double = 24.0
    private var baitfishAnimAccum: Double = 0
    private var neonWaypoint: NSPoint = NSPoint(x: 400, y: 240)
    private var neonWaypointZone: Int = 0
    private var neonWaypointTimer: Double = 8.0
    var seaweedFrameIndex: Int = 0
    private var seaweedAnimAccum: Double = 0
    private var ventTimers: [Double] = [1.4, 2.3]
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
        let fin: CGColor
        let outline: CGColor
    }
    private static var paletteCache: [String: VectorPalette] = [:]
    private struct SpriteCacheKey: Hashable {
        let speciesId: String
        let colorHex: String
        let fontSizeKey: Int
        let phaseBucket: Int
        let sleeping: Bool
        let puffed: Bool
    }
    struct CachedFishSprite {
        let image: CGImage
        let drawRect: CGRect
        let anchorPoint: CGPoint
    }
    private static var spriteCache: [SpriteCacheKey: CachedFishSprite] = [:]
    private static var cachedPelletCGImage: CGImage?
    private static var cachedBubbleCGImage: CGImage?
    private static var cachedZCGImages: [String: CGImage] = [:]
    private static var cachedSeaweedFrames: [[CGImage]] = []
    private static var cachedPlanktonCGImage: CGImage?
    private static var cachedRippleCGImage: CGImage?
    private static var cachedJellyfishFrames: [[CGImage]] = []
    private static var cachedJellyfishColorKey: String = ""
    private static var cachedCrabFrames: [CGImage] = []
    private static var cachedCrabColorKey: String = ""
    private static var cachedClamFrames: [CGImage] = []
    private static var cachedClamColorKey: String = ""
    private static var cachedBaitfishFrames: [CGImage] = []
    private static var cachedBaitfishColorKey: String = ""
    private static var cachedStarfishFrames: [CGImage] = []
    private static var cachedSparkleCGImage: CGImage?

    private static let nativeColorSpace: CGColorSpace = {
        return NSScreen.screens.first?.colorSpace?.cgColorSpace ?? CGColorSpaceCreateDeviceRGB()
    }()
    private static let nativeBitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    private static let shadowCGColor = NSColor.black.withAlphaComponent(0.18).cgColor
    private static let pelletFillColor = NSColor(srgbRed: 0.94, green: 0.69, blue: 0.22, alpha: 1.0).cgColor
    private static let pelletStrokeColor = NSColor(srgbRed: 0.36, green: 0.22, blue: 0.05, alpha: 0.72).cgColor
    private static let pelletHighlightColor = NSColor(srgbRed: 1.0, green: 0.97, blue: 0.82, alpha: 0.92).cgColor
    private static let bubbleFillColor = NSColor(srgbRed: 0.82, green: 0.95, blue: 1.0, alpha: 0.18).cgColor
    private static let bubbleStrokeColor = NSColor(srgbRed: 0.88, green: 0.97, blue: 1.0, alpha: 0.78).cgColor
    private static let bubbleHighlightColor = NSColor.white.withAlphaComponent(0.9).cgColor
    private static let eyeScleraColor = NSColor(srgbRed: 0.97, green: 0.98, blue: 1.0, alpha: 0.96).cgColor
    private static let eyePupilColor = NSColor(srgbRed: 0.07, green: 0.10, blue: 0.15, alpha: 0.96).cgColor
    private static let eyeRimColor = NSColor(srgbRed: 0.10, green: 0.12, blue: 0.18, alpha: 0.55).cgColor
    private static let eyeHighlightColor = NSColor.white.cgColor
    private static let whiteBandColor = NSColor(srgbRed: 0.99, green: 0.98, blue: 0.95, alpha: 0.96).cgColor
    private static let clownTrimColor = NSColor(srgbRed: 0.10, green: 0.10, blue: 0.12, alpha: 0.82).cgColor
    private static let neonCoralColor = NSColor(srgbRed: 1.0, green: 0.34, blue: 0.38, alpha: 0.92).cgColor

    init(bounds: NSRect, config: AppConfig) {
        self.bounds = bounds
        self.config = config
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        self.neonWaypoint = NSPoint(x: w * 0.20, y: h * 0.5)
        rebuildAmbient()
        rebuildSeaLife()
        rebuildFishes()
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
        let darkNS = baseNS.darker(by: 0.30)
        let lightNS = baseNS.lighter(by: 0.34)
        let bellyNS = baseNS.lighter(by: 0.62)
        let finNS = baseNS.lighter(by: 0.18).withAlphaComponent(0.74)
        let outlineNS = baseNS.darker(by: 0.52).withAlphaComponent(0.68)
        let p = VectorPalette(
            base: baseNS.cgColor,
            dark: darkNS.cgColor,
            light: lightNS.cgColor,
            belly: bellyNS.cgColor,
            fin: finNS.cgColor,
            outline: outlineNS.cgColor
        )
        paletteCache[hex] = p
        return p
    }

    func updateConfig(_ newConfig: AppConfig, rebuild: Bool = true) {
        let seaLifeChanged =
            newConfig.jellyfishCount != config.jellyfishCount ||
            newConfig.crabCount != config.crabCount ||
            newConfig.clamCount != config.clamCount ||
            newConfig.baitfishSchoolSize != config.baitfishSchoolSize ||
            newConfig.enabled != config.enabled
        self.config = newConfig
        AquariumEngine.pruneSpriteCache(for: newConfig)
        if rebuild {
            rebuildFishes()
        }
        if rebuild || seaLifeChanged {
            rebuildSeaLife()
        }
        if !newConfig.enableAmbientEffects {
            ambientBubbles.removeAll(keepingCapacity: true)
            ripples.removeAll(keepingCapacity: true)
        } else if seaweeds.isEmpty || marineSnow.isEmpty {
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
        seaweeds = [
            SeaweedCluster(x: w * 0.06, width: 88, height: 210 * scaleFactor, variant: 0, phaseOffset: 0, opacity: 0.90),
            SeaweedCluster(x: w * 0.13, width: 76, height: 165 * scaleFactor, variant: 1, phaseOffset: 3, opacity: 0.82),
            SeaweedCluster(x: w * 0.43, width: 64, height: 132 * scaleFactor, variant: 1, phaseOffset: 5, opacity: 0.78),
            SeaweedCluster(x: w * 0.57, width: 68, height: 142 * scaleFactor, variant: 0, phaseOffset: 7, opacity: 0.80),
            SeaweedCluster(x: w * 0.84, width: 78, height: 175 * scaleFactor, variant: 1, phaseOffset: 2, opacity: 0.84),
            SeaweedCluster(x: w * 0.92, width: 92, height: 220 * scaleFactor, variant: 0, phaseOffset: 6, opacity: 0.92)
        ]

        var snow: [MarineSnowParticle] = (0..<40).map { _ in
            MarineSnowParticle(
                x: CGFloat.random(in: 12...(w - 12)),
                y: CGFloat.random(in: 12...(h - 12)),
                isSeaweedSpore: false
            )
        }
        // Subtle bioluminescent spores rising from seaweed tips
        for sw in seaweeds {
            snow.append(MarineSnowParticle(
                x: sw.x + CGFloat.random(in: -14...14),
                y: sw.height * 0.88,
                isSeaweedSpore: true
            ))
        }
        marineSnow = snow
        ambientBubbles.removeAll(keepingCapacity: true)
        ripples.removeAll(keepingCapacity: true)
        for c in crabs {
            c.x = min(max(c.x, 30), w - 30)
        }
        repositionClamsAvoidingSeaweed(width: w)
        rebuildStarfishes(width: w)
    }

    private func rebuildStarfishes(width w: CGFloat) {
        var next: [StarfishEntity] = []
        let candidateFracs: [CGFloat] = [0.22, 0.65, 0.77]
        for (i, frac) in candidateFracs.enumerated() {
            var sx = max(36, min(w - 36, w * frac))
            for _ in 0..<8 {
                let hitsSeaweed = seaweeds.contains { abs($0.x - sx) < 48 }
                let hitsClam = clams.contains { abs($0.x - sx) < 52 }
                let hitsStar = next.contains { abs($0.x - sx) < 52 }
                if !hitsSeaweed && !hitsClam && !hitsStar { break }
                sx = CGFloat.random(in: max(40, w * 0.08)...max(60, w * 0.92))
            }
            next.append(StarfishEntity(x: sx, y: CGFloat.random(in: 8...14), variant: i % 2))
        }
        starfishes = next
    }

    private func clampSeabedX(candidatesWidth w: CGFloat, index: Int, count: Int) -> CGFloat {
        let frac = (Double(index) + 0.5) / Double(max(1, count))
        var bestX = max(44, min(w - 44, w * CGFloat(frac)))
        for attempt in 0..<8 {
            let candidate: CGFloat
            if attempt == 0 {
                candidate = bestX
            } else {
                candidate = CGFloat.random(in: max(44, w * 0.06)...max(60, w * 0.94))
            }
            let hitsSeaweed = seaweeds.contains { abs($0.x - candidate) < 62 }
            let hitsOtherClam = clams.contains { abs($0.x - candidate) < 70 }
            if !hitsSeaweed && !hitsOtherClam {
                return candidate
            }
        }
        // Fallback safe spot away from seaweed
        let safeZones: [CGFloat] = [w * 0.24, w * 0.72, w * 0.34, w * 0.66]
        bestX = safeZones[index % safeZones.count]
        return max(44, min(w - 44, bestX))
    }

    private func repositionClamsAvoidingSeaweed(width w: CGFloat) {
        for (i, c) in clams.enumerated() {
            if seaweeds.contains(where: { abs($0.x - c.x) < 52 }) || c.x < 36 || c.x > w - 36 {
                c.x = clampSeabedX(candidatesWidth: w, index: i, count: max(1, clams.count))
            }
        }
    }

    func rebuildSeaLife() {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)

        // 1. Jellyfish (density 0..8)
        let jTarget = min(8, max(0, config.jellyfishCount))
        if jellyfishes.count > jTarget {
            jellyfishes.removeLast(jellyfishes.count - jTarget)
        } else {
            while jellyfishes.count < jTarget {
                let idx = jellyfishes.count
                let startActive = idx < max(1, (jTarget + 1) / 2)
                let jx = CGFloat.random(in: max(40, w * 0.06)...max(60, w * 0.94))
                let jy = startActive ? CGFloat.random(in: (h * 0.16)...max(h * 0.22, h * 0.72)) : -24
                jellyfishes.append(JellyfishEntity(
                    x: jx,
                    y: jy,
                    variant: idx % 2,
                    isActive: startActive,
                    respawnTimer: startActive ? 0 : Double.random(in: 2.0...5.0)
                ))
            }
        }

        // 2. Crabs (0..4)
        let crTarget = min(4, max(0, config.crabCount))
        if crabs.count > crTarget {
            crabs.removeLast(crabs.count - crTarget)
        } else {
            while crabs.count < crTarget {
                let cx = CGFloat.random(in: max(40, w * 0.08)...max(60, w * 0.92))
                let cy = CGFloat.random(in: 14...24)
                crabs.append(CrabEntity(x: cx, y: cy))
            }
        }

        // 3. Pearl Clams (0..4)
        let clTarget = min(4, max(0, config.clamCount))
        if clams.count > clTarget {
            clams.removeLast(clams.count - clTarget)
        } else {
            while clams.count < clTarget {
                let idx = clams.count
                let cx = clampSeabedX(candidatesWidth: w, index: idx, count: clTarget)
                let cy = CGFloat.random(in: 12...18)
                let delay = (idx == 0) ? Double.random(in: 8.0...16.0) : Double.random(in: 18.0...40.0)
                clams.append(ClamEntity(x: cx, y: cy, initialDelay: delay))
            }
        }

        // 4. Baitfish school (0..30 per school)
        let bfTarget = min(30, max(0, config.baitfishSchoolSize))
        if bfTarget == 0 {
            baitfish.removeAll(keepingCapacity: true)
            baitfishActive = false
        } else if baitfish.count != bfTarget {
            var nextBf: [BaitfishEntity] = []
            for i in 0..<bfTarget {
                let row = i / 5
                let col = i % 5
                let ox = -CGFloat(col) * CGFloat.random(in: 16...24) + CGFloat.random(in: -5...5)
                let oy = (CGFloat(row) - CGFloat(bfTarget) / 10.0) * 14.0 + CGFloat.random(in: -6...6)
                nextBf.append(BaitfishEntity(offsetX: ox, offsetY: oy, frameOffset: i % 6))
            }
            baitfish = nextBf
            if !baitfishActive {
                baitfishTimer = min(baitfishTimer, Double.random(in: 22.0...45.0))
            }
        }
    }

    func launchBaitfishSchoolNow() {
        guard !baitfish.isEmpty else { return }
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        baitfishDir = Bool.random() ? 1 : -1
        baitfishHeadX = baitfishDir > 0 ? -40 : (w + 40)
        baitfishBaseY = CGFloat.random(in: (h * 0.34)...max(h * 0.42, h * 0.80))
        baitfishSpeed = CGFloat.random(in: 160...205)
        baitfishActive = true
    }

    static func pruneSpriteCache(for config: AppConfig) {
        var activeKeys = Set<String>()
        for sp in config.species where sp.count > 0 {
            let sizeKey = max(8, Int(round(sp.fontSize)))
            activeKeys.insert("\(sp.id)|\(sp.colorHex)|\(sizeKey)")
        }
        spriteCache = spriteCache.filter { entry in
            let k = entry.key
            return activeKeys.contains("\(k.speciesId)|\(k.colorHex)|\(k.fontSizeKey)")
        }
        if config.jellyfishColorHex != cachedJellyfishColorKey || config.jellyfishCount == 0 {
            cachedJellyfishFrames.removeAll()
        }
        if config.crabColorHex != cachedCrabColorKey || config.crabCount == 0 {
            cachedCrabFrames.removeAll()
        }
        if config.clamColorHex != cachedClamColorKey || config.clamCount == 0 {
            cachedClamFrames.removeAll()
        }
        if config.baitfishColorHex != cachedBaitfishColorKey || config.baitfishSchoolSize == 0 {
            cachedBaitfishFrames.removeAll()
        }
    }

    func rebuildFishes() {
        var nextFishes: [FishEntity] = []
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        let swCount = max(1, seaweeds.count)
        for (idx, sp) in config.species.enumerated() {
            let existing = fishes.filter { $0.speciesIndex == idx }
            let targetCount = max(0, sp.count)
            for i in 0..<targetCount {
                if i < existing.count {
                    let f = existing[i]
                    f.x = min(max(f.x, 30), w - 30)
                    f.y = min(max(f.y, 24), h - 24)
                    f.homeSeaweedIndex = i % swCount
                    nextFishes.append(f)
                } else {
                    let fx = CGFloat.random(in: 40...(w - 40))
                    let fy: CGFloat
                    if sp.id == "arowana" {
                        fy = CGFloat.random(in: (h * 0.50)...max(h * 0.55, h * 0.86))
                    } else if sp.id == "clownfish" && !seaweeds.isEmpty {
                        let cl = seaweeds[i % swCount]
                        fy = CGFloat.random(in: 24...min(h - 24, max(40, cl.height)))
                    } else {
                        fy = CGFloat.random(in: 28...(h - 28))
                    }
                    let baseSpeed = CGFloat(sp.speed) * 54.0
                    nextFishes.append(FishEntity(x: fx, y: fy, speciesIndex: idx, speed: baseSpeed, indexHint: i % swCount))
                }
            }
        }
        self.fishes = nextFishes
    }

    func dropFood(at point: NSPoint, count: Int = 5) {
        let clampedX = min(max(point.x, 20), max(bounds.width - 20, 20))
        let clampedY = min(max(point.y, 24), max(bounds.height - 10, 24))
        for _ in 0..<count {
            let jitterX = CGFloat.random(in: -22...22)
            let jitterY = CGFloat.random(in: -10...10)
            let px = min(max(clampedX + jitterX, 16), max(bounds.width - 16, 16))
            let py = min(max(clampedY + jitterY, 20), max(bounds.height - 8, 20))
            pellets.append(FoodPellet(x: px, y: py))
        }
        if pellets.count > 80 {
            pellets.removeFirst(pellets.count - 80)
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

    private func pickWideTargetX(for fish: FishEntity, width: CGFloat, margin: CGFloat = 36) -> CGFloat {
        let leftEdge = min(margin, width * 0.04)
        let rightEdge = max(leftEdge + 10, width - leftEdge)
        let spanLeft = max(leftEdge, width * 0.04)
        let spanRight = max(spanLeft + 10, width * 0.96)
        if config.enableBayesianHome && Double.random(in: 0..<1) < 0.25 {
            return sampleBayesianHomeX(width: width)
        }
        // Strongly prefer sweeping across to the opposite side so fish distribute across left, center, and right
        let mid = width * 0.5
        if Double.random(in: 0..<1) < 0.65 {
            if fish.x < mid {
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

        // Update ambient ecosystem
        if config.enableAmbientEffects {
            if seaweeds.isEmpty || marineSnow.isEmpty {
                rebuildAmbient()
            }
            seaweedAnimAccum += dt
            if seaweedAnimAccum >= 0.125 {
                seaweedAnimAccum = seaweedAnimAccum.truncatingRemainder(dividingBy: 0.125)
                seaweedFrameIndex = (seaweedFrameIndex + 1) % 10
            }

            let ventXPositions: [CGFloat] = [w * 0.10, w * 0.88]
            for vIdx in 0..<min(2, ventTimers.count) {
                ventTimers[vIdx] -= dt
                if ventTimers[vIdx] <= 0 {
                    ventTimers[vIdx] = Double.random(in: 1.2...3.0)
                    if ambientBubbles.count < 20 {
                        let count = (ambientBubbles.count < 19 && Bool.random()) ? 2 : 1
                        for _ in 0..<count {
                            ambientBubbles.append(AmbientBubble(
                                x: ventXPositions[vIdx] + CGFloat.random(in: -10...10),
                                y: 10 + CGFloat.random(in: 0...8)
                            ))
                        }
                    }
                }
            }

            for ab in ambientBubbles {
                ab.y += ab.vy * CGFloat(dt)
                ab.swayPhase += CGFloat(dt * 3.0)
                ab.x += sin(ab.swayPhase) * 0.35
                ab.alpha -= CGFloat(dt * 0.17)
            }
            ambientBubbles.removeAll { $0.alpha <= 0.05 || $0.y > h - 6 }

            for m in marineSnow {
                m.phase += dt * 1.15
                if m.isSeaweedSpore {
                    m.age += dt
                    m.x += (m.vx + sin(CGFloat(m.phase)) * 3.0) * CGFloat(dt)
                    m.y += m.vy * CGFloat(dt)
                    if m.age >= m.maxAge || m.y > h - 8 {
                        m.age = 0
                        m.x = m.originX + CGFloat.random(in: -14...14)
                        m.y = m.originY + CGFloat.random(in: -10...6)
                    }
                } else {
                    m.x += (m.vx + sin(CGFloat(m.phase)) * 2.2) * CGFloat(dt)
                    m.y += m.vy * CGFloat(dt)
                    if m.y > h + 6 {
                        m.y = -4
                        m.x = CGFloat.random(in: 8...(w - 8))
                    }
                    if m.x > w + 6 { m.x = -4 }
                    else if m.x < -6 { m.x = w + 4 }
                }
            }

            for r in ripples {
                r.age += dt
            }
            ripples.removeAll { $0.age >= $0.duration }
        }

        // Advance Neon Boids global waypoint sweeping Left <-> Center <-> Right
        neonWaypointTimer -= dt
        if neonWaypointTimer <= 0 {
            neonWaypointTimer = Double.random(in: 6.5...9.5)
            neonWaypointZone = (neonWaypointZone + 1) % 4
            let zoneFracs: [CGFloat] = [0.14, 0.52, 0.86, 0.48]
            let zoneFrac = zoneFracs[neonWaypointZone]
            neonWaypoint = NSPoint(
                x: min(max(w * zoneFrac + CGFloat.random(in: -w * 0.05...w * 0.05), 44), w - 44),
                y: CGFloat.random(in: (h * 0.24)...max(h * 0.34, h * 0.76))
            )
        }

        let fastMouseActive = config.enableMouseReaction && mousePoint != nil && mouseSpeed > 320.0

        // Update 4 Extra Sea Life creatures (ultra-light pooled)
        if config.enabled {
            // 1. Bioluminescent Jellyfish
            for j in jellyfishes {
                if !j.isActive {
                    j.respawnTimer -= dt
                    if j.respawnTimer <= 0 {
                        j.isActive = true
                        j.baseX = CGFloat.random(in: max(36, w * 0.05)...max(60, w * 0.95))
                        j.x = j.baseX
                        j.y = -24
                        j.phase = Double.random(in: 0...6.28)
                        j.frameIndex = 0
                        j.opacity = 0
                    }
                } else {
                    j.phase += dt * 2.6
                    j.animAccum += dt
                    if j.animAccum >= 0.125 {
                        j.animAccum = j.animAccum.truncatingRemainder(dividingBy: 0.125)
                        j.frameIndex = (j.frameIndex + 1) % 10
                    }
                    let pulse = max(0.0, sin(j.phase))
                    let vy = CGFloat(14.0 + pulse * 24.0)
                    j.y += vy * CGFloat(dt)
                    j.x = j.baseX + sin(CGFloat(j.phase * 0.45)) * 18.0
                    j.tilt = sin(CGFloat(j.phase * 0.45)) * 0.14

                    let fadeIn = min(1.0, max(0.0, (j.y + 10.0) / 60.0))
                    let fadeOut = min(1.0, max(0.0, (h + 18.0 - j.y) / 72.0))
                    j.opacity = 0.85 * min(fadeIn, fadeOut)

                    if j.y > h + 28 {
                        j.isActive = false
                        j.respawnTimer = Double.random(in: 2.0...5.0)
                        j.opacity = 0
                    }
                }
            }

            // 2. Seabed Crabs
            for c in crabs {
                if c.scaredTimer > 0 { c.scaredTimer = max(0, c.scaredTimer - dt) }
                if fastMouseActive, let mp = mousePoint, hypot(mp.x - c.x, mp.y - c.y) < 115.0 && c.scaredTimer <= 0 {
                    c.scaredTimer = 1.25
                    c.isPaused = false
                    c.dir = (c.x >= mp.x) ? 1 : -1
                    c.vx = c.dir * 96.0
                }

                c.animAccum += dt
                if c.animAccum >= 0.125 {
                    c.animAccum = c.animAccum.truncatingRemainder(dividingBy: 0.125)
                    if c.isPaused {
                        c.frameIndex = (c.frameIndex == 4) ? 5 : 4
                    } else {
                        c.frameIndex = (c.frameIndex + 1) % 4
                    }
                }

                c.stateTimer -= dt
                if c.scaredTimer > 0 {
                    c.x += c.vx * CGFloat(dt)
                    c.vx *= 0.96
                } else if c.isPaused {
                    if c.stateTimer <= 0 {
                        c.isPaused = false
                        c.stateTimer = Double.random(in: 4.0...9.0)
                        if Bool.random() { c.dir *= -1 }
                        c.vx = c.dir * CGFloat.random(in: 24...36)
                    }
                } else {
                    c.x += c.vx * CGFloat(dt)
                    if c.stateTimer <= 0 {
                        c.isPaused = true
                        c.stateTimer = Double.random(in: 2.0...5.0)
                        c.frameIndex = 4
                    }
                }

                if c.x < 34 {
                    c.x = 34; c.dir = 1; c.vx = abs(c.vx)
                } else if c.x > w - 34 {
                    c.x = w - 34; c.dir = -1; c.vx = -abs(c.vx)
                }
            }

            // 3. Pearl Clams
            for cl in clams {
                switch cl.state {
                case 0: // closed idle
                    cl.timer -= dt
                    if cl.timer <= 0 {
                        cl.state = 1
                        cl.bubbleReleased = false
                    }
                case 1: // opening
                    cl.openProgress = min(1.0, cl.openProgress + dt * 1.1)
                    if cl.openProgress > 0.6 { cl.sparklePhase += dt * 4.5 }
                    if cl.openProgress >= 1.0 {
                        cl.state = 2
                        cl.timer = Double.random(in: 5.0...7.0)
                    }
                case 2: // holding open & releasing bubbles once
                    cl.sparklePhase += dt * 4.5
                    if !cl.bubbleReleased {
                        cl.bubbleReleased = true
                        for _ in 0..<Int.random(in: 2...3) {
                            bubbles.append(BubbleParticle(
                                x: cl.x + CGFloat.random(in: -7...7),
                                y: cl.y + 12,
                                symbol: "°",
                                fontSize: CGFloat.random(in: 8...10)
                            ))
                        }
                    }
                    cl.timer -= dt
                    if cl.timer <= 0 {
                        cl.state = 3
                    }
                case 3: // closing
                    cl.openProgress = max(0.0, cl.openProgress - dt * 1.05)
                    if cl.openProgress > 0.6 { cl.sparklePhase += dt * 4.5 }
                    if cl.openProgress <= 0.0 {
                        cl.state = 0
                        cl.timer = Double.random(in: 18.0...40.0)
                    }
                default:
                    cl.state = 0
                }
            }

            // 4. Passing Baitfish School
            if !baitfish.isEmpty {
                if !baitfishActive {
                    baitfishTimer -= dt
                    if baitfishTimer <= 0 {
                        baitfishTimer = Double.random(in: 22.0...45.0)
                        launchBaitfishSchoolNow()
                    }
                } else {
                    baitfishHeadX += baitfishDir * baitfishSpeed * CGFloat(dt)
                    baitfishAnimAccum += dt
                    if baitfishAnimAccum >= 0.10 {
                        baitfishAnimAccum = baitfishAnimAccum.truncatingRemainder(dividingBy: 0.10)
                        baitfishFrameIndex = (baitfishFrameIndex + 1) % 6
                    }
                    var minX = CGFloat.greatestFiniteMagnitude
                    var maxX = -CGFloat.greatestFiniteMagnitude
                    for m in baitfish {
                        m.phase += dt * 4.2
                        m.x = baitfishHeadX + m.offsetX * baitfishDir
                        m.y = min(max(baitfishBaseY + m.offsetY + sin(CGFloat(m.phase)) * 11.0, 26), h - 24)
                        minX = min(minX, m.x)
                        maxX = max(maxX, m.x)
                    }
                    if (baitfishDir > 0 && minX > w + 48) || (baitfishDir < 0 && maxX < -48) {
                        baitfishActive = false
                    }
                }
            }
        }

        // Update food pellets
        for p in pellets {
            p.age += dt
            p.x += p.vx * CGFloat(dt) + sin(CGFloat(p.age * 3.5)) * 0.35
            p.y += p.vy * CGFloat(dt)
            p.vx *= 0.96
            if p.y <= 14 {
                p.y = 14
                p.vy = 0
                p.vx *= 0.85
            }
            if p.age > 24.0 {
                p.eaten = true
            }
        }
        pellets.removeAll { $0.eaten }

        // Update bubbles / zZz
        for b in bubbles {
            b.y += b.vy * CGFloat(dt)
            b.x += sin(b.y * 0.12) * 0.3
            b.alpha -= CGFloat(dt * 0.52)
        }
        bubbles.removeAll { $0.alpha <= 0.05 || $0.y > h + 20 }

        let turnFlipStep = CGFloat(dt / 0.09) // ~0.18s full -1..+1 transition

        // Update fishes
        let fishCount = fishes.count
        for idx in 0..<fishCount {
            let fish = fishes[idx]
            guard fish.speciesIndex < config.species.count else { continue }
            let sp = config.species[fish.speciesIndex]
            let shouldSleep = config.enableSleepSchedule && !forceAwake && sp.isSleeping(at: currentHour)
            fish.isSleeping = shouldSleep

            if fish.puffTimer > 0 { fish.puffTimer = max(0, fish.puffTimer - dt) }
            if fish.puffCooldown > 0 { fish.puffCooldown = max(0, fish.puffCooldown - dt) }
            if fish.scatterTimer > 0 { fish.scatterTimer = max(0, fish.scatterTimer - dt) }

            let baseSpeed = CGFloat(sp.speed) * 54.0
            let steerRate: CGFloat = sp.fontSize >= 50 ? 1.15 : (sp.fontSize < 26 ? 2.85 : 1.95)

            if shouldSleep {
                fish.isChasingFood = false
                fish.gulpState = 0
                fish.puffTimer = 0

                let restY: CGFloat = 22.0 + CGFloat((fish.speciesIndex * 7) % 24)
                let dy = restY - fish.y
                fish.vy += (dy * 0.8 - fish.vy) * CGFloat(dt * 2.5)
                fish.vx *= 0.96
                if abs(fish.vx) < 4 {
                    fish.vx = (fish.facingRight ? 1 : -1) * 5
                }
                fish.x += fish.vx * CGFloat(dt)
                fish.y += fish.vy * CGFloat(dt)
                fish.animPhase += dt * 1.4

                fish.zTimer -= dt
                if fish.zTimer <= 0 {
                    fish.zTimer = Double.random(in: 2.2...4.2)
                    bubbles.append(BubbleParticle(
                        x: fish.x + (fish.facingRight ? 14 : -14),
                        y: fish.y + 10,
                        symbol: Bool.random() ? "z" : "Z",
                        fontSize: 10
                    ))
                }
            } else {
                // Look for nearest pellet
                var nearestPellet: FoodPellet?
                var nearestDist: CGFloat = 420
                for p in pellets where !p.eaten {
                    let dx = p.x - fish.x
                    let dy = p.y - fish.y
                    let d = hypot(dx, dy)
                    if d < nearestDist {
                        nearestDist = d
                        nearestPellet = p
                    }
                }

                if let food = nearestPellet {
                    fish.isChasingFood = true
                    fish.gulpState = 0
                    let dx = food.x - fish.x
                    let dy = food.y - fish.y
                    let dist = max(1.0, hypot(dx, dy))
                    let chaseSpeed = baseSpeed * 1.75
                    let chaseSteer: CGFloat = sp.fontSize >= 50 ? 2.8 : 4.6
                    fish.vx += ((dx / dist) * chaseSpeed - fish.vx) * CGFloat(dt) * chaseSteer
                    fish.vy += ((dy / dist) * chaseSpeed - fish.vy) * CGFloat(dt) * chaseSteer
                    fish.animPhase += dt * 9.5

                    if dist < 20 {
                        food.eaten = true
                        bubbles.append(BubbleParticle(
                            x: fish.x,
                            y: fish.y + 8,
                            symbol: Bool.random() ? "°" : "o",
                            fontSize: 11
                        ))
                    }
                } else {
                    fish.isChasingFood = false

                    // Mouse cursor gentle startle / puffer puff
                    if fastMouseActive, let mPt = mousePoint {
                        let mdx = fish.x - mPt.x
                        let mdy = fish.y - mPt.y
                        let mdSq = mdx * mdx + mdy * mdy
                        if sp.id == "puffer" && mdSq < (95.0 * 95.0) && fish.puffCooldown <= 0 {
                            fish.puffTimer = 2.0
                            fish.puffCooldown = 4.5
                            for _ in 0..<Int.random(in: 2...3) {
                                bubbles.append(BubbleParticle(
                                    x: fish.x + CGFloat.random(in: -8...8),
                                    y: fish.y + 8,
                                    symbol: "°",
                                    fontSize: 9
                                ))
                            }
                        }
                        if sp.fontSize <= 42 && mdSq > 1.0 && mdSq < (115.0 * 115.0) {
                            let md = sqrt(mdSq)
                            let burst = (1.0 - md / 115.0) * baseSpeed * 1.5
                            fish.vx += (mdx / md) * burst * CGFloat(dt * 8.0)
                            fish.vy += (mdy / md) * burst * CGFloat(dt * 8.0)
                            fish.scatterTimer = 0.55
                        }
                    }

                    // Goldfish surface gulp behavior
                    if config.enableNaturalBehaviors && sp.id == "goldfish" {
                        if fish.gulpState == 0 {
                            fish.nextGulpTimer -= dt
                            if fish.nextGulpTimer <= 0 {
                                fish.gulpState = 1
                                fish.targetX = min(max(fish.x + CGFloat.random(in: -80...80), 40), w - 40)
                                fish.targetY = h - 16
                            }
                        } else if fish.gulpState == 1 {
                            fish.targetY = h - 16
                            if fish.y >= h - 25 {
                                fish.gulpState = 2
                                fish.gulpPauseTimer = 0.5
                                fish.vx *= 0.35
                                fish.vy *= 0.2
                                if config.enableAmbientEffects && ripples.count < 8 {
                                    ripples.append(SurfaceRipple(x: fish.x, y: h - 8))
                                }
                                for _ in 0..<Int.random(in: 3...4) {
                                    bubbles.append(BubbleParticle(
                                        x: fish.x + CGFloat.random(in: -8...8),
                                        y: min(h - 10, fish.y + CGFloat.random(in: 2...8)),
                                        symbol: "°",
                                        fontSize: CGFloat.random(in: 8...10)
                                    ))
                                }
                            }
                        } else if fish.gulpState == 2 {
                            fish.gulpPauseTimer -= dt
                            fish.vx *= 0.90
                            fish.vy *= 0.88
                            if fish.gulpPauseTimer <= 0 {
                                fish.gulpState = 0
                                fish.nextGulpTimer = Double.random(in: 24...50)
                                fish.targetX = CGFloat.random(in: 40...(w - 40))
                                fish.targetY = CGFloat.random(in: 28...max(40, h * 0.65))
                                fish.wanderTimer = Double.random(in: 3.0...6.0)
                            }
                        }
                    } else {
                        fish.gulpState = 0
                    }

                    if fish.gulpState != 2 {
                        if fish.gulpState == 0 {
                            fish.wanderTimer -= dt
                            if fish.excursionTimer > 0 { fish.excursionTimer -= dt }

                            if fish.wanderTimer <= 0 || hypot(fish.targetX - fish.x, fish.targetY - fish.y) < 38 {
                                if config.enableNaturalBehaviors {
                                    switch sp.id {
                                    case "arowana":
                                        // Patrol upper/mid tank (50%..88% height) in full-width sweeps 10% <-> 90%
                                        fish.wanderTimer = Double.random(in: 14.0...22.0)
                                        let goRight = fish.targetX < w * 0.5
                                        let loX = max(32, w * 0.08)
                                        let hiX = max(loX + 20, w * 0.92)
                                        fish.targetX = goRight ? CGFloat.random(in: max(loX, w * 0.76)...hiX) : CGFloat.random(in: loX...min(hiX, w * 0.24))
                                        fish.targetY = CGFloat.random(in: (h * 0.50)...max(h * 0.56, h * 0.88))

                                    case "manta":
                                        // Wide graceful arcs across mid-water 10% <-> 90%
                                        fish.wanderTimer = Double.random(in: 15.0...24.0)
                                        let goRight = fish.targetX < w * 0.5
                                        let loX = max(36, w * 0.08)
                                        let hiX = max(loX + 20, w * 0.92)
                                        fish.targetX = goRight ? CGFloat.random(in: max(loX, w * 0.76)...hiX) : CGFloat.random(in: loX...min(hiX, w * 0.24))
                                        fish.targetY = CGFloat.random(in: (h * 0.32)...max(h * 0.40, h * 0.72))

                                    case "clownfish":
                                        // Seaweed resident: mostly weave near favorite seaweed cluster, occasional short excursion
                                        if !seaweeds.isEmpty {
                                            let cIdx = abs(fish.homeSeaweedIndex) % seaweeds.count
                                            let cluster = seaweeds[cIdx]
                                            if fish.excursionTimer <= 0 && Double.random(in: 0...1) < 0.18 {
                                                fish.excursionTimer = Double.random(in: 3.5...6.0)
                                                fish.wanderTimer = 3.5
                                                fish.targetX = min(max(cluster.x + CGFloat.random(in: -180...180), 34), w - 34)
                                                fish.targetY = CGFloat.random(in: 28...min(h - 28, max(50, h * 0.55)))
                                            } else {
                                                fish.wanderTimer = Double.random(in: 1.8...3.8)
                                                fish.targetX = min(max(cluster.x + CGFloat.random(in: -55...55), 30), w - 30)
                                                fish.targetY = CGFloat.random(in: 22...min(h - 24, max(42, cluster.height + 26)))
                                            }
                                        } else {
                                            fish.wanderTimer = Double.random(in: 3.0...6.5)
                                            fish.targetX = CGFloat.random(in: 40...(w - 40))
                                            fish.targetY = CGFloat.random(in: 28...(h - 28))
                                        }

                                    default:
                                        if sp.id == "neon" {
                                            fish.wanderTimer = Double.random(in: 1.5...3.2)
                                            fish.targetX = min(max(neonWaypoint.x + CGFloat.random(in: -75...75), 28), w - 28)
                                            fish.targetY = min(max(neonWaypoint.y + CGFloat.random(in: -44...44), 26), h - 26)
                                        } else {
                                            fish.wanderTimer = Double.random(in: 6.0...11.0)
                                            fish.targetX = pickWideTargetX(for: fish, width: w)
                                            fish.targetY = CGFloat.random(in: 28...(h - 28))
                                        }
                                    }
                                } else {
                                    fish.wanderTimer = Double.random(in: 3.0...7.5)
                                    fish.targetX = pickWideTargetX(for: fish, width: w)
                                    fish.targetY = CGFloat.random(in: 28...(h - 28))
                                }
                            }
                        }

                        let dx = fish.targetX - fish.x
                        let dy = fish.targetY - fish.y
                        let dist = max(1.0, hypot(dx, dy))
                        var desiredVx = (dx / dist) * baseSpeed
                        var desiredVy = (dy / dist) * baseSpeed * (fish.gulpState == 1 ? 0.90 : 0.55)

                        // Manta sinusoidal wave glide
                        if config.enableNaturalBehaviors && sp.id == "manta" && fish.gulpState == 0 {
                            fish.wavePhase += dt * 1.15
                            desiredVy += sin(CGFloat(fish.wavePhase)) * baseSpeed * 0.28
                        }

                        // Species-specific neighbor forces
                        if config.enableNaturalBehaviors && fish.gulpState == 0 && fish.scatterTimer <= 0 {
                            let isNeon = (sp.id == "neon")
                            let isGoldfish = (sp.id == "goldfish")
                            let isPuffer = (sp.id == "puffer")

                            // Neon Boids accumulators
                            var sepX: CGFloat = 0, sepY: CGFloat = 0
                            var alignVx: CGFloat = 0, alignVy: CGFloat = 0
                            var cohX: CGFloat = 0, cohY: CGFloat = 0
                            var neonNeighbors = 0

                            // Goldfish small-group accumulators
                            var gfX: CGFloat = 0, gfY: CGFloat = 0, gfCount = 0

                            for otherIdx in 0..<fishCount where otherIdx != idx {
                                let other = fishes[otherIdx]
                                guard !other.isSleeping, other.speciesIndex < config.species.count else { continue }
                                let otherSp = config.species[other.speciesIndex]
                                let ox = fish.x - other.x
                                let oy = fish.y - other.y
                                let dSq = ox * ox + oy * oy

                                // Yield / part for Arowana or much larger fish
                                let isArowana = (otherSp.id == "arowana" && sp.id != "arowana")
                                if (isArowana && dSq < 110.0 * 110.0) || (otherSp.fontSize >= sp.fontSize * 1.75 && dSq < 90.0 * 90.0) {
                                    if dSq > 1.0 {
                                        let d = sqrt(dSq)
                                        let radius: CGFloat = isArowana ? 110.0 : 90.0
                                        let push = (1.0 - d / radius) * baseSpeed * 0.95
                                        desiredVx += (ox / d) * push
                                        desiredVy += (oy / d) * push
                                    }
                                    if isPuffer && dSq < 85.0 * 85.0 && fish.puffCooldown <= 0 {
                                        fish.puffTimer = 2.0
                                        fish.puffCooldown = 5.0
                                        for _ in 0..<Int.random(in: 2...3) {
                                            bubbles.append(BubbleParticle(x: fish.x, y: fish.y + 8, symbol: "°", fontSize: 9))
                                        }
                                    }
                                }

                                // Neon 3-rule Boids (Separation, Alignment, Cohesion)
                                if isNeon && otherSp.id == "neon" && dSq < (140.0 * 140.0) && dSq > 0.5 {
                                    let d = sqrt(dSq)
                                    neonNeighbors += 1
                                    alignVx += other.vx
                                    alignVy += other.vy
                                    cohX += other.x
                                    cohY += other.y
                                    if d < 28.0 {
                                        let rep = (1.0 - d / 28.0) * baseSpeed * 1.15
                                        sepX += (ox / d) * rep
                                        sepY += (oy / d) * rep
                                    }
                                } else if isGoldfish && otherSp.id == "goldfish" && dSq < (160.0 * 160.0) && dSq > (32.0 * 32.0) {
                                    gfX += other.x
                                    gfY += other.y
                                    gfCount += 1
                                }
                            }

                            if isNeon && neonNeighbors > 0 {
                                let n = CGFloat(neonNeighbors)
                                let avgVx = alignVx / n
                                let avgVy = alignVy / n
                                let cx = (cohX / n) - fish.x
                                let cy = (cohY / n) - fish.y
                                let cd = max(1.0, hypot(cx, cy))
                                desiredVx = desiredVx * 0.42 + avgVx * 0.36 + (cx / cd) * baseSpeed * 0.32 + sepX
                                desiredVy = desiredVy * 0.42 + avgVy * 0.36 + (cy / cd) * baseSpeed * 0.28 + sepY
                            } else if isGoldfish && gfCount > 0 {
                                let n = CGFloat(gfCount)
                                let cx = (gfX / n) - fish.x
                                let cy = (gfY / n) - fish.y
                                let cd = max(1.0, hypot(cx, cy))
                                desiredVx += (cx / cd) * baseSpeed * 0.28
                                desiredVy += (cy / cd) * baseSpeed * 0.22
                            }
                        }

                        fish.vx += (desiredVx - fish.vx) * CGFloat(dt) * steerRate
                        fish.vy += (desiredVy - fish.vy) * CGFloat(dt) * steerRate
                    }

                    fish.animPhase += dt * (3.8 + sp.speed * 2.2)

                    if Double.random(in: 0...1) < 0.0035 {
                        bubbles.append(BubbleParticle(
                            x: fish.x + (fish.facingRight ? 12 : -12),
                            y: fish.y + 6,
                            symbol: "°",
                            fontSize: 9
                        ))
                    }
                }

                fish.x += fish.vx * CGFloat(dt)
                fish.y += fish.vy * CGFloat(dt)
            }

            // Facing direction with hysteresis + smooth visual turn interpolation
            let flipThresh: CGFloat = sp.fontSize >= 50 ? 5.5 : 3.0
            if fish.vx > flipThresh { fish.facingRight = true }
            else if fish.vx < -flipThresh { fish.facingRight = false }

            let targetSign: CGFloat = fish.facingRight ? 1.0 : -1.0
            if fish.visualFacingScale < targetSign {
                fish.visualFacingScale = min(targetSign, fish.visualFacingScale + turnFlipStep)
            } else if fish.visualFacingScale > targetSign {
                fish.visualFacingScale = max(targetSign, fish.visualFacingScale - turnFlipStep)
            }

            // Soft boundary bounce
            let marginX: CGFloat = max(32, CGFloat(sp.fontSize) * 0.45)
            let marginY: CGFloat = max(18, CGFloat(sp.fontSize) * 0.24)
            if fish.x < marginX {
                fish.x = marginX
                fish.vx = abs(fish.vx)
                fish.facingRight = true
            } else if fish.x > w - marginX {
                fish.x = w - marginX
                fish.vx = -abs(fish.vx)
                fish.facingRight = false
            }
            if fish.y < marginY {
                fish.y = marginY
                fish.vy = abs(fish.vy) * 0.5
            } else if fish.y > h - marginY {
                fish.y = h - marginY
                fish.vy = -abs(fish.vy) * 0.5
            }
        }
    }

    // MARK: - Cached Vector CGImages
    private static func localBoundsForSpecies(_ id: String, puffed: Bool) -> CGRect {
        switch id {
        case "arowana":
            return CGRect(x: -31, y: -14, width: 57, height: 28)
        case "manta":
            return CGRect(x: -34, y: -21, width: 52, height: 42)
        case "goldfish":
            return CGRect(x: -26, y: -13, width: 42, height: 28)
        case "clownfish":
            return CGRect(x: -23, y: -12, width: 38, height: 26)
        case "neon":
            return CGRect(x: -20, y: -9, width: 34, height: 19)
        case "puffer":
            return puffed ? CGRect(x: -21, y: -17, width: 38, height: 34) : CGRect(x: -18, y: -14, width: 32, height: 28)
        default:
            return CGRect(x: -26, y: -13, width: 42, height: 28)
        }
    }

    static func cachedFishSpriteForLayer(fish: FishEntity, species sp: FishSpeciesConfig) -> CachedFishSprite? {
        let puffed = (sp.id == "puffer" && (fish.isChasingFood || fish.puffTimer > 0))
        return cachedFishSprite(
            speciesId: sp.id,
            colorHex: sp.colorHex,
            fontSize: CGFloat(sp.fontSize),
            animPhase: fish.animPhase,
            sleeping: fish.isSleeping,
            puffed: puffed
        )
    }

    private static func cachedFishSprite(
        speciesId: String,
        colorHex: String,
        fontSize: CGFloat,
        animPhase: Double,
        sleeping: Bool,
        puffed: Bool
    ) -> CachedFishSprite? {
        let twoPi = Double.pi * 2.0
        let wrapped = (animPhase.truncatingRemainder(dividingBy: twoPi) + twoPi).truncatingRemainder(dividingBy: twoPi)
        let sizeKey = max(8, Int(round(fontSize)))
        let bucketCount = sleeping ? 6 : (sizeKey > 100 ? 12 : 16)
        let bucket = Int((wrapped / twoPi) * Double(bucketCount)) % bucketCount

        let key = SpriteCacheKey(
            speciesId: speciesId,
            colorHex: colorHex,
            fontSizeKey: sizeKey,
            phaseBucket: bucket,
            sleeping: sleeping,
            puffed: puffed
        )
        if let hit = spriteCache[key] {
            return hit
        }

        if spriteCache.count > 180 {
            spriteCache.removeAll(keepingCapacity: true)
        }

        let s = CGFloat(sizeKey) / 16.0
        let localRect = localBoundsForSpecies(speciesId, puffed: puffed)
        let drawRect = CGRect(
            x: localRect.minX * s,
            y: localRect.minY * s,
            width: localRect.width * s,
            height: localRect.height * s
        )
        let maxDrawDim = max(drawRect.width, drawRect.height)
        let backingScale: CGFloat = sizeKey <= 48 ? 2.0 : min(1.5, 240.0 / max(1.0, maxDrawDim))
        let pxW = max(8, Int(ceil(drawRect.width * backingScale)))
        let pxH = max(8, Int(ceil(drawRect.height * backingScale)))

        guard let offCtx = CGContext(
                data: nil,
                width: pxW,
                height: pxH,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: nativeColorSpace,
                bitmapInfo: nativeBitmapInfo
              ) else {
            return nil
        }

        offCtx.setAllowsAntialiasing(true)
        offCtx.setShouldAntialias(true)
        offCtx.scaleBy(x: backingScale * s, y: backingScale * s)
        offCtx.translateBy(x: -localRect.minX, y: -localRect.minY)

        if sleeping {
            offCtx.setAlpha(0.72)
        }

        let palette = cachedPalette(colorHex)
        let quantizedPhase = CGFloat((Double(bucket) + 0.5) / Double(bucketCount) * twoPi)
        let amp: CGFloat = sleeping ? 0.22 : 1.0
        let wag = sin(quantizedPhase) * amp
        let wagCos = cos(quantizedPhase) * amp

        switch speciesId {
        case "goldfish":
            drawGoldfish(ctx: offCtx, palette: palette, wag: wag, wagCos: wagCos, sleeping: sleeping)
        case "clownfish":
            drawClownfish(ctx: offCtx, palette: palette, wag: wag, wagCos: wagCos, sleeping: sleeping)
        case "neon":
            drawNeon(ctx: offCtx, palette: palette, wag: wag, wagCos: wagCos, sleeping: sleeping)
        case "manta":
            drawManta(ctx: offCtx, palette: palette, phase: quantizedPhase, amp: amp, sleeping: sleeping)
        case "arowana":
            drawArowana(ctx: offCtx, palette: palette, wag: wag, wagCos: wagCos, sleeping: sleeping)
        case "puffer":
            drawPuffer(ctx: offCtx, palette: palette, phase: quantizedPhase, wag: wag, sleeping: sleeping, puffed: puffed)
        default:
            drawGoldfish(ctx: offCtx, palette: palette, wag: wag, wagCos: wagCos, sleeping: sleeping)
        }

        guard let cgImg = offCtx.makeImage() else { return nil }
        let anchor = CGPoint(
            x: -localRect.minX / localRect.width,
            y: -localRect.minY / localRect.height
        )
        let entry = CachedFishSprite(image: cgImg, drawRect: drawRect, anchorPoint: anchor)
        spriteCache[key] = entry
        return entry
    }

    static func cachedPelletSprite() -> CGImage? {
        if let img = cachedPelletCGImage { return img }
        let scale: CGFloat = 2.0
        let w = 8, h = 6
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let pelletRect = CGRect(x: 1.9, y: 1.4, width: 4.2, height: 3.2)
        ctx.setFillColor(pelletFillColor)
        ctx.fillEllipse(in: pelletRect)
        ctx.setStrokeColor(pelletStrokeColor)
        ctx.setLineWidth(0.65)
        ctx.strokeEllipse(in: pelletRect)
        ctx.setFillColor(pelletHighlightColor)
        ctx.fillEllipse(in: CGRect(x: 3.0, y: 3.1, width: 1.3, height: 1.1))
        cachedPelletCGImage = ctx.makeImage()
        return cachedPelletCGImage
    }

    static func cachedBubbleSprite() -> CGImage? {
        if let img = cachedBubbleCGImage { return img }
        let scale: CGFloat = 2.0
        let size = 12
        guard let ctx = CGContext(
            data: nil, width: size * Int(scale), height: size * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let r: CGFloat = 4.4
        let cx: CGFloat = 6.0, cy: CGFloat = 6.0
        let oval = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
        ctx.setFillColor(bubbleFillColor)
        ctx.fillEllipse(in: oval)
        ctx.setStrokeColor(bubbleStrokeColor)
        ctx.setLineWidth(0.85)
        ctx.strokeEllipse(in: oval)
        ctx.setFillColor(bubbleHighlightColor)
        ctx.fillEllipse(in: CGRect(x: cx - r * 0.52, y: cy + r * 0.18, width: 1.4, height: 1.4))
        cachedBubbleCGImage = ctx.makeImage()
        return cachedBubbleCGImage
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

    static func cachedSeaweedSprite(variant: Int, frame: Int) -> CGImage? {
        if cachedSeaweedFrames.isEmpty {
            let scale: CGFloat = 1.5
            let w: CGFloat = 92
            let h: CGFloat = 190
            let pxW = Int(ceil(w * scale))
            let pxH = Int(ceil(h * scale))

            let baseGradColor = NSColor(hex: "#0D9488").cgColor
            let midGradColor = NSColor(hex: "#2DD4BF").cgColor
            let tipGradColor = NSColor(hex: "#99F6E4").cgColor
            let rimColor = NSColor(hex: "#CCFBF1").withAlphaComponent(0.78).cgColor
            let gradient = CGGradient(
                colorsSpace: nativeColorSpace,
                colors: [baseGradColor, midGradColor, tipGradColor] as CFArray,
                locations: [0.0, 0.58, 1.0]
            )

            let bladeConfigs: [[(baseX: CGFloat, bh: CGFloat, bw: CGFloat, phaseOff: CGFloat)]] = [
                // Variant 0: 5 lush tall blades
                [(-18, 138, 9.5, 0.0), (-7, 178, 11.0, 1.0), (4, 160, 10.2, 2.0), (14, 130, 8.8, 3.0), (22, 105, 7.6, 4.0)],
                // Variant 1: 4 graceful blades
                [(-13, 128, 9.0, 0.5), (-2, 172, 10.8, 1.6), (9, 148, 9.6, 2.7), (19, 114, 8.2, 3.8)]
            ]

            for vBlades in bladeConfigs {
                var frames: [CGImage] = []
                for fIdx in 0..<10 {
                    let phase = CGFloat(fIdx) / 10.0 * CGFloat.pi * 2.0
                    guard let ctx = CGContext(
                        data: nil, width: pxW, height: pxH,
                        bitsPerComponent: 8, bytesPerRow: 0,
                        space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                    ) else { continue }
                    ctx.setAllowsAntialiasing(true)
                    ctx.scaleBy(x: scale, y: scale)

                    for blade in vBlades {
                        let bx = w * 0.5 + blade.baseX
                        let sway1 = sin(phase + blade.phaseOff) * 6.5
                        let sway2 = sin(phase + blade.phaseOff + 1.15) * 11.5
                        let tipX = bx + sway2
                        let tipY = blade.bh
                        let hw = blade.bw * 0.5

                        let path = CGMutablePath()
                        path.move(to: CGPoint(x: bx - hw, y: 0))
                        path.addCurve(
                            to: CGPoint(x: tipX, y: tipY),
                            control1: CGPoint(x: bx - hw * 0.9 + sway1, y: blade.bh * 0.36),
                            control2: CGPoint(x: bx - hw * 0.25 + sway2 * 0.85, y: blade.bh * 0.74)
                        )
                        path.addCurve(
                            to: CGPoint(x: bx + hw, y: 0),
                            control1: CGPoint(x: bx + hw * 0.35 + sway2 * 0.85, y: blade.bh * 0.72),
                            control2: CGPoint(x: bx + hw * 0.9 + sway1, y: blade.bh * 0.34)
                        )
                        path.closeSubpath()

                        if let grad = gradient {
                            ctx.saveGState()
                            ctx.addPath(path)
                            ctx.clip()
                            ctx.drawLinearGradient(
                                grad,
                                start: CGPoint(x: bx, y: 0),
                                end: CGPoint(x: tipX, y: tipY),
                                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                            )
                            ctx.restoreGState()
                        }

                        // Luminous bioluminescent rim highlight along leaf edges
                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: bx - hw, y: 2))
                        ctx.addCurve(
                            to: CGPoint(x: tipX, y: tipY),
                            control1: CGPoint(x: bx - hw * 0.9 + sway1, y: blade.bh * 0.36),
                            control2: CGPoint(x: bx - hw * 0.25 + sway2 * 0.85, y: blade.bh * 0.74)
                        )
                        ctx.setStrokeColor(rimColor)
                        ctx.setLineWidth(1.0)
                        ctx.setLineCap(.round)
                        ctx.strokePath()
                    }

                    if let img = ctx.makeImage() {
                        frames.append(img)
                    }
                }
                cachedSeaweedFrames.append(frames)
            }
        }
        guard !cachedSeaweedFrames.isEmpty else { return nil }
        let frames = cachedSeaweedFrames[abs(variant) % cachedSeaweedFrames.count]
        guard !frames.isEmpty else { return nil }
        return frames[abs(frame) % frames.count]
    }

    static func cachedPlanktonSprite() -> CGImage? {
        if let img = cachedPlanktonCGImage { return img }
        let size = 24
        guard let ctx = CGContext(
            data: nil, width: size, height: size,
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        let center = CGPoint(x: 12, y: 12)
        let colors = [
            NSColor(srgbRed: 0.88, green: 1.0, blue: 0.98, alpha: 0.98).cgColor,
            NSColor(srgbRed: 0.35, green: 0.95, blue: 0.90, alpha: 0.65).cgColor,
            NSColor(srgbRed: 0.14, green: 0.82, blue: 0.86, alpha: 0.20).cgColor,
            NSColor(srgbRed: 0.10, green: 0.76, blue: 0.82, alpha: 0.0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: nativeColorSpace, colors: colors, locations: [0.0, 0.32, 0.68, 1.0]) {
            ctx.drawRadialGradient(
                grad,
                startCenter: center, startRadius: 0,
                endCenter: center, endRadius: 12,
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.95).cgColor)
        ctx.fillEllipse(in: CGRect(x: 10.2, y: 10.2, width: 3.6, height: 3.6))
        cachedPlanktonCGImage = ctx.makeImage()
        return cachedPlanktonCGImage
    }

    static func cachedRippleSprite() -> CGImage? {
        if let img = cachedRippleCGImage { return img }
        let scale: CGFloat = 2.0
        let w = 64, h = 18
        guard let ctx = CGContext(
            data: nil, width: w * Int(scale), height: h * Int(scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        ctx.setStrokeColor(NSColor(srgbRed: 0.72, green: 0.94, blue: 1.0, alpha: 0.82).cgColor)
        ctx.setLineWidth(1.1)
        ctx.strokeEllipse(in: CGRect(x: 2, y: 2, width: 60, height: 14))
        ctx.setStrokeColor(NSColor(srgbRed: 0.82, green: 0.98, blue: 1.0, alpha: 0.42).cgColor)
        ctx.setLineWidth(0.75)
        ctx.strokeEllipse(in: CGRect(x: 11, y: 4.5, width: 42, height: 9))
        cachedRippleCGImage = ctx.makeImage()
        return cachedRippleCGImage
    }

    static func cachedJellyfishSprite(variant: Int, frame: Int, colorHex: String) -> CGImage? {
        if colorHex != cachedJellyfishColorKey {
            cachedJellyfishFrames.removeAll()
            cachedJellyfishColorKey = colorHex
        }
        if cachedJellyfishFrames.isEmpty {
            let w = 46, h = 66
            let scale: CGFloat = 2.0
            let baseColor = cachedColor(colorHex)
            let altColor = baseColor.shiftedHue(byDegrees: 25.0)
            let palettes: [(CGColor, CGColor, CGColor, CGColor)] = [baseColor, altColor].map { c in
                (
                    c.withAlphaComponent(0.46).cgColor,
                    c.lighter(by: 0.36).withAlphaComponent(0.88).cgColor,
                    c.lighter(by: 0.68).withAlphaComponent(0.95).cgColor,
                    c.lighter(by: 0.50).withAlphaComponent(0.28).cgColor
                )
            }

            for pal in palettes {
                var frames: [CGImage] = []
                for f in 0..<10 {
                    guard let ctx = CGContext(
                        data: nil, width: w * Int(scale), height: h * Int(scale),
                        bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                    ) else { continue }
                    ctx.scaleBy(x: scale, y: scale)
                    let t = (Double(f) / 10.0) * .pi * 2.0
                    let pulse = CGFloat(sin(t))
                    let cx: CGFloat = 23.0
                    let bellTop: CGFloat = 60.0 - pulse * 1.4
                    let bellBaseY: CGFloat = 41.0 + pulse * 1.4
                    let halfW: CGFloat = 15.2 - pulse * 2.5

                    // 5 fluid curved tentacles
                    for i in 0..<5 {
                        let frac = CGFloat(i - 2) / 2.0
                        let startX = cx + frac * (halfW * 0.66)
                        let tentLen: CGFloat = (i == 2 ? 36.0 : (abs(i - 2) == 1 ? 32.0 : 26.0))
                        let wave1 = sin(CGFloat(t) + CGFloat(i) * 0.85) * 4.6
                        let wave2 = cos(CGFloat(t) + CGFloat(i) * 1.05) * 5.2

                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: startX, y: bellBaseY + 1.0))
                        ctx.addCurve(
                            to: CGPoint(x: startX + frac * 2.2 + wave2 * 0.55, y: bellBaseY - tentLen),
                            control1: CGPoint(x: startX + wave1, y: bellBaseY - tentLen * 0.38),
                            control2: CGPoint(x: startX - wave2, y: bellBaseY - tentLen * 0.74)
                        )
                        ctx.setStrokeColor(pal.1)
                        ctx.setLineWidth(i == 2 ? 1.35 : 1.0)
                        ctx.setLineCap(.round)
                        ctx.strokePath()
                    }

                    // Soft bioluminescent outer halo at bell top
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: cx - halfW - 0.8, y: bellBaseY + 1.0))
                    ctx.addCurve(
                        to: CGPoint(x: cx + halfW + 0.8, y: bellBaseY + 1.0),
                        control1: CGPoint(x: cx - halfW * 0.95, y: bellTop + 4.5),
                        control2: CGPoint(x: cx + halfW * 0.95, y: bellTop + 4.5)
                    )
                    ctx.setStrokeColor(pal.3)
                    ctx.setLineWidth(3.2)
                    ctx.setLineCap(.round)
                    ctx.strokePath()

                    // Translucent bell dome
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: cx - halfW, y: bellBaseY))
                    ctx.addCurve(
                        to: CGPoint(x: cx + halfW, y: bellBaseY),
                        control1: CGPoint(x: cx - halfW * 0.95, y: bellTop + 3.5),
                        control2: CGPoint(x: cx + halfW * 0.95, y: bellTop + 3.5)
                    )
                    ctx.addQuadCurve(
                        to: CGPoint(x: cx - halfW, y: bellBaseY),
                        control: CGPoint(x: cx, y: bellBaseY - 2.6)
                    )
                    ctx.closePath()
                    ctx.setFillColor(pal.0)
                    ctx.setStrokeColor(pal.1)
                    ctx.setLineWidth(1.2)
                    ctx.drawPath(using: .fillStroke)

                    // Inner bioluminescent core + tiny dome glow spots
                    ctx.beginPath()
                    ctx.addEllipse(in: CGRect(x: cx - halfW * 0.42, y: bellBaseY + 4.2, width: halfW * 0.84, height: 7.5))
                    ctx.setFillColor(pal.2)
                    ctx.fillPath()

                    ctx.setFillColor(pal.2)
                    ctx.fillEllipse(in: CGRect(x: cx - 5.2, y: bellBaseY + 8.5, width: 2.0, height: 2.0))
                    ctx.fillEllipse(in: CGRect(x: cx + 2.8, y: bellBaseY + 9.2, width: 1.8, height: 1.8))
                    ctx.fillEllipse(in: CGRect(x: cx - 0.8, y: bellBaseY + 12.2, width: 1.6, height: 1.6))

                    if let img = ctx.makeImage() { frames.append(img) }
                }
                cachedJellyfishFrames.append(frames)
            }
        }
        guard !cachedJellyfishFrames.isEmpty else { return nil }
        let frames = cachedJellyfishFrames[abs(variant) % cachedJellyfishFrames.count]
        guard !frames.isEmpty else { return nil }
        return frames[abs(frame) % frames.count]
    }

    static func cachedCrabSprite(frame: Int, colorHex: String) -> CGImage? {
        if colorHex != cachedCrabColorKey {
            cachedCrabFrames.removeAll()
            cachedCrabColorKey = colorHex
        }
        if cachedCrabFrames.isEmpty {
            let w = 48, h = 36
            let scale: CGFloat = 2.0
            let cBase = cachedColor(colorHex)
            let shellBase = cBase.cgColor
            let shellDark = cBase.darker(by: 0.42).withAlphaComponent(0.95).cgColor
            let shellLight = cBase.lighter(by: 0.44).withAlphaComponent(0.90).cgColor
            let belly = cBase.lighter(by: 0.68).withAlphaComponent(0.96).cgColor

            for f in 0..<6 {
                guard let ctx = CGContext(
                    data: nil, width: w * Int(scale), height: h * Int(scale),
                    bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                ) else { continue }
                ctx.scaleBy(x: scale, y: scale)
                let cx: CGFloat = 24.0
                let bodyY: CGFloat = 13.0 + (f < 4 ? sin(CGFloat(f) * .pi * 0.5) * 0.6 : 0)
                let isWave = f >= 4
                let clawLift: CGFloat = (f == 4 ? 2.6 : (f == 5 ? 5.2 : 0.8))

                // 3 pairs of slender articulated legs
                ctx.setStrokeColor(shellDark)
                ctx.setLineWidth(1.55)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                    for legIdx in 0..<3 {
                        let phase = CGFloat(f) * .pi * 0.5 + CGFloat(legIdx) * 1.4
                        let strideX = isWave ? 0 : sin(phase) * 2.2
                        let strideY = isWave ? 0 : max(0, cos(phase)) * 1.9
                        let sx = cx + side * (7.5 + CGFloat(legIdx) * 1.2)
                        let sy = bodyY - 2.0 + CGFloat(legIdx) * 1.4
                        let mx = sx + side * 6.0 + strideX * 0.5
                        let my = sy + 2.8 + strideY
                        let ex = mx + side * 3.8 + strideX
                        let ey = 4.0 + strideY

                        ctx.beginPath()
                        ctx.move(to: CGPoint(x: sx, y: sy))
                        ctx.addLine(to: CGPoint(x: mx, y: my))
                        ctx.addLine(to: CGPoint(x: ex, y: ey))
                        ctx.strokePath()
                    }
                }

                // 2 Curved Front Pincers
                for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                    let armBaseX = cx + side * 8.4
                    let armBaseY = bodyY + 4.2
                    let clawX = cx + side * 13.2
                    let clawY = bodyY + 9.2 + clawLift

                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: armBaseX, y: armBaseY))
                    ctx.addQuadCurve(to: CGPoint(x: clawX, y: clawY), control: CGPoint(x: cx + side * 14.5, y: armBaseY + 2.6))
                    ctx.setStrokeColor(shellDark)
                    ctx.setLineWidth(1.85)
                    ctx.strokePath()

                    let openAngle: CGFloat = (f == 5 ? 0.58 : 0.28)
                    ctx.beginPath()
                    ctx.addArc(center: CGPoint(x: clawX, y: clawY + 1.8), radius: 3.9, startAngle: openAngle, endAngle: .pi * 2.0 - openAngle, clockwise: false)
                    ctx.addLine(to: CGPoint(x: clawX, y: clawY + 1.8))
                    ctx.closePath()
                    ctx.setFillColor(shellBase)
                    ctx.setStrokeColor(shellDark)
                    ctx.setLineWidth(0.85)
                    ctx.drawPath(using: .fillStroke)
                }

                // Rounded carapace with subtle specular sheen & spots
                let shellRect = CGRect(x: cx - 10.5, y: bodyY - 5.0, width: 21.0, height: 13.2)
                ctx.setFillColor(shellBase)
                ctx.fillEllipse(in: shellRect)

                ctx.setFillColor(belly)
                ctx.fillEllipse(in: CGRect(x: cx - 6.0, y: bodyY - 3.9, width: 12.0, height: 4.2))
                ctx.setFillColor(shellLight)
                ctx.fillEllipse(in: CGRect(x: cx - 6.2, y: bodyY + 2.6, width: 11.2, height: 3.0))

                ctx.setFillColor(shellDark)
                ctx.fillEllipse(in: CGRect(x: cx - 3.6, y: bodyY + 0.6, width: 1.5, height: 1.3))
                ctx.fillEllipse(in: CGRect(x: cx + 2.1, y: bodyY + 0.6, width: 1.5, height: 1.3))

                ctx.setStrokeColor(shellDark)
                ctx.setLineWidth(0.95)
                ctx.strokeEllipse(in: shellRect)

                // Raised eye stalks + bright eyes
                for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                    let ex = cx + side * 4.0
                    let ey = bodyY + 10.4
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: ex, y: bodyY + 6.4))
                    ctx.addLine(to: CGPoint(x: ex, y: ey))
                    ctx.setStrokeColor(shellDark)
                    ctx.setLineWidth(1.25)
                    ctx.strokePath()
                    drawEye(ctx: ctx, x: ex, y: ey, radius: 1.85, sleeping: false)
                }

                if let img = ctx.makeImage() { cachedCrabFrames.append(img) }
            }
        }
        guard !cachedCrabFrames.isEmpty else { return nil }
        return cachedCrabFrames[abs(frame) % cachedCrabFrames.count]
    }

    static func cachedClamSprite(frame: Int, colorHex: String) -> CGImage? {
        if colorHex != cachedClamColorKey {
            cachedClamFrames.removeAll()
            cachedClamColorKey = colorHex
        }
        if cachedClamFrames.isEmpty {
            let w = 56, h = 50
            let scale: CGFloat = 2.0
            let pearlTintNS = cachedColor(colorHex)
            let shellDark = NSColor(srgbRed: 0.24, green: 0.27, blue: 0.44, alpha: 0.98)
                .blended(with: pearlTintNS, fraction: 0.14).cgColor
            let shellMid = NSColor(srgbRed: 0.46, green: 0.50, blue: 0.72, alpha: 0.98)
                .blended(with: pearlTintNS, fraction: 0.20).cgColor
            let shellHighlight = NSColor(srgbRed: 0.78, green: 0.82, blue: 0.95, alpha: 0.95)
                .blended(with: pearlTintNS, fraction: 0.25).cgColor
            let nacreInner = pearlTintNS.lighter(by: 0.68).cgColor
            let nacreCream = NSColor(srgbRed: 1.0, green: 0.98, blue: 0.96, alpha: 0.98).cgColor
            let nacreRim = pearlTintNS.lighter(by: 0.35).withAlphaComponent(0.92).cgColor
            let pearlEdge = pearlTintNS.lighter(by: 0.22).cgColor
            let pearlMid = pearlTintNS.lighter(by: 0.60).cgColor
            let haloColor = pearlTintNS.lighter(by: 0.45).withAlphaComponent(0.36).cgColor

            func addScallopedValvePath(ctx: CGContext, cx: CGFloat, hingeY: CGFloat, rx: CGFloat, topY: CGFloat, lobes: Int = 5) {
                let leftHingeX = cx - rx * 0.26
                let rightHingeX = cx + rx * 0.26
                ctx.beginPath()
                ctx.move(to: CGPoint(x: leftHingeX, y: hingeY))
                let leftShoulder = CGPoint(x: cx - rx, y: hingeY + (topY - hingeY) * 0.48)
                ctx.addQuadCurve(to: leftShoulder, control: CGPoint(x: cx - rx * 0.82, y: hingeY + 2.0))

                let startAng = CGFloat.pi * 0.92
                let endAng = CGFloat.pi * 0.08
                let midY = hingeY + (topY - hingeY) * 0.32
                let arcRy = max(4.0, topY - midY)
                for i in 0..<lobes {
                    let a0 = startAng + (endAng - startAng) * (CGFloat(i) / CGFloat(lobes))
                    let a1 = startAng + (endAng - startAng) * (CGFloat(i + 1) / CGFloat(lobes))
                    let aMid = (a0 + a1) * 0.5
                    let pEnd = CGPoint(x: cx + cos(a1) * rx, y: midY + sin(a1) * arcRy)
                    let ctrl = CGPoint(x: cx + cos(aMid) * (rx * 1.12), y: midY + sin(aMid) * (arcRy * 1.16))
                    ctx.addQuadCurve(to: pEnd, control: ctrl)
                }

                ctx.addQuadCurve(to: CGPoint(x: rightHingeX, y: hingeY), control: CGPoint(x: cx + rx * 0.82, y: hingeY + 2.0))
                ctx.addQuadCurve(to: CGPoint(x: leftHingeX, y: hingeY), control: CGPoint(x: cx, y: hingeY - 2.4))
                ctx.closePath()
            }

            for f in 0..<6 {
                guard let ctx = CGContext(
                    data: nil, width: w * Int(scale), height: h * Int(scale),
                    bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                ) else { continue }
                ctx.scaleBy(x: scale, y: scale)
                let openFrac = CGFloat(f) / 5.0
                let cx: CGFloat = 28.0
                let hingeY: CGFloat = 11.0

                // Soft seabed shadow
                ctx.setFillColor(shadowCGColor)
                ctx.fillEllipse(in: CGRect(x: cx - 22, y: hingeY - 4.5, width: 44, height: 8.5))

                // Bottom shell outer cradle
                addScallopedValvePath(ctx: ctx, cx: cx, hingeY: hingeY, rx: 22.0, topY: hingeY + 13.0, lobes: 5)
                ctx.setFillColor(shellDark)
                ctx.fillPath()

                // Mother-of-pearl inner bed when opening
                if openFrac > 0.04 {
                    addScallopedValvePath(ctx: ctx, cx: cx, hingeY: hingeY + 1.0, rx: 20.5, topY: hingeY + 12.2 + openFrac * 4.5, lobes: 5)
                    ctx.saveGState()
                    ctx.clip()
                    if let nacreGrad = CGGradient(
                        colorsSpace: nativeColorSpace,
                        colors: [nacreCream, nacreInner] as CFArray,
                        locations: [0.15, 1.0]
                    ) {
                        ctx.drawLinearGradient(
                            nacreGrad,
                            start: CGPoint(x: cx, y: hingeY + 2),
                            end: CGPoint(x: cx, y: hingeY + 16),
                            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                        )
                    }
                    ctx.restoreGState()
                    addScallopedValvePath(ctx: ctx, cx: cx, hingeY: hingeY + 1.0, rx: 20.5, topY: hingeY + 12.2 + openFrac * 4.5, lobes: 5)
                    ctx.setStrokeColor(nacreRim)
                    ctx.setLineWidth(0.95)
                    ctx.strokePath()
                }

                // 3D Luminous Pearl nestled in bottom bed
                if openFrac > 0.12 {
                    let pearlY = hingeY + 8.0 + openFrac * 2.5
                    let pr: CGFloat = 5.4

                    // Soft pearl cast shadow onto nacre bed
                    ctx.setFillColor(NSColor(srgbRed: 0.14, green: 0.12, blue: 0.24, alpha: 0.32 * openFrac).cgColor)
                    ctx.fillEllipse(in: CGRect(x: cx - pr * 0.95, y: pearlY - pr - 1.2, width: pr * 1.9, height: 3.4))

                    // Halo aura in wider open frames (4-5)
                    if f >= 3 {
                        let haloStrength = CGFloat(f - 2) / 3.0
                        if let haloGrad = CGGradient(
                            colorsSpace: nativeColorSpace,
                            colors: [haloColor, NSColor.clear.cgColor] as CFArray,
                            locations: [0.0, 1.0]
                        ) {
                            ctx.drawRadialGradient(
                                haloGrad,
                                startCenter: CGPoint(x: cx, y: pearlY), startRadius: 0,
                                endCenter: CGPoint(x: cx, y: pearlY), endRadius: 15.0 * haloStrength,
                                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                            )
                        }
                    }

                    // Spherical 3D pearl radial shading
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: cx - pr, y: pearlY - pr, width: pr * 2, height: pr * 2))
                    ctx.clip()
                    if let pGrad = CGGradient(
                        colorsSpace: nativeColorSpace,
                        colors: [NSColor.white.cgColor, pearlMid, pearlEdge] as CFArray,
                        locations: [0.0, 0.55, 1.0]
                    ) {
                        ctx.drawRadialGradient(
                            pGrad,
                            startCenter: CGPoint(x: cx - 1.8, y: pearlY + 1.8), startRadius: 0,
                            endCenter: CGPoint(x: cx + 0.6, y: pearlY - 0.5), endRadius: pr * 1.25,
                            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                        )
                    }
                    ctx.restoreGState()

                    ctx.setStrokeColor(pearlEdge)
                    ctx.setLineWidth(0.55)
                    ctx.strokeEllipse(in: CGRect(x: cx - pr, y: pearlY - pr, width: pr * 2, height: pr * 2))

                    // Crisp specular dot top-left
                    ctx.setFillColor(NSColor.white.cgColor)
                    ctx.fillEllipse(in: CGRect(x: cx - 2.6, y: pearlY + 1.2, width: 2.3, height: 2.0))
                }

                // Hinged Top 3D Scalloped Fan Valve
                let topApexY = hingeY + 20.5 + openFrac * 15.5
                let hingedBaseY = hingeY + 1.2 + openFrac * 9.5
                addScallopedValvePath(ctx: ctx, cx: cx, hingeY: hingedBaseY, rx: 22.0, topY: topApexY, lobes: 5)
                ctx.saveGState()
                ctx.clip()
                if let shellGrad = CGGradient(
                    colorsSpace: nativeColorSpace,
                    colors: [shellDark, shellMid, shellHighlight] as CFArray,
                    locations: [0.0, 0.52, 1.0]
                ) {
                    ctx.drawLinearGradient(
                        shellGrad,
                        start: CGPoint(x: cx, y: hingedBaseY),
                        end: CGPoint(x: cx, y: topApexY),
                        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                    )
                }
                ctx.restoreGState()

                // Radiating fan ribs with light edge highlight
                let arcMidY = hingedBaseY + (topApexY - hingedBaseY) * 0.32
                let arcRy = max(4.0, topApexY - arcMidY)
                for r in [-2, -1, 0, 1, 2] {
                    let ang = CGFloat.pi * 0.5 - CGFloat(r) * 0.34
                    let tipX = cx + cos(ang) * 20.2
                    let tipY = arcMidY + sin(ang) * (arcRy * 0.94)
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: cx + CGFloat(r) * 1.4, y: hingedBaseY + 1.0))
                    ctx.addQuadCurve(
                        to: CGPoint(x: tipX, y: tipY),
                        control: CGPoint(x: cx + CGFloat(r) * 5.2, y: hingedBaseY + (topApexY - hingedBaseY) * 0.56)
                    )
                    ctx.setStrokeColor(shellHighlight)
                    ctx.setLineWidth(0.85)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                }

                // Crisp rim around top valve
                addScallopedValvePath(ctx: ctx, cx: cx, hingeY: hingedBaseY, rx: 22.0, topY: topApexY, lobes: 5)
                ctx.setStrokeColor(shellDark)
                ctx.setLineWidth(1.0)
                ctx.strokePath()

                if let img = ctx.makeImage() { cachedClamFrames.append(img) }
            }
        }
        guard !cachedClamFrames.isEmpty else { return nil }
        return cachedClamFrames[abs(frame) % cachedClamFrames.count]
    }

    static func cachedBaitfishSprite(frame: Int, colorHex: String) -> CGImage? {
        if colorHex != cachedBaitfishColorKey {
            cachedBaitfishFrames.removeAll()
            cachedBaitfishColorKey = colorHex
        }
        if cachedBaitfishFrames.isEmpty {
            let w = 32, h = 15
            let scale: CGFloat = 2.0
            let dorsalBase = cachedColor(colorHex)
            let backTop = dorsalBase.darker(by: 0.14).withAlphaComponent(0.96).cgColor
            let backGlow = dorsalBase.lighter(by: 0.35).withAlphaComponent(0.95).cgColor
            let silverTop = NSColor(srgbRed: 0.96, green: 0.98, blue: 1.0, alpha: 0.98).cgColor
            let silverBot = NSColor(srgbRed: 0.72, green: 0.80, blue: 0.90, alpha: 0.96).cgColor
            let finColor = dorsalBase.lighter(by: 0.48).withAlphaComponent(0.76).cgColor
            let outlineColor = dorsalBase.darker(by: 0.48).withAlphaComponent(0.68).cgColor

            for f in 0..<6 {
                guard let ctx = CGContext(
                    data: nil, width: w * Int(scale), height: h * Int(scale),
                    bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                ) else { continue }
                ctx.scaleBy(x: scale, y: scale)
                let swing = CGFloat(sin(Double(f) / 6.0 * .pi * 2.0)) * 2.2

                // Small dorsal & pelvic fins
                ctx.beginPath()
                ctx.move(to: CGPoint(x: 15.5, y: 10.6))
                ctx.addLine(to: CGPoint(x: 12.6, y: 13.8))
                ctx.addLine(to: CGPoint(x: 18.8, y: 10.8))
                ctx.closePath()
                ctx.setFillColor(finColor)
                ctx.fillPath()

                ctx.beginPath()
                ctx.move(to: CGPoint(x: 16.0, y: 4.5))
                ctx.addLine(to: CGPoint(x: 13.4, y: 2.0))
                ctx.addLine(to: CGPoint(x: 18.2, y: 4.6))
                ctx.closePath()
                ctx.fillPath()

                // Crisp V-forked tail
                ctx.beginPath()
                ctx.move(to: CGPoint(x: 8.6, y: 7.5))
                ctx.addLine(to: CGPoint(x: 1.5, y: 12.6 + swing))
                ctx.addLine(to: CGPoint(x: 4.8, y: 7.5 + swing * 0.35))
                ctx.addLine(to: CGPoint(x: 1.5, y: 2.4 + swing))
                ctx.closePath()
                ctx.setFillColor(finColor)
                ctx.setStrokeColor(outlineColor)
                ctx.setLineWidth(0.55)
                ctx.drawPath(using: .fillStroke)

                // Streamlined herring body with metallic silver gradient
                let bodyPath = CGMutablePath()
                bodyPath.move(to: CGPoint(x: 29.8, y: 7.5))
                bodyPath.addCurve(to: CGPoint(x: 8.0, y: 7.8), control1: CGPoint(x: 24.5, y: 11.8), control2: CGPoint(x: 13.2, y: 11.2))
                bodyPath.addLine(to: CGPoint(x: 8.0, y: 7.0))
                bodyPath.addCurve(to: CGPoint(x: 29.8, y: 7.5), control1: CGPoint(x: 13.2, y: 3.6), control2: CGPoint(x: 24.5, y: 3.2))
                bodyPath.closeSubpath()

                ctx.saveGState()
                ctx.addPath(bodyPath)
                ctx.clip()
                if let bodyGrad = CGGradient(
                    colorsSpace: nativeColorSpace,
                    colors: [silverBot, silverTop] as CFArray,
                    locations: [0.0, 1.0]
                ) {
                    ctx.drawLinearGradient(
                        bodyGrad,
                        start: CGPoint(x: 19, y: 3.5),
                        end: CGPoint(x: 19, y: 11.5),
                        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                    )
                }

                // Vibrant dorsal stripe
                ctx.beginPath()
                ctx.move(to: CGPoint(x: 29.5, y: 8.0))
                ctx.addCurve(to: CGPoint(x: 8.0, y: 7.8), control1: CGPoint(x: 24.5, y: 12.0), control2: CGPoint(x: 13.2, y: 11.4))
                ctx.addQuadCurve(to: CGPoint(x: 29.5, y: 8.0), control: CGPoint(x: 18.8, y: 8.5))
                ctx.closePath()
                ctx.setFillColor(backTop)
                ctx.fillPath()

                // Shimmering lateral highlight ribbon
                ctx.beginPath()
                ctx.move(to: CGPoint(x: 27.0, y: 7.8))
                ctx.addQuadCurve(to: CGPoint(x: 9.0, y: 7.7), control: CGPoint(x: 18.0, y: 8.6))
                ctx.setStrokeColor(backGlow)
                ctx.setLineWidth(1.0)
                ctx.strokePath()
                ctx.restoreGState()

                ctx.addPath(bodyPath)
                ctx.setStrokeColor(outlineColor)
                ctx.setLineWidth(0.7)
                ctx.strokePath()

                // Silver-rimmed dark eye + specular dot
                ctx.setFillColor(eyeScleraColor)
                ctx.fillEllipse(in: CGRect(x: 24.4, y: 6.4, width: 2.8, height: 2.8))
                ctx.setFillColor(eyePupilColor)
                ctx.fillEllipse(in: CGRect(x: 25.0, y: 6.9, width: 1.8, height: 1.8))
                ctx.setFillColor(eyeHighlightColor)
                ctx.fillEllipse(in: CGRect(x: 25.2, y: 7.9, width: 0.7, height: 0.7))

                if let img = ctx.makeImage() { cachedBaitfishFrames.append(img) }
            }
        }
        guard !cachedBaitfishFrames.isEmpty else { return nil }
        return cachedBaitfishFrames[abs(frame) % cachedBaitfishFrames.count]
    }

    static func cachedStarfishSprite(variant: Int) -> CGImage? {
        if cachedStarfishFrames.isEmpty {
            let size = 24
            let scale: CGFloat = 2.0
            let colors: [(NSColor, NSColor)] = [
                (NSColor(srgbRed: 0.94, green: 0.54, blue: 0.45, alpha: 0.95), NSColor(srgbRed: 1.0, green: 0.85, blue: 0.76, alpha: 0.85)),
                (NSColor(srgbRed: 0.90, green: 0.56, blue: 0.70, alpha: 0.95), NSColor(srgbRed: 1.0, green: 0.86, blue: 0.92, alpha: 0.85))
            ]
            for (fillNS, dotNS) in colors {
                guard let ctx = CGContext(
                    data: nil, width: size * Int(scale), height: size * Int(scale),
                    bitsPerComponent: 8, bytesPerRow: 0, space: nativeColorSpace, bitmapInfo: nativeBitmapInfo
                ) else { continue }
                ctx.scaleBy(x: scale, y: scale)
                let cx: CGFloat = 12.0, cy: CGFloat = 12.0

                // Subtle bottom shadow
                ctx.setFillColor(shadowCGColor)
                ctx.fillEllipse(in: CGRect(x: 4.0, y: 2.5, width: 16.0, height: 6.5))

                // Rounded 5-arm starfish polygon
                ctx.beginPath()
                let pts = 10
                for i in 0..<pts {
                    let ang = CGFloat(i) * (.pi * 2.0 / CGFloat(pts)) + .pi * 0.5
                    let r: CGFloat = (i % 2 == 0) ? 9.4 : 4.2
                    let px = cx + cos(ang) * r
                    let py = cy + sin(ang) * (r * 0.76)
                    if i == 0 { ctx.move(to: CGPoint(x: px, y: py)) }
                    else { ctx.addLine(to: CGPoint(x: px, y: py)) }
                }
                ctx.closePath()
                ctx.setFillColor(fillNS.cgColor)
                ctx.setStrokeColor(fillNS.darker(by: 0.35).cgColor)
                ctx.setLineWidth(1.4)
                ctx.setLineJoin(.round)
                ctx.drawPath(using: .fillStroke)

                // Cute center dots
                ctx.setFillColor(dotNS.cgColor)
                ctx.fillEllipse(in: CGRect(x: cx - 1.1, y: cy - 0.8, width: 2.2, height: 1.8))
                for k in 0..<5 {
                    let ang = CGFloat(k) * (.pi * 2.0 / 5.0) + .pi * 0.5
                    ctx.fillEllipse(in: CGRect(x: cx + cos(ang) * 4.2 - 0.7, y: cy + sin(ang) * 3.1 - 0.6, width: 1.4, height: 1.2))
                }

                if let img = ctx.makeImage() { cachedStarfishFrames.append(img) }
            }
        }
        guard !cachedStarfishFrames.isEmpty else { return nil }
        return cachedStarfishFrames[abs(variant) % cachedStarfishFrames.count]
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
            colors: [NSColor.white.withAlphaComponent(0.85).cgColor, NSColor.clear.cgColor] as CFArray,
            locations: [0.0, 1.0]
        ) {
            ctx.drawRadialGradient(glow, startCenter: c, startRadius: 0, endCenter: c, endRadius: 7.0, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        // 4-point crisp star
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 8, y: 1))
        ctx.addQuadCurve(to: CGPoint(x: 15, y: 8), control: CGPoint(x: 8.8, y: 7.2))
        ctx.addQuadCurve(to: CGPoint(x: 8, y: 15), control: CGPoint(x: 8.8, y: 8.8))
        ctx.addQuadCurve(to: CGPoint(x: 1, y: 8), control: CGPoint(x: 7.2, y: 8.8))
        ctx.addQuadCurve(to: CGPoint(x: 8, y: 1), control: CGPoint(x: 7.2, y: 7.2))
        ctx.closePath()
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillPath()
        cachedSparkleCGImage = ctx.makeImage()
        return cachedSparkleCGImage
    }

    // MARK: - 6 Vector Species Shapes
    private static func drawEye(ctx: CGContext, x: CGFloat, y: CGFloat, radius: CGFloat, sleeping: Bool) {
        if sleeping {
            ctx.beginPath()
            ctx.move(to: CGPoint(x: x - radius * 0.9, y: y + 0.2))
            ctx.addQuadCurve(
                to: CGPoint(x: x + radius * 0.9, y: y + 0.2),
                control: CGPoint(x: x, y: y - radius * 0.85)
            )
            ctx.setStrokeColor(AquariumEngine.eyePupilColor)
            ctx.setLineWidth(1.1)
            ctx.setLineCap(.round)
            ctx.strokePath()
            return
        }
        let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
        ctx.beginPath()
        ctx.addEllipse(in: rect)
        ctx.setFillColor(AquariumEngine.eyeScleraColor)
        ctx.setStrokeColor(AquariumEngine.eyeRimColor)
        ctx.setLineWidth(0.55)
        ctx.drawPath(using: .fillStroke)

        let pr = radius * 0.58
        ctx.setFillColor(AquariumEngine.eyePupilColor)
        ctx.fillEllipse(in: CGRect(x: x - pr * 0.72, y: y - pr, width: pr * 2, height: pr * 2))

        let hr = max(0.6, radius * 0.28)
        ctx.setFillColor(AquariumEngine.eyeHighlightColor)
        ctx.fillEllipse(in: CGRect(x: x + radius * 0.12, y: y + radius * 0.18, width: hr, height: hr))
    }

    private static func drawSoftShadow(ctx: CGContext, rect: CGRect) {
        ctx.setFillColor(AquariumEngine.shadowCGColor)
        ctx.fillEllipse(in: rect.offsetBy(dx: 0, dy: -2.1))
    }

    private static func drawGoldfish(ctx: CGContext, palette: VectorPalette, wag: CGFloat, wagCos: CGFloat, sleeping: Bool) {
        drawSoftShadow(ctx: ctx, rect: CGRect(x: -11, y: -8.5, width: 24, height: 17))

        let tailSway = wag * 4.0
        ctx.beginPath()
        ctx.move(to: CGPoint(x: -9.5, y: 1.5))
        ctx.addCurve(to: CGPoint(x: -24.5, y: 10.5 + tailSway), control1: CGPoint(x: -15.0, y: 8.5 + tailSway * 0.4), control2: CGPoint(x: -20.5, y: 12.0 + tailSway * 0.8))
        ctx.addQuadCurve(to: CGPoint(x: -16.5, y: tailSway * 0.45), control: CGPoint(x: -20.5, y: 3.5 + tailSway * 0.6))
        ctx.addQuadCurve(to: CGPoint(x: -23.5, y: -9.5 + tailSway), control: CGPoint(x: -20.0, y: -3.5 + tailSway * 0.6))
        ctx.addCurve(to: CGPoint(x: -9.5, y: -1.8), control1: CGPoint(x: -19.5, y: -11.0 + tailSway * 0.8), control2: CGPoint(x: -14.5, y: -7.5 + tailSway * 0.4))
        ctx.closePath()
        ctx.move(to: CGPoint(x: -5.5, y: 6.2))
        ctx.addCurve(to: CGPoint(x: 4.5, y: 6.8), control1: CGPoint(x: -4.5, y: 13.5 + wag * 1.1), control2: CGPoint(x: 2.0, y: 13.0 + wag * 0.8))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.75)
        ctx.drawPath(using: .fillStroke)

        let body = CGMutablePath()
        body.move(to: CGPoint(x: 13.5, y: 0))
        body.addCurve(to: CGPoint(x: -10.5, y: 1.8), control1: CGPoint(x: 11.5, y: 9.8), control2: CGPoint(x: -4.5, y: 9.6))
        body.addLine(to: CGPoint(x: -10.5, y: -1.8))
        body.addCurve(to: CGPoint(x: 13.5, y: 0), control1: CGPoint(x: -4.5, y: -10.2), control2: CGPoint(x: 11.5, y: -10.0))
        body.closeSubpath()

        ctx.addPath(body)
        ctx.setFillColor(palette.base)
        ctx.fillPath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 11.8, y: 2.2))
        ctx.addCurve(to: CGPoint(x: -9.8, y: 1.8), control1: CGPoint(x: 9.2, y: 9.0), control2: CGPoint(x: -4.2, y: 8.8))
        ctx.addQuadCurve(to: CGPoint(x: 11.8, y: 2.2), control: CGPoint(x: 1.0, y: 4.5))
        ctx.closePath()
        ctx.setFillColor(palette.dark)
        ctx.fillPath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 11.5, y: -2.0))
        ctx.addCurve(to: CGPoint(x: -8.5, y: -2.4), control1: CGPoint(x: 9.0, y: -9.2), control2: CGPoint(x: -3.5, y: -9.0))
        ctx.addQuadCurve(to: CGPoint(x: 11.5, y: -2.0), control: CGPoint(x: 1.5, y: -3.2))
        ctx.closePath()
        ctx.setFillColor(palette.belly)
        ctx.fillPath()

        ctx.addPath(body)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.9)
        ctx.strokePath()

        let pecSway = wagCos * 1.8
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 2.2, y: -2.2))
        ctx.addCurve(to: CGPoint(x: -3.8, y: -6.8 + pecSway * 0.4), control1: CGPoint(x: 2.5, y: -8.2 + pecSway), control2: CGPoint(x: -1.8, y: -9.5 + pecSway))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.65)
        ctx.drawPath(using: .fillStroke)

        drawEye(ctx: ctx, x: 7.4, y: 2.1, radius: 2.2, sleeping: sleeping)
    }

    private static func drawClownfish(ctx: CGContext, palette: VectorPalette, wag: CGFloat, wagCos: CGFloat, sleeping: Bool) {
        drawSoftShadow(ctx: ctx, rect: CGRect(x: -12, y: -7.5, width: 25, height: 15))

        let tailSway = wag * 3.4
        ctx.beginPath()
        ctx.move(to: CGPoint(x: -10.5, y: 2.4))
        ctx.addCurve(to: CGPoint(x: -10.5, y: -2.4), control1: CGPoint(x: -21.0, y: 8.5 + tailSway), control2: CGPoint(x: -21.0, y: -8.5 + tailSway))
        ctx.closePath()
        ctx.move(to: CGPoint(x: -7.5, y: 5.5))
        ctx.addCurve(to: CGPoint(x: 3.5, y: 6.0), control1: CGPoint(x: -6.0, y: 12.2 + wag * 0.9), control2: CGPoint(x: 1.5, y: 11.8 + wag * 0.6))
        ctx.closePath()
        ctx.move(to: CGPoint(x: -7.5, y: -5.2))
        ctx.addQuadCurve(to: CGPoint(x: -1.5, y: -6.2), control: CGPoint(x: -5.5, y: -10.0))
        ctx.closePath()
        ctx.setFillColor(palette.base)
        ctx.setStrokeColor(AquariumEngine.clownTrimColor)
        ctx.setLineWidth(0.85)
        ctx.drawPath(using: .fillStroke)

        let body = CGMutablePath()
        body.move(to: CGPoint(x: 13.0, y: 0))
        body.addCurve(to: CGPoint(x: -11.5, y: 2.2), control1: CGPoint(x: 11.5, y: 8.8), control2: CGPoint(x: -4.5, y: 8.8))
        body.addLine(to: CGPoint(x: -11.5, y: -2.2))
        body.addCurve(to: CGPoint(x: 13.0, y: 0), control1: CGPoint(x: -4.5, y: -8.8), control2: CGPoint(x: 11.5, y: -8.8))
        body.closeSubpath()

        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()

        ctx.setFillColor(palette.base)
        ctx.fill(CGRect(x: -13, y: -10, width: 28, height: 20))

        let bands = CGMutablePath()
        func addBand(_ x1: CGFloat, _ x2: CGFloat, _ bulge: CGFloat) {
            bands.move(to: CGPoint(x: x1, y: 10))
            bands.addQuadCurve(to: CGPoint(x: x1, y: -10), control: CGPoint(x: x1 + bulge, y: 0))
            bands.addLine(to: CGPoint(x: x2, y: -10))
            bands.addQuadCurve(to: CGPoint(x: x2, y: 10), control: CGPoint(x: x2 + bulge, y: 0))
            bands.closeSubpath()
        }
        addBand(4.2, 6.8, 1.2)
        addBand(-2.2, 1.0, 1.6)
        addBand(-10.4, -8.4, 0.5)
        ctx.addPath(bands)
        ctx.setFillColor(AquariumEngine.whiteBandColor)
        ctx.setStrokeColor(AquariumEngine.clownTrimColor)
        ctx.setLineWidth(0.75)
        ctx.drawPath(using: .fillStroke)
        ctx.restoreGState()

        ctx.addPath(body)
        ctx.setStrokeColor(AquariumEngine.clownTrimColor)
        ctx.setLineWidth(0.85)
        ctx.strokePath()

        let pecSway = wagCos * 1.5
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 2.5, y: -1.8))
        ctx.addCurve(to: CGPoint(x: -2.2, y: -6.2 + pecSway * 0.4), control1: CGPoint(x: 2.8, y: -7.5 + pecSway), control2: CGPoint(x: -1.2, y: -8.0 + pecSway))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.setStrokeColor(AquariumEngine.clownTrimColor)
        ctx.setLineWidth(0.75)
        ctx.drawPath(using: .fillStroke)

        drawEye(ctx: ctx, x: 8.6, y: 1.7, radius: 1.9, sleeping: sleeping)
    }

    private static func drawNeon(ctx: CGContext, palette: VectorPalette, wag: CGFloat, wagCos: CGFloat, sleeping: Bool) {
        drawSoftShadow(ctx: ctx, rect: CGRect(x: -12, y: -4.5, width: 24.5, height: 9))

        let tailSway = wag * 3.0
        ctx.beginPath()
        ctx.move(to: CGPoint(x: -11.0, y: 1.0))
        ctx.addLine(to: CGPoint(x: -18.5, y: 5.5 + tailSway))
        ctx.addLine(to: CGPoint(x: -14.8, y: tailSway * 0.5))
        ctx.addLine(to: CGPoint(x: -18.5, y: -5.5 + tailSway))
        ctx.addLine(to: CGPoint(x: -11.0, y: -1.0))
        ctx.closePath()
        ctx.move(to: CGPoint(x: -3.2, y: 3.6))
        ctx.addLine(to: CGPoint(x: -5.2, y: 8.0 + wag * 0.6))
        ctx.addLine(to: CGPoint(x: 1.0, y: 4.1))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.6)
        ctx.drawPath(using: .fillStroke)

        let body = CGMutablePath()
        body.move(to: CGPoint(x: 12.5, y: 0))
        body.addCurve(to: CGPoint(x: -11.5, y: 1.1), control1: CGPoint(x: 8.0, y: 5.2), control2: CGPoint(x: -5.5, y: 4.6))
        body.addLine(to: CGPoint(x: -11.5, y: -1.1))
        body.addCurve(to: CGPoint(x: 12.5, y: 0), control1: CGPoint(x: -5.5, y: -4.6), control2: CGPoint(x: 8.0, y: -5.2))
        body.closeSubpath()

        ctx.addPath(body)
        ctx.setFillColor(palette.belly)
        ctx.fillPath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 2.0, y: -0.2))
        ctx.addLine(to: CGPoint(x: -11.2, y: -0.2))
        ctx.addLine(to: CGPoint(x: -11.2, y: -1.1))
        ctx.addCurve(to: CGPoint(x: 2.0, y: -3.5), control1: CGPoint(x: -5.5, y: -4.3), control2: CGPoint(x: -1.0, y: -4.0))
        ctx.closePath()
        ctx.setFillColor(AquariumEngine.neonCoralColor)
        ctx.fillPath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 12.0, y: 0.2))
        ctx.addCurve(to: CGPoint(x: -11.2, y: 1.1), control1: CGPoint(x: 7.8, y: 4.9), control2: CGPoint(x: -5.5, y: 4.4))
        ctx.addLine(to: CGPoint(x: -11.2, y: 0.3))
        ctx.closePath()
        ctx.setFillColor(palette.light)
        ctx.fillPath()

        ctx.addPath(body)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.75)
        ctx.strokePath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 2.5, y: -1.2))
        ctx.addLine(to: CGPoint(x: -1.2, y: -4.2 + wagCos * 0.8))
        ctx.addLine(to: CGPoint(x: -0.5, y: -1.5))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.fillPath()

        drawEye(ctx: ctx, x: 8.2, y: 1.0, radius: 1.75, sleeping: sleeping)
    }

    private static func drawManta(ctx: CGContext, palette: VectorPalette, phase: CGFloat, amp: CGFloat, sleeping: Bool) {
        let flap = sin(phase) * amp
        let whip1 = sin(phase - 1.1) * 3.5 * amp
        let whip2 = sin(phase - 2.2) * 5.2 * amp

        drawSoftShadow(ctx: ctx, rect: CGRect(x: -12, y: -7, width: 26, height: 14))

        ctx.beginPath()
        ctx.move(to: CGPoint(x: -11.0, y: 0))
        ctx.addCurve(to: CGPoint(x: -32.0, y: whip2), control1: CGPoint(x: -18.0, y: whip1), control2: CGPoint(x: -25.0, y: -whip1 * 0.6 + whip2 * 0.7))
        ctx.setStrokeColor(palette.dark)
        ctx.setLineWidth(1.5)
        ctx.setLineCap(.round)
        ctx.strokePath()

        let farWingY: CGFloat = 11.5 + flap * 4.2
        let nearWingY: CGFloat = -13.2 + flap * 5.8

        let body = CGMutablePath()
        body.move(to: CGPoint(x: 15.2, y: 1.8))
        body.addQuadCurve(to: CGPoint(x: -1.5, y: farWingY), control: CGPoint(x: 7.5, y: 5.5 + flap * 2.0))
        body.addQuadCurve(to: CGPoint(x: -12.0, y: 1.2), control: CGPoint(x: -7.5, y: 5.8 + flap * 1.8))
        body.addLine(to: CGPoint(x: -12.0, y: -1.2))
        body.addQuadCurve(to: CGPoint(x: -3.5, y: nearWingY), control: CGPoint(x: -8.0, y: -6.2 + flap * 2.4))
        body.addQuadCurve(to: CGPoint(x: 15.0, y: -2.0), control: CGPoint(x: 7.0, y: -5.8 + flap * 2.2))
        body.addQuadCurve(to: CGPoint(x: 12.8, y: 0.0), control: CGPoint(x: 13.8, y: -0.9))
        body.addQuadCurve(to: CGPoint(x: 15.2, y: 1.8), control: CGPoint(x: 13.8, y: 0.9))
        body.closeSubpath()

        ctx.addPath(body)
        ctx.setFillColor(palette.base)
        ctx.fillPath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 13.5, y: -1.8))
        ctx.addQuadCurve(to: CGPoint(x: -3.5, y: nearWingY + 0.5), control: CGPoint(x: 6.5, y: -5.5 + flap * 2.4))
        ctx.addQuadCurve(to: CGPoint(x: 10.5, y: -2.8), control: CGPoint(x: 2, y: -3.0 + flap * 1.5))
        ctx.closePath()
        ctx.setFillColor(palette.belly)
        ctx.fillPath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 11, y: 0.4))
        ctx.addLine(to: CGPoint(x: -2, y: 4.5 + flap * 1.5))
        ctx.addLine(to: CGPoint(x: -7, y: 0.2))
        ctx.addLine(to: CGPoint(x: -2, y: -3.2 + flap * 1.5))
        ctx.closePath()
        ctx.setFillColor(palette.light)
        ctx.fillPath()

        ctx.addPath(body)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.9)
        ctx.strokePath()

        drawEye(ctx: ctx, x: 11.4, y: 2.5, radius: 1.35, sleeping: sleeping)
        drawEye(ctx: ctx, x: 11.0, y: -2.6, radius: 1.35, sleeping: sleeping)
    }

    private static func drawArowana(ctx: CGContext, palette: VectorPalette, wag: CGFloat, wagCos: CGFloat, sleeping: Bool) {
        drawSoftShadow(ctx: ctx, rect: CGRect(x: -20, y: -6.5, width: 40, height: 13))

        let tailSway = wag * 3.8
        ctx.beginPath()
        ctx.move(to: CGPoint(x: -18.0, y: 2.5))
        ctx.addCurve(to: CGPoint(x: -18.0, y: -2.5), control1: CGPoint(x: -29.0, y: 9.0 + tailSway), control2: CGPoint(x: -29.0, y: -9.0 + tailSway))
        ctx.closePath()
        ctx.move(to: CGPoint(x: -17.5, y: 4.5))
        ctx.addCurve(to: CGPoint(x: -2.0, y: 5.8), control1: CGPoint(x: -16.0, y: 10.2 + wag * 1.1), control2: CGPoint(x: -6.5, y: 9.5 + wag * 0.7))
        ctx.closePath()
        ctx.move(to: CGPoint(x: -17.5, y: -4.2))
        ctx.addCurve(to: CGPoint(x: 0.5, y: -5.6), control1: CGPoint(x: -15.5, y: -10.5 + wag * 1.1), control2: CGPoint(x: -5.0, y: -9.8 + wag * 0.7))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.75)
        ctx.drawPath(using: .fillStroke)

        let body = CGMutablePath()
        body.move(to: CGPoint(x: 20.0, y: 1.6))
        body.addCurve(to: CGPoint(x: -18.5, y: 3.2), control1: CGPoint(x: 13.0, y: 6.8), control2: CGPoint(x: -7.0, y: 6.8))
        body.addLine(to: CGPoint(x: -18.5, y: -3.0))
        body.addCurve(to: CGPoint(x: 20.0, y: 1.6), control1: CGPoint(x: -6.0, y: -7.2), control2: CGPoint(x: 14.5, y: -6.2))
        body.closeSubpath()

        ctx.addPath(body)
        ctx.setFillColor(palette.base)
        ctx.fillPath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 18.0, y: 2.3))
        ctx.addCurve(to: CGPoint(x: -18.0, y: 3.0), control1: CGPoint(x: 11.5, y: 6.4), control2: CGPoint(x: -7.0, y: 6.4))
        ctx.addLine(to: CGPoint(x: -18.0, y: 1.8))
        ctx.closePath()
        ctx.setFillColor(palette.dark)
        ctx.fillPath()

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 17.0, y: -1.8))
        ctx.addCurve(to: CGPoint(x: -16.5, y: -3.0), control1: CGPoint(x: 11.0, y: -5.8), control2: CGPoint(x: -5.0, y: -6.5))
        ctx.addLine(to: CGPoint(x: -16.5, y: -1.8))
        ctx.closePath()
        ctx.setFillColor(palette.belly)
        ctx.fillPath()

        ctx.beginPath()
        for sx in stride(from: -11.0, through: 7.0, by: 4.5) {
            ctx.move(to: CGPoint(x: sx + 1.8, y: 2.4))
            ctx.addQuadCurve(to: CGPoint(x: sx + 1.8, y: -2.0), control: CGPoint(x: sx + 3.4, y: 0.2))
        }
        ctx.setStrokeColor(palette.light)
        ctx.setLineWidth(0.65)
        ctx.strokePath()

        ctx.addPath(body)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.9)
        ctx.strokePath()

        let barbSway = wag * 0.9
        ctx.setStrokeColor(palette.dark)
        ctx.setLineWidth(0.9)
        ctx.setLineCap(.round)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 19.2, y: -0.6))
        ctx.addQuadCurve(to: CGPoint(x: 23.6, y: -2.4 + barbSway), control: CGPoint(x: 21.8, y: -0.8))
        ctx.move(to: CGPoint(x: 18.6, y: -1.4))
        ctx.addQuadCurve(to: CGPoint(x: 22.8, y: -3.6 + barbSway * 0.8), control: CGPoint(x: 21.0, y: -2.0))
        ctx.strokePath()

        let pecSway = wagCos * 1.4
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 8.5, y: -2.4))
        ctx.addCurve(to: CGPoint(x: -3.5, y: -10.5 + pecSway), control1: CGPoint(x: 5.5, y: -7.5 + pecSway * 0.5), control2: CGPoint(x: 0.5, y: -9.8 + pecSway))
        ctx.addLine(to: CGPoint(x: 5.0, y: -3.8))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.7)
        ctx.drawPath(using: .fillStroke)

        drawEye(ctx: ctx, x: 14.2, y: 2.0, radius: 1.95, sleeping: sleeping)
    }

    private static func drawPuffer(ctx: CGContext, palette: VectorPalette, phase: CGFloat, wag: CGFloat, sleeping: Bool, puffed: Bool) {
        if puffed {
            ctx.scaleBy(x: 1.18, y: 1.18)
        }
        drawSoftShadow(ctx: ctx, rect: CGRect(x: -10, y: -9.5, width: 21, height: 19))

        let tailSway = wag * 2.8
        ctx.beginPath()
        ctx.move(to: CGPoint(x: -9.2, y: 1.6))
        ctx.addCurve(to: CGPoint(x: -9.2, y: -1.6), control1: CGPoint(x: -16.5, y: 5.8 + tailSway), control2: CGPoint(x: -16.5, y: -5.8 + tailSway))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.75)
        ctx.drawPath(using: .fillStroke)

        ctx.beginPath()
        let spineAngles: [CGFloat] = [0.65, 1.15, 1.65, 2.20, 2.70, -2.55, -2.0, -1.45, -0.95]
        for ang in spineAngles {
            let bx = cos(ang) * 9.5
            let by = sin(ang) * 8.6
            let tx = cos(ang) * 12.2
            let ty = sin(ang) * 11.2
            let px = -sin(ang) * 1.4
            let py = cos(ang) * 1.4
            ctx.move(to: CGPoint(x: bx + px, y: by + py))
            ctx.addQuadCurve(to: CGPoint(x: bx - px, y: by - py), control: CGPoint(x: tx, y: ty))
            ctx.closePath()
        }
        ctx.setFillColor(palette.light)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.6)
        ctx.drawPath(using: .fillStroke)

        let bodyRect = CGRect(x: -10.0, y: -9.2, width: 21.0, height: 18.4)
        ctx.setFillColor(palette.base)
        ctx.fillEllipse(in: bodyRect)

        ctx.beginPath()
        ctx.move(to: CGPoint(x: -9.6, y: -1.0))
        ctx.addCurve(to: CGPoint(x: 10.6, y: -1.0), control1: CGPoint(x: -7.5, y: -11.4), control2: CGPoint(x: 8.5, y: -11.4))
        ctx.addQuadCurve(to: CGPoint(x: -9.6, y: -1.0), control: CGPoint(x: 0.5, y: -2.5))
        ctx.closePath()
        ctx.setFillColor(palette.belly)
        ctx.fillPath()

        ctx.beginPath()
        ctx.addEllipse(in: CGRect(x: -4.5, y: 3.5, width: 2.5, height: 2.0))
        ctx.addEllipse(in: CGRect(x: 0.2, y: 5.2, width: 2.2, height: 1.8))
        ctx.addEllipse(in: CGRect(x: -7.0, y: 1.5, width: 2.0, height: 1.7))
        ctx.addEllipse(in: CGRect(x: 3.2, y: 4.0, width: 1.8, height: 1.6))
        ctx.setFillColor(palette.dark)
        ctx.fillPath()

        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.9)
        ctx.strokeEllipse(in: bodyRect)

        let flutter = sin(phase * 2.0) * (sleeping ? 0.4 : 2.2)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 0.8, y: -1.5))
        ctx.addCurve(to: CGPoint(x: -3.2, y: -4.6 + flutter * 0.4), control1: CGPoint(x: 1.2, y: -5.5 + flutter), control2: CGPoint(x: -2.2, y: -6.2 + flutter))
        ctx.closePath()
        ctx.setFillColor(palette.fin)
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.65)
        ctx.drawPath(using: .fillStroke)

        ctx.beginPath()
        ctx.move(to: CGPoint(x: 9.6, y: -0.6))
        ctx.addQuadCurve(to: CGPoint(x: 10.9, y: -0.2), control: CGPoint(x: 10.4, y: -1.3))
        ctx.setStrokeColor(palette.outline)
        ctx.setLineWidth(0.85)
        ctx.setLineCap(.round)
        ctx.strokePath()

        drawEye(ctx: ctx, x: 5.8, y: 2.2, radius: 2.35, sleeping: sleeping)
    }
}

// MARK: - TankView (Pure Hardware CALayer Sprite Pooling)
final class TankView: NSView {
    let engine: AquariumEngine
    private var fishLayers: [CALayer] = []
    private var pelletLayers: [CALayer] = []
    private var bubbleLayers: [CALayer] = []
    private var seaweedLayers: [CALayer] = []
    private var ambientBubbleLayers: [CALayer] = []
    private var snowLayers: [CALayer] = []
    private var rippleLayers: [CALayer] = []
    private var jellyfishLayers: [CALayer] = []
    private var crabLayers: [CALayer] = []
    private var clamLayers: [CALayer] = []
    private var clamSparkleLayers: [CALayer] = []
    private var baitfishLayers: [CALayer] = []
    private var starfishLayers: [CALayer] = []
    private var lastSeaweedFrame: Int = -1

    init(frame: NSRect, engine: AquariumEngine) {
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

        // 1. Marine snow & seaweed spores
        let snow = showAmbient ? engine.marineSnow : []
        while snowLayers.count < snow.count {
            let l = CALayer()
            l.contents = AquariumEngine.cachedPlanktonSprite()
            l.zPosition = -25
            rootLayer.addSublayer(l)
            snowLayers.append(l)
        }
        for i in 0..<snowLayers.count {
            let l = snowLayers[i]
            if i < snow.count {
                let m = snow[i]
                if l.isHidden { l.isHidden = false }
                let d = m.size * 1.5
                l.bounds = CGRect(x: 0, y: 0, width: d, height: d)
                l.position = CGPoint(x: m.x, y: m.y)
                if m.isSeaweedSpore {
                    let lifeFrac = CGFloat(min(1.0, m.age / max(0.1, m.maxAge)))
                    l.opacity = Float(0.22 + sin(lifeFrac * .pi) * 0.58)
                } else {
                    l.opacity = Float(0.585 + 0.235 * sin(m.phase * 1.4))
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 2. Swaying seaweed clusters (updated ~8 FPS)
        let seaweeds = showAmbient ? engine.seaweeds : []
        let seaweedFrameChanged = (engine.seaweedFrameIndex != lastSeaweedFrame) || (seaweedLayers.count != seaweeds.count)
        while seaweedLayers.count < seaweeds.count {
            let l = CALayer()
            l.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            l.zPosition = -20
            l.contentsScale = 1.5
            rootLayer.addSublayer(l)
            seaweedLayers.append(l)
        }
        for i in 0..<seaweedLayers.count {
            let l = seaweedLayers[i]
            if i < seaweeds.count {
                let sw = seaweeds[i]
                if l.isHidden { l.isHidden = false }
                l.bounds = CGRect(x: 0, y: 0, width: sw.width, height: sw.height)
                l.position = CGPoint(x: sw.x, y: 0)
                l.opacity = sw.opacity
                if seaweedFrameChanged {
                    let fIdx = (engine.seaweedFrameIndex + sw.phaseOffset) % 10
                    let img = AquariumEngine.cachedSeaweedSprite(variant: sw.variant, frame: fIdx)
                    if l.contents as AnyObject? !== img as AnyObject {
                        l.contents = img
                    }
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }
        if showAmbient {
            lastSeaweedFrame = engine.seaweedFrameIndex
        }

        // 3. Ambient bubble vents (max 20)
        let ambBubbles = showAmbient ? engine.ambientBubbles : []
        while ambientBubbleLayers.count < ambBubbles.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 10, height: 10)
            l.contents = AquariumEngine.cachedBubbleSprite()
            l.contentsScale = 2.0
            l.zPosition = -15
            rootLayer.addSublayer(l)
            ambientBubbleLayers.append(l)
        }
        for i in 0..<ambientBubbleLayers.count {
            let l = ambientBubbleLayers[i]
            if i < ambBubbles.count {
                let ab = ambBubbles[i]
                if l.isHidden { l.isHidden = false }
                l.position = CGPoint(x: ab.x, y: ab.y)
                l.transform = CATransform3DMakeScale(ab.scale, ab.scale, 1.0)
                l.opacity = Float(max(0.0, min(1.0, ab.alpha)))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4. Surface ripples
        let ripples = showAmbient ? engine.ripples : []
        while rippleLayers.count < ripples.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 64, height: 18)
            l.contents = AquariumEngine.cachedRippleSprite()
            l.contentsScale = 2.0
            l.zPosition = -10
            rootLayer.addSublayer(l)
            rippleLayers.append(l)
        }
        for i in 0..<rippleLayers.count {
            let l = rippleLayers[i]
            if i < ripples.count {
                let r = ripples[i]
                if l.isHidden { l.isHidden = false }
                let p = CGFloat(min(1.0, r.age / r.duration))
                l.position = CGPoint(x: r.x, y: r.y)
                l.transform = CATransform3DMakeScale(0.4 + 1.4 * p, 0.4 + 0.8 * p, 1.0)
                l.opacity = Float((1.0 - p) * 0.72)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4b. Static Seabed Starfish (0% CPU)
        let starfishes = showAmbient ? engine.starfishes : []
        while starfishLayers.count < starfishes.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 24, height: 24)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.35)
            l.contentsScale = 2.0
            l.zPosition = -19
            rootLayer.addSublayer(l)
            starfishLayers.append(l)
        }
        for i in 0..<starfishLayers.count {
            let l = starfishLayers[i]
            if i < starfishes.count {
                let sf = starfishes[i]
                if l.isHidden { l.isHidden = false }
                if let img = AquariumEngine.cachedStarfishSprite(variant: sf.variant),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: sf.x, y: sf.y)
                var t = CATransform3DMakeScale(sf.scale, sf.scale, 1.0)
                t = CATransform3DRotate(t, sf.rotation, 0, 0, 1)
                l.transform = t
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4c. Pearl Clams on seabed (48pt width, 6 frames + sparkle stars)
        let activeSeaLife = engine.config.enabled
        let clams = activeSeaLife ? engine.clams : []
        while clamLayers.count < clams.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 48, height: 43)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.22)
            l.contentsScale = 2.0
            l.zPosition = -18
            rootLayer.addSublayer(l)
            clamLayers.append(l)
        }
        let maxSparkles = clams.count * 2
        while clamSparkleLayers.count < maxSparkles {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 12, height: 12)
            l.contents = AquariumEngine.cachedSparkleSprite()
            l.contentsScale = 2.0
            l.zPosition = -17
            rootLayer.addSublayer(l)
            clamSparkleLayers.append(l)
        }
        for i in 0..<clamLayers.count {
            let l = clamLayers[i]
            if i < clams.count {
                let cl = clams[i]
                if l.isHidden { l.isHidden = false }
                let fIdx = min(5, max(0, Int(round(cl.openProgress * 5.0))))
                if let img = AquariumEngine.cachedClamSprite(frame: fIdx, colorHex: engine.config.clamColorHex),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: cl.x, y: cl.y)
                l.transform = CATransform3DMakeScale(cl.scale, cl.scale, 1.0)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }
        for i in 0..<clamSparkleLayers.count {
            let l = clamSparkleLayers[i]
            let cIdx = i / 2
            let subIdx = i % 2
            if cIdx < clams.count && clams[cIdx].openProgress > 0.65 {
                let cl = clams[cIdx]
                if l.isHidden { l.isHidden = false }
                let twinkle = 0.5 + 0.5 * sin(cl.sparklePhase + Double(subIdx) * 2.1)
                let dx: CGFloat = subIdx == 0 ? -8.5 : 9.5
                let dy: CGFloat = subIdx == 0 ? 15.0 : 12.0
                l.position = CGPoint(x: cl.x + dx * cl.scale, y: cl.y + dy * cl.scale)
                let sc = CGFloat(0.55 + twinkle * 0.50)
                l.transform = CATransform3DMakeScale(sc, sc, 1.0)
                l.opacity = Float((0.35 + 0.65 * twinkle) * ((cl.openProgress - 0.65) / 0.35))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4d. Seabed Crabs (~36pt width)
        let crabs = activeSeaLife ? engine.crabs : []
        while crabLayers.count < crabs.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 42, height: 32)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.25)
            l.contentsScale = 2.0
            l.zPosition = -12
            rootLayer.addSublayer(l)
            crabLayers.append(l)
        }
        for i in 0..<crabLayers.count {
            let l = crabLayers[i]
            if i < crabs.count {
                let c = crabs[i]
                if l.isHidden { l.isHidden = false }
                if let img = AquariumEngine.cachedCrabSprite(frame: c.frameIndex, colorHex: engine.config.crabColorHex),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: c.x, y: c.y)
                l.transform = CATransform3DMakeScale(c.dir * c.scale, c.scale, 1.0)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4e. Bioluminescent Jellyfish (~34pt bell width, ~56pt height)
        let jellyfishes = activeSeaLife ? engine.jellyfishes : []
        while jellyfishLayers.count < jellyfishes.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 42, height: 60)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.65)
            l.contentsScale = 2.0
            l.zPosition = -4
            rootLayer.addSublayer(l)
            jellyfishLayers.append(l)
        }
        for i in 0..<jellyfishLayers.count {
            let l = jellyfishLayers[i]
            if i < jellyfishes.count {
                let j = jellyfishes[i]
                if j.isActive && j.opacity > 0.01 {
                    if l.isHidden { l.isHidden = false }
                    if let img = AquariumEngine.cachedJellyfishSprite(variant: j.variant, frame: j.frameIndex, colorHex: engine.config.jellyfishColorHex),
                       l.contents as AnyObject? !== img as AnyObject {
                        l.contents = img
                    }
                    l.position = CGPoint(x: j.x, y: j.y)
                    var t = CATransform3DMakeScale(j.scale, j.scale, 1.0)
                    t = CATransform3DRotate(t, j.tilt, 0, 0, 1)
                    l.transform = t
                    l.opacity = Float(j.opacity)
                } else if !l.isHidden {
                    l.isHidden = true
                }
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 4f. Passing Baitfish School (32x15pt crisp herring sprites)
        let baitActive = activeSeaLife && engine.baitfishActive
        let baitfish = baitActive ? engine.baitfish : []
        while baitfishLayers.count < engine.baitfish.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 32, height: 15)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            l.contentsScale = 2.0
            l.zPosition = -2
            rootLayer.addSublayer(l)
            baitfishLayers.append(l)
        }
        for i in 0..<baitfishLayers.count {
            let l = baitfishLayers[i]
            if i < baitfish.count {
                let m = baitfish[i]
                if l.isHidden { l.isHidden = false }
                let fIdx = (engine.baitfishFrameIndex + m.frameOffset) % 6
                if let img = AquariumEngine.cachedBaitfishSprite(frame: fIdx, colorHex: engine.config.baitfishColorHex),
                   l.contents as AnyObject? !== img as AnyObject {
                    l.contents = img
                }
                l.position = CGPoint(x: m.x, y: m.y)
                l.transform = CATransform3DMakeScale(engine.baitfishDir * m.scale, m.scale, 1.0)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 5. Food pellets
        let pellets = engine.pellets
        while pelletLayers.count < pellets.count {
            let l = CALayer()
            l.bounds = CGRect(x: 0, y: 0, width: 8, height: 6)
            l.contents = AquariumEngine.cachedPelletSprite()
            l.contentsScale = 2.0
            l.zPosition = 0.5
            rootLayer.addSublayer(l)
            pelletLayers.append(l)
        }
        for i in 0..<pelletLayers.count {
            let l = pelletLayers[i]
            if i < pellets.count {
                let p = pellets[i]
                if l.isHidden { l.isHidden = false }
                l.position = CGPoint(x: p.x, y: p.y)
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 6. Fish bubbles & sleep zZz
        let bubbles = engine.bubbles
        while bubbleLayers.count < bubbles.count {
            let l = CALayer()
            l.contentsScale = 2.0
            l.zPosition = 1.5
            rootLayer.addSublayer(l)
            bubbleLayers.append(l)
        }
        for i in 0..<bubbleLayers.count {
            let l = bubbleLayers[i]
            if i < bubbles.count {
                let b = bubbles[i]
                if l.isHidden { l.isHidden = false }
                if b.symbol == "z" || b.symbol == "Z" {
                    let img = AquariumEngine.cachedZSprite(b.symbol)
                    if l.contents as AnyObject? !== img as AnyObject {
                        l.contents = img
                    }
                    l.bounds = CGRect(x: 0, y: 0, width: 14, height: 16)
                    l.anchorPoint = CGPoint(x: 0.15, y: 0.15)
                    l.position = CGPoint(x: b.x, y: b.y)
                } else {
                    let img = AquariumEngine.cachedBubbleSprite()
                    if l.contents as AnyObject? !== img as AnyObject {
                        l.contents = img
                    }
                    let d = max(6.0, min(11.0, b.fontSize * 0.85))
                    l.bounds = CGRect(x: 0, y: 0, width: d, height: d)
                    l.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                    l.position = CGPoint(x: b.x, y: b.y)
                }
                l.opacity = Float(max(0.0, min(1.0, b.alpha)))
            } else if !l.isHidden {
                l.isHidden = true
            }
        }

        // 7. Fishes (with 3D depth layering + smooth turn flip)
        let fishes = engine.fishes
        while fishLayers.count < fishes.count {
            let l = CALayer()
            l.contentsScale = 2.0
            l.minificationFilter = .linear
            l.magnificationFilter = .linear
            rootLayer.addSublayer(l)
            fishLayers.append(l)
        }
        for i in 0..<fishLayers.count {
            let l = fishLayers[i]
            if i < fishes.count {
                let fish = fishes[i]
                guard fish.speciesIndex < engine.config.species.count else {
                    if !l.isHidden { l.isHidden = true }
                    continue
                }
                let sp = engine.config.species[fish.speciesIndex]
                if let sprite = AquariumEngine.cachedFishSpriteForLayer(fish: fish, species: sp) {
                    if l.isHidden { l.isHidden = false }
                    if l.contents as AnyObject? !== sprite.image as AnyObject {
                        l.contents = sprite.image
                    }
                    let bobY = sin(CGFloat(fish.animPhase)) * (fish.isSleeping ? 0.6 : 1.8)
                    l.bounds = CGRect(origin: .zero, size: sprite.drawRect.size)
                    l.anchorPoint = sprite.anchorPoint
                    l.position = CGPoint(x: fish.x, y: fish.y + bobY)
                    l.zPosition = fish.depth
                    l.opacity = Float(0.86 + ((fish.depth - 0.84) / 0.28) * 0.14)

                    let pitch: CGFloat = fish.isSleeping ? 0 : max(-0.36, min(0.36, atan2(fish.vy, max(abs(fish.vx), 28.0))))
                    var t = CATransform3DMakeScale(fish.visualFacingScale * fish.depth, fish.depth, 1.0)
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

// MARK: - Minimalist Vector Menu Bar Icon
func makeMenuBarFishIcon() -> NSImage {
    let size = NSSize(width: 18, height: 18)
    let img = NSImage(size: size, flipped: false) { _ in
        NSColor.black.setStroke()
        NSColor.black.setFill()

        // Minimalist continuous line-art fish silhouette (inspired by clean Swift/Antigravity curves)
        let body = NSBezierPath()
        body.lineWidth = 1.65
        body.lineCapStyle = .round
        body.lineJoinStyle = .round

        // Upper curve: tail tip -> arch -> nose
        body.move(to: NSPoint(x: 2.2, y: 13.0))
        body.curve(to: NSPoint(x: 16.0, y: 9.0),
                   controlPoint1: NSPoint(x: 6.2, y: 9.2),
                   controlPoint2: NSPoint(x: 11.4, y: 15.2))
        // Lower curve: nose -> belly -> lower tail tip
        body.curve(to: NSPoint(x: 2.2, y: 5.0),
                   controlPoint1: NSPoint(x: 11.4, y: 2.8),
                   controlPoint2: NSPoint(x: 6.2, y: 8.8))
        // Tail trailing curve connecting lower tip back to upper tip
        body.curve(to: NSPoint(x: 2.2, y: 13.0),
                   controlPoint1: NSPoint(x: 4.1, y: 7.4),
                   controlPoint2: NSPoint(x: 4.1, y: 10.6))
        body.stroke()

        // Subtle curved dorsal fin accent
        let fin = NSBezierPath()
        fin.lineWidth = 1.35
        fin.lineCapStyle = .round
        fin.move(to: NSPoint(x: 7.8, y: 12.1))
        fin.curve(to: NSPoint(x: 10.8, y: 13.5),
                  controlPoint1: NSPoint(x: 8.5, y: 13.6),
                  controlPoint2: NSPoint(x: 9.8, y: 13.9))
        fin.stroke()

        // Crisp eye dot
        let eyeRect = NSRect(x: 12.2, y: 8.7, width: 1.7, height: 1.7)
        NSBezierPath(ovalIn: eyeRect).fill()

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
    private var onDropDesktopFood: () -> Void
    private var selectedSpeciesKey: String = "fish:0"

    // UI Elements
    private var titleLabel: NSTextField!
    private var langSegment: NSSegmentedControl!
    private var enabledCheckbox: NSButton!

    private var generalHeader: NSTextField!
    private var foodModeLabel: NSTextField!
    private var foodModePopup: NSPopUpButton!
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

    private var feedDesktopBtn: NSButton!
    private var resetDefaultBtn: NSButton!
    private var footerStatsLabel: NSTextField!

    init(config: AppConfig,
         onConfigChanged: @escaping (AppConfig, Bool) -> Void,
         onDropDesktopFood: @escaping () -> Void) {
        self.config = config
        self.onConfigChanged = onConfigChanged
        self.onDropDesktopFood = onDropDesktopFood

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 636),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacFish"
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
        titleLabel = makeLabel("MacFish", size: 16, bold: true)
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

        foodModeLabel = makeLabel("", size: 12)
        foodModeLabel.frame = NSRect(x: pad, y: y + 4, width: 136, height: 18)
        root.addSubview(foodModeLabel)
        foodModePopup = NSPopUpButton(frame: NSRect(x: 156, y: y, width: 246, height: 24))
        foodModePopup.target = self
        foodModePopup.action = #selector(generalChanged)
        root.addSubview(foodModePopup)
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
        countSlider = NSSlider(value: 2, minValue: 0, maxValue: 12, target: self, action: #selector(speciesEdited))
        countSlider.numberOfTickMarks = 13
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

        feedDesktopBtn = NSButton(title: "", target: self, action: #selector(feedDesktopClicked))
        feedDesktopBtn.bezelStyle = .rounded
        feedDesktopBtn.frame = NSRect(x: pad, y: y, width: 186, height: 28)
        root.addSubview(feedDesktopBtn)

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
        if key.hasPrefix("fish:"), let idx = Int(key.dropFirst(5)), idx < config.species.count {
            let sp = config.species[idx]
            return "\(sp.displayName(config.language))  (x\(sp.count))"
        }
        switch key {
        case "sea:jellyfish":
            return l.t("Sứa phát sáng  (x\(config.jellyfishCount))", "Jellyfish  (x\(config.jellyfishCount))")
        case "sea:crab":
            return l.t("Cua đáy biển  (x\(config.crabCount))", "Seabed Crab  (x\(config.crabCount))")
        case "sea:clam":
            return l.t("Sò ngọc trai  (x\(config.clamCount))", "Pearl Clam  (x\(config.clamCount))")
        case "sea:baitfish":
            return l.t("Đàn cá mồi  (x\(config.baitfishSchoolSize))", "Baitfish School  (x\(config.baitfishSchoolSize))")
        default:
            return ""
        }
    }

    private func rebuildSpeciesMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()
        menu.autoenablesItems = false

        let fishHeaderItem = NSMenuItem(title: l.t("— Nhóm Cá —", "— Fish —"), action: nil, keyEquivalent: "")
        fishHeaderItem.isEnabled = false
        menu.addItem(fishHeaderItem)

        for i in 0..<config.species.count {
            let key = "fish:\(i)"
            let item = NSMenuItem(title: popupDisplayTitle(forKey: key), action: nil, keyEquivalent: "")
            item.representedObject = key
            menu.addItem(item)
        }

        menu.addItem(NSMenuItem.separator())

        let seaHeaderItem = NSMenuItem(title: l.t("— Nhóm Sinh vật biển —", "— Sea Creatures —"), action: nil, keyEquivalent: "")
        seaHeaderItem.isEnabled = false
        menu.addItem(seaHeaderItem)

        for key in ["sea:jellyfish", "sea:crab", "sea:clam", "sea:baitfish"] {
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
            selectedSpeciesKey = (first.representedObject as? String) ?? "fish:0"
            speciesPopup.select(first)
        }
    }

    func refreshAllTextAndValues() {
        let l = L10n(lang: config.language)
        window?.title = l.t("MacFish — Bảng Điều Khiển Bể Cá", "MacFish — Aquarium Control Panel")
        titleLabel.stringValue = l.t("MacFish — Bể Cá", "MacFish — Aquarium")
        enabledCheckbox.title = l.t("Bật bể cá ngoài màn hình", "Enable Desktop Aquarium")
        enabledCheckbox.state = config.enabled ? .on : .off
        langSegment.selectedSegment = (config.language == .vi) ? 0 : 1

        generalHeader.stringValue = l.t("Cài đặt chung", "General Settings")
        foodModeLabel.stringValue = l.t("Thả thức ăn:", "Feed Trigger:")
        foodModePopup.removeAllItems()
        foodModePopup.addItems(withTitles: [
            l.t("Click thẳng Desktop", "Click directly on Desktop"),
            l.t("Giữ Option (⌥) + Click", "Hold Option (⌥) + Click"),
            l.t("Chỉ thả thủ công", "Manual button only")
        ])
        switch config.foodDropMode {
        case .desktopClick: foodModePopup.selectItem(at: 0)
        case .optionClick: foodModePopup.selectItem(at: 1)
        case .manualOnly: foodModePopup.selectItem(at: 2)
        }

        layerModeLabel.stringValue = l.t("Lớp hiển thị:", "Window Layer:")
        layerModePopup.removeAllItems()
        layerModePopup.addItems(withTitles: [
            l.t("Nổi trên cửa sổ (Floating)", "Float above windows"),
            l.t("Nằm sát nền Desktop", "Desktop level (behind apps)")
        ])
        layerModePopup.selectItem(at: config.windowLayerMode == .floating ? 0 : 1)

        areaModeLabel.stringValue = l.t("Vùng bơi:", "Swim Area:")
        areaModePopup.removeAllItems()
        areaModePopup.addItems(withTitles: [
            l.t("Dải sát mép trên Dock (240px)", "Strip above Dock (240px)"),
            l.t("Toàn màn hình (trên Dock)", "Full screen (above Dock)")
        ])
        areaModePopup.selectItem(at: config.tankAreaMode == .dockStrip ? 0 : 1)

        bayesCheckbox.title = l.t("Cá nhớ \"nhà\" theo cửa sổ hay mở (Bayes)", "Bayesian \"home\" memory (favorite apps)")
        bayesCheckbox.state = config.enableBayesianHome ? .on : .off

        sleepCheckbox.title = l.t("Bật lịch ngủ / thức riêng theo từng loài", "Enable per-species sleep/wake schedule")
        sleepCheckbox.state = config.enableSleepSchedule ? .on : .off

        ambientCheckbox.title = l.t("Hiệu ứng nền (Rong biển, bọt khí, phù du)", "Ambient visuals (Seaweed, bubbles, plankton)")
        ambientCheckbox.state = config.enableAmbientEffects ? .on : .off

        behaviorCheckbox.title = l.t("Hành vi tự nhiên theo từng loài", "Natural species behaviors")
        behaviorCheckbox.state = config.enableNaturalBehaviors ? .on : .off

        mouseReactionCheckbox.title = l.t("Cá phản ứng khi lia chuột nhanh", "React to fast cursor movement")
        mouseReactionCheckbox.state = config.enableMouseReaction ? .on : .off

        resetBayesBtn.title = l.t("Xóa trí nhớ", "Reset Memory")

        speciesHeader.stringValue = l.t("Tùy chỉnh từng loài", "Species Customization")
        rebuildSpeciesMenu()

        colorLabel.stringValue = l.t("Màu sắc:", "Color:")
        scheduleLabel.stringValue = l.t("Giờ thức → ngủ:", "Wake → Sleep:")
        scheduleNoteLabel.stringValue = l.t("(hoạt động theo chu kỳ tự nhiên)", "(natural cycle)")

        feedDesktopBtn.title = l.t("Thả thức ăn ngay", "Drop Food Now")
        resetDefaultBtn.title = l.t("Khôi phục mặc định", "Restore Defaults")

        loadSelectedSpeciesIntoControls()
        updateBayesianLabel()
        updateFooterStats()
    }

    private func loadSelectedSpeciesIntoControls() {
        let l = L10n(lang: config.language)
        if selectedSpeciesKey.hasPrefix("fish:"), let idx = Int(selectedSpeciesKey.dropFirst(5)), idx < config.species.count {
            let sp = config.species[idx]
            countSlider.minValue = 0
            countSlider.maxValue = 12
            countSlider.numberOfTickMarks = 13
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
            case "sea:jellyfish":
                countSlider.minValue = 0
                countSlider.maxValue = 8
                countSlider.numberOfTickMarks = 9
                countSlider.allowsTickMarkValuesOnly = true
                countSlider.integerValue = config.jellyfishCount
                countLabel.stringValue = l.t("Mật độ tối đa: \(config.jellyfishCount) con", "Max density: \(config.jellyfishCount)")
                colorWell.color = NSColor(hex: config.jellyfishColorHex)
            case "sea:crab":
                countSlider.minValue = 0
                countSlider.maxValue = 4
                countSlider.numberOfTickMarks = 5
                countSlider.allowsTickMarkValuesOnly = true
                countSlider.integerValue = config.crabCount
                countLabel.stringValue = l.t("Số lượng: \(config.crabCount) con", "Count: \(config.crabCount)")
                colorWell.color = NSColor(hex: config.crabColorHex)
            case "sea:clam":
                countSlider.minValue = 0
                countSlider.maxValue = 4
                countSlider.numberOfTickMarks = 5
                countSlider.allowsTickMarkValuesOnly = true
                countSlider.integerValue = config.clamCount
                countLabel.stringValue = l.t("Số lượng: \(config.clamCount) con", "Count: \(config.clamCount)")
                colorWell.color = NSColor(hex: config.clamColorHex)
            case "sea:baitfish":
                countSlider.minValue = 0
                countSlider.maxValue = 30
                countSlider.numberOfTickMarks = 16
                countSlider.allowsTickMarkValuesOnly = false
                countSlider.integerValue = config.baitfishSchoolSize
                countLabel.stringValue = l.t("Số con mỗi đàn: \(config.baitfishSchoolSize) con", "Fish per school: \(config.baitfishSchoolSize)")
                colorWell.color = NSColor(hex: config.baitfishColorHex)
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
        let sleepingCount = config.enableSleepSchedule
            ? config.species.reduce(0) { $0 + ($1.isSleeping(at: currentHour) ? $1.count : 0) }
            : 0
        footerStatsLabel.stringValue = l.t(
            "Tổng đàn: \(total) cá • Đang ngủ: \(sleepingCount) • Tự động lưu cấu hình",
            "Total fish: \(total) • Sleeping: \(sleepingCount) • Auto-saved"
        )
    }

    // MARK: Actions
    @objc private func languageChanged() {
        config.language = (langSegment.selectedSegment == 0) ? .vi : .en
        commitConfig(rebuildFishes: false)
        refreshAllTextAndValues()
    }

    @objc private func generalChanged() {
        config.enabled = (enabledCheckbox.state == .on)
        switch foodModePopup.indexOfSelectedItem {
        case 0: config.foodDropMode = .desktopClick
        case 1: config.foodDropMode = .optionClick
        default: config.foodDropMode = .manualOnly
        }
        config.windowLayerMode = (layerModePopup.indexOfSelectedItem == 0) ? .floating : .desktop
        config.tankAreaMode = (areaModePopup.indexOfSelectedItem == 0) ? .dockStrip : .fullScreen
        config.enableBayesianHome = (bayesCheckbox.state == .on)
        config.enableSleepSchedule = (sleepCheckbox.state == .on)
        config.enableAmbientEffects = (ambientCheckbox.state == .on)
        config.enableNaturalBehaviors = (behaviorCheckbox.state == .on)
        config.enableMouseReaction = (mouseReactionCheckbox.state == .on)
        commitConfig(rebuildFishes: false)
    }

    @objc private func speciesSelected() {
        if let key = speciesPopup.selectedItem?.representedObject as? String {
            selectedSpeciesKey = key
        }
        loadSelectedSpeciesIntoControls()
    }

    @objc private func speciesEdited() {
        let hex = colorWell.color.hexString
        var needFishRebuild = false
        if selectedSpeciesKey.hasPrefix("fish:"), let idx = Int(selectedSpeciesKey.dropFirst(5)), idx < config.species.count {
            config.species[idx].count = countSlider.integerValue
            config.species[idx].colorHex = hex
            config.species[idx].wakeHour = wakePopup.indexOfSelectedItem
            config.species[idx].sleepHour = sleepPopup.indexOfSelectedItem
            needFishRebuild = true
        } else {
            switch selectedSpeciesKey {
            case "sea:jellyfish":
                config.jellyfishCount = countSlider.integerValue
                config.jellyfishColorHex = hex
            case "sea:crab":
                config.crabCount = countSlider.integerValue
                config.crabColorHex = hex
            case "sea:clam":
                config.clamCount = countSlider.integerValue
                config.clamColorHex = hex
            case "sea:baitfish":
                config.baitfishSchoolSize = countSlider.integerValue
                config.baitfishColorHex = hex
            default:
                break
            }
        }

        speciesPopup.selectedItem?.title = popupDisplayTitle(forKey: selectedSpeciesKey)
        loadSelectedSpeciesIntoControls()
        commitConfig(rebuildFishes: needFishRebuild)
    }

    @objc private func feedDesktopClicked() {
        onDropDesktopFood()
    }

    @objc private func resetBayesClicked() {
        config.memory = BayesianMemoryState.empty()
        commitConfig(rebuildFishes: false)
        updateBayesianLabel()
    }

    @objc private func resetDefaultClicked() {
        let currentLang = config.language
        config = AppConfig.defaultConfig()
        config.language = currentLang
        commitConfig(rebuildFishes: true)
        refreshAllTextAndValues()
    }

    private func commitConfig(rebuildFishes: Bool) {
        config.save()
        onConfigChanged(config, rebuildFishes)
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
    private var tankWindow: NSWindow!
    private var tankEngine: AquariumEngine!
    private var tankView: TankView!
    private var animTimer: Timer?
    private var currentAnimFPS: Double = 0
    private var lastStepTime: CFTimeInterval = CACurrentMediaTime()
    private var lastMouseScreenLoc: NSPoint = NSEvent.mouseLocation
    private var screensAsleep: Bool = false
    private var mouseMonitor: Any?
    private var homeTracker = BayesianHomeTracker()
    private var panelController: ControlPanelController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupTankWindow()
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

    private func computeTankFrame() -> NSRect {
        guard let screen = NSScreen.screens.first else {
            return NSRect(x: 0, y: 60, width: 1280, height: 240)
        }
        let vf = screen.visibleFrame
        switch config.tankAreaMode {
        case .dockStrip:
            return NSRect(x: vf.minX, y: vf.minY, width: vf.width, height: min(240, vf.height))
        case .fullScreen:
            return vf
        }
    }

    private func applyWindowAttributes() {
        let frame = computeTankFrame()
        tankWindow.setFrame(frame, display: true)
        tankView.frame = NSRect(origin: .zero, size: frame.size)
        tankEngine.bounds = tankView.bounds

        switch config.windowLayerMode {
        case .floating:
            tankWindow.level = .floating
        case .desktop:
            tankWindow.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        }

        if config.enabled {
            tankWindow.orderFrontRegardless()
            tankEngine.rebuildAmbientIfNeeded()
            tankView.syncVectorLayers()
        } else {
            tankWindow.orderOut(nil)
        }
    }

    private func setupTankWindow() {
        let frame = computeTankFrame()
        tankWindow = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        tankWindow.isOpaque = false
        tankWindow.backgroundColor = .clear
        tankWindow.hasShadow = false
        tankWindow.ignoresMouseEvents = true
        tankWindow.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        tankEngine = AquariumEngine(bounds: NSRect(origin: .zero, size: frame.size), config: config)
        tankView = TankView(frame: NSRect(origin: .zero, size: frame.size), engine: tankEngine)
        tankWindow.contentView = tankView

        applyWindowAttributes()
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = makeMenuBarFishIcon()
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

        let feedItem = NSMenuItem(
            title: l.t("Thả thức ăn ngay", "Drop Food Now"),
            action: #selector(dropRandomFood),
            keyEquivalent: "f"
        )
        feedItem.target = self
        menu.addItem(feedItem)

        let toggleItem = NSMenuItem(
            title: config.enabled ? l.t("Tạm ẩn bể cá", "Pause / Hide Aquarium") : l.t("Hiện bể cá", "Show Aquarium"),
            action: #selector(toggleEnabled),
            keyEquivalent: "h"
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: l.t("Thoát MacFish", "Quit MacFish"),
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

            switch self.config.foodDropMode {
            case .manualOnly:
                return
            case .optionClick:
                guard event.modifierFlags.contains(.option) else { return }
            case .desktopClick:
                guard self.isClickOnEmptyDesktop(at: clickLoc) else { return }
            }

            guard let win = self.tankWindow, let view = self.tankView, win.frame.contains(clickLoc) else { return }
            let winPt = win.convertPoint(fromScreen: clickLoc)
            let local = view.convert(winPt, from: nil)
            let localY = min(max(local.y, 26), view.bounds.height - 10)
            if local.x >= 0 && local.x <= view.bounds.width {
                self.tankEngine.dropFood(at: NSPoint(x: local.x, y: localY), count: 6)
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
                self.tankEngine.config.memory = newMem
            }
        )
        homeTracker.onUpdate = { [weak self] in
            guard let self = self else { return }
            self.panelController?.syncExternalConfig(self.config)
        }
    }

    private func desiredAnimationFPS() -> Double {
        if !tankEngine.pellets.isEmpty || tankEngine.fishes.contains(where: { $0.isChasingFood }) {
            return 30.0
        }
        if !tankEngine.fishes.isEmpty && tankEngine.fishes.allSatisfy({ $0.isSleeping }) && tankEngine.bubbles.isEmpty && tankEngine.ripples.isEmpty && !tankEngine.baitfishActive {
            return 8.0
        }
        if tankEngine.baitfishActive || tankEngine.config.species.contains(where: { sp in
            guard sp.count > 0 && sp.speed >= 2.0 else { return false }
            return tankEngine.fishes.contains(where: { !$0.isSleeping && $0.speciesIndex < tankEngine.config.species.count && tankEngine.config.species[$0.speciesIndex].id == sp.id })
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
                let wf = self.tankWindow.frame
                let lx = mouseLoc.x - wf.minX
                let ly = mouseLoc.y - wf.minY
                if lx >= 0 && lx <= wf.width && ly >= 0 && ly <= wf.height {
                    localMouse = NSPoint(x: lx, y: ly)
                }
            }

            self.tankEngine.step(dt: dt, mousePoint: localMouse, mouseSpeed: mouseSpeed)
            self.tankView.syncVectorLayers()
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
        tankView.syncVectorLayers()
        updateAnimationTimerState()
    }

    @objc private func screenParametersChanged() {
        applyWindowAttributes()
        tankEngine.rebuildAmbient()
        tankEngine.rebuildSeaLife()
        tankEngine.rebuildFishes()
        tankView.syncVectorLayers()
    }

    @objc private func openControlPanel() {
        if panelController == nil {
            panelController = ControlPanelController(
                config: config,
                onConfigChanged: { [weak self] newConfig, rebuild in
                    guard let self = self else { return }
                    self.config = newConfig
                    self.tankEngine.updateConfig(newConfig, rebuild: rebuild)
                    self.applyWindowAttributes()
                    self.rebuildStatusMenu()
                    self.updateAnimationTimerState()
                },
                onDropDesktopFood: { [weak self] in
                    self?.dropRandomFood()
                }
            )
        }
        panelController?.syncExternalConfig(config)
        panelController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func dropRandomFood() {
        guard config.enabled else { return }
        let w = max(tankView.bounds.width, 200)
        let h = max(tankView.bounds.height, 120)
        tankEngine.dropFood(at: NSPoint(x: CGFloat.random(in: 80...(w - 80)), y: h - 16), count: 8)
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
