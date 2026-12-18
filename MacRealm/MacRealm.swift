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

// MARK: - Configuration Models
enum RealmScale: String, Codable {
    case peaceful
    case lively
    case adventure

    var monsterCount: Int {
        switch self {
        case .peaceful: return 3
        case .lively: return 5
        case .adventure: return 7
        }
    }

    var eventIntervalMultiplier: Double {
        switch self {
        case .peaceful: return 1.45
        case .lively: return 1.0
        case .adventure: return 0.72
        }
    }
}

enum MagicTheme: String, Codable {
    case campfireNight
    case arcaneMystery
    case fairyDusk
}

enum WindowLayerMode: String, Codable {
    case desktop
    case floating
}

enum RealmAreaMode: String, Codable {
    case fullScreen
    case dockStrip
}

enum RealmClickAction: String, Codable {
    case dungeonMaster
    case summon
    case none
}

enum CharacterSizeMode: String, Codable {
    case medium
    case large

    var multiplier: CGFloat {
        switch self {
        case .medium: return 1.0
        case .large: return 1.2
        }
    }
}

struct RealmConfig: Codable {
    var language: AppLanguage
    var enabled: Bool
    var realmScale: RealmScale
    var magicTheme: MagicTheme
    var windowLayerMode: WindowLayerMode
    var areaMode: RealmAreaMode
    var clickAction: RealmClickAction
    var characterSize: CharacterSizeMode
    var enableHeroes: Bool
    var enableMonsters: Bool
    var enableWorldProps: Bool
    var enableSkyFantasy: Bool
    var enableRpgPopups: Bool
    var enableMouseReaction: Bool

    static var appSupportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MacRealm", isDirectory: true)
    }

    static var configURL: URL {
        return appSupportDir.appendingPathComponent("config.json")
    }

    static func defaultConfig() -> RealmConfig {
        return RealmConfig(
            language: .vi,
            enabled: true,
            realmScale: .lively,
            magicTheme: .campfireNight,
            windowLayerMode: .desktop,
            areaMode: .fullScreen,
            clickAction: .dungeonMaster,
            characterSize: .medium,
            enableHeroes: true,
            enableMonsters: true,
            enableWorldProps: true,
            enableSkyFantasy: true,
            enableRpgPopups: true,
            enableMouseReaction: true
        )
    }

    init(language: AppLanguage,
         enabled: Bool,
         realmScale: RealmScale,
         magicTheme: MagicTheme,
         windowLayerMode: WindowLayerMode,
         areaMode: RealmAreaMode,
         clickAction: RealmClickAction,
         characterSize: CharacterSizeMode,
         enableHeroes: Bool,
         enableMonsters: Bool,
         enableWorldProps: Bool,
         enableSkyFantasy: Bool,
         enableRpgPopups: Bool,
         enableMouseReaction: Bool) {
        self.language = language
        self.enabled = enabled
        self.realmScale = realmScale
        self.magicTheme = magicTheme
        self.windowLayerMode = windowLayerMode
        self.areaMode = areaMode
        self.clickAction = clickAction
        self.characterSize = characterSize
        self.enableHeroes = enableHeroes
        self.enableMonsters = enableMonsters
        self.enableWorldProps = enableWorldProps
        self.enableSkyFantasy = enableSkyFantasy
        self.enableRpgPopups = enableRpgPopups
        self.enableMouseReaction = enableMouseReaction
    }

    init(from decoder: Decoder) throws {
        let def = RealmConfig.defaultConfig()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? def.enabled
        self.realmScale = try c.decodeIfPresent(RealmScale.self, forKey: .realmScale) ?? def.realmScale
        self.magicTheme = try c.decodeIfPresent(MagicTheme.self, forKey: .magicTheme) ?? def.magicTheme
        self.windowLayerMode = try c.decodeIfPresent(WindowLayerMode.self, forKey: .windowLayerMode) ?? def.windowLayerMode
        self.areaMode = try c.decodeIfPresent(RealmAreaMode.self, forKey: .areaMode) ?? def.areaMode
        self.clickAction = try c.decodeIfPresent(RealmClickAction.self, forKey: .clickAction) ?? def.clickAction
        self.characterSize = try c.decodeIfPresent(CharacterSizeMode.self, forKey: .characterSize) ?? def.characterSize
        self.enableHeroes = try c.decodeIfPresent(Bool.self, forKey: .enableHeroes) ?? true
        self.enableMonsters = try c.decodeIfPresent(Bool.self, forKey: .enableMonsters) ?? true
        self.enableWorldProps = try c.decodeIfPresent(Bool.self, forKey: .enableWorldProps) ?? true
        self.enableSkyFantasy = try c.decodeIfPresent(Bool.self, forKey: .enableSkyFantasy) ?? true
        self.enableRpgPopups = try c.decodeIfPresent(Bool.self, forKey: .enableRpgPopups) ?? true
        self.enableMouseReaction = try c.decodeIfPresent(Bool.self, forKey: .enableMouseReaction) ?? true
    }

    static func load() -> RealmConfig {
        let url = configURL
        if let data = try? Data(contentsOf: url),
           let cfg = try? JSONDecoder().decode(RealmConfig.self, from: data) {
            return cfg
        }
        let def = defaultConfig()
        def.save()
        return def
    }

    func save() {
        try? FileManager.default.createDirectory(at: RealmConfig.appSupportDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(self) {
            try? data.write(to: RealmConfig.configURL, options: .atomic)
        }
    }
}

// MARK: - Zero-Blur Nearest-Neighbor Pixel Sprite Builder
struct PixelRGBA {
    let r: UInt8
    let g: UInt8
    let b: UInt8
    let a: UInt8
    init(_ r: UInt8, _ g: UInt8, _ b: UInt8, _ a: UInt8 = 255) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }
}

enum PixelSpriteBuilder {
    private static let cs: CGColorSpace = NSScreen.screens.first?.colorSpace?.cgColorSpace ?? CGColorSpaceCreateDeviceRGB()
    private static let bitmapInfo: UInt32 = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    static func build(rows: [String], palette: [Character: PixelRGBA], autoOutline: Bool = false, outlineColor: PixelRGBA = PixelRGBA(18, 12, 32, 255)) -> CGImage? {
        let srcH = rows.count
        let srcW = rows.map { $0.count }.max() ?? 0
        guard srcW > 0 && srcH > 0 else { return nil }

        let pad = autoOutline ? 1 : 0
        let w = srcW + pad * 2
        let h = srcH + pad * 2
        var grid = Array<PixelRGBA?>(repeating: nil, count: w * h)

        for (rIdx, row) in rows.enumerated() {
            for (cIdx, ch) in row.enumerated() {
                guard let rgba = palette[ch], rgba.a > 0 else { continue }
                grid[(rIdx + pad) * w + (cIdx + pad)] = rgba
            }
        }

        if autoOutline {
            var outlined = grid
            for y in 0..<h {
                for x in 0..<w {
                    if grid[y * w + x] != nil { continue }
                    let hasNeighbor =
                        (x > 0 && (grid[y * w + (x - 1)]?.a ?? 0) >= 128) ||
                        (x + 1 < w && (grid[y * w + (x + 1)]?.a ?? 0) >= 128) ||
                        (y > 0 && (grid[(y - 1) * w + x]?.a ?? 0) >= 128) ||
                        (y + 1 < h && (grid[(y + 1) * w + x]?.a ?? 0) >= 128)
                    if hasNeighbor {
                        outlined[y * w + x] = outlineColor
                    }
                }
            }
            grid = outlined
        }

        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: bitmapInfo) else {
            return nil
        }
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        ctx.clear(CGRect(x: 0, y: 0, width: w, height: h))

        for rIdx in 0..<h {
            let cy = h - 1 - rIdx
            for cIdx in 0..<w {
                guard let rgba = grid[rIdx * w + cIdx], rgba.a > 0 else { continue }
                let col = CGColor(
                    srgbRed: CGFloat(rgba.r) / 255.0,
                    green: CGFloat(rgba.g) / 255.0,
                    blue: CGFloat(rgba.b) / 255.0,
                    alpha: CGFloat(rgba.a) / 255.0
                )
                ctx.setFillColor(col)
                ctx.fill(CGRect(x: cIdx, y: cy, width: 1, height: 1))
            }
        }
        return ctx.makeImage()
    }
}

// MARK: - 16-bit Pixel RPG Entities
enum HeroRole: String, Hashable {
    case knight
    case mage
    case ranger
    case witchCat
}

enum HeroState {
    case patrol
    case restingAtCamp(timer: Double)
    case runningToChest(chestID: Int)
    case clashPose(timer: Double)
    case greetingMouse(timer: Double)
}

final class HeroEntity {
    let id: Int
    let role: HeroRole
    var x: CGFloat
    var y: CGFloat
    var targetX: CGFloat
    var targetY: CGFloat
    var facingRight: Bool = true
    var animPhase: Double = Double.random(in: 0...4)
    var state: HeroState = .patrol
    var restCooldown: Double = Double.random(in: 12...28)
    var clashCooldown: Double = Double.random(in: 6...14)
    var bubbleCooldown: Double = Double.random(in: 3...9)

    init(id: Int, role: HeroRole, x: CGFloat, y: CGFloat) {
        self.id = id
        self.role = role
        self.x = x
        self.y = y
        self.targetX = x
        self.targetY = y
    }
}

enum MonsterSpecies: String, Hashable {
    case slimeBlue
    case slimeGreen
    case slimePink
    case mushroom
}

final class MonsterEntity {
    let id: Int
    let species: MonsterSpecies
    var x: CGFloat
    var y: CGFloat
    var targetX: CGFloat
    var targetY: CGFloat
    var facingRight: Bool = true
    var animPhase: Double = Double.random(in: 0...4)
    var pauseTimer: Double = 0
    var dashTimer: Double = 0
    var isTemporarySummon: Bool
    var alive: Bool = true

    init(id: Int, species: MonsterSpecies, x: CGFloat, y: CGFloat, isTemporarySummon: Bool = false) {
        self.id = id
        self.species = species
        self.x = x
        self.y = y
        self.targetX = x
        self.targetY = y
        self.isTemporarySummon = isTemporarySummon
    }
}

final class TreasureChestEntity {
    let id: Int
    var x: CGFloat
    var y: CGFloat
    var targetY: CGFloat
    var vy: CGFloat = 0
    let isGolden: Bool
    var state: Int = 0 // 0: closed, 1: half-open, 2: wide open
    var openTimer: Double = 0
    var lifeAfterOpen: Double = 0
    var heroAssigned: Bool = false
    var alive: Bool = true

    init(id: Int, x: CGFloat, startY: CGFloat, targetY: CGFloat, isGolden: Bool) {
        self.id = id
        self.x = x
        self.y = startY
        self.targetY = targetY
        self.isGolden = isGolden
    }
}

final class CoinParticle {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let groundY: CGFloat
    var age: Double = 0
    let maxAge: Double = 1.65
    var spinPhase: Double = Double.random(in: 0...4)
    var alive: Bool = true

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, groundY: CGFloat) {
        self.x = x; self.y = y; self.vx = vx; self.vy = vy; self.groundY = groundY
    }
}

final class PixelEmber {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var age: Double = 0
    let maxAge: Double
    var alive: Bool = true

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, maxAge: Double) {
        self.x = x; self.y = y; self.vx = vx; self.vy = vy; self.maxAge = maxAge
    }
}

enum SkyCraftKind {
    case dragon
    case airship
}

final class SkyEntity {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let kind: SkyCraftKind
    var animPhase: Double = Double.random(in: 0...6)
    var breathTimer: Double = Double.random(in: 3.0...7.0)
    var breathingFire: Double = 0 // >0 spawns fire clusters from dragon mouth
    var fireSpawnAccum: Double = 0
    var alive: Bool = true

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, kind: SkyCraftKind) {
        self.x = x; self.y = y; self.vx = vx; self.vy = vy; self.kind = kind
    }
}

final class ShootingStarEntity {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var angle: CGFloat = 0
    var life: Double = 0
    var maxLife: Double = 1.3
}

final class RuneCircleEntity {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var life: Double = 0
    var maxLife: Double = 1.1
}

final class FireBreathCluster {
    var isActive: Bool = false
    var x: CGFloat = 0
    var y: CGFloat = 0
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var life: Double = 0
    var maxLife: Double = 0.85
    var phase: Double = 0
}

final class ManaMote {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let isPlus: Bool
    let colorIdx: Int
    var phase: Double

    init(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat, isPlus: Bool, colorIdx: Int) {
        self.x = x; self.y = y; self.vx = vx; self.vy = vy
        self.isPlus = isPlus; self.colorIdx = colorIdx
        self.phase = Double.random(in: 0...(Double.pi * 2))
    }
}

enum PixelFXKind {
    case slash
    case magicBolt
    case sparkle
}

final class PixelFX {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    let kind: PixelFXKind
    let facingRight: Bool
    var age: Double = 0
    let duration: Double

    init(x: CGFloat, y: CGFloat, vx: CGFloat = 0, vy: CGFloat = 0, kind: PixelFXKind, facingRight: Bool = true, duration: Double) {
        self.x = x; self.y = y; self.vx = vx; self.vy = vy
        self.kind = kind; self.facingRight = facingRight; self.duration = duration
    }
}

enum PopupGlyph: String, Hashable {
    case exclaim = "!"
    case question = "?"
    case heart = "♥"
    case note = "♪"
    case sleepZ = "zZz"
    case meat = "🍖"
    case plusXP = "+XP"
    case miss = "MISS!"
    case hitOne = "-1"
}

final class PixelPopup {
    var x: CGFloat
    var y: CGFloat
    let glyph: PopupGlyph
    var age: Double = 0
    let duration: Double = 1.35

    init(x: CGFloat, y: CGFloat, glyph: PopupGlyph) {
        self.x = x; self.y = y; self.glyph = glyph
    }
}

// MARK: - Realm Simulation Engine & 16-bit Pixel Sprite Cache
final class RealmEngine {
    var heroes: [HeroEntity] = []
    var monsters: [MonsterEntity] = []
    var chests: [TreasureChestEntity] = []
    var coins: [CoinParticle] = []
    var embers: [PixelEmber] = []
    var skyCrafts: [SkyEntity] = []
    var shootingStars: [ShootingStarEntity] = (0..<16).map { _ in ShootingStarEntity() }
    var runeCircles: [RuneCircleEntity] = (0..<6).map { _ in RuneCircleEntity() }
    var fireClusters: [FireBreathCluster] = (0..<18).map { _ in FireBreathCluster() }
    var manaMotes: [ManaMote] = []
    var fxList: [PixelFX] = []
    var popups: [PixelPopup] = []

    var campfireX: CGFloat = 160
    var campfireY: CGFloat = 24
    var campfirePhase: Double = 0

    var bounds: NSRect
    var config: RealmConfig

    private var nextID: Int = 1
    private var chestTimer: Double = 18.0
    private var skyTimer: Double = 14.0
    private var emberAccum: Double = 0
    private var lastMousePt: NSPoint?
    private var lastBounds: NSSize = .zero

    // Pixel Sprite Cache (few KB total!)
    private static var cachedThemeKey: String = ""
    private static var shadowSprite: CGImage?
    private static var heroSprites: [String: [CGImage]] = [:]
    private static var monsterSprites: [MonsterSpecies: [CGImage]] = [:]
    private static var campfireFrames: [CGImage] = []
    private static var campfireGlow: CGImage?
    private static var chestSprites: [String: [CGImage]] = [:]
    private static var coinFrames: [CGImage] = []
    private static var dragonFrames: [CGImage] = []
    private static var airshipFrames: [CGImage] = []
    private static var fireBreathFrames: [CGImage] = []
    private static var shootingStarSprite: CGImage?
    private static var emberSprite: CGImage?
    private static var manaSprites: [CGImage] = []
    private static var slashSprite: CGImage?
    private static var boltSprite: CGImage?
    private static var runeSprite: CGImage?
    private static var sparkleSprite: CGImage?
    private static var popupSprites: [PopupGlyph: CGImage] = [:]

    var usableMinX: CGFloat { return max(24, bounds.width * 0.04) }
    var usableMaxX: CGFloat { return max(180, bounds.width * 0.91) }

    init(bounds: NSRect, config: RealmConfig) {
        self.bounds = bounds
        self.config = config
        repositionLayout()
        spawnPartyAndMana()
        syncMonsterPopulation()
    }

    private func allocID() -> Int {
        nextID += 1
        return nextID
    }

    static func invalidateThemeCacheIfNeeded(theme: MagicTheme) {
        if cachedThemeKey != theme.rawValue {
            cachedThemeKey = theme.rawValue
            campfireFrames.removeAll()
            campfireGlow = nil
            dragonFrames.removeAll()
            fireBreathFrames.removeAll()
            manaSprites.removeAll()
            boltSprite = nil
            runeSprite = nil
            emberSprite = nil
        }
    }

    func repositionLayout() {
        let w = max(bounds.width, 320)
        lastBounds = bounds.size
        campfireX = max(56, w * 0.13)
        campfireY = 26
    }

    func enforceCampfireClearance(_ x: CGFloat, minGap: CGFloat = 34.0) -> CGFloat {
        guard config.enableWorldProps else { return x }
        let dx = x - campfireX
        if abs(dx) < minGap {
            let pushed = dx >= 0 ? (campfireX + minGap) : (campfireX - minGap)
            if pushed < usableMinX { return campfireX + minGap }
            if pushed > usableMaxX { return campfireX - minGap }
            return pushed
        }
        return x
    }

    func spawnPopup(x: CGFloat, y: CGFloat, glyph: PopupGlyph) {
        guard config.enableRpgPopups else { return }
        var px = x
        var py = y + 12.0 // Lift clearly above taller character heads
        for existing in popups {
            if abs(existing.x - px) < 26 && abs(existing.y - py) < 18 {
                px += (px >= existing.x ? 14 : -14)
                py += 14
            }
        }
        if popups.count >= 12 { popups.removeFirst() }
        popups.append(PixelPopup(x: px, y: py, glyph: glyph))
    }

    func spawnPartyAndMana() {
        heroes.removeAll()
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)

        let roles: [HeroRole] = [.knight, .mage, .witchCat, .ranger]
        for (i, role) in roles.enumerated() {
            let rawX = max(usableMinX, min(usableMaxX, w * CGFloat(0.24 + Double(i) * 0.14)))
            let hx = enforceCampfireClearance(rawX)
            let hy = CGFloat.random(in: 22...46)
            heroes.append(HeroEntity(id: allocID(), role: role, x: hx, y: hy))
        }

        manaMotes.removeAll()
        for i in 0..<26 {
            manaMotes.append(ManaMote(
                x: CGFloat.random(in: 0...w),
                y: CGFloat.random(in: 52...h),
                vx: CGFloat.random(in: -3...4),
                vy: CGFloat.random(in: 2...5),
                isPlus: i % 3 == 0,
                colorIdx: i % 2
            ))
        }
    }

    func syncMonsterPopulation() {
        let target = config.realmScale.monsterCount
        let permCount = monsters.filter { !$0.isTemporarySummon }.count
        let speciesPool: [MonsterSpecies] = [.slimeBlue, .slimeGreen, .slimePink, .mushroom]

        if permCount < target {
            for i in 0..<(target - permCount) {
                let sp = speciesPool[(permCount + i) % speciesPool.count]
                let mx = enforceCampfireClearance(CGFloat.random(in: usableMinX...usableMaxX))
                let my = CGFloat.random(in: 22...46)
                let m = MonsterEntity(id: allocID(), species: sp, x: mx, y: my, isTemporarySummon: false)
                m.targetX = enforceCampfireClearance(CGFloat.random(in: usableMinX...usableMaxX))
                m.targetY = my
                monsters.append(m)
            }
        } else if permCount > target {
            var rem = permCount - target
            monsters.removeAll { m in
                if rem > 0 && !m.isTemporarySummon {
                    rem -= 1
                    return true
                }
                return false
            }
        }
    }

    // MARK: - Spawners & Actions
    func spawnTreasureChest(atX x: CGFloat? = nil, forceGolden: Bool? = nil) {
        if chests.count >= 4 { return }
        let h = max(bounds.height, 180)
        let rawX = max(usableMinX + 16, min(usableMaxX - 16, x ?? CGFloat.random(in: (usableMinX + 50)...(usableMaxX - 30))))
        let cx = enforceCampfireClearance(rawX, minGap: 36)
        let groundY = CGFloat.random(in: 22...42)
        let golden = forceGolden ?? (Double.random(in: 0...1) < 0.15)
        let chest = TreasureChestEntity(id: allocID(), x: cx, startY: min(h - 30, groundY + 115), targetY: groundY, isGolden: golden)
        chests.append(chest)

        if config.enableHeroes {
            if let hero = heroes.filter({ $0.role != .witchCat }).min(by: { abs($0.x - cx) < abs($1.x - cx) }) {
                hero.state = .runningToChest(chestID: chest.id)
                chest.heroAssigned = true
                spawnPopup(x: hero.x, y: hero.y + 46, glyph: .exclaim)
            }
        }
    }

    func spawnSkyCraft(forceKind: SkyCraftKind? = nil) {
        let w = max(bounds.width, 320)
        let h = max(bounds.height, 180)
        let kind = forceKind ?? (Bool.random() ? .dragon : .airship)
        let fromLeft = Bool.random()
        let sx = fromLeft ? -74 : w + 74
        let minY = h <= 260 ? h * 0.56 : h * 0.52
        let maxY = h <= 260 ? h * 0.84 : h * 0.86
        let sy = CGFloat.random(in: minY...max(minY + 12, maxY))
        let spd: CGFloat = (kind == .dragon) ? CGFloat.random(in: 66...92) : CGFloat.random(in: 34...50)
        let vx = (fromLeft ? 1 : -1) * spd
        let vy = CGFloat.random(in: -4...6)
        skyCrafts.append(SkyEntity(x: sx, y: sy, vx: vx, vy: vy, kind: kind))
    }

    func spawnSlime(at point: NSPoint) {
        let pool: [MonsterSpecies] = [.slimeBlue, .slimeGreen, .slimePink]
        let clampedX = enforceCampfireClearance(max(usableMinX, min(usableMaxX, point.x)))
        let clampedY = max(22, min(46, point.y))
        let isTemp = monsters.count >= config.realmScale.monsterCount
        if monsters.count >= 12 {
            if let idx = monsters.firstIndex(where: { $0.isTemporarySummon }) {
                monsters.remove(at: idx)
            }
        }
        let m = MonsterEntity(id: allocID(), species: pool.randomElement()!, x: clampedX, y: clampedY, isTemporarySummon: isTemp)
        m.targetX = enforceCampfireClearance(max(usableMinX, min(usableMaxX, clampedX + CGFloat.random(in: -90...90))))
        m.targetY = clampedY
        monsters.append(m)
        spawnPopup(x: clampedX, y: clampedY + 30, glyph: .exclaim)
    }

    func spawnRuneCircle(at point: NSPoint) {
        let slot: RuneCircleEntity
        if let free = runeCircles.first(where: { !$0.isActive }) {
            slot = free
        } else {
            slot = runeCircles.min(by: { $0.life < $1.life }) ?? runeCircles[0]
        }
        slot.isActive = true
        slot.x = point.x
        slot.y = point.y
        slot.maxLife = 1.1
        slot.life = 1.1
    }

    func spawnShootingStar(fromX sx: CGFloat, fromY sy: CGFloat, vx: CGFloat, vy: CGFloat, maxLife: Double) {
        let slot: ShootingStarEntity
        if let free = shootingStars.first(where: { !$0.isActive }) {
            slot = free
        } else {
            slot = shootingStars.min(by: { $0.life < $1.life }) ?? shootingStars[0]
        }
        slot.isActive = true
        slot.x = sx
        slot.y = sy
        slot.vx = vx
        slot.vy = vy
        slot.angle = atan2(vy, vx)
        slot.maxLife = maxLife
        slot.life = maxLife
    }

    func spawnFireCluster(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat) {
        let slot: FireBreathCluster
        if let free = fireClusters.first(where: { !$0.isActive }) {
            slot = free
        } else {
            slot = fireClusters.min(by: { $0.life < $1.life }) ?? fireClusters[0]
        }
        slot.isActive = true
        slot.x = x
        slot.y = y
        slot.vx = vx
        slot.vy = vy
        slot.maxLife = Double.random(in: 0.65...0.95)
        slot.life = slot.maxLife
        slot.phase = Double.random(in: 0...4)
    }

    // MARK: - Desktop Click Handler (Dungeon Master)
    func handleDesktopClick(at point: NSPoint) {
        switch config.clickAction {
        case .none:
            return
        case .summon:
            if point.y < 130 {
                spawnSlime(at: point)
            } else {
                spawnSkyCraft(forceKind: Bool.random() ? .dragon : .airship)
            }
            return
        case .dungeonMaster:
            if point.y < 130 {
                spawnTreasureChest(atX: point.x)
            } else {
                // Guaranteed 1 Pixel Rune Circle + 3-4 Pixel Shooting Stars
                spawnRuneCircle(at: point)
                let w = max(bounds.width, 320)
                let h = max(bounds.height, 180)
                let starCount = Int.random(in: 3...4)
                let dirSign: CGFloat = (point.x > w * 0.65) ? -1.0 : 1.0
                for i in 0..<starCount {
                    let spreadX = CGFloat(i - 1) * 52.0 + CGFloat.random(in: -18...18)
                    let sx = max(24, min(w - 24, point.x + spreadX))
                    let sy = min(h - 14, point.y + CGFloat.random(in: 18...78))
                    let spd = CGFloat.random(in: 145...205)
                    let ang = dirSign > 0 ? CGFloat.random(in: -0.78 ... -0.42) : (-CGFloat.pi + CGFloat.random(in: 0.42...0.78))
                    spawnShootingStar(
                        fromX: sx, fromY: sy,
                        vx: cos(ang) * spd, vy: sin(ang) * spd,
                        maxLife: Double.random(in: 1.15...1.50)
                    )
                }
            }
        }
    }

    // MARK: - Simulation Step
    func step(dt: Double, mouseLocal: NSPoint?) {
        let w = max(bounds.width, 200)
        let h = max(bounds.height, 140)
        if abs(w - lastBounds.width) > 40 {
            repositionLayout()
        }

        var mouseVel = NSPoint.zero
        if let mp = mouseLocal, let prev = lastMousePt, dt > 0.001 {
            mouseVel = NSPoint(x: (mp.x - prev.x) / CGFloat(dt), y: (mp.y - prev.y) / CGFloat(dt))
        }
        lastMousePt = mouseLocal
        let mouseSpeed = hypot(mouseVel.x, mouseVel.y)

        // 1. Campfire flickering + rising pixel embers
        if config.enableWorldProps {
            campfirePhase += dt * 7.5
            emberAccum += dt
            if emberAccum >= 0.24 && embers.count < 8 {
                emberAccum = 0
                embers.append(PixelEmber(
                    x: campfireX + CGFloat.random(in: -6...6),
                    y: campfireY + 12,
                    vx: CGFloat.random(in: -5...7),
                    vy: CGFloat.random(in: 16...28),
                    maxAge: Double.random(in: 0.9...1.5)
                ))
            }
        }
        for e in embers {
            e.age += dt
            e.x += e.vx * CGFloat(dt)
            e.y += e.vy * CGFloat(dt)
            if e.age >= e.maxAge { e.alive = false }
        }
        embers.removeAll { !$0.alive }

        // 2. Treasure Chests (gravity landing + auto/hero opening + coins)
        if config.enableWorldProps {
            chestTimer -= dt
            if chestTimer <= 0 {
                chestTimer = Double.random(in: 28.0...48.0) * config.realmScale.eventIntervalMultiplier
                spawnTreasureChest()
            }
        }
        for ch in chests {
            if ch.y > ch.targetY {
                ch.vy -= 260 * CGFloat(dt)
                ch.y = max(ch.targetY, ch.y + ch.vy * CGFloat(dt))
            } else if ch.state == 0 {
                ch.openTimer += dt
                // Fallback auto-open if heroes disabled or took too long (>14s)
                if ch.openTimer >= 14.0 {
                    openChest(ch)
                }
            } else {
                ch.lifeAfterOpen += dt
                if ch.lifeAfterOpen >= 0.25 && ch.state == 1 { ch.state = 2 }
                if ch.lifeAfterOpen >= 3.2 { ch.alive = false }
            }
        }
        chests.removeAll { !$0.alive }

        // Coins physics
        for c in coins {
            c.age += dt
            c.spinPhase += dt * 12.0
            c.vy -= 220 * CGFloat(dt)
            c.x += c.vx * CGFloat(dt)
            c.y += c.vy * CGFloat(dt)
            if c.y <= c.groundY {
                c.y = c.groundY
                c.vy = abs(c.vy) * 0.42
                c.vx *= 0.72
            }
            if c.age >= c.maxAge { c.alive = false }
        }
        coins.removeAll { !$0.alive }

        // 3. Heroes & Witch's Black Cat
        if config.enableHeroes {
            let mage = heroes.first { $0.role == .mage }
            for hr in heroes {
                hr.clashCooldown = max(0, hr.clashCooldown - dt)
                hr.bubbleCooldown = max(0, hr.bubbleCooldown - dt)

                if hr.role == .witchCat {
                    if let mg = mage {
                        let rawFollow = mg.facingRight ? (mg.x - 26) : (mg.x + 26)
                        let followX = enforceCampfireClearance(rawFollow, minGap: 32.0)
                        let dx = followX - hr.x
                        let dy = mg.y - hr.y
                        let d = hypot(dx, dy)
                        if d > 6 {
                            hr.facingRight = dx >= 0
                            let spd: CGFloat = min(90, max(28, d * 2.2))
                            hr.x += (dx / d) * spd * CGFloat(dt)
                            hr.y += (dy / d) * spd * CGFloat(dt)
                            hr.animPhase += dt * 8.0
                        } else {
                            hr.facingRight = mg.facingRight
                            hr.animPhase = 0
                        }
                    }
                    continue
                }

                // Mouse greeting check
                if config.enableMouseReaction, let mp = mouseLocal,
                   case .patrol = hr.state,
                   hypot(mp.x - hr.x, mp.y - (hr.y + 24)) < 54,
                   hr.bubbleCooldown <= 0 {
                    hr.facingRight = (mp.x >= hr.x)
                    hr.state = .greetingMouse(timer: 0.9)
                    hr.bubbleCooldown = 5.0
                    spawnPopup(x: hr.x, y: hr.y + 44, glyph: Bool.random() ? .question : .heart)
                    continue
                }

                switch hr.state {
                case .greetingMouse(let t):
                    let nt = t - dt
                    hr.animPhase += dt * 3.0
                    if nt <= 0 { hr.state = .patrol } else { hr.state = .greetingMouse(timer: nt) }

                case .clashPose(let t):
                    let nt = t - dt
                    if nt <= 0 { hr.state = .patrol } else { hr.state = .clashPose(timer: nt) }

                case .restingAtCamp(let t):
                    let nt = t - dt
                    hr.animPhase += dt * 2.5
                    if hr.bubbleCooldown <= 0 {
                        hr.bubbleCooldown = Double.random(in: 3.5...6.0)
                        let choices: [PopupGlyph] = [.note, .heart, .sleepZ, .meat]
                        spawnPopup(x: hr.x, y: hr.y + 44, glyph: choices.randomElement()!)
                    }
                    if nt <= 0 {
                        hr.state = .patrol
                        hr.restCooldown = Double.random(in: 18...34)
                        hr.targetX = enforceCampfireClearance(CGFloat.random(in: usableMinX...usableMaxX))
                        hr.targetY = CGFloat.random(in: 22...46)
                    } else {
                        hr.state = .restingAtCamp(timer: nt)
                    }

                case .runningToChest(let cid):
                    guard let chest = chests.first(where: { $0.id == cid && $0.alive && $0.state == 0 }) else {
                        hr.state = .patrol
                        continue
                    }
                    let dx = chest.x - hr.x
                    let dy = chest.targetY - hr.y
                    let d = hypot(dx, dy)
                    if d < 20 {
                        if chest.y <= chest.targetY + 4 {
                            openChest(chest)
                            hr.state = .patrol
                        }
                    } else {
                        hr.facingRight = dx >= 0
                        let spd: CGFloat = 88
                        hr.x += (dx / d) * spd * CGFloat(dt)
                        hr.y += (dy / d) * spd * CGFloat(dt)
                        hr.animPhase += dt * 10.0
                    }

                case .patrol:
                    // Check if any unopened chest exists nearby
                    if let freeChest = chests.first(where: { $0.alive && $0.state == 0 && !$0.heroAssigned }) {
                        freeChest.heroAssigned = true
                        hr.state = .runningToChest(chestID: freeChest.id)
                        spawnPopup(x: hr.x, y: hr.y + 44, glyph: .exclaim)
                        continue
                    }

                    // Check playful RPG clash with monster
                    if config.enableMonsters && hr.clashCooldown <= 0 {
                        if let mon = monsters.first(where: { $0.alive && hypot($0.x - hr.x, $0.y - hr.y) < 38 }) {
                            hr.clashCooldown = Double.random(in: 13.0...19.0)
                            hr.facingRight = (mon.x >= hr.x)
                            hr.state = .clashPose(timer: 0.9)
                            if hr.role == .knight {
                                let sx = hr.x + (hr.facingRight ? 20 : -20)
                                fxList.append(PixelFX(x: sx, y: hr.y + 24, kind: .slash, facingRight: hr.facingRight, duration: 0.36))
                            } else {
                                let dir: CGFloat = hr.facingRight ? 1 : -1
                                fxList.append(PixelFX(x: hr.x + dir * 16, y: hr.y + 24, vx: dir * 130, vy: 0, kind: .magicBolt, facingRight: hr.facingRight, duration: 0.35))
                            }
                            spawnPopup(x: mon.x, y: mon.y + 30, glyph: Bool.random() ? .miss : .hitOne)
                            mon.dashTimer = 1.2
                            let awayDir: CGFloat = (mon.x >= hr.x) ? 1 : -1
                            mon.targetX = enforceCampfireClearance(max(usableMinX, min(usableMaxX, mon.x + awayDir * CGFloat.random(in: 75...130))))
                            mon.facingRight = awayDir > 0
                            continue
                        }
                    }

                    let dx = hr.targetX - hr.x
                    let dy = hr.targetY - hr.y
                    let d = hypot(dx, dy)
                    if d < 8 {
                        hr.restCooldown -= dt
                        if config.enableWorldProps && hr.restCooldown <= 0 {
                            let sideSign: CGFloat = (hr.x >= campfireX) ? 1.0 : -1.0
                            let safeDist = CGFloat.random(in: 34...66)
                            hr.targetX = max(usableMinX, min(usableMaxX, campfireX + sideSign * safeDist))
                            hr.targetY = CGFloat.random(in: 22...38)
                            let campDist = abs(hr.x - campfireX)
                            if campDist >= 30 && campDist <= 74 && abs(hr.y - campfireY) < 28 {
                                hr.facingRight = (campfireX >= hr.x)
                                hr.state = .restingAtCamp(timer: Double.random(in: 5.0...8.0))
                            }
                        } else {
                            hr.targetX = enforceCampfireClearance(CGFloat.random(in: usableMinX...usableMaxX))
                            hr.targetY = CGFloat.random(in: 22...46)
                        }
                    } else {
                        hr.facingRight = dx >= 0
                        let spd: CGFloat = 34
                        hr.x += (dx / d) * spd * CGFloat(dt)
                        hr.y += (dy / d) * spd * CGFloat(dt)
                        hr.animPhase += dt * 6.8
                    }
                }
            }
        }

        // 4. Cute Monsters (Slimes & Mushrooms)
        if config.enableMonsters {
            for m in monsters {
                m.dashTimer = max(0, m.dashTimer - dt)
                if config.enableMouseReaction, let mp = mouseLocal, mouseSpeed > 150, m.dashTimer <= 0 {
                    let md = hypot(m.x - mp.x, m.y - (mp.y + 14))
                    if md < 78 {
                        m.dashTimer = 1.1
                        let away: CGFloat = (m.x >= mp.x) ? 1 : -1
                        m.targetX = enforceCampfireClearance(max(usableMinX, min(usableMaxX, m.x + away * CGFloat.random(in: 75...135))))
                        m.facingRight = away > 0
                        spawnPopup(x: m.x, y: m.y + 30, glyph: .exclaim)
                    }
                }

                if m.pauseTimer > 0 && m.dashTimer <= 0 {
                    m.pauseTimer -= dt
                    m.animPhase += dt * 3.5
                    continue
                }

                let dx = m.targetX - m.x
                let dy = m.targetY - m.y
                let d = hypot(dx, dy)
                if d < 6 {
                    if m.isTemporarySummon && monsters.count > config.realmScale.monsterCount && Double.random(in: 0...1) < 0.35 {
                        m.alive = false
                    } else {
                        m.pauseTimer = Double.random(in: 1.2...3.4)
                        m.targetX = enforceCampfireClearance(CGFloat.random(in: usableMinX...usableMaxX))
                        m.targetY = CGFloat.random(in: 22...46)
                    }
                } else {
                    m.facingRight = dx >= 0
                    let spd: CGFloat = m.dashTimer > 0 ? 95 : 26
                    m.x += (dx / d) * spd * CGFloat(dt)
                    m.y += (dy / d) * spd * CGFloat(dt)
                    m.animPhase += dt * (m.dashTimer > 0 ? 11.0 : 6.0)
                }
            }
            monsters.removeAll { !$0.alive }
        }

        // 5. Sky Fantasy (Dragons, Airships, Shooting Stars, Mana Dust)
        if config.enableSkyFantasy {
            skyTimer -= dt
            if skyTimer <= 0 {
                skyTimer = Double.random(in: 22.0...42.0) * config.realmScale.eventIntervalMultiplier
                spawnSkyCraft()
            }
        }
        for s in skyCrafts {
            s.animPhase += dt * (s.kind == .dragon ? 6.5 : 8.5)
            s.x += s.vx * CGFloat(dt)
            s.y += s.vy * CGFloat(dt)
            if s.kind == .dragon {
                if s.breathingFire > 0 {
                    s.breathingFire -= dt
                    s.fireSpawnAccum += dt
                    if s.fireSpawnAccum >= 0.095 {
                        s.fireSpawnAccum = 0
                        let dir: CGFloat = s.vx >= 0 ? 1.0 : -1.0
                        let mouthX = s.x + dir * 48.0 * config.characterSize.multiplier
                        let mouthY = s.y + 8.0 * config.characterSize.multiplier
                        spawnFireCluster(
                            x: mouthX,
                            y: mouthY,
                            vx: s.vx + dir * CGFloat.random(in: 75...125),
                            vy: CGFloat.random(in: -22...18)
                        )
                    }
                } else {
                    s.breathTimer -= dt
                    if s.breathTimer <= 0 {
                        s.breathTimer = Double.random(in: 4.5...8.5)
                        s.breathingFire = 0.90
                        s.fireSpawnAccum = 0.1
                    }
                }
            }
            if s.x < -140 || s.x > w + 140 || s.y < -80 || s.y > h + 90 {
                s.alive = false
            }
        }
        skyCrafts.removeAll { !$0.alive }

        // Bounded pools with strict maxLife countdown -> never leaks or locks!
        for st in shootingStars where st.isActive {
            st.life -= dt
            st.x += st.vx * CGFloat(dt)
            st.y += st.vy * CGFloat(dt)
            if st.life <= 0 || st.x < -80 || st.x > w + 80 || st.y < -80 {
                st.isActive = false
            }
        }

        for rc in runeCircles where rc.isActive {
            rc.life -= dt
            if rc.life <= 0 {
                rc.isActive = false
            }
        }

        for fc in fireClusters where fc.isActive {
            fc.life -= dt
            fc.phase += dt * 9.0
            fc.x += fc.vx * CGFloat(dt)
            fc.y += fc.vy * CGFloat(dt)
            if fc.life <= 0 {
                fc.isActive = false
            }
        }

        for m in manaMotes {
            m.phase += dt * 1.1
            m.x += m.vx * CGFloat(dt)
            m.y += m.vy * CGFloat(dt)
            if m.x < -10 { m.x = w + 8 } else if m.x > w + 10 { m.x = -8 }
            if m.y > h + 10 { m.y = 48; m.x = CGFloat.random(in: 0...w) }
        }

        // 6. Pixel FX & Popups
        for fx in fxList {
            fx.age += dt
            fx.x += fx.vx * CGFloat(dt)
            fx.y += fx.vy * CGFloat(dt)
        }
        fxList.removeAll { $0.age >= $0.duration }

        for p in popups {
            p.age += dt
            p.y += CGFloat(dt * 12.0)
        }
        popups.removeAll { $0.age >= $0.duration }
    }

    private func openChest(_ ch: TreasureChestEntity) {
        guard ch.state == 0 else { return }
        ch.state = 1
        ch.lifeAfterOpen = 0
        let count = ch.isGolden ? Int.random(in: 9...12) : Int.random(in: 5...7)
        for i in 0..<count {
            let angle = CGFloat.random(in: -0.9...0.9)
            let spd = CGFloat.random(in: 38...78)
            coins.append(CoinParticle(
                x: ch.x + CGFloat(i - count / 2) * 2,
                y: ch.y + 12,
                vx: sin(angle) * spd,
                vy: cos(angle) * spd + CGFloat.random(in: 45...90),
                groundY: ch.y
            ))
        }
        fxList.append(PixelFX(x: ch.x, y: ch.y + 18, kind: .sparkle, duration: 0.7))
        spawnPopup(x: ch.x, y: ch.y + 34, glyph: .plusXP)
    }

    // MARK: - 16-bit Pixel Art Sprite Library (Auto 1px Dark Outline + 3-Tone Shading)
    static func groundShadowSprite() -> CGImage? {
        if let hit = shadowSprite { return hit }
        let rows = [
            "...KKKKKKKKKKKK...",
            ".KKKKKKKKKKKKKKKK.",
            "KKKKKKKKKKKKKKKKKK",
            ".KKKKKKKKKKKKKKKK.",
            "...KKKKKKKKKKKK..."
        ]
        shadowSprite = PixelSpriteBuilder.build(rows: rows, palette: ["K": PixelRGBA(10, 12, 22, 165)], autoOutline: false)
        return shadowSprite
    }

    static func heroFrames(role: HeroRole, config: RealmConfig) -> (walk: [CGImage], idle: [CGImage], action: CGImage?) {
        let key = role.rawValue
        if let cached = heroSprites[key], cached.count >= 4 {
            return (Array(cached[0..<4]), [cached[0], cached[4 % cached.count]], cached.last)
        }
        let imgs: [CGImage]
        switch role {
        case .knight:
            // 18x20 3-tone Silver Armor + Red Plume/Cape + Shield & Sword
            let p: [Character: PixelRGBA] = [
                "R": PixelRGBA(235, 64, 72), "H": PixelRGBA(255, 130, 135), "r": PixelRGBA(165, 32, 42),
                "W": PixelRGBA(246, 250, 255), "S": PixelRGBA(205, 218, 234), "s": PixelRGBA(130, 146, 170),
                "D": PixelRGBA(68, 76, 98), "K": PixelRGBA(24, 26, 38),
                "F": PixelRGBA(252, 212, 175), "Y": PixelRGBA(245, 200, 92),
                "B": PixelRGBA(146, 92, 52), "b": PixelRGBA(95, 58, 32)
            ]
            let f0 = [
                ".......HHH........",
                "......RRRRR.......",
                ".....rrWWSSs......",
                "....WWSSSSSSs.....",
                "....WSSKKKKWs.....",
                "....WSDFFKKSs.....",
                ".....SSSSSSSS.....",
                "...rrRSSSSSSR.W...",
                "..rrr.SSSSSS..WS..",
                ".rr..BBYYSSBB.WS..",
                ".r...BWWSSWWB.WS..",
                ".....BBSSYYBB.sD..",
                ".....bbbbbbbb.Y...",
                "......DDDDDD......",
                "......sSs.sSs.....",
                "......DD...DD.....",
                "......DD...DD.....",
                "......KK...KK....."
            ]
            let f1 = [
                ".......HHH........",
                "......RRRRR.......",
                ".....rrWWSSs......",
                "....WWSSSSSSs.....",
                "....WSSKKKKWs.....",
                "....WSDFFKKSs.....",
                ".....SSSSSSSS.....",
                "..rrrRSSSSSSR.W...",
                ".rrr..SSSSSS..WS..",
                ".r...BBYYSSBB.WS..",
                ".....BWWSSWWB.WS..",
                ".....BBSSYYBB.sD..",
                ".....bbbbbbbb.Y...",
                "......DDDDDD......",
                ".....sSs...sSs....",
                ".....DD.....DD....",
                ".....KK.....KK....",
                ".................."
            ]
            let f2 = f0
            let f3 = [
                ".......HHH........",
                "......RRRRR.......",
                ".....rrWWSSs......",
                "....WWSSSSSSs.....",
                "....WSSKKKKWs.....",
                "....WSDFFKKSs.....",
                ".....SSSSSSSS.....",
                "...rrRSSSSSSR.W...",
                "..rrr.SSSSSS..WS..",
                ".rr..BBYYSSBB.WS..",
                ".r...BWWSSWWB.WS..",
                ".....BBSSYYBB.sD..",
                ".....bbbbbbbb.Y...",
                "......DDDDDD......",
                ".......sSssSs.....",
                ".......DD..DD.....",
                ".......KK..KK.....",
                ".................."
            ]
            let fAct = [
                ".......HHH........",
                "......RRRRR.......",
                ".....rrWWSSs......",
                "....WWSSSSSSs.....",
                "....WSSKKKKWs.....",
                "....WSDFFKKSs.....",
                ".....SSSSSSSS.....",
                "..rrrRSSSSSSR.....",
                ".rrr..SSSSSSYWWWW.",
                ".r...BBYYSSBBSSSS.",
                ".....BWWSSWWB.....",
                ".....BBSSYYBB.....",
                ".....bbbbbbbb.....",
                "......DDDDDD......",
                ".....sSs...sSs....",
                ".....DD.....DD....",
                ".....KK.....KK....",
                ".................."
            ]
            imgs = [f0, f1, f2, f3, fAct].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }

        case .mage:
            // 18x20 3-tone Indigo Wizard + Gold Trim + Glowing Crystal Staff
            let p: [Character: PixelRGBA] = [
                "L": PixelRGBA(126, 152, 248), "B": PixelRGBA(76, 98, 212), "b": PixelRGBA(46, 58, 146),
                "Y": PixelRGBA(254, 216, 76), "C": PixelRGBA(110, 244, 255), "W": PixelRGBA(255, 255, 255),
                "F": PixelRGBA(252, 212, 178), "K": PixelRGBA(24, 24, 38),
                "M": PixelRGBA(158, 98, 56)
            ]
            let f0 = [
                "........LL........",
                ".......LBB........",
                "......LLBBB.......",
                ".....LLBBBBb......",
                ".....YYYYYYY......",
                "..LLLLBBBBBBBBb...",
                "....bbFFKFFKbb....",
                ".....FFFFFFFF.....",
                "....LLBBBBBBb..W..",
                "...LLBBBYYBBBb.CW.",
                "...bbBBBYYBBbb.YM.",
                "....BBBBBBBBb...M.",
                "....bbbbbbbbb...M.",
                ".....bbbbbbb....M.",
                ".....LL...LL......",
                ".....bb...bb......",
                ".....KK...KK......",
                ".................."
            ]
            let f1 = [
                "........LL........",
                ".......LBB........",
                "......LLBBB.......",
                ".....LLBBBBb......",
                ".....YYYYYYY......",
                "..LLLLBBBBBBBBb...",
                "....bbFFKFFKbb....",
                ".....FFFFFFFF.....",
                "....LLBBBBBBb..W..",
                "...LLBBBYYBBBb.CW.",
                "...bbBBBYYBBbb.YM.",
                "....BBBBBBBBb...M.",
                "....bbbbbbbbb...M.",
                ".....bbbbbbb....M.",
                "....LL.....LL.....",
                "....bb.....bb.....",
                "....KK.....KK.....",
                ".................."
            ]
            let fAct = [
                "........LL........",
                ".......LBB........",
                "......LLBBB.......",
                ".....LLBBBBb......",
                ".....YYYYYYY......",
                "..LLLLBBBBBBBBb...",
                "....bbFFKFFKbb..C.",
                ".....FFFFFFFF..CWC",
                "....LLBBBBBBb..CYC",
                "...LLBBBYYBBBb..M.",
                "...bbBBBYYBBbb..M.",
                "....BBBBBBBBb...M.",
                "....bbbbbbbbb.....",
                ".....bbbbbbb......",
                ".....bb...bb......",
                ".....KK...KK......",
                "..................",
                ".................."
            ]
            imgs = [f0, f1, f0, f1, fAct].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }

        case .ranger:
            // 18x20 3-tone Forest Emerald Hood + Leather Scarf & Bow
            let p: [Character: PixelRGBA] = [
                "H": PixelRGBA(98, 218, 148), "G": PixelRGBA(56, 178, 108), "g": PixelRGBA(34, 118, 72),
                "B": PixelRGBA(164, 104, 58), "b": PixelRGBA(104, 62, 34),
                "F": PixelRGBA(250, 210, 174), "K": PixelRGBA(24, 26, 36),
                "Y": PixelRGBA(240, 206, 114)
            ]
            let f0 = [
                "......HHHH........",
                ".....HGGGGGg......",
                "....HHGGFFGGg.....",
                "....HGGFFKFFG.....",
                "....gBBBBBBBBg....",
                "...b.HGGGGGG.Y....",
                "..bB.HGGGGGGY.B...",
                "..b..GGgGGGG..B...",
                ".....GGGGGGG.Y....",
                ".....gBBBBBgg.....",
                ".....ggggggg......",
                ".....bb...bb......",
                ".....bb...bb......",
                ".....KK...KK......",
                "..................",
                ".................."
            ]
            let f1 = [
                "......HHHH........",
                ".....HGGGGGg......",
                "....HHGGFFGGg.....",
                "....HGGFFKFFG.....",
                "....gBBBBBBBBg....",
                "...b.HGGGGGG.Y....",
                "..bB.HGGGGGGY.B...",
                "..b..GGgGGGG..B...",
                ".....GGGGGGG.Y....",
                ".....gBBBBBgg.....",
                ".....ggggggg......",
                "....bb.....bb.....",
                "....KK.....KK.....",
                "..................",
                "..................",
                ".................."
            ]
            let fAct = [
                "......HHHH........",
                ".....HGGGGGg......",
                "....HHGGFFGGg.....",
                "....HGGFFKFFG.....",
                "....gBBBBBBBBg....",
                ".....HGGGGGG..B...",
                "....HGGGGGGGGYYB..",
                ".....GGgGGGG..B...",
                ".....GGGGGGG......",
                ".....gBBBBBgg.....",
                ".....ggggggg......",
                ".....bb...bb......",
                ".....KK...KK......",
                "..................",
                "..................",
                ".................."
            ]
            imgs = [f0, f1, f0, f1, fAct].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }

        case .witchCat:
            // 12x12 Twilight-purple fur (#2B2742) + highlight (#47416B) + glowing yellow eyes + red collar & gold bell
            let p: [Character: PixelRGBA] = [
                "D": PixelRGBA(43, 39, 66),   // #2B2742
                "H": PixelRGBA(71, 65, 107),  // #47416B
                "Y": PixelRGBA(253, 224, 71), // #FDE047
                "R": PixelRGBA(239, 68, 68),  // #EF4444
                "G": PixelRGBA(250, 204, 21), // Gold bell
                "P": PixelRGBA(244, 152, 178)
            ]
            let c0 = [
                ".H.......H..",
                ".DH.....HD..",
                ".DDDDDDDDD..",
                ".DYDDDDDYD..",
                ".DDDDPDDDD..",
                "..RRRRRRR...",
                "..DDGDDDD.HH",
                "..DHHDDDD.D.",
                "..DDDDDDDD..",
                "..DD...DD...",
                "..HH...HH..."
            ]
            let c1 = [
                "............",
                ".H.......H..",
                ".DH.....HD..",
                ".DDDDDDDDD..",
                ".DYDDDDDYD..",
                ".DDDDPDDDD..",
                "..RRRRRRR...",
                "..DDGDDDD.H.",
                "..DHHDDDDD..",
                ".DD.....DD..",
                ".HH.....HH.."
            ]
            imgs = [c0, c1, c0, c1, c0].compactMap {
                PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true, outlineColor: PixelRGBA(11, 8, 20, 255))
            }
        }
        heroSprites[key] = imgs
        if imgs.count >= 4 {
            return (Array(imgs[0..<4]), [imgs[0], imgs[1]], imgs.last)
        }
        return (imgs, imgs, imgs.first)
    }

    static func monsterFrames(species: MonsterSpecies) -> [CGImage] {
        if let hit = monsterSprites[species], !hit.isEmpty { return hit }
        let frames: [CGImage]
        if species == .mushroom {
            let p: [Character: PixelRGBA] = [
                "H": PixelRGBA(252, 105, 112), "R": PixelRGBA(225, 52, 64), "r": PixelRGBA(162, 28, 40),
                "W": PixelRGBA(255, 252, 246), "C": PixelRGBA(248, 228, 194), "c": PixelRGBA(212, 186, 148),
                "K": PixelRGBA(28, 24, 38)
            ]
            let m0 = [
                "....HHHHHH....",
                "..HHWWRRRWWH..",
                ".RRRRRRRRRRRR.",
                ".RRWWRRRRRWRR.",
                "RRRRRRRRRRRRRR",
                "rrrrrrrrrrrrrr",
                "...CCCCCCCC...",
                "...CCKCCKCC...",
                "...CCCCCCCC...",
                "....ccCCcc....",
                "....CC..CC....",
                "....cc..cc...."
            ]
            let m1 = [
                "..............",
                "....HHHHHH....",
                "..HHWWRRRWWH..",
                ".RRRRRRRRRRRR.",
                ".RRWWRRRRRWRR.",
                "RRRRRRRRRRRRRR",
                "rrrrrrrrrrrrrr",
                "...CCCCCCCC...",
                "...CCKCCKCC...",
                "...CCCCCCCC...",
                "...cc....cc...",
                "...CC....CC..."
            ]
            frames = [m0, m1, m0, m1].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }
        } else {
            let hiRGB: PixelRGBA
            let mainRGB: PixelRGBA
            let shadeRGB: PixelRGBA
            switch species {
            case .slimeGreen:
                hiRGB = PixelRGBA(134, 244, 178); mainRGB = PixelRGBA(56, 206, 122); shadeRGB = PixelRGBA(28, 144, 80)
            case .slimePink:
                hiRGB = PixelRGBA(255, 188, 220); mainRGB = PixelRGBA(244, 122, 176); shadeRGB = PixelRGBA(194, 70, 126)
            default:
                hiRGB = PixelRGBA(146, 228, 255); mainRGB = PixelRGBA(58, 188, 244); shadeRGB = PixelRGBA(30, 126, 188)
            }
            let p: [Character: PixelRGBA] = [
                "H": hiRGB, "B": mainRGB, "D": shadeRGB,
                "W": PixelRGBA(255, 255, 255), "K": PixelRGBA(20, 22, 36)
            ]
            let s0 = [
                ".....HHHHHH.....",
                "...HHBBBBBBHH...",
                "..BBWWBBBBBBBB..",
                ".BBBWWBBBBBBBBB.",
                ".BBBBBBBBBBBBBB.",
                ".BBKBBBBBBBBKBB.",
                ".BBKBBBBBBBBKBB.",
                ".BBBBBBBBBBBBBB.",
                "..DDDDDDDDDDDD..",
                "...DDDDDDDDDD..."
            ]
            let s1 = [
                "................",
                "....HHHHHHHH....",
                "..BBWWBBBBBBBB..",
                ".BBBWWBBBBBBBBB.",
                "BBBBBBBBBBBBBBBB",
                "BBKBBBBBBBBBBKBB",
                "BBBBBBBBBBBBBBBB",
                "DDDDDDDDDDDDDDDD",
                ".DDDDDDDDDDDDDD.",
                "................"
            ]
            let s2 = [
                "......HHHH......",
                "....HHBBBBHH....",
                "...BBWWBBBBBB...",
                "..BBBWWBBBBBBB..",
                "..BBBBBBBBBBBB..",
                "..BBKBBBBBBKBB..",
                "..BBKBBBBBBKBB..",
                "..BBBBBBBBBBBB..",
                "...DDDDDDDDDD...",
                ".....DDDDDD....."
            ]
            frames = [s0, s1, s0, s2].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }
        }
        monsterSprites[species] = frames
        return frames
    }

    static func campfireSprites(theme: MagicTheme) -> (frames: [CGImage], glow: CGImage?) {
        invalidateThemeCacheIfNeeded(theme: theme)
        if !campfireFrames.isEmpty, let gl = campfireGlow { return (campfireFrames, gl) }

        let fHigh: PixelRGBA
        let fMid: PixelRGBA
        let fCore: PixelRGBA
        switch theme {
        case .arcaneMystery:
            fHigh = PixelRGBA(52, 204, 248); fMid = PixelRGBA(145, 244, 255); fCore = PixelRGBA(248, 255, 255)
        case .fairyDusk:
            fHigh = PixelRGBA(248, 118, 178); fMid = PixelRGBA(255, 204, 118); fCore = PixelRGBA(255, 248, 232)
        case .campfireNight:
            fHigh = PixelRGBA(245, 92, 34); fMid = PixelRGBA(255, 194, 56); fCore = PixelRGBA(255, 250, 190)
        }
        let p: [Character: PixelRGBA] = [
            "H": fHigh, "M": fMid, "Y": fCore,
            "B": PixelRGBA(142, 86, 48), "b": PixelRGBA(88, 50, 26),
            "S": PixelRGBA(118, 126, 144), "s": PixelRGBA(76, 82, 98)
        ]

        let rows0 = [
            ".........H..........",
            "........HHH.........",
            ".......HHMHH........",
            "......HHMMMHH.......",
            ".....HHMMYMMHH......",
            ".....HMMYYYMMH......",
            "......MMYYYMM.......",
            ".....HHMMYMMHH......",
            "....BBBBb.bBBBB.....",
            "..SSbbbbB.BbbbbSS...",
            ".sSSSSBBBBBBBSSSSs.."
        ]
        let rows1 = [
            ".......H............",
            ".......HH...........",
            "......HHMHH.........",
            ".....HHMMMHH........",
            ".....HMMYMMHH.......",
            "......MMYYYMM.......",
            ".....HMMYYYMMH......",
            ".....HHMMYMMHH......",
            "....BBBBb.bBBBB.....",
            "..SSbbbbB.BbbbbSS...",
            ".sSSSSBBBBBBBSSSSs.."
        ]
        let rows2 = [
            "..........H.........",
            ".........HH.........",
            ".......HHMHH........",
            "......HHMMMHH.......",
            "......HMMYMMHH......",
            ".....HHMMYYYMH......",
            "......MMYYYMM.......",
            ".....HHMMYMMHH......",
            "....BBBBb.bBBBB.....",
            "..SSbbbbB.BbbbbSS...",
            ".sSSSSBBBBBBBSSSSs.."
        ]
        campfireFrames = [rows0, rows1, rows2, rows1].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }

        let glowRows = [
            "......GGGGGGGGGGGGGGGG......",
            "...GGGGGGGGGGGGGGGGGGGGGG...",
            ".GGGGGGGGGGGGGGGGGGGGGGGGGG.",
            "...GGGGGGGGGGGGGGGGGGGGGG...",
            "......GGGGGGGGGGGGGGGG......"
        ]
        campfireGlow = PixelSpriteBuilder.build(rows: glowRows, palette: ["G": PixelRGBA(fMid.r, fMid.g, fMid.b, 120)], autoOutline: false)
        return (campfireFrames, campfireGlow)
    }

    static func chestSprite(isGolden: Bool, state: Int) -> CGImage? {
        let key = isGolden ? "gold" : "oak"
        if let hit = chestSprites[key], state < hit.count { return hit[state] }

        let p: [Character: PixelRGBA] = isGolden ? [
            "B": PixelRGBA(254, 212, 62), "b": PixelRGBA(202, 136, 24),
            "G": PixelRGBA(255, 246, 154), "K": PixelRGBA(96, 58, 16),
            "W": PixelRGBA(255, 255, 255)
        ] : [
            "B": PixelRGBA(172, 106, 54), "b": PixelRGBA(112, 66, 30),
            "G": PixelRGBA(250, 210, 72), "K": PixelRGBA(52, 30, 16),
            "W": PixelRGBA(255, 250, 200)
        ]

        let closed = [
            "..GGGGGGGGGGGGGG..",
            ".GBBBBBBBBBBBBBBG.",
            "GBBBBBBGGGGGBBBBBG",
            "GKKKKKKGWWWGKKKKKG",
            "GBBBBBBGGGGGBBBBBG",
            "GbbbbbbbbbbbbbbbbG",
            "GbbbbbbbbbbbbbbbbG",
            "GbbbbbbbbbbbbbbbbG",
            ".GGGGGGGGGGGGGGGG."
        ]
        let half = [
            ".GGGGGGGGGGGGGGGG.",
            "GBBBBBBGGGGGBBBBBG",
            "WWWWWWWWWWWWWWWWWW",
            "GKKKKKKGGGGGGKKKKG",
            "GBBBBBBBBBBBBBBBBG",
            "GbbbbbbbbbbbbbbbbG",
            "GbbbbbbbbbbbbbbbbG",
            ".GGGGGGGGGGGGGGGG."
        ]
        let open = [
            "GGGGGGGGGGGGGGGGGG",
            "GWWWWWWWWWWWWWWWWG",
            "GWWWWWWWWWWWWWWWWG",
            "GKKKKKKGGGGGGKKKKG",
            "GBBBBBBBBBBBBBBBBG",
            "GbbbbbbbbbbbbbbbbG",
            "GbbbbbbbbbbbbbbbbG",
            ".GGGGGGGGGGGGGGGG."
        ]
        let list = [closed, half, open].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }
        chestSprites[key] = list
        return state < list.count ? list[state] : list.first
    }

    static func coinSprite(frameIdx: Int) -> CGImage? {
        if coinFrames.isEmpty {
            let p: [Character: PixelRGBA] = ["Y": PixelRGBA(255, 224, 66), "O": PixelRGBA(212, 142, 22), "W": PixelRGBA(255, 252, 215)]
            let c0 = ["..YYYY..", ".YWWWWY.", "YYWWWWYY", "YYOOOOYY", ".YOOOOY.", "..OOOO.."]
            let c1 = ["...YY...", "..YWWY..", "..YWWY..", "..YOOY..", "..YOOY..", "...OO..."]
            let c2 = ["...YY...", "...YW...", "...YW...", "...YO...", "...YO...", "...OO..."]
            coinFrames = [c0, c1, c2, c1].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }
        }
        let idx = ((frameIdx % max(1, coinFrames.count)) + coinFrames.count) % coinFrames.count
        return coinFrames.isEmpty ? nil : coinFrames[idx]
    }

    static func dragonSprite(frameIdx: Int, theme: MagicTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if dragonFrames.isEmpty {
            // Authentic 42x26 4-Tone 16-Bit RPG Dragon facing +X (Curved Horns, S-Neck, Dorsal Spines, Large Bat Wings, Belly Scales, Clawed Legs, Barbed Tail)
            let darkScale: PixelRGBA
            let midScale: PixelRGBA
            let hiScale: PixelRGBA
            let wingMembrane: PixelRGBA
            let eyeCol: PixelRGBA
            switch theme {
            case .arcaneMystery:
                darkScale = PixelRGBA(88, 42, 164); midScale = PixelRGBA(146, 82, 232); hiScale = PixelRGBA(196, 146, 255)
                wingMembrane = PixelRGBA(168, 118, 245); eyeCol = PixelRGBA(110, 248, 255)
            case .fairyDusk:
                darkScale = PixelRGBA(22, 122, 100); midScale = PixelRGBA(42, 188, 152); hiScale = PixelRGBA(126, 238, 206)
                wingMembrane = PixelRGBA(96, 218, 184); eyeCol = PixelRGBA(255, 224, 92)
            case .campfireNight:
                darkScale = PixelRGBA(142, 26, 32); midScale = PixelRGBA(218, 52, 54); hiScale = PixelRGBA(248, 124, 72)
                wingMembrane = PixelRGBA(238, 92, 74); eyeCol = PixelRGBA(255, 232, 92)
            }
            let p: [Character: PixelRGBA] = [
                "D": darkScale, "R": midScale, "H": hiScale, "M": wingMembrane,
                "Y": PixelRGBA(254, 218, 86), "C": PixelRGBA(255, 242, 186), "E": eyeCol
            ]

            // Frame 0: High wing upstroke (sweeping majestic bat wings raised above back)
            let d0 = [
                "...........DDDDDDDD.......................",
                "..........DMMMMMMMMD......................",
                ".........DDMMMMMMMMMD............YY.......",
                "........DMMMWMMMMMMMD..........YY..Y......",
                ".......DMMMMMMMMMMMMD.........YRRRRRR.....",
                "........DMMMMMMMMMMMD........RRRREHRRRR...",
                ".........DDMMMMMMDDD....Y...RRRRRRRRRRR...",
                "..........DDDDDDDD..Y...H..RRRRRDDDDD.....",
                "...........DMMMMDD.YY..RRRHRRRR...........",
                "R...........RRRRRRYRRRRRRRRRRR............",
                "RR......Y...RRRRRRRRRRRRRRRRR.............",
                "RRR....YRRRRRRRRRRRRRRRCCCC...............",
                ".RRRRRRRRRRRRRRRRRRRRRCCCC................",
                "...RRRRRRRRRRRRRCCCCCC....................",
                ".....RRRRRRRRRR....RR...RR................",
                "......DD....DD......R....R................"
            ]
            // Frame 1: Mid-high wing sweep
            let d1 = [
                "..........................................",
                "..........DDDDDDDDD.......................",
                ".........DMMMMMMMMMD.............YY.......",
                "........DMMMMMMMMMMMD..........YY..Y......",
                "........DMMMMMMMMMMMD.........YRRRRRR.....",
                ".........DDDDDDDDDDD.........RRRREHRRRR...",
                "..........DMMMMMMMD.....Y...RRRRRRRRRRR...",
                "...........DDDDDDD..Y...H..RRRRRDDDDD.....",
                "R...........RRRRRRY.YY.RRRHRRRR...........",
                "RR......Y...RRRRRRRRRRRRRRRRRR............",
                "RRR....YRRRRRRRRRRRRRRRRRRR...............",
                ".RRRRRRRRRRRRRRRRRRRRRCCCC................",
                "...RRRRRRRRRRRRRCCCCCC....................",
                ".....RRRRRRRRRR....RR...RR................",
                "......DD....DD......R....R................",
                ".........................................."
            ]
            // Frame 2: Wings sweeping horizontally across back
            let d2 = [
                "..........................................",
                "..........................................",
                ".................................YY.......",
                "...............................YY..Y......",
                "..........DDDDDDDDD...........YRRRRRR.....",
                ".........DMMMMMMMMMMD........RRRREHRRRR...",
                "R.......DMMMMMMMMMMMMD..Y...RRRRRRRRRRR...",
                "RR......YDDDDDDDDDDDDY..H..RRRRRDDDDD.....",
                "RRR....YRRRRRRRRRRRRRRRRRRHRRRR...........",
                ".RRRRRRRRRRRRRRRRRRRRRCCCC................",
                "...RRRRRRRRRRRRRCCCCCC....................",
                ".....RRRRRRRRRR....RR...RR................",
                "......DD....DD......R....R................",
                "..........................................",
                "..........................................",
                ".........................................."
            ]
            // Frame 3: Deep wing downstroke (bat wing folded dramatically below belly)
            let d3 = [
                "..........................................",
                "..........................................",
                ".................................YY.......",
                "...............................YY..Y......",
                "........................Y.....YRRRRRR.....",
                "....................Y...H....RRRREHRRRR...",
                "R...............Y..RRR.RRRRRRRRRRRRRRRR...",
                "RR......Y....YRRRRRRRRRRRRRRRRRRDDDDD.....",
                "RRR....YRRRRRRRRRRRRRRRRRRRCCCC...........",
                ".RRRRRRRRRRRRRRRRRRRRRCCCC................",
                "...RRRRRRRRRRRRRCCCCCC....................",
                ".....RRRRRRDDDDDD..RR...RR................",
                ".......DDDMMMMMMMDD.R....R................",
                ".......DMMMMMMMMMMMD......................",
                "........DMMMMMMMMMMMD.....................",
                ".........DDDDDDDDDDD......................"
            ]
            // Frame 4: Recovery down-mid
            let d4 = [
                "..........................................",
                "..........................................",
                ".................................YY.......",
                "...............................YY..Y......",
                "........................Y.....YRRRRRR.....",
                "....................Y...H....RRRREHRRRR...",
                "R...............Y..RRR.RRRRRRRRRRRRRRRR...",
                "RR......Y....YRRRRRRRRRRRRRRRRRRDDDDD.....",
                "RRR....YRRRRRRRRRRRRRRRRRRRCCCC...........",
                ".RRRRRRRRRRDDDDDDDDDDDCCCC................",
                "...RRRRRRDMMMMMMMMMMMD....................",
                ".....RRRRDMMMMMMMMMMMD..RR................",
                "......DD..DDDDDDDDDDD....R................",
                "..........................................",
                "..........................................",
                ".........................................."
            ]
            let d5 = d2
            dragonFrames = [d0, d1, d2, d3, d4, d5].compactMap {
                let fixed = $0.map { $0.replacingOccurrences(of: "W", with: "M") }
                return PixelSpriteBuilder.build(rows: fixed, palette: p, autoOutline: true)
            }
        }
        let idx = ((frameIdx % max(1, dragonFrames.count)) + dragonFrames.count) % dragonFrames.count
        return dragonFrames.isEmpty ? nil : dragonFrames[idx]
    }

    static func fireClusterSprite(frameIdx: Int, theme: MagicTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if fireBreathFrames.isEmpty {
            let cOuter: PixelRGBA = theme == .arcaneMystery ? PixelRGBA(76, 178, 255) : PixelRGBA(238, 82, 34)
            let cMid: PixelRGBA = theme == .arcaneMystery ? PixelRGBA(145, 242, 255) : PixelRGBA(255, 198, 58)
            let cSmoke: PixelRGBA = PixelRGBA(120, 90, 145, 185)
            let p: [Character: PixelRGBA] = ["W": PixelRGBA(255, 255, 255), "Y": cMid, "O": cOuter, "S": cSmoke]
            let f0 = [
                "..SOO...",
                ".OYYYO..",
                "OWWWYYO.",
                ".OYYYO..",
                "..SOO..."
            ]
            let f1 = [
                ".SOOO...",
                "OOYYYO..",
                "OWWWYYO.",
                "OOYYYO..",
                ".SOOO..."
            ]
            fireBreathFrames = [f0, f1].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: false) }
        }
        let idx = ((frameIdx % max(1, fireBreathFrames.count)) + fireBreathFrames.count) % fireBreathFrames.count
        return fireBreathFrames.isEmpty ? nil : fireBreathFrames[idx]
    }

    static func airshipSprite(frameIdx: Int) -> CGImage? {
        if airshipFrames.isEmpty {
            // 44x26 Two-Tier Steampunk Alchemical Airship facing +X: Ribbed Balloon + Brass-Belted Equator + Thin Rigging Cables + Upturned Wooden Hull + 3 Glowing Windows + Tail Pennant + 4-Frame Propeller
            let p: [Character: PixelRGBA] = [
                "C": PixelRGBA(246, 236, 218), "c": PixelRGBA(212, 194, 170), "S": PixelRGBA(168, 152, 134),
                "A": PixelRGBA(182, 58, 66),   // Accent stripe
                "L": PixelRGBA(124, 74, 40),   // Brown leather belt / wood
                "l": PixelRGBA(82, 48, 24),    // Dark wood shadow
                "G": PixelRGBA(244, 198, 74),  // Brass fittings & rail
                "Y": PixelRGBA(255, 234, 128), // Warm glowing cabin window
                "R": PixelRGBA(228, 64, 72),   // Fluttering pennant flag
                "P": PixelRGBA(198, 214, 232)  // Spinning steel propeller
            ]

            let f0 = [
                "..........CCCCCCCCCCCCCCCCCCCC..........",
                "......CCCCAAAACCCCCCCCAAAACCCCCC........",
                "....CCAAAACCCCAAAACCCCAAAACCCCCCc.......",
                "..CCCCAAAACCCCAAAACCCCAAAACCCCCCcc......",
                ".ccLLLGGGLLLLGGGGLLLLGGGGLLLLLccAAc.....",
                ".ccCCCCCCCCCCCCCCCCCCCCCCCCCCCCcAA......",
                "..ccccccccAAAACCCCAAAACCCCcccccc........",
                "....ccccccSSSSSSSSSSSSSSSSccc...........",
                "........l........l........l.............",
                "........l........l........l.............",
                "........l........l........l.............",
                ".RRRR...GGGGGGGGGGGGGGGGGGGGG...........",
                ".RR.....LLLLLLLLLLLLLLLLLLLLLLl.....LL..",
                "...P...LLLLYYLLYYLLYYLLLLLLLLLLl..LLLL..",
                "..PPP..LLLLYYLLYYLLYYLLLLLLLLLLLLLLLL...",
                "...P....lLLLLLLLLLLLLLLLLLLLLLLLLLLl....",
                ".........llllllllllllllllllllllllll....."
            ]
            let f1 = [
                "..........CCCCCCCCCCCCCCCCCCCC..........",
                "......CCCCAAAACCCCCCCCAAAACCCCCC........",
                "....CCAAAACCCCAAAACCCCAAAACCCCCCc.......",
                "..CCCCAAAACCCCAAAACCCCAAAACCCCCCcc......",
                ".ccLLLGGGLLLLGGGGLLLLGGGGLLLLLccAAc.....",
                ".ccCCCCCCCCCCCCCCCCCCCCCCCCCCCCcAA......",
                "..ccccccccAAAACCCCAAAACCCCcccccc........",
                "....ccccccSSSSSSSSSSSSSSSSccc...........",
                "........l........l........l.............",
                "........l........l........l.............",
                "........l........l........l.............",
                ".RRRRR..GGGGGGGGGGGGGGGGGGGGG...........",
                "...R....LLLLLLLLLLLLLLLLLLLLLLl.....LL..",
                "..P....LLLLYYLLYYLLYYLLLLLLLLLLl..LLLL..",
                "..P....LLLLYYLLYYLLYYLLLLLLLLLLLLLLLL...",
                "..P.....lLLLLLLLLLLLLLLLLLLLLLLLLLLl....",
                ".........llllllllllllllllllllllllll....."
            ]
            let f2 = [
                "..........CCCCCCCCCCCCCCCCCCCC..........",
                "......CCCCAAAACCCCCCCCAAAACCCCCC........",
                "....CCAAAACCCCAAAACCCCAAAACCCCCCc.......",
                "..CCCCAAAACCCCAAAACCCCAAAACCCCCCcc......",
                ".ccLLLGGGLLLLGGGGLLLLGGGGLLLLLccAAc.....",
                ".ccCCCCCCCCCCCCCCCCCCCCCCCCCCCCcAA......",
                "..ccccccccAAAACCCCAAAACCCCcccccc........",
                "....ccccccSSSSSSSSSSSSSSSSccc...........",
                "........l........l........l.............",
                "........l........l........l.............",
                "........l........l........l.............",
                ".RRR....GGGGGGGGGGGGGGGGGGGGG...........",
                "..RR....LLLLLLLLLLLLLLLLLLLLLLl.....LL..",
                ".......LLLLYYLLYYLLYYLLLLLLLLLLl..LLLL..",
                ".PPP...LLLLYYLLYYLLYYLLLLLLLLLLLLLLLL...",
                "........lLLLLLLLLLLLLLLLLLLLLLLLLLLl....",
                ".........llllllllllllllllllllllllll....."
            ]
            let f3 = f1
            airshipFrames = [f0, f1, f2, f3].compactMap { PixelSpriteBuilder.build(rows: $0, palette: p, autoOutline: true) }
        }
        let idx = ((frameIdx % max(1, airshipFrames.count)) + airshipFrames.count) % airshipFrames.count
        return airshipFrames.isEmpty ? nil : airshipFrames[idx]
    }

    static func shootingStarSpriteImg(theme: MagicTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if let hit = shootingStarSprite { return hit }
        let edgeC: PixelRGBA
        switch theme {
        case .arcaneMystery: edgeC = PixelRGBA(105, 240, 255)
        case .fairyDusk: edgeC = PixelRGBA(255, 164, 212)
        case .campfireNight: edgeC = PixelRGBA(255, 214, 96)
        }
        let p: [Character: PixelRGBA] = [
            "W": PixelRGBA(255, 255, 255),
            "C": edgeC,
            "T": PixelRGBA(edgeC.r, edgeC.g, edgeC.b, 150)
        ]
        let rows = [
            "..................CC.",
            "....TTTTCCCCWWWWWWWW.",
            "..................CC."
        ]
        shootingStarSprite = PixelSpriteBuilder.build(rows: rows, palette: p, autoOutline: false)
        return shootingStarSprite
    }

    static func emberSpriteImg(theme: MagicTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if let hit = emberSprite { return hit }
        let col = theme == .arcaneMystery ? PixelRGBA(135, 244, 255) : PixelRGBA(255, 198, 76)
        emberSprite = PixelSpriteBuilder.build(rows: ["EE", "EE"], palette: ["E": col], autoOutline: false)
        return emberSprite
    }

    static func manaSpriteImg(theme: MagicTheme, idx: Int, isPlus: Bool) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if manaSprites.isEmpty {
            let c1: PixelRGBA
            let c2: PixelRGBA
            switch theme {
            case .arcaneMystery:
                c1 = PixelRGBA(105, 236, 255); c2 = PixelRGBA(198, 152, 255)
            case .fairyDusk:
                c1 = PixelRGBA(255, 182, 214); c2 = PixelRGBA(255, 232, 138)
            case .campfireNight:
                c1 = PixelRGBA(255, 236, 168); c2 = PixelRGBA(168, 228, 255)
            }
            for col in [c1, c2] {
                if let sq = PixelSpriteBuilder.build(rows: ["MM", "MM"], palette: ["M": col], autoOutline: false) { manaSprites.append(sq) }
                let plus = [".M.", "MMM", ".M."]
                if let pl = PixelSpriteBuilder.build(rows: plus, palette: ["M": col], autoOutline: false) { manaSprites.append(pl) }
            }
        }
        let target = (idx % 2) * 2 + (isPlus ? 1 : 0)
        return target < manaSprites.count ? manaSprites[target] : manaSprites.first
    }

    static func fxSprite(kind: PixelFXKind, theme: MagicTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        switch kind {
        case .slash:
            if let hit = slashSprite { return hit }
            let rows = ["...WW...", ".....WW.", "......WW", "......WW", ".....WW.", "...WW..."]
            slashSprite = PixelSpriteBuilder.build(rows: rows, palette: ["W": PixelRGBA(255, 255, 255)], autoOutline: true)
            return slashSprite
        case .magicBolt:
            if let hit = boltSprite { return hit }
            let col = theme == .campfireNight ? PixelRGBA(255, 214, 86) : PixelRGBA(120, 240, 255)
            let rows = ["..CC.", "CCWWC", "..CC."]
            boltSprite = PixelSpriteBuilder.build(rows: rows, palette: ["C": col, "W": PixelRGBA(255, 255, 255)], autoOutline: true)
            return boltSprite
        case .sparkle:
            if let hit = sparkleSprite { return hit }
            let rows = ["..W..", ".YMY.", "WMMMW", ".YMY.", "..W.."]
            sparkleSprite = PixelSpriteBuilder.build(rows: rows, palette: ["W": PixelRGBA(255, 255, 255), "Y": PixelRGBA(255, 232, 118), "M": PixelRGBA(255, 198, 62)], autoOutline: false)
            return sparkleSprite
        }
    }

    static func runeCircleSprite(theme: MagicTheme) -> CGImage? {
        invalidateThemeCacheIfNeeded(theme: theme)
        if let hit = runeSprite { return hit }
        let col: PixelRGBA
        switch theme {
        case .arcaneMystery: col = PixelRGBA(145, 240, 255)
        case .fairyDusk: col = PixelRGBA(255, 175, 220)
        case .campfireNight: col = PixelRGBA(255, 222, 112)
        }
        let rows = [
            ".....RRRRRRRR.....",
            "...RR........RR...",
            "..R...RRRRRR...R..",
            ".R..RR......RR..R.",
            ".R.R...RRRR...R.R.",
            "R..R..R....R..R..R",
            "R.R..R..WW..R..R.R",
            "R.R..R.WWWW.R..R.R",
            "R.R..R.WWWW.R..R.R",
            "R.R..R..WW..R..R.R",
            "R..R..R....R..R..R",
            ".R.R...RRRR...R.R.",
            ".R..RR......RR..R.",
            "..R...RRRRRR...R..",
            "...RR........RR...",
            ".....RRRRRRRR....."
        ]
        runeSprite = PixelSpriteBuilder.build(rows: rows, palette: ["R": col, "W": PixelRGBA(255, 255, 255)], autoOutline: false)
        return runeSprite
    }

    static func popupSprite(glyph: PopupGlyph) -> CGImage? {
        if let hit = popupSprites[glyph] { return hit }
        let p: [Character: PixelRGBA] = [
            "W": PixelRGBA(255, 255, 255),
            "Y": PixelRGBA(255, 224, 72),
            "R": PixelRGBA(248, 76, 98),
            "C": PixelRGBA(130, 242, 255),
            "B": PixelRGBA(206, 126, 68)
        ]
        let rows: [String]
        switch glyph {
        case .exclaim:
            rows = ["Y", "Y", "Y", ".", "Y"]
        case .question:
            rows = ["CCC", "..C", ".CC", "...", ".C."]
        case .heart:
            rows = [".RR.RR.", "RRRRRRR", "RRRRRRR", ".RRRRR.", "..RRR..", "...R..."]
        case .note:
            rows = ["..CCC", "..C.C", "..C.C", "CCC..", "CC..."]
        case .sleepZ:
            rows = ["CCC.....", "..C..CC.", ".C....C.", "CCC..CC."]
        case .meat:
            rows = ["..BBBB.", ".BBBBBB", "WWBBBB.", "WW.BBB."]
        case .plusXP:
            rows = [".Y..Y.Y.YYY", "YYY..Y..Y.Y", ".Y..Y.Y.YYY", "........Y.."]
        case .miss:
            rows = ["W...W.W.WWW.WWW", "WW.WW.W.W...W..", "W.W.W.W.WWW.WWW", "W...W.W...W...W", "W...W.W.WWW.WWW"]
        case .hitOne:
            rows = ["...YY", "RR..Y", "....Y", "....Y"]
        }
        // 1px dark outline tightly wrapping each character/glyph -> zero ugly rectangular boxes!
        if let img = PixelSpriteBuilder.build(rows: rows, palette: p, autoOutline: true, outlineColor: PixelRGBA(18, 12, 32, 255)) {
            popupSprites[glyph] = img
            return img
        }
        return nil
    }
}

// MARK: - RealmView (Zero-Blur Nearest-Neighbor CALayer Sprite Pooling)
final class RealmView: NSView {
    let engine: RealmEngine

    private var manaLayers: [CALayer] = []
    private var skyLayers: [CALayer] = []
    private var fireClusterLayers: [CALayer] = []
    private var shootingStarLayers: [CALayer] = []
    private var runeCircleLayers: [CALayer] = []
    private var campfireGlowLayer: CALayer?
    private var campfireLayer: CALayer?
    private var emberLayers: [CALayer] = []
    private var chestShadowLayers: [CALayer] = []
    private var chestLayers: [CALayer] = []
    private var coinLayers: [CALayer] = []
    private var monsterShadowLayers: [CALayer] = []
    private var monsterLayers: [CALayer] = []
    private var heroShadowLayers: [CALayer] = []
    private var heroLayers: [CALayer] = []
    private var fxLayers: [CALayer] = []
    private var popupLayers: [CALayer] = []

    init(frame: NSRect, engine: RealmEngine) {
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
        syncPixelLayers()
    }

    private func ensurePixelPool(_ layers: inout [CALayer], count: Int, root: CALayer, zPos: CGFloat) {
        while layers.count < count {
            let l = CALayer()
            l.zPosition = zPos
            l.magnificationFilter = .nearest
            l.minificationFilter = .nearest
            l.allowsEdgeAntialiasing = false
            root.addSublayer(l)
            layers.append(l)
        }
    }

    func syncPixelLayers() {
        guard let root = self.layer else { return }
        let theme = engine.config.magicTheme
        let szMul = engine.config.characterSize.multiplier

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // 1. Mana Dust & Pixel Stars
        let motes = engine.manaMotes
        ensurePixelPool(&manaLayers, count: motes.count, root: root, zPos: 2)
        for i in 0..<manaLayers.count {
            let l = manaLayers[i]
            if engine.config.enableSkyFantasy && i < motes.count {
                let m = motes[i]
                l.isHidden = false
                l.contents = RealmEngine.manaSpriteImg(theme: theme, idx: m.colorIdx, isPlus: m.isPlus)
                let side: CGFloat = m.isPlus ? 6 : 4
                l.bounds = CGRect(x: 0, y: 0, width: side, height: side)
                l.position = CGPoint(x: m.x, y: m.y)
                l.opacity = Float(0.32 + 0.24 * sin(m.phase))
            } else {
                l.isHidden = true
            }
        }

        // 2. Campfire & Glowing Embers
        if campfireLayer == nil {
            let gl = CALayer()
            gl.zPosition = 4; gl.magnificationFilter = .nearest; gl.minificationFilter = .nearest
            root.addSublayer(gl); campfireGlowLayer = gl

            let cf = CALayer()
            cf.zPosition = 6; cf.magnificationFilter = .nearest; cf.minificationFilter = .nearest
            cf.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            root.addSublayer(cf); campfireLayer = cf
        }
        let cfSprites = RealmEngine.campfireSprites(theme: theme)
        if engine.config.enableWorldProps, let cf = campfireLayer, let gl = campfireGlowLayer, !cfSprites.frames.isEmpty {
            let fIdx = Int(engine.campfirePhase) % cfSprites.frames.count
            let cfImg = cfSprites.frames[fIdx]
            let pulse = sin(engine.campfirePhase * 1.3)
            let glowScale: CGFloat = 1.0 + 0.12 * CGFloat(pulse)
            gl.isHidden = false
            gl.contents = cfSprites.glow
            gl.bounds = CGRect(x: 0, y: 0, width: 96 * szMul * glowScale, height: 28 * szMul * glowScale)
            gl.position = CGPoint(x: engine.campfireX, y: engine.campfireY + 2)
            gl.opacity = Float(0.32 + 0.08 * pulse) // Translucent 0.24..0.40 warm ground pool

            cf.isHidden = false
            cf.contents = cfImg
            cf.bounds = CGRect(x: 0, y: 0, width: CGFloat(cfImg.width) * 2.2 * szMul, height: CGFloat(cfImg.height) * 2.2 * szMul)
            cf.position = CGPoint(x: engine.campfireX, y: engine.campfireY - 2)
        } else {
            campfireLayer?.isHidden = true
            campfireGlowLayer?.isHidden = true
        }

        let embers = engine.embers
        ensurePixelPool(&emberLayers, count: embers.count, root: root, zPos: 7)
        for i in 0..<emberLayers.count {
            let l = emberLayers[i]
            if engine.config.enableWorldProps && i < embers.count {
                let e = embers[i]
                l.isHidden = false
                l.contents = RealmEngine.emberSpriteImg(theme: theme)
                l.bounds = CGRect(x: 0, y: 0, width: 4, height: 4)
                l.position = CGPoint(x: e.x, y: e.y)
                l.opacity = Float(max(0, 1.0 - e.age / e.maxAge))
            } else {
                l.isHidden = true
            }
        }

        // 3. Treasure Chests & Shadows
        let chests = engine.chests
        ensurePixelPool(&chestShadowLayers, count: chests.count, root: root, zPos: 5)
        ensurePixelPool(&chestLayers, count: chests.count, root: root, zPos: 9)
        let shadowImg = RealmEngine.groundShadowSprite()
        for i in 0..<chestLayers.count {
            let sl = chestShadowLayers[i]
            let l = chestLayers[i]
            if i < chests.count {
                let ch = chests[i]
                let chImg = RealmEngine.chestSprite(isGolden: ch.isGolden, state: ch.state)
                let chW = CGFloat(chImg?.width ?? 20) * 2.0 * szMul
                let chH = CGFloat(chImg?.height ?? 11) * 2.0 * szMul
                sl.isHidden = false
                sl.contents = shadowImg
                sl.bounds = CGRect(x: 0, y: 0, width: chW * 1.05, height: 10 * szMul)
                sl.position = CGPoint(x: ch.x, y: ch.targetY)

                l.isHidden = false
                l.contents = chImg
                l.bounds = CGRect(x: 0, y: 0, width: chW, height: chH)
                l.anchorPoint = CGPoint(x: 0.5, y: 0.0)
                l.position = CGPoint(x: ch.x, y: ch.y)
                let fade = ch.lifeAfterOpen > 2.0 ? Float(max(0, 1.0 - (ch.lifeAfterOpen - 2.0) / 1.2)) : 1.0
                l.opacity = fade
                sl.opacity = 0.45 * fade
            } else {
                sl.isHidden = true
                l.isHidden = true
            }
        }

        // Coins
        let coins = engine.coins
        ensurePixelPool(&coinLayers, count: coins.count, root: root, zPos: 15)
        for i in 0..<coinLayers.count {
            let l = coinLayers[i]
            if i < coins.count {
                let c = coins[i]
                l.isHidden = false
                l.contents = RealmEngine.coinSprite(frameIdx: Int(c.spinPhase))
                l.bounds = CGRect(x: 0, y: 0, width: 12, height: 10)
                l.position = CGPoint(x: c.x, y: c.y)
                l.opacity = Float(max(0, min(1, (c.maxAge - c.age) / 0.5)))
            } else {
                l.isHidden = true
            }
        }

        // 4. Cute Monsters & Shadows
        let monsters = engine.monsters
        ensurePixelPool(&monsterShadowLayers, count: monsters.count, root: root, zPos: 5)
        ensurePixelPool(&monsterLayers, count: monsters.count, root: root, zPos: 11)
        for i in 0..<monsterLayers.count {
            let sl = monsterShadowLayers[i]
            let l = monsterLayers[i]
            if engine.config.enableMonsters && i < monsters.count {
                let m = monsters[i]
                let frames = RealmEngine.monsterFrames(species: m.species)
                let img = frames.isEmpty ? nil : frames[Int(m.animPhase) % frames.count]
                let mW = CGFloat(img?.width ?? 18) * 1.95 * szMul
                let mH = CGFloat(img?.height ?? 12) * 1.95 * szMul
                sl.isHidden = false
                sl.contents = shadowImg
                sl.bounds = CGRect(x: 0, y: 0, width: mW * 0.92, height: 9 * szMul)
                sl.position = CGPoint(x: m.x, y: m.y)
                sl.opacity = 0.45

                l.isHidden = false
                l.contents = img
                l.anchorPoint = CGPoint(x: 0.5, y: 0.0)
                l.bounds = CGRect(x: 0, y: 0, width: mW, height: mH)
                l.position = CGPoint(x: m.x, y: m.y)
                l.transform = CATransform3DMakeScale(m.facingRight ? 1.0 : -1.0, 1.0, 1.0)
            } else {
                sl.isHidden = true
                l.isHidden = true
            }
        }

        // 5. Heroes & Witch's Black Cat
        let heroes = engine.heroes
        ensurePixelPool(&heroShadowLayers, count: heroes.count, root: root, zPos: 5)
        ensurePixelPool(&heroLayers, count: heroes.count, root: root, zPos: 12)
        for i in 0..<heroLayers.count {
            let sl = heroShadowLayers[i]
            let l = heroLayers[i]
            if engine.config.enableHeroes && i < heroes.count {
                let h = heroes[i]
                let set = RealmEngine.heroFrames(role: h.role, config: engine.config)
                let spriteImg: CGImage?
                switch h.state {
                case .clashPose:
                    spriteImg = set.action
                case .restingAtCamp, .greetingMouse:
                    spriteImg = set.idle.isEmpty ? nil : set.idle[Int(h.animPhase) % set.idle.count]
                default:
                    spriteImg = set.walk.isEmpty ? nil : set.walk[Int(h.animPhase) % set.walk.count]
                }

                let hScale: CGFloat = h.role == .witchCat ? 1.85 : 2.35
                let hW = CGFloat(spriteImg?.width ?? 20) * hScale * szMul
                let hH = CGFloat(spriteImg?.height ?? 20) * hScale * szMul
                sl.isHidden = false
                sl.contents = shadowImg
                sl.bounds = CGRect(x: 0, y: 0, width: h.role == .witchCat ? 22 * szMul : 34 * szMul, height: h.role == .witchCat ? 7 * szMul : 10 * szMul)
                sl.position = CGPoint(x: h.x, y: h.y)
                sl.opacity = 0.45

                l.isHidden = false
                l.contents = spriteImg
                l.anchorPoint = CGPoint(x: 0.5, y: 0.0)
                l.bounds = CGRect(x: 0, y: 0, width: hW, height: hH)
                l.position = CGPoint(x: h.x, y: h.y)
                l.transform = CATransform3DMakeScale(h.facingRight ? 1.0 : -1.0, 1.0, 1.0)
            } else {
                sl.isHidden = true
                l.isHidden = true
            }
        }

        // 6. Sky Crafts (Dragons, Airships) + Dragon Fire Clusters + Bounded Shooting Stars & Rune Circles
        let skies = engine.skyCrafts
        ensurePixelPool(&skyLayers, count: skies.count, root: root, zPos: 16)
        for i in 0..<skyLayers.count {
            let l = skyLayers[i]
            if i < skies.count {
                let s = skies[i]
                l.isHidden = false
                switch s.kind {
                case .dragon:
                    let dImg = RealmEngine.dragonSprite(frameIdx: Int(s.animPhase), theme: theme)
                    l.contents = dImg
                    let dw = CGFloat(dImg?.width ?? 44) * 2.55 * szMul
                    let dh = CGFloat(dImg?.height ?? 18) * 2.55 * szMul
                    l.bounds = CGRect(x: 0, y: 0, width: dw, height: dh)
                    l.position = CGPoint(x: s.x, y: s.y)
                    l.transform = CATransform3DMakeScale(s.vx >= 0 ? 1.0 : -1.0, 1.0, 1.0)
                case .airship:
                    let aImg = RealmEngine.airshipSprite(frameIdx: Int(s.animPhase))
                    l.contents = aImg
                    let aw = CGFloat(aImg?.width ?? 44) * 2.60 * szMul
                    let ah = CGFloat(aImg?.height ?? 19) * 2.60 * szMul
                    l.bounds = CGRect(x: 0, y: 0, width: aw, height: ah)
                    l.position = CGPoint(x: s.x, y: s.y)
                    l.transform = CATransform3DMakeScale(s.vx >= 0 ? 1.0 : -1.0, 1.0, 1.0)
                }
            } else {
                l.isHidden = true
            }
        }

        // Fire Breath Clusters
        let clusters = engine.fireClusters
        ensurePixelPool(&fireClusterLayers, count: clusters.count, root: root, zPos: 17)
        for i in 0..<fireClusterLayers.count {
            let l = fireClusterLayers[i]
            if i < clusters.count && clusters[i].isActive {
                let fc = clusters[i]
                let prog = 1.0 - (fc.life / max(0.01, fc.maxLife))
                let fImg = RealmEngine.fireClusterSprite(frameIdx: Int(fc.phase), theme: theme)
                let sc = CGFloat(1.8 + prog * 1.4) * szMul
                l.isHidden = false
                l.contents = fImg
                l.bounds = CGRect(x: 0, y: 0, width: CGFloat(fImg?.width ?? 8) * sc, height: CGFloat(fImg?.height ?? 5) * sc)
                l.position = CGPoint(x: fc.x, y: fc.y)
                l.opacity = Float(max(0, 1.0 - prog))
            } else {
                l.isHidden = true
            }
        }

        // Shooting Stars (Bounded Pool)
        let stars = engine.shootingStars
        ensurePixelPool(&shootingStarLayers, count: stars.count, root: root, zPos: 18)
        let starImg = RealmEngine.shootingStarSpriteImg(theme: theme)
        for i in 0..<shootingStarLayers.count {
            let l = shootingStarLayers[i]
            if i < stars.count && stars[i].isActive {
                let st = stars[i]
                let prog = 1.0 - (st.life / max(0.01, st.maxLife))
                l.isHidden = false
                l.contents = starImg
                l.bounds = CGRect(x: 0, y: 0, width: CGFloat(starImg?.width ?? 21) * 2.6, height: CGFloat(starImg?.height ?? 3) * 2.6)
                l.position = CGPoint(x: st.x, y: st.y)
                l.transform = CATransform3DMakeRotation(st.angle, 0, 0, 1)
                l.opacity = Float(prog > 0.7 ? max(0, (1.0 - prog) / 0.3) : 1.0)
            } else {
                l.isHidden = true
            }
        }

        // Rune Circles (Bounded Pool)
        let runes = engine.runeCircles
        ensurePixelPool(&runeCircleLayers, count: runes.count, root: root, zPos: 18)
        let runeImg = RealmEngine.runeCircleSprite(theme: theme)
        for i in 0..<runeCircleLayers.count {
            let l = runeCircleLayers[i]
            if i < runes.count && runes[i].isActive {
                let rc = runes[i]
                let prog = 1.0 - (rc.life / max(0.01, rc.maxLife))
                let sc = CGFloat(0.65 + prog * 0.75)
                l.isHidden = false
                l.contents = runeImg
                l.bounds = CGRect(x: 0, y: 0, width: 56, height: 56)
                l.position = CGPoint(x: rc.x, y: rc.y)
                var t = CATransform3DMakeRotation(CGFloat(prog * 2.4), 0, 0, 1)
                t = CATransform3DScale(t, sc, sc, 1)
                l.transform = t
                l.opacity = Float(max(0, 1.0 - prog))
            } else {
                l.isHidden = true
            }
        }

        // 7. Pixel FX & Bitmap Popups
        let fxs = engine.fxList
        ensurePixelPool(&fxLayers, count: fxs.count, root: root, zPos: 19)
        for i in 0..<fxLayers.count {
            let l = fxLayers[i]
            if i < fxs.count {
                let fx = fxs[i]
                let prog = max(0, min(1, fx.age / fx.duration))
                l.isHidden = false
                l.contents = RealmEngine.fxSprite(kind: fx.kind, theme: theme)
                l.position = CGPoint(x: fx.x, y: fx.y)
                switch fx.kind {
                case .slash:
                    l.bounds = CGRect(x: 0, y: 0, width: 26, height: 24)
                    l.transform = CATransform3DMakeScale(fx.facingRight ? 1 : -1, 1, 1)
                    l.opacity = Float(1.0 - prog)
                case .magicBolt:
                    l.bounds = CGRect(x: 0, y: 0, width: 18, height: 12)
                    l.transform = CATransform3DMakeScale(fx.facingRight ? 1 : -1, 1, 1)
                    l.opacity = Float(1.0 - prog * 0.4)
                case .sparkle:
                    let sc = CGFloat(1.0 + prog * 0.8)
                    l.bounds = CGRect(x: 0, y: 0, width: 26, height: 26)
                    l.transform = CATransform3DMakeScale(sc, sc, 1)
                    l.opacity = Float(1.0 - prog)
                }
            } else {
                l.isHidden = true
            }
        }

        let pops = engine.popups
        ensurePixelPool(&popupLayers, count: pops.count, root: root, zPos: 22)
        for i in 0..<popupLayers.count {
            let l = popupLayers[i]
            if engine.config.enableRpgPopups && i < pops.count, let cg = RealmEngine.popupSprite(glyph: pops[i].glyph) {
                let p = pops[i]
                let prog = max(0, min(1, p.age / p.duration))
                l.isHidden = false
                l.contents = cg
                l.bounds = CGRect(x: 0, y: 0, width: CGFloat(cg.width) * 2.2, height: CGFloat(cg.height) * 2.2)
                l.position = CGPoint(x: p.x, y: p.y)
                l.opacity = prog > 0.65 ? Float(max(0, 1.0 - (prog - 0.65) / 0.35)) : 1.0
            } else {
                l.isHidden = true
            }
        }

        CATransaction.commit()
    }
}

// MARK: - Minimalist Menu Bar Pixel Crown Icon (18x18pt Template)
func makeMenuBarRealmIcon() -> NSImage {
    let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setStrokeColor(NSColor.black.cgColor)
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.setLineWidth(1.5)
        ctx.setLineJoin(.miter)

        // Stepped crisp royal crown silhouette
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 2.5, y: 4.5))
        path.addLine(to: CGPoint(x: 2.5, y: 12.5))
        path.addLine(to: CGPoint(x: 5.8, y: 9.0))
        path.addLine(to: CGPoint(x: 9.0, y: 14.0))
        path.addLine(to: CGPoint(x: 12.2, y: 9.0))
        path.addLine(to: CGPoint(x: 15.5, y: 12.5))
        path.addLine(to: CGPoint(x: 15.5, y: 4.5))
        path.closeSubpath()
        ctx.addPath(path)
        ctx.strokePath()

        ctx.fill(CGRect(x: 3.0, y: 2.4, width: 12.0, height: 1.5))
        return true
    }
    img.isTemplate = true
    return img
}

// MARK: - Flipped Helper View
final class FlippedView: NSView {
    override var isFlipped: Bool { return true }
}

// MARK: - Realm Control Panel ("Sổ Tay Vương Quốc", 424 x 548pt, Bilingual VI/EN)
final class RealmControlController: NSWindowController {
    private var config: RealmConfig
    private var onConfigChanged: (RealmConfig, Bool) -> Void
    private var onDropChest: () -> Void
    private var onCallDragon: () -> Void
    private var getActiveCount: () -> (heroes: Int, monsters: Int, chests: Int)

    private var titleLabel: NSTextField!
    private var langSegment: NSSegmentedControl!
    private var enabledCheck: NSButton!

    private var scaleHeader: NSTextField!
    private var scaleLabel: NSTextField!
    private var scaleSegment: NSSegmentedControl!
    private var magicLabel: NSTextField!
    private var magicPopup: NSPopUpButton!

    private var displayHeader: NSTextField!
    private var layerLabel: NSTextField!
    private var layerPopup: NSPopUpButton!
    private var areaLabel: NSTextField!
    private var areaPopup: NSPopUpButton!
    private var clickLabel: NSTextField!
    private var clickPopup: NSPopUpButton!
    private var sizeLabel: NSTextField!
    private var sizeSegment: NSSegmentedControl!

    private var modulesHeader: NSTextField!
    private var heroesCheck: NSButton!
    private var monstersCheck: NSButton!
    private var propsCheck: NSButton!
    private var skyCheck: NSButton!
    private var popupsCheck: NSButton!
    private var mouseCheck: NSButton!

    private var chestBtn: NSButton!
    private var dragonBtn: NSButton!
    private var resetBtn: NSButton!
    private var footerLabel: NSTextField!

    init(config: RealmConfig,
         onConfigChanged: @escaping (RealmConfig, Bool) -> Void,
         onDropChest: @escaping () -> Void,
         onCallDragon: @escaping () -> Void,
         getActiveCount: @escaping () -> (heroes: Int, monsters: Int, chests: Int)) {
        self.config = config
        self.onConfigChanged = onConfigChanged
        self.onDropChest = onDropChest
        self.onCallDragon = onCallDragon
        self.getActiveCount = getActiveCount

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 428, height: 576),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacRealm"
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
        titleLabel = makeLabel("MacRealm", size: 15, bold: true)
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

        // Section 1: Realm Scale & Magic Palette
        scaleHeader = makeLabel("", size: 12.5, bold: true)
        scaleHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(scaleHeader)
        y += 23

        let col1W: CGFloat = 132
        let col2X: CGFloat = 152
        let col2W: CGFloat = 260

        scaleLabel = makeLabel("", size: 12)
        scaleLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(scaleLabel)
        scaleSegment = NSSegmentedControl(labels: ["", "", ""], trackingMode: .selectOne, target: self, action: #selector(controlChanged))
        scaleSegment.frame = NSRect(x: col2X, y: y, width: col2W, height: 24)
        root.addSubview(scaleSegment)
        y += 29

        magicLabel = makeLabel("", size: 12)
        magicLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(magicLabel)
        magicPopup = NSPopUpButton(frame: NSRect(x: col2X, y: y, width: col2W, height: 24))
        magicPopup.target = self; magicPopup.action = #selector(controlChanged)
        root.addSubview(magicPopup)
        y += 31

        let div2 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div2.boxType = .separator
        root.addSubview(div2)
        y += 9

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
        y += 28

        sizeLabel = makeLabel("", size: 12)
        sizeLabel.frame = NSRect(x: pad, y: y + 3, width: col1W, height: 18)
        root.addSubview(sizeLabel)
        sizeSegment = NSSegmentedControl(labels: ["", ""], trackingMode: .selectOne, target: self, action: #selector(controlChanged))
        sizeSegment.frame = NSRect(x: col2X, y: y, width: col2W, height: 24)
        root.addSubview(sizeSegment)
        y += 30

        let div3 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div3.boxType = .separator
        root.addSubview(div3)
        y += 9

        // Section 3: Realm Modules (6 checkboxes)
        modulesHeader = makeLabel("", size: 12.5, bold: true)
        modulesHeader.frame = NSRect(x: pad, y: y, width: fullW, height: 18)
        root.addSubview(modulesHeader)
        y += 21

        let checkH: CGFloat = 18
        let stepY: CGFloat = 21

        heroesCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        heroesCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(heroesCheck); y += stepY

        monstersCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        monstersCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(monstersCheck); y += stepY

        propsCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        propsCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(propsCheck); y += stepY

        skyCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        skyCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(skyCheck); y += stepY

        popupsCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        popupsCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(popupsCheck); y += stepY

        mouseCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(controlChanged))
        mouseCheck.frame = NSRect(x: pad, y: y, width: fullW, height: checkH)
        root.addSubview(mouseCheck); y += 25

        let div4 = NSBox(frame: NSRect(x: pad, y: y, width: fullW, height: 1))
        div4.boxType = .separator
        root.addSubview(div4)
        y += 10

        // Footer buttons
        chestBtn = NSButton(title: "", target: self, action: #selector(chestTapped))
        chestBtn.bezelStyle = .rounded
        chestBtn.frame = NSRect(x: pad, y: y, width: 152, height: 26)
        root.addSubview(chestBtn)

        dragonBtn = NSButton(title: "", target: self, action: #selector(dragonTapped))
        dragonBtn.bezelStyle = .rounded
        dragonBtn.frame = NSRect(x: pad + 158, y: y, width: 142, height: 26)
        root.addSubview(dragonBtn)

        resetBtn = NSButton(title: "", target: self, action: #selector(resetTapped))
        resetBtn.bezelStyle = .rounded
        resetBtn.frame = NSRect(x: pad + 306, y: y, width: 90, height: 26)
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
            "Tổ đội: \(st.heroes) • Quái: \(st.monsters) • Rương: \(st.chests) • Tự động lưu",
            "Party: \(st.heroes) • Monsters: \(st.monsters) • Chests: \(st.chests) • Auto-saved"
        )
    }

    func refreshUI() {
        let l = L10n(lang: config.language)
        window?.title = l.t("MacRealm — Sổ Tay Vương Quốc Pixel", "MacRealm — Pixel Fantasy Realm")
        titleLabel.stringValue = l.t("MacRealm — Vương Quốc Pixel", "MacRealm — Pixel Realm")
        langSegment.selectedSegment = (config.language == .vi) ? 0 : 1
        enabledCheck.title = l.t("Bật Vương Quốc ngoài màn hình", "Enable Desktop Pixel Realm")
        enabledCheck.state = config.enabled ? .on : .off

        scaleHeader.stringValue = l.t("Quy Mô & Tông Màu", "Scale & Magic Tone")
        scaleLabel.stringValue = l.t("Quy mô vương quốc:", "Realm scale:")
        scaleSegment.setLabel(l.t("Yên bình", "Peaceful"), forSegment: 0)
        scaleSegment.setLabel(l.t("Nhộn nhịp", "Lively"), forSegment: 1)
        scaleSegment.setLabel(l.t("Phiêu lưu", "Adventure"), forSegment: 2)
        switch config.realmScale {
        case .peaceful: scaleSegment.selectedSegment = 0
        case .lively: scaleSegment.selectedSegment = 1
        case .adventure: scaleSegment.selectedSegment = 2
        }

        magicLabel.stringValue = l.t("Tông phép thuật:", "Magic tone:")
        magicPopup.removeAllItems()
        magicPopup.addItems(withTitles: [
            l.t("Đêm Lửa Trại", "Campfire Night"),
            l.t("Huyền Bí Arcane", "Arcane Mystery"),
            l.t("Hoàng Hôn Cổ Tích", "Fairy Dusk")
        ])
        switch config.magicTheme {
        case .campfireNight: magicPopup.selectItem(at: 0)
        case .arcaneMystery: magicPopup.selectItem(at: 1)
        case .fairyDusk: magicPopup.selectItem(at: 2)
        }

        displayHeader.stringValue = l.t("Hiển Thị & Tương Tác", "Display & Interaction")
        layerLabel.stringValue = l.t("Lớp hiển thị:", "Window Layer:")
        layerPopup.removeAllItems()
        layerPopup.addItems(withTitles: [
            l.t("Nằm sát nền Desktop", "Desktop level (behind apps)"),
            l.t("Nổi trên cửa sổ (Floating)", "Float above windows")
        ])
        layerPopup.selectItem(at: config.windowLayerMode == .desktop ? 0 : 1)

        areaLabel.stringValue = l.t("Vùng hoạt động:", "Realm Area:")
        areaPopup.removeAllItems()
        areaPopup.addItems(withTitles: [
            l.t("Toàn màn hình (trên Dock)", "Full screen (above Dock)"),
            l.t("Dải sát Dock (240px)", "Dock strip (240px)")
        ])
        areaPopup.selectItem(at: config.areaMode == .fullScreen ? 0 : 1)

        clickLabel.stringValue = l.t("Khi click Desktop:", "Desktop Click:")
        clickPopup.removeAllItems()
        clickPopup.addItems(withTitles: [
            l.t("Thả Kho Báu / Phép Bầu Trời", "Drop Chest / Sky Runes"),
            l.t("Triệu Hồi Slime / Gọi Rồng", "Summon Slime / Call Dragon"),
            l.t("Chỉ quan sát (Tắt)", "Observe only (Off)")
        ])
        switch config.clickAction {
        case .dungeonMaster: clickPopup.selectItem(at: 0)
        case .summon: clickPopup.selectItem(at: 1)
        case .none: clickPopup.selectItem(at: 2)
        }

        sizeLabel.stringValue = l.t("Cỡ nhân vật:", "Character size:")
        sizeSegment.setLabel(l.t("Vừa", "Medium"), forSegment: 0)
        sizeSegment.setLabel(l.t("Lớn", "Large"), forSegment: 1)
        sizeSegment.selectedSegment = (config.characterSize == .large) ? 1 : 0

        modulesHeader.stringValue = l.t("Các Mô-đun Vương Quốc", "Realm Modules")
        heroesCheck.title = l.t("Tổ đội Anh hùng & Mèo Phù Thủy", "Hero Party & Witch's Black Cat")
        heroesCheck.state = config.enableHeroes ? .on : .off

        monstersCheck.title = l.t("Slime, Nấm tinh nghịch & Đọ chiêu vui", "Cute Slimes, Mushrooms & Playful Clashes")
        monstersCheck.state = config.enableMonsters ? .on : .off

        propsCheck.title = l.t("Đống lửa trại & Rương kho báu định kỳ", "Campfire & Periodic Treasure Chests")
        propsCheck.state = config.enableWorldProps ? .on : .off

        skyCheck.title = l.t("Rồng Pixel & Tàu bay Giả kim bầu trời", "Pixel Dragon & Alchemical Airship")
        skyCheck.state = config.enableSkyFantasy ? .on : .off

        popupsCheck.title = l.t("Biểu cảm & Chữ RPG mini (!, ♥, +XP)", "RPG Pixel Popups & Bubbles (!, ♥, +XP)")
        popupsCheck.state = config.enableRpgPopups ? .on : .off

        mouseCheck.title = l.t("Tương tác nhẹ khi rê chuột qua nhân vật", "Light character reaction on mouse hover")
        mouseCheck.state = config.enableMouseReaction ? .on : .off

        chestBtn.title = l.t("Thả Rương Kho Báu", "Drop Treasure Chest")
        dragonBtn.title = l.t("Gọi Rồng Bay Qua", "Call Sky Dragon")
        resetBtn.title = l.t("Mặc định", "Defaults")

        updateStats()
    }

    func updateExternalConfig(_ newCfg: RealmConfig) {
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
        switch scaleSegment.selectedSegment {
        case 0: config.realmScale = .peaceful
        case 2: config.realmScale = .adventure
        default: config.realmScale = .lively
        }
        switch magicPopup.indexOfSelectedItem {
        case 1: config.magicTheme = .arcaneMystery
        case 2: config.magicTheme = .fairyDusk
        default: config.magicTheme = .campfireNight
        }

        config.windowLayerMode = (layerPopup.indexOfSelectedItem == 1) ? .floating : .desktop
        config.areaMode = (areaPopup.indexOfSelectedItem == 1) ? .dockStrip : .fullScreen
        switch clickPopup.indexOfSelectedItem {
        case 1: config.clickAction = .summon
        case 2: config.clickAction = .none
        default: config.clickAction = .dungeonMaster
        }
        config.characterSize = (sizeSegment.selectedSegment == 1) ? .large : .medium

        config.enableHeroes = (heroesCheck.state == .on)
        config.enableMonsters = (monstersCheck.state == .on)
        config.enableWorldProps = (propsCheck.state == .on)
        config.enableSkyFantasy = (skyCheck.state == .on)
        config.enableRpgPopups = (popupsCheck.state == .on)
        config.enableMouseReaction = (mouseCheck.state == .on)

        config.save()
        let windowNeedsRebuild = (oldLayer != config.windowLayerMode) || (oldArea != config.areaMode)
        onConfigChanged(config, windowNeedsRebuild)
        updateStats()
    }

    @objc private func chestTapped() { onDropChest() }
    @objc private func dragonTapped() { onCallDragon() }

    @objc private func resetTapped() {
        let lang = config.language
        var def = RealmConfig.defaultConfig()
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
    private var realmWindow: NSWindow!
    private var realmView: RealmView!
    private var engine: RealmEngine!
    private var config: RealmConfig = RealmConfig.load()
    private var controlPanel: RealmControlController?

    private var timer: Timer?
    private var currentInterval: TimeInterval = 1.0 / 18.0
    private var lastTickTime: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()
    private var isScreenAsleep: Bool = false
    private var statsTick: Int = 0
    private var clickMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let screenRect = computeWindowFrame()
        engine = RealmEngine(bounds: NSRect(origin: .zero, size: screenRect.size), config: config)
        buildRealmWindow(rect: screenRect)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = makeMenuBarRealmIcon()
            btn.imagePosition = .imageOnly
            btn.toolTip = "MacRealm"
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

    private func buildRealmWindow(rect: NSRect) {
        if realmWindow != nil {
            realmWindow.orderOut(nil)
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

        realmView = RealmView(frame: NSRect(origin: .zero, size: rect.size), engine: engine)
        realmView.autoresizingMask = [.width, .height]
        win.contentView = realmView
        if config.enabled {
            win.orderFront(nil)
        }
        realmWindow = win
        realmView.syncPixelLayers()
    }

    private func desiredFPS() -> Double {
        if !config.enabled || isScreenAsleep { return 0 }
        let hasActiveFX = !engine.fxList.isEmpty
            || !engine.coins.isEmpty
            || engine.shootingStars.contains(where: { $0.isActive })
            || engine.runeCircles.contains(where: { $0.isActive })
            || engine.fireClusters.contains(where: { $0.isActive })
            || engine.chests.contains(where: { $0.state > 0 || $0.y > $0.targetY })
        if hasActiveFX {
            return 26.0
        }
        if config.realmScale == .peaceful && engine.skyCrafts.isEmpty {
            return 12.0
        }
        return 18.0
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
        if let f = realmWindow?.frame, f.contains(screenPt) {
            localPt = NSPoint(x: screenPt.x - f.origin.x, y: screenPt.y - f.origin.y)
        } else {
            localPt = nil
        }

        engine.step(dt: dt, mouseLocal: localPt)
        realmView.syncPixelLayers()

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
            guard let win = self.realmWindow, let view = self.realmView, win.frame.contains(screenPt) else { return }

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
        engine.repositionLayout()
        realmWindow.setFrame(newRect, display: true)
        realmView.syncPixelLayers()
    }

    private func rebuildMenu() {
        let l = L10n(lang: config.language)
        let menu = NSMenu()

        let openItem = NSMenuItem(title: l.t("Mở Sổ Tay Vương Quốc...", "Open Realm Handbook..."), action: #selector(menuOpenPanel), keyEquivalent: ",")
        openItem.target = self
        menu.addItem(openItem)

        let chestItem = NSMenuItem(title: l.t("Thả Rương Kho Báu", "Drop Treasure Chest"), action: #selector(menuDropChest), keyEquivalent: "t")
        chestItem.target = self
        menu.addItem(chestItem)

        let dragonItem = NSMenuItem(title: l.t("Gọi Rồng Bay Qua", "Call Sky Dragon"), action: #selector(menuCallDragon), keyEquivalent: "d")
        dragonItem.target = self
        menu.addItem(dragonItem)

        menu.addItem(NSMenuItem.separator())

        let toggleTitle = config.enabled
            ? l.t("Tạm ẩn Vương Quốc", "Pause Pixel Realm")
            : l.t("Hiện lại Vương Quốc", "Resume Pixel Realm")
        let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(menuToggleEnabled), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let quitItem = NSMenuItem(title: l.t("Thoát MacRealm", "Quit MacRealm"), action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func menuOpenPanel() {
        if controlPanel == nil {
            controlPanel = RealmControlController(
                config: config,
                onConfigChanged: { [weak self] updated, rebuildWin in
                    self?.applyUpdatedConfig(updated, rebuildWindow: rebuildWin)
                },
                onDropChest: { [weak self] in
                    self?.menuDropChest()
                },
                onCallDragon: { [weak self] in
                    self?.menuCallDragon()
                },
                getActiveCount: { [weak self] in
                    guard let self = self else { return (0, 0, 0) }
                    return (
                        self.engine.heroes.filter { $0.role != .witchCat }.count,
                        self.engine.monsters.count,
                        self.engine.chests.count
                    )
                }
            )
        }
        controlPanel?.updateExternalConfig(config)
        controlPanel?.showWindow(nil)
        controlPanel?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func menuDropChest() {
        engine.spawnTreasureChest()
        resetLoop(fps: desiredFPS())
    }

    @objc private func menuCallDragon() {
        engine.spawnSkyCraft(forceKind: .dragon)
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

    private func applyUpdatedConfig(_ newCfg: RealmConfig, rebuildWindow: Bool) {
        self.config = newCfg
        engine.config = newCfg
        engine.syncMonsterPopulation()

        if rebuildWindow {
            let newRect = computeWindowFrame()
            engine.bounds = NSRect(origin: .zero, size: newRect.size)
            engine.repositionLayout()
            buildRealmWindow(rect: newRect)
        } else {
            if newCfg.enabled {
                realmWindow.orderFront(nil)
            } else {
                realmWindow.orderOut(nil)
            }
            realmView.syncPixelLayers()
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
