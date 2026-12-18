import Cocoa
import ImageIO

// MARK: - Language & Localization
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
enum SwitchMode: String, Codable {
    case fixed
    case timeOfDay
    case interval
}

enum IntervalOrder: String, Codable {
    case sequential
    case random
}

struct SceneScheduleRule: Codable, Equatable {
    var enabled: Bool
    var startHour: Int // 0...23
}

struct WorldConfig: Codable {
    var language: AppLanguage
    var switchMode: SwitchMode
    var activeSceneId: String?
    var originalWallpaperPath: String?
    var autoChangeWallpaper: Bool
    var syncAllSpacesBackdrop: Bool
    var autoActivateOnLaunch: Bool
    var timeSchedules: [String: SceneScheduleRule]
    var intervalMinutes: Int
    var intervalOrder: IntervalOrder

    static var appSupportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("MacWorld", isDirectory: true)
    }

    static var configURL: URL {
        return appSupportDir.appendingPathComponent("config.json")
    }

    static func defaultSchedules() -> [String: SceneScheduleRule] {
        return [
            "MacFish": SceneScheduleRule(enabled: true, startHour: 6),
            "MacForest": SceneScheduleRule(enabled: true, startHour: 18),
            "MacSpace": SceneScheduleRule(enabled: true, startHour: 22)
        ]
    }

    static func defaultConfig() -> WorldConfig {
        return WorldConfig(
            language: .vi,
            switchMode: .fixed,
            activeSceneId: nil,
            originalWallpaperPath: nil,
            autoChangeWallpaper: true,
            syncAllSpacesBackdrop: true,
            autoActivateOnLaunch: true,
            timeSchedules: defaultSchedules(),
            intervalMinutes: 60,
            intervalOrder: .sequential
        )
    }

    init(language: AppLanguage,
         switchMode: SwitchMode,
         activeSceneId: String?,
         originalWallpaperPath: String?,
         autoChangeWallpaper: Bool,
         syncAllSpacesBackdrop: Bool = true,
         autoActivateOnLaunch: Bool,
         timeSchedules: [String: SceneScheduleRule],
         intervalMinutes: Int,
         intervalOrder: IntervalOrder) {
        self.language = language
        self.switchMode = switchMode
        self.activeSceneId = activeSceneId
        self.originalWallpaperPath = originalWallpaperPath
        self.autoChangeWallpaper = autoChangeWallpaper
        self.syncAllSpacesBackdrop = syncAllSpacesBackdrop
        self.autoActivateOnLaunch = autoActivateOnLaunch
        self.timeSchedules = timeSchedules
        self.intervalMinutes = intervalMinutes
        self.intervalOrder = intervalOrder
    }

    init(from decoder: Decoder) throws {
        let def = WorldConfig.defaultConfig()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? def.language
        self.switchMode = try c.decodeIfPresent(SwitchMode.self, forKey: .switchMode) ?? def.switchMode
        self.activeSceneId = try c.decodeIfPresent(String.self, forKey: .activeSceneId)
        self.originalWallpaperPath = try c.decodeIfPresent(String.self, forKey: .originalWallpaperPath)
        self.autoChangeWallpaper = try c.decodeIfPresent(Bool.self, forKey: .autoChangeWallpaper) ?? def.autoChangeWallpaper
        self.syncAllSpacesBackdrop = try c.decodeIfPresent(Bool.self, forKey: .syncAllSpacesBackdrop) ?? def.syncAllSpacesBackdrop
        self.autoActivateOnLaunch = try c.decodeIfPresent(Bool.self, forKey: .autoActivateOnLaunch) ?? def.autoActivateOnLaunch
        self.timeSchedules = try c.decodeIfPresent([String: SceneScheduleRule].self, forKey: .timeSchedules) ?? def.timeSchedules
        let rawInterval = try c.decodeIfPresent(Int.self, forKey: .intervalMinutes) ?? def.intervalMinutes
        self.intervalMinutes = [15, 30, 60, 120, 240].contains(rawInterval) ? rawInterval : 60
        self.intervalOrder = try c.decodeIfPresent(IntervalOrder.self, forKey: .intervalOrder) ?? def.intervalOrder
    }

    static func load() -> WorldConfig {
        let url = configURL
        if let data = try? Data(contentsOf: url),
           let cfg = try? JSONDecoder().decode(WorldConfig.self, from: data) {
            return cfg
        }
        let def = defaultConfig()
        def.save()
        return def
    }

    func save() {
        try? FileManager.default.createDirectory(at: WorldConfig.appSupportDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(self) {
            try? data.write(to: WorldConfig.configURL, options: .atomic)
        }
    }
}

// MARK: - Scene Discovery & System Synchronization
struct SceneInfo: Equatable {
    let id: String
    let folderURL: URL
    let appURL: URL
    let bundleIdentifier: String?
    let executableName: String
    let wallpaperURL: URL?
    let nameVI: String
    let nameEN: String

    func displayName(for lang: AppLanguage) -> String {
        return lang == .vi ? nameVI : nameEN
    }
}

// MARK: - Instant All-Spaces Wallpaper Backdrop (Layer 2)
// Placed at kCGDesktopWindowLevel (below Desktop icons kCGDesktopIconWindowLevel and below all 8 scene effect apps).
final class WallpaperBackdropController {
    private var windows: [NSWindow] = []
    private var currentImageURL: URL?
    private var currentCGImage: CGImage?

    func showWallpaper(from url: URL, animated: Bool = true) {
        let std = url.standardizedFileURL
        if currentImageURL?.standardizedFileURL == std, !windows.isEmpty {
            updateWindowFramesIfNeeded()
            for win in windows where !win.isVisible {
                win.orderFrontRegardless()
            }
            return
        }

        let maxPixel = computeTargetMaxPixelSize()
        guard let cg = loadScaledCGImage(url: url, maxPixelSize: maxPixel) else { return }
        self.currentImageURL = std
        self.currentCGImage = cg

        let screens = NSScreen.screens
        rebuildWindowsForScreens(screens)

        for win in windows {
            guard let layer = win.contentView?.layer else { continue }
            if animated && layer.contents != nil {
                let fade = CATransition()
                fade.type = .fade
                fade.duration = 0.25
                layer.add(fade, forKey: "wallpaperFade")
            }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer.contents = cg
            layer.contentsGravity = .resizeAspectFill
            CATransaction.commit()
            win.orderFrontRegardless()
        }
    }

    func updateWindowFramesIfNeeded() {
        let screens = NSScreen.screens
        if windows.count != screens.count {
            if let url = currentImageURL {
                currentImageURL = nil
                showWallpaper(from: url, animated: false)
            }
            return
        }
        for (idx, screen) in screens.enumerated() where idx < windows.count {
            if windows[idx].frame != screen.frame {
                windows[idx].setFrame(screen.frame, display: true)
            }
        }
    }

    func hideAndRelease() {
        for win in windows {
            win.contentView?.layer?.removeAllAnimations()
            win.contentView?.layer?.contents = nil
            win.orderOut(nil)
        }
        windows.removeAll()
        currentCGImage = nil
        currentImageURL = nil
    }

    private func rebuildWindowsForScreens(_ screens: [NSScreen]) {
        if windows.count == screens.count {
            for (idx, s) in screens.enumerated() {
                if windows[idx].frame != s.frame {
                    windows[idx].setFrame(s.frame, display: true)
                }
            }
            return
        }
        for w in windows {
            w.contentView?.layer?.contents = nil
            w.orderOut(nil)
        }
        windows.removeAll()

        let desktopLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        for screen in screens {
            let win = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            win.isOpaque = true
            win.backgroundColor = .black
            win.hasShadow = false
            win.ignoresMouseEvents = true
            win.isReleasedWhenClosed = false
            win.level = desktopLevel
            win.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]

            let view = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
            view.wantsLayer = true
            view.layer?.masksToBounds = true
            view.layer?.contentsGravity = .resizeAspectFill
            win.contentView = view
            windows.append(win)
        }
    }

    private func computeTargetMaxPixelSize() -> Int {
        var maxPx = 2560
        for s in NSScreen.screens {
            let scale = max(1.0, s.backingScaleFactor)
            let w = Int(ceil(s.frame.width * scale))
            let h = Int(ceil(s.frame.height * scale))
            maxPx = max(maxPx, max(w, h))
        }
        return min(maxPx, 4096)
    }

    private func loadScaledCGImage(url: URL, maxPixelSize: Int) -> CGImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        return CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
    }
}

final class SceneManager {
    let rootFolderURL: URL
    var config: WorldConfig
    var scenes: [SceneInfo] = []
    var nextIntervalSwitchDate: Date?
    private var thumbnailCache: [String: NSImage] = [:]

    let backdropController = WallpaperBackdropController()
    private(set) var currentStagedWallpaperURL: URL?
    private var previousStagedWallpaperURL: URL?
    private var wallpaperSeq: Int = 0
    private var wallpaperApplyGeneration: Int = 0
    private(set) var wallpaperLogs: [String] = []

    var onStateChanged: (() -> Void)?

    private static var activeWallpaperDir: URL {
        return WorldConfig.appSupportDir.appendingPathComponent("ActiveWallpaper", isDirectory: true)
    }

    private static let knownDisplayNames: [String: (vi: String, en: String, order: Int)] = [
        "MacFish": ("Đại Dương", "Ocean", 0),
        "MacForest": ("Rừng Đêm", "Night Forest", 1),
        "MacSpace": ("Vũ Trụ", "Deep Space", 2)
    ]

    init(rootFolderURL: URL = Bundle.main.bundleURL.deletingLastPathComponent(),
         config: WorldConfig = WorldConfig.load()) {
        self.rootFolderURL = rootFolderURL
        self.config = config
        rescanScenes(notify: false)
    }

    func rescanScenes(notify: Bool = true) {
        let fm = FileManager.default
        let skippedNames: Set<String> = ["MacWorldSource", "MacWorld.app"]
        var found: [SceneInfo] = []

        if let items = try? fm.contentsOfDirectory(
            at: rootFolderURL,
            includingPropertiesForKeys: [.isDirectoryKey, .isHiddenKey],
            options: [.skipsHiddenFiles]
        ) {
            for folderURL in items {
                let name = folderURL.lastPathComponent
                if name.hasPrefix(".") || skippedNames.contains(name) { continue }
                if folderURL.pathExtension.lowercased() == "app" { continue }

                var isDir: ObjCBool = false
                guard fm.fileExists(atPath: folderURL.path, isDirectory: &isDir), isDir.boolValue else { continue }

                guard let appURL = findAppBundle(in: folderURL) else { continue }
                let (bundleID, execName) = readBundleMetadata(at: appURL)
                let wallpaperURL = findWallpaper(in: folderURL)

                let mapped = SceneManager.knownDisplayNames[name]
                let info = SceneInfo(
                    id: name,
                    folderURL: folderURL,
                    appURL: appURL,
                    bundleIdentifier: bundleID,
                    executableName: execName,
                    wallpaperURL: wallpaperURL,
                    nameVI: mapped?.vi ?? name,
                    nameEN: mapped?.en ?? name
                )
                found.append(info)
            }
        }

        found.sort { a, b in
            let oa = SceneManager.knownDisplayNames[a.id]?.order ?? 999
            let ob = SceneManager.knownDisplayNames[b.id]?.order ?? 999
            if oa != ob { return oa < ob }
            return a.id.localizedCaseInsensitiveCompare(b.id) == .orderedAscending
        }

        self.scenes = found

        // Prune thumbnails for removed scenes
        let validIds = Set(found.map { $0.id })
        thumbnailCache = thumbnailCache.filter { validIds.contains($0.key) }

        // Ensure every discovered scene has an entry in timeSchedules (preserving existing rules)
        var scheduleUpdated = false
        for s in found where config.timeSchedules[s.id] == nil {
            if let defRule = WorldConfig.defaultSchedules()[s.id] {
                config.timeSchedules[s.id] = defRule
            } else {
                config.timeSchedules[s.id] = SceneScheduleRule(enabled: false, startHour: 12)
            }
            scheduleUpdated = true
        }
        if scheduleUpdated {
            config.save()
        }

        if notify {
            onStateChanged?()
        }
    }

    private func findAppBundle(in folderURL: URL) -> URL? {
        guard let children = try? FileManager.default.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else { return nil }

        let candidates = children.filter { url in
            url.pathExtension.lowercased() == "app" && url.lastPathComponent != "MacWorld.app"
        }
        if let preferred = candidates.first(where: { $0.deletingPathExtension().lastPathComponent == folderURL.lastPathComponent }) {
            return preferred
        }
        return candidates.sorted { $0.lastPathComponent < $1.lastPathComponent }.first
    }

    private func readBundleMetadata(at appURL: URL) -> (bundleID: String?, executable: String) {
        let infoURL = appURL.appendingPathComponent("Contents/Info.plist")
        let fallbackExec = appURL.deletingPathExtension().lastPathComponent
        guard let dict = NSDictionary(contentsOf: infoURL) else {
            return (nil, fallbackExec)
        }
        let bid = dict["CFBundleIdentifier"] as? String
        let exec = (dict["CFBundleExecutable"] as? String) ?? fallbackExec
        return (bid, exec)
    }

    private func findWallpaper(in folderURL: URL) -> URL? {
        let fm = FileManager.default
        let priority = ["nen.png", "nen.jpg", "nen.jpeg", "nen.heic"]
        for fileName in priority {
            let candidate = folderURL.appendingPathComponent(fileName)
            if fm.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        if let children = try? fm.contentsOfDirectory(at: folderURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            let map = Dictionary(uniqueKeysWithValues: children.map { ($0.lastPathComponent.lowercased(), $0) })
            for fileName in priority {
                if let hit = map[fileName] { return hit }
            }
        }
        return nil
    }

    func thumbnail(for scene: SceneInfo) -> NSImage? {
        if let cached = thumbnailCache[scene.id] {
            return cached
        }
        guard let wpURL = scene.wallpaperURL else { return nil }
        guard let src = CGImageSourceCreateWithURL(wpURL as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 320
        ]
        guard let cgImg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else {
            return nil
        }
        let srcImg = NSImage(cgImage: cgImg, size: NSSize(width: cgImg.width, height: cgImg.height))
        // Pre-render exact 2x Retina aspect-fill thumbnail (304x184) so NSImageView displays edge-to-edge with low RAM
        let targetW: CGFloat = 304
        let targetH: CGFloat = 184
        let cropped = NSImage(size: NSSize(width: targetW, height: targetH))
        cropped.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        let sw = CGFloat(cgImg.width)
        let sh = CGFloat(cgImg.height)
        let scale = max(targetW / max(1, sw), targetH / max(1, sh))
        let dw = sw * scale
        let dh = sh * scale
        let drawRect = NSRect(x: (targetW - dw) * 0.5, y: (targetH - dh) * 0.5, width: dw, height: dh)
        srcImg.draw(in: drawRect, from: .zero, operation: .copy, fraction: 1.0)
        cropped.unlockFocus()
        thumbnailCache[scene.id] = cropped
        return cropped
    }

    func isSceneRunning(_ scene: SceneInfo) -> Bool {
        let targetAppStd = scene.appURL.standardizedFileURL
        for app in NSWorkspace.shared.runningApplications {
            if let bid = scene.bundleIdentifier, app.bundleIdentifier == bid {
                return true
            }
            if let appURL = app.bundleURL?.standardizedFileURL, appURL == targetAppStd {
                return true
            }
            if let execName = app.executableURL?.lastPathComponent, execName == scene.executableName {
                return true
            }
        }
        return false
    }

    func currentlyRunningScene() -> SceneInfo? {
        return scenes.first { isSceneRunning($0) }
    }

    func captureOriginalWallpaperIfNeeded() {
        if let existing = config.originalWallpaperPath, !existing.isEmpty {
            return
        }
        if let screen = NSScreen.main ?? NSScreen.screens.first,
           let url = NSWorkspace.shared.desktopImageURL(for: screen),
           !url.path.contains("/ActiveWallpaper/") {
            config.originalWallpaperPath = url.path
            config.save()
        }
    }

    private func appendLog(_ message: String) {
        let entry = "[\(Date())] \(message)"
        wallpaperLogs.append(entry)
        if wallpaperLogs.count > 40 {
            wallpaperLogs.removeFirst(wallpaperLogs.count - 40)
        }
    }

    private func stageUniqueWallpaper(from sourceURL: URL, sceneId: String) -> URL? {
        let fm = FileManager.default
        let dir = SceneManager.activeWallpaperDir
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        } catch {
            appendLog("Failed creating ActiveWallpaper dir: \(error.localizedDescription)")
            return sourceURL
        }

        wallpaperSeq += 1
        let ext = sourceURL.pathExtension.isEmpty ? "png" : sourceURL.pathExtension.lowercased()
        let safeId = sceneId.replacingOccurrences(of: "/", with: "_")
        let seqStr = String(format: "%03d", wallpaperSeq)
        let destURL = dir.appendingPathComponent("active_\(safeId)_\(seqStr).\(ext)")

        try? fm.removeItem(at: destURL)
        do {
            try fm.copyItem(at: sourceURL, to: destURL)
        } catch {
            appendLog("Copy wallpaper failed (\(sourceURL.lastPathComponent)): \(error.localizedDescription)")
            return sourceURL
        }

        previousStagedWallpaperURL = currentStagedWallpaperURL
        currentStagedWallpaperURL = destURL

        // Prune stale temporary files (keep current + immediate previous to prevent flicker)
        if let children = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            let keepStd = Set([currentStagedWallpaperURL?.standardizedFileURL, previousStagedWallpaperURL?.standardizedFileURL].compactMap { $0 })
            for item in children where !keepStd.contains(item.standardizedFileURL) {
                try? fm.removeItem(at: item)
            }
        }
        return destURL
    }

    private func setDesktopImageOnScreens(_ url: URL) -> Bool {
        let opts: [NSWorkspace.DesktopImageOptionKey: Any] = [
            .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
            .allowClipping: true
        ]
        var allOK = true
        for screen in NSScreen.screens {
            do {
                try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: opts)
            } catch {
                allOK = false
                appendLog("setDesktopImageURL failed on screen \(screen.localizedName): \(error.localizedDescription)")
            }
        }
        return allOK
    }

    func setSystemWallpaper(_ url: URL) {
        let applyBlock = { [weak self] in
            guard let self = self else { return }
            self.wallpaperApplyGeneration += 1
            let gen = self.wallpaperApplyGeneration
            _ = self.setDesktopImageOnScreens(url)

            // Verify after 0.25s; if WallpaperAgent ignored/cached, retry once after 0.30s
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                guard let self = self, self.wallpaperApplyGeneration == gen else { return }
                let targetStd = url.standardizedFileURL
                let mismatch = NSScreen.screens.contains { screen in
                    NSWorkspace.shared.desktopImageURL(for: screen)?.standardizedFileURL != targetStd
                }
                if mismatch {
                    self.appendLog("Wallpaper verify mismatch for \(url.lastPathComponent), scheduling retry...")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) { [weak self] in
                        guard let self = self, self.wallpaperApplyGeneration == gen else { return }
                        _ = self.setDesktopImageOnScreens(url)
                    }
                }
            }
        }

        if Thread.isMainThread {
            applyBlock()
        } else {
            DispatchQueue.main.async(execute: applyBlock)
        }
    }

    func applyWallpaper(for scene: SceneInfo, forceRefresh: Bool) {
        // Step 1: Dynamically look up wallpaper file at switch time
        guard let sourceURL = findWallpaper(in: scene.folderURL) ?? scene.wallpaperURL else {
            appendLog("No wallpaper file found in \(scene.folderURL.path)")
            if config.syncAllSpacesBackdrop {
                backdropController.hideAndRelease()
            }
            return
        }

        // Step 2: Copy to unique staged filename inside Application Support/MacWorld/ActiveWallpaper/
        let targetURL: URL
        if forceRefresh || currentStagedWallpaperURL == nil || !FileManager.default.fileExists(atPath: currentStagedWallpaperURL!.path) {
            targetURL = stageUniqueWallpaper(from: sourceURL, sceneId: scene.id) ?? sourceURL
        } else {
            targetURL = currentStagedWallpaperURL!
        }

        // Step 3: Layer 2 (Instant All-Spaces Backdrop) if enabled
        if config.syncAllSpacesBackdrop {
            backdropController.showWallpaper(from: targetURL, animated: true)
        } else {
            backdropController.hideAndRelease()
        }

        // Step 4: Layer 1 (Actual macOS system wallpaper on Main Thread + verify/retry)
        setSystemWallpaper(targetURL)
    }

    func syncCurrentSpaceWallpaperIfNeeded() {
        guard config.autoChangeWallpaper,
              let aid = config.activeSceneId,
              let activeScene = scenes.first(where: { $0.id == aid }) else {
            return
        }

        if config.syncAllSpacesBackdrop {
            backdropController.updateWindowFramesIfNeeded()
        }

        guard let stagedURL = currentStagedWallpaperURL,
              FileManager.default.fileExists(atPath: stagedURL.path) else {
            applyWallpaper(for: activeScene, forceRefresh: true)
            return
        }

        let targetStd = stagedURL.standardizedFileURL
        for screen in NSScreen.screens {
            let current = NSWorkspace.shared.desktopImageURL(for: screen)?.standardizedFileURL
            if current != targetStd {
                _ = setDesktopImageOnScreens(stagedURL)
                break
            }
        }
    }

    func reapplyActiveWallpaper() {
        guard let aid = config.activeSceneId,
              let activeScene = scenes.first(where: { $0.id == aid }) else {
            return
        }
        applyWallpaper(for: activeScene, forceRefresh: true)
        onStateChanged?()
    }

    private func terminateRunningApp(for scene: SceneInfo) {
        let targetAppStd = scene.appURL.standardizedFileURL
        var targets: [NSRunningApplication] = []
        if let bid = scene.bundleIdentifier {
            targets.append(contentsOf: NSRunningApplication.runningApplications(withBundleIdentifier: bid))
        }
        for app in NSWorkspace.shared.runningApplications {
            let matchURL = app.bundleURL?.standardizedFileURL == targetAppStd
            let matchExec = app.executableURL?.lastPathComponent == scene.executableName
            if (matchURL || matchExec) && !targets.contains(where: { $0.processIdentifier == app.processIdentifier }) {
                targets.append(app)
            }
        }

        guard !targets.isEmpty else { return }
        for app in targets {
            _ = app.terminate()
        }

        let deadline = Date().addingTimeInterval(0.35)
        while Date() < deadline {
            if targets.allSatisfy({ $0.isTerminated }) { break }
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.03))
        }

        for app in targets where !app.isTerminated {
            _ = app.forceTerminate()
        }
    }

    func activateScene(id: String, forceWallpaperRefresh: Bool = true, completion: (() -> Void)? = nil) {
        guard let target = scenes.first(where: { $0.id == id }) else {
            completion?()
            return
        }

        // Step 1: Preserve original desktop wallpaper once
        captureOriginalWallpaperIfNeeded()

        // Step 2: Cleanly stop all other scene apps
        for other in scenes where other.id != target.id {
            terminateRunningApp(for: other)
        }

        // Step 3: Synchronously apply staged wallpaper & backdrop across displays/Spaces
        if config.autoChangeWallpaper {
            applyWallpaper(for: target, forceRefresh: forceWallpaperRefresh)
        } else {
            backdropController.hideAndRelease()
        }

        // Step 4: Launch scene app silently in background (do not steal focus)
        config.activeSceneId = target.id
        if config.switchMode == .interval {
            nextIntervalSwitchDate = Date().addingTimeInterval(TimeInterval(config.intervalMinutes * 60))
        }
        config.save()

        if !isSceneRunning(target) {
            let openCfg = NSWorkspace.OpenConfiguration()
            openCfg.activates = false
            openCfg.hides = false
            NSWorkspace.shared.openApplication(at: target.appURL, configuration: openCfg) { [weak self] _, _ in
                DispatchQueue.main.async {
                    self?.onStateChanged?()
                    completion?()
                }
            }
        } else {
            onStateChanged?()
            completion?()
        }
    }

    func stopAllScenes(restoreWallpaper: Bool) {
        wallpaperApplyGeneration += 1
        backdropController.hideAndRelease()

        for scene in scenes {
            terminateRunningApp(for: scene)
        }
        if restoreWallpaper,
           let orig = config.originalWallpaperPath,
           !orig.isEmpty,
           FileManager.default.fileExists(atPath: orig) {
            setSystemWallpaper(URL(fileURLWithPath: orig))
        }
        currentStagedWallpaperURL = nil
        config.activeSceneId = nil
        nextIntervalSwitchDate = nil
        config.save()
        onStateChanged?()
    }

    func pickNextScene(order: IntervalOrder) -> SceneInfo? {
        guard !scenes.isEmpty else { return nil }
        let currentId = config.activeSceneId ?? currentlyRunningScene()?.id
        if order == .random && scenes.count > 1 {
            let pool = scenes.filter { $0.id != currentId }
            return pool.randomElement() ?? scenes.first
        }
        if let cid = currentId, let idx = scenes.firstIndex(where: { $0.id == cid }) {
            let nextIdx = (idx + 1) % scenes.count
            return scenes[nextIdx]
        }
        return scenes.first
    }

    func activateNextScene(order: IntervalOrder = .sequential) {
        if let next = pickNextScene(order: order) {
            activateScene(id: next.id, forceWallpaperRefresh: true)
        }
    }

    func resolveScheduledScene(at date: Date = Date()) -> SceneInfo? {
        let hour = Calendar.current.component(.hour, from: date)
        let activeEntries: [(scene: SceneInfo, startHour: Int)] = scenes.compactMap { scene in
            guard let rule = config.timeSchedules[scene.id], rule.enabled else { return nil }
            let clamped = max(0, min(23, rule.startHour))
            return (scene, clamped)
        }
        guard !activeEntries.isEmpty else { return nil }

        // Sort ascending by startHour; if equal startHour, keep scene list order
        let sorted = activeEntries.sorted { $0.startHour < $1.startHour }
        if let matching = sorted.last(where: { $0.startHour <= hour }) {
            return matching.scene
        }
        // Midnight wrap-around: before earliest startHour -> pick latest startHour of previous evening
        return sorted.last?.scene
    }

    func evaluateSchedulerTick(now: Date = Date(), forceImmediate: Bool = false) {
        switch config.switchMode {
        case .fixed:
            return
        case .timeOfDay:
            guard let desired = resolveScheduledScene(at: now) else { return }
            let needsSwitch = (config.activeSceneId != desired.id) || !isSceneRunning(desired)
            if needsSwitch || forceImmediate {
                activateScene(id: desired.id, forceWallpaperRefresh: true)
            }
        case .interval:
            guard !scenes.isEmpty else { return }
            if nextIntervalSwitchDate == nil {
                nextIntervalSwitchDate = now.addingTimeInterval(TimeInterval(config.intervalMinutes * 60))
                onStateChanged?()
                return
            }
            if let due = nextIntervalSwitchDate, now >= due {
                activateNextScene(order: config.intervalOrder)
            }
        }
    }
}

// MARK: - Minimalist Menu Bar Vector Icon (3 Cascading World Frames)
func makeMenuBarWorldIcon() -> NSImage {
    let size = NSSize(width: 18, height: 18)
    let img = NSImage(size: size, flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setStrokeColor(NSColor.black.cgColor)
        ctx.setLineWidth(1.45)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Back-right subtle stepped frame L-corner (3rd world layer)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 6.5, y: 14.5))
        ctx.lineTo(toPoint: CGPoint(x: 14.8, y: 14.5))
        ctx.lineTo(toPoint: CGPoint(x: 14.8, y: 7.2))
        ctx.strokePath()

        // Middle subtle stepped frame L-corner (2nd world layer)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 4.5, y: 12.2))
        ctx.lineTo(toPoint: CGPoint(x: 12.8, y: 12.2))
        ctx.lineTo(toPoint: CGPoint(x: 12.8, y: 4.8))
        ctx.strokePath()

        // Front rounded world frame (1st world layer)
        let frontRect = CGRect(x: 2.2, y: 2.2, width: 8.8, height: 7.8)
        let frontPath = CGPath(roundedRect: frontRect, cornerWidth: 1.8, cornerHeight: 1.8, transform: nil)
        ctx.addPath(frontPath)
        ctx.strokePath()

        // Minimalist horizon wave inside front frame
        ctx.beginPath()
        ctx.move(to: CGPoint(x: 3.4, y: 4.8))
        ctx.addCurve(to: CGPoint(x: 9.8, y: 5.2), control1: CGPoint(x: 5.2, y: 6.5), control2: CGPoint(x: 8.0, y: 3.6))
        ctx.strokePath()
        return true
    }
    img.isTemplate = true
    return img
}

private extension CGContext {
    func lineTo(toPoint p: CGPoint) {
        self.addLine(to: p)
    }
}

// MARK: - Flipped Helper View
final class FlippedView: NSView {
    override var isFlipped: Bool { return true }
}

// MARK: - Scene Thumbnail Card View
final class SceneCardView: NSView {
    private let scene: SceneInfo
    private let onSelect: (String) -> Void
    private var isActiveCard: Bool = false

    private let thumbView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let badgeLabel = NSTextField(labelWithString: "")

    init(frame: NSRect, scene: SceneInfo, thumbnail: NSImage?, lang: AppLanguage, isActive: Bool, onSelect: @escaping (String) -> Void) {
        self.scene = scene
        self.onSelect = onSelect
        self.isActiveCard = isActive
        super.init(frame: frame)

        self.wantsLayer = true
        self.layer?.cornerRadius = 10
        self.layer?.masksToBounds = true

        let thumbRect = NSRect(x: 6, y: 6, width: frame.width - 12, height: 92)
        thumbView.frame = thumbRect
        thumbView.wantsLayer = true
        thumbView.layer?.cornerRadius = 7
        thumbView.layer?.masksToBounds = true
        thumbView.imageScaling = .scaleAxesIndependently

        if let img = thumbnail {
            thumbView.image = img
            thumbView.imageScaling = .scaleAxesIndependently
        } else {
            let grad = CAGradientLayer()
            grad.frame = thumbView.bounds
            grad.colors = [
                NSColor(calibratedRed: 0.08, green: 0.16, blue: 0.30, alpha: 1.0).cgColor,
                NSColor(calibratedRed: 0.12, green: 0.28, blue: 0.34, alpha: 1.0).cgColor
            ]
            thumbView.layer?.addSublayer(grad)
        }
        addSubview(thumbView)

        titleLabel.frame = NSRect(x: 8, y: 102, width: frame.width - 16, height: 17)
        titleLabel.font = NSFont.systemFont(ofSize: 12.5, weight: .semibold)
        titleLabel.alignment = .center
        titleLabel.lineBreakMode = .byTruncatingTail
        addSubview(titleLabel)

        badgeLabel.frame = NSRect(x: 10, y: 120, width: frame.width - 20, height: 15)
        badgeLabel.font = NSFont.systemFont(ofSize: 10.5, weight: .medium)
        badgeLabel.alignment = .center
        badgeLabel.lineBreakMode = .byTruncatingTail
        addSubview(badgeLabel)

        updateAppearance(lang: lang, isActive: isActive)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { return true }

    func updateAppearance(lang: AppLanguage, isActive: Bool) {
        self.isActiveCard = isActive
        let l = L10n(lang: lang)
        titleLabel.stringValue = scene.displayName(for: lang)

        if isActive {
            self.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.14).cgColor
            self.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.92).cgColor
            self.layer?.borderWidth = 2.0
            badgeLabel.textColor = NSColor.systemTeal
            badgeLabel.stringValue = l.t("● Đang chạy", "● Active")
        } else {
            self.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.035).cgColor
            self.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.55).cgColor
            self.layer?.borderWidth = 1.0
            badgeLabel.textColor = NSColor.secondaryLabelColor
            if scene.wallpaperURL != nil {
                badgeLabel.stringValue = scene.id
            } else {
                badgeLabel.stringValue = l.t("\(scene.id) (Chưa có nền)", "\(scene.id) (No wallpaper)")
            }
        }
    }

    override func mouseDown(with event: NSEvent) {
        onSelect(scene.id)
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }
}

// MARK: - Main Manager Window Controller (~560 x 546pt, Bilingual VI/EN)
final class MainWindowController: NSWindowController {
    private let manager: SceneManager

    private var titleLabel: NSTextField!
    private var rescanBtn: NSButton!
    private var langSegment: NSSegmentedControl!

    private var scenesHeaderLabel: NSTextField!
    private var cardsScrollView: NSScrollView!
    private var cardsContainer: FlippedView!
    private var nextSceneBtn: NSButton!
    private var reapplyBtn: NSButton!
    private var stopAllBtn: NSButton!
    private var sceneCountLabel: NSTextField!

    private var modeHeaderLabel: NSTextField!
    private var modeLabel: NSTextField!
    private var modeSegment: NSSegmentedControl!
    private var modeBox: NSView!

    private var fixedHintLabel: NSTextField!
    private var scheduleScrollView: NSScrollView!
    private var scheduleDocView: FlippedView!
    private var intervalGroupView: FlippedView!
    private var intervalEveryLabel: NSTextField!
    private var intervalPopup: NSPopUpButton!
    private var intervalOrderLabel: NSTextField!
    private var intervalOrderPopup: NSPopUpButton!
    private var nextSwitchInfoLabel: NSTextField!

    private var optionsHeaderLabel: NSTextField!
    private var autoWallpaperCheck: NSButton!
    private var syncSpacesCheck: NSButton!
    private var autoLaunchCheck: NSButton!
    private var footerLabel: NSTextField!

    private var cardViews: [String: SceneCardView] = [:]

    init(manager: SceneManager) {
        self.manager = manager
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 574),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "MacWorld"
        win.center()
        win.isReleasedWhenClosed = false
        super.init(window: win)

        setupUI()
        refreshAll()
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

        let pad: CGFloat = 18
        let fullW: CGFloat = 524

        // Header
        titleLabel = makeLabel("MacWorld", size: 14.5, bold: true)
        titleLabel.frame = NSRect(x: pad, y: 14, width: 306, height: 22)
        root.addSubview(titleLabel)

        rescanBtn = NSButton(title: "", target: self, action: #selector(rescanTapped))
        rescanBtn.bezelStyle = .rounded
        rescanBtn.controlSize = .small
        rescanBtn.frame = NSRect(x: 326, y: 14, width: 68, height: 22)
        root.addSubview(rescanBtn)

        langSegment = NSSegmentedControl(labels: ["Tiếng Việt", "English"], trackingMode: .selectOne, target: self, action: #selector(languageChanged))
        langSegment.frame = NSRect(x: 400, y: 12, width: 142, height: 26)
        root.addSubview(langSegment)

        let div1 = NSBox(frame: NSRect(x: pad, y: 45, width: fullW, height: 1))
        div1.boxType = .separator
        root.addSubview(div1)

        // Section 1: Select Scene (Cards)
        scenesHeaderLabel = makeLabel("", size: 12.5, bold: true)
        scenesHeaderLabel.frame = NSRect(x: pad, y: 54, width: fullW, height: 18)
        root.addSubview(scenesHeaderLabel)

        cardsScrollView = NSScrollView(frame: NSRect(x: pad, y: 76, width: fullW, height: 148))
        cardsScrollView.drawsBackground = false
        cardsScrollView.hasVerticalScroller = true
        cardsScrollView.autohidesScrollers = true
        cardsScrollView.borderType = .noBorder
        cardsContainer = FlippedView(frame: NSRect(x: 0, y: 0, width: fullW, height: 148))
        cardsScrollView.documentView = cardsContainer
        root.addSubview(cardsScrollView)

        nextSceneBtn = NSButton(title: "", target: self, action: #selector(nextSceneTapped))
        nextSceneBtn.bezelStyle = .rounded
        nextSceneBtn.frame = NSRect(x: pad, y: 232, width: 116, height: 26)
        root.addSubview(nextSceneBtn)

        reapplyBtn = NSButton(title: "", target: self, action: #selector(reapplyTapped))
        reapplyBtn.bezelStyle = .rounded
        reapplyBtn.frame = NSRect(x: pad + 122, y: 232, width: 148, height: 26)
        root.addSubview(reapplyBtn)

        stopAllBtn = NSButton(title: "", target: self, action: #selector(stopAllTapped))
        stopAllBtn.bezelStyle = .rounded
        stopAllBtn.frame = NSRect(x: pad + 276, y: 232, width: 178, height: 26)
        root.addSubview(stopAllBtn)

        sceneCountLabel = makeLabel("", size: 11.5, color: .secondaryLabelColor)
        sceneCountLabel.alignment = .right
        sceneCountLabel.frame = NSRect(x: 476, y: 236, width: 66, height: 18)
        root.addSubview(sceneCountLabel)

        let div2 = NSBox(frame: NSRect(x: pad, y: 268, width: fullW, height: 1))
        div2.boxType = .separator
        root.addSubview(div2)

        // Section 2: Switch Mode
        modeHeaderLabel = makeLabel("", size: 12.5, bold: true)
        modeHeaderLabel.frame = NSRect(x: pad, y: 276, width: fullW, height: 18)
        root.addSubview(modeHeaderLabel)

        modeLabel = makeLabel("", size: 12)
        modeLabel.frame = NSRect(x: pad, y: 302, width: 92, height: 18)
        root.addSubview(modeLabel)

        modeSegment = NSSegmentedControl(labels: ["", "", ""], trackingMode: .selectOne, target: self, action: #selector(modeChanged))
        modeSegment.frame = NSRect(x: 114, y: 298, width: 428, height: 25)
        root.addSubview(modeSegment)

        modeBox = NSView(frame: NSRect(x: pad, y: 330, width: fullW, height: 116))
        modeBox.wantsLayer = true
        modeBox.layer?.cornerRadius = 8
        modeBox.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.035).cgColor
        modeBox.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.45).cgColor
        modeBox.layer?.borderWidth = 1.0
        root.addSubview(modeBox)

        // Mode subview 1: Fixed
        fixedHintLabel = NSTextField(wrappingLabelWithString: "")
        fixedHintLabel.font = NSFont.systemFont(ofSize: 12)
        fixedHintLabel.textColor = .secondaryLabelColor
        fixedHintLabel.alignment = .center
        fixedHintLabel.frame = NSRect(x: 24, y: 34, width: fullW - 48, height: 52)
        modeBox.addSubview(fixedHintLabel)

        // Mode subview 2: Time of day
        scheduleScrollView = NSScrollView(frame: NSRect(x: 8, y: 6, width: fullW - 16, height: 104))
        scheduleScrollView.drawsBackground = false
        scheduleScrollView.hasVerticalScroller = true
        scheduleScrollView.autohidesScrollers = true
        scheduleDocView = FlippedView(frame: NSRect(x: 0, y: 0, width: fullW - 24, height: 104))
        scheduleScrollView.documentView = scheduleDocView
        modeBox.addSubview(scheduleScrollView)

        // Mode subview 3: Interval
        intervalGroupView = FlippedView(frame: modeBox.bounds)
        modeBox.addSubview(intervalGroupView)

        intervalEveryLabel = makeLabel("", size: 12)
        intervalEveryLabel.frame = NSRect(x: 16, y: 16, width: 150, height: 18)
        intervalGroupView.addSubview(intervalEveryLabel)

        intervalPopup = NSPopUpButton(frame: NSRect(x: 174, y: 13, width: 220, height: 24))
        intervalPopup.target = self; intervalPopup.action = #selector(intervalSettingChanged)
        intervalGroupView.addSubview(intervalPopup)

        intervalOrderLabel = makeLabel("", size: 12)
        intervalOrderLabel.frame = NSRect(x: 16, y: 49, width: 150, height: 18)
        intervalGroupView.addSubview(intervalOrderLabel)

        intervalOrderPopup = NSPopUpButton(frame: NSRect(x: 174, y: 46, width: 220, height: 24))
        intervalOrderPopup.target = self; intervalOrderPopup.action = #selector(intervalSettingChanged)
        intervalGroupView.addSubview(intervalOrderPopup)

        nextSwitchInfoLabel = makeLabel("", size: 11.5, bold: true, color: .systemTeal)
        nextSwitchInfoLabel.frame = NSRect(x: 16, y: 82, width: fullW - 32, height: 18)
        intervalGroupView.addSubview(nextSwitchInfoLabel)

        let div3 = NSBox(frame: NSRect(x: pad, y: 456, width: fullW, height: 1))
        div3.boxType = .separator
        root.addSubview(div3)

        // Section 3: Quick Options
        optionsHeaderLabel = makeLabel("", size: 12.5, bold: true)
        optionsHeaderLabel.frame = NSRect(x: pad, y: 464, width: fullW, height: 18)
        root.addSubview(optionsHeaderLabel)

        autoWallpaperCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(optionsChanged))
        autoWallpaperCheck.frame = NSRect(x: pad, y: 486, width: fullW, height: 19)
        root.addSubview(autoWallpaperCheck)

        syncSpacesCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(optionsChanged))
        syncSpacesCheck.frame = NSRect(x: pad, y: 508, width: fullW, height: 19)
        root.addSubview(syncSpacesCheck)

        autoLaunchCheck = NSButton(checkboxWithTitle: "", target: self, action: #selector(optionsChanged))
        autoLaunchCheck.frame = NSRect(x: pad, y: 530, width: fullW, height: 19)
        root.addSubview(autoLaunchCheck)

        footerLabel = makeLabel("", size: 11, color: .secondaryLabelColor)
        footerLabel.frame = NSRect(x: pad, y: 551, width: fullW, height: 16)
        root.addSubview(footerLabel)
    }

    func refreshAll() {
        let cfg = manager.config
        let l = L10n(lang: cfg.language)

        window?.title = l.t("MacWorld — Quản Lý Thế Giới Desktop", "MacWorld — Desktop World Manager")
        titleLabel.stringValue = l.t("MacWorld — Quản Lý Thế Giới Desktop", "MacWorld — Desktop World Manager")
        rescanBtn.title = l.t("Quét lại", "Rescan")
        langSegment.selectedSegment = (cfg.language == .vi) ? 0 : 1

        scenesHeaderLabel.stringValue = l.t("Chọn Cảnh Desktop", "Select Desktop Scene")
        nextSceneBtn.title = l.t("Cảnh tiếp theo", "Next Scene")
        reapplyBtn.title = l.t("Áp lại ảnh nền", "Reapply Wallpaper")
        stopAllBtn.title = l.t("Tắt cảnh (Về nền gốc)", "Stop Scene (Restore)")
        sceneCountLabel.stringValue = l.t("\(manager.scenes.count) cảnh", "\(manager.scenes.count) scenes")

        rebuildSceneCards()

        modeHeaderLabel.stringValue = l.t("Chế độ chuyển đổi tự động", "Auto-Switch Mode")
        modeLabel.stringValue = l.t("Chế độ:", "Mode:")
        modeSegment.setLabel(l.t("Cố định", "Fixed"), forSegment: 0)
        modeSegment.setLabel(l.t("Theo khung giờ", "Time of Day"), forSegment: 1)
        modeSegment.setLabel(l.t("Định kỳ", "Interval"), forSegment: 2)
        switch cfg.switchMode {
        case .fixed: modeSegment.selectedSegment = 0
        case .timeOfDay: modeSegment.selectedSegment = 1
        case .interval: modeSegment.selectedSegment = 2
        }

        refreshModePanels()

        optionsHeaderLabel.stringValue = l.t("Tùy chọn nhanh", "Quick Options")
        autoWallpaperCheck.title = l.t("Tự động đổi ảnh nền hệ thống (nen.png)", "Automatically change system wallpaper (nen.png)")
        autoWallpaperCheck.state = cfg.autoChangeWallpaper ? .on : .off

        syncSpacesCheck.title = l.t("Đồng bộ nền tức thì trên mọi Không gian (Spaces)", "Instant Wallpaper Sync across All Spaces")
        syncSpacesCheck.state = cfg.syncAllSpacesBackdrop ? .on : .off
        syncSpacesCheck.isEnabled = cfg.autoChangeWallpaper

        autoLaunchCheck.title = l.t("Tự kích hoạt cảnh tương ứng khi mở MacWorld", "Auto-activate matching scene when MacWorld launches")
        autoLaunchCheck.state = cfg.autoActivateOnLaunch ? .on : .off

        let activeText: String
        if let aid = cfg.activeSceneId, let sc = manager.scenes.first(where: { $0.id == aid }) {
            activeText = l.t("Đang chạy: \(sc.displayName(for: .vi))", "Active: \(sc.displayName(for: .en))")
        } else {
            activeText = l.t("Đang tạm nghỉ", "Idle (no active scene)")
        }
        let origText = (cfg.originalWallpaperPath?.isEmpty == false)
            ? l.t("Đã lưu nền gốc", "Original wallpaper saved")
            : l.t("Chưa lưu nền gốc", "Original wallpaper pending")
        footerLabel.stringValue = "\(activeText) • \(origText) • ~/Library/Application Support/MacWorld/config.json"
    }

    private func rebuildSceneCards() {
        for v in cardsContainer.subviews { v.removeFromSuperview() }
        cardViews.removeAll()

        let scenes = manager.scenes
        let lang = manager.config.language
        let l = L10n(lang: lang)

        if scenes.isEmpty {
            let emptyLabel = makeLabel(
                l.t("Không tìm thấy thư mục cảnh nào chứa file .app", "No scene folders with .app found"),
                size: 12,
                color: .secondaryLabelColor
            )
            emptyLabel.alignment = .center
            emptyLabel.frame = NSRect(x: 20, y: 58, width: 480, height: 20)
            cardsContainer.addSubview(emptyLabel)
            cardsContainer.frame.size.height = 148
            return
        }

        let cardW: CGFloat = 164
        let cardH: CGFloat = 140
        let gap: CGFloat = 12
        let cols = 3
        let activeId = manager.config.activeSceneId

        for (idx, scene) in scenes.enumerated() {
            let col = idx % cols
            let row = idx / cols
            let x = CGFloat(col) * (cardW + gap)
            let y = 4 + CGFloat(row) * (cardH + 10)
            let isActive = (scene.id == activeId) && manager.isSceneRunning(scene)
            let card = SceneCardView(
                frame: NSRect(x: x, y: y, width: cardW, height: cardH),
                scene: scene,
                thumbnail: manager.thumbnail(for: scene),
                lang: lang,
                isActive: isActive,
                onSelect: { [weak self] selectedId in
                    self?.manager.activateScene(id: selectedId)
                }
            )
            cardsContainer.addSubview(card)
            cardViews[scene.id] = card
        }

        let rows = max(1, (scenes.count + cols - 1) / cols)
        let totalH = max(148, 8 + CGFloat(rows) * cardH + CGFloat(max(0, rows - 1)) * 10)
        let docW: CGFloat = rows > 1 ? (524 - 16) : 524
        cardsContainer.frame = NSRect(x: 0, y: 0, width: docW, height: totalH)
    }

    private func refreshModePanels() {
        let cfg = manager.config
        let l = L10n(lang: cfg.language)

        fixedHintLabel.isHidden = (cfg.switchMode != .fixed)
        scheduleScrollView.isHidden = (cfg.switchMode != .timeOfDay)
        intervalGroupView.isHidden = (cfg.switchMode != .interval)

        fixedHintLabel.stringValue = l.t(
            "Chế độ Cố định: Giữ nguyên cảnh bạn chọn.\nBấm trực tiếp vào bất kỳ thẻ cảnh nào ở trên để chuyển app và đổi ảnh nền ngay.",
            "Fixed Mode: Keeps your manually chosen scene active.\nClick any scene card above to switch both the app and wallpaper immediately."
        )

        // Populate Time-of-Day rows
        for v in scheduleDocView.subviews { v.removeFromSuperview() }
        let rowH: CGFloat = 31
        let scenes = manager.scenes
        let docH = max(104, CGFloat(scenes.count) * rowH + 6)
        scheduleDocView.frame = NSRect(x: 0, y: 0, width: scheduleScrollView.bounds.width - 14, height: docH)

        for (idx, scene) in scenes.enumerated() {
            let y = 4 + CGFloat(idx) * rowH
            let rule = cfg.timeSchedules[scene.id] ?? SceneScheduleRule(enabled: false, startHour: 12)

            let check = NSButton(checkboxWithTitle: "\(scene.displayName(for: cfg.language)) (\(scene.id))", target: self, action: #selector(scheduleRowChanged(_:)))
            check.tag = idx
            check.state = rule.enabled ? .on : .off
            check.frame = NSRect(x: 8, y: y + 3, width: 256, height: 20)
            scheduleDocView.addSubview(check)

            let startLbl = makeLabel(l.t("Bắt đầu:", "Starts at:"), size: 11.5, color: .secondaryLabelColor)
            startLbl.frame = NSRect(x: 274, y: y + 5, width: 72, height: 17)
            scheduleDocView.addSubview(startLbl)

            let hourPopup = NSPopUpButton(frame: NSRect(x: 348, y: y + 1, width: 112, height: 24))
            for h in 0..<24 {
                hourPopup.addItem(withTitle: String(format: "%02d:00", h))
            }
            hourPopup.selectItem(at: max(0, min(23, rule.startHour)))
            hourPopup.isEnabled = rule.enabled
            hourPopup.tag = 1000 + idx
            hourPopup.target = self
            hourPopup.action = #selector(scheduleHourChanged(_:))
            scheduleDocView.addSubview(hourPopup)
        }

        // Populate Interval settings
        intervalEveryLabel.stringValue = l.t("Chu kỳ chuyển cảnh:", "Switch interval:")
        intervalPopup.removeAllItems()
        let intervalItems: [(min: Int, vi: String, en: String)] = [
            (15, "15 phút", "15 minutes"),
            (30, "30 phút", "30 minutes"),
            (60, "1 giờ", "1 hour"),
            (120, "2 giờ", "2 hours"),
            (240, "4 giờ", "4 hours")
        ]
        for item in intervalItems {
            intervalPopup.addItem(withTitle: l.t(item.vi, item.en))
        }
        let intIdx = intervalItems.firstIndex(where: { $0.min == cfg.intervalMinutes }) ?? 2
        intervalPopup.selectItem(at: intIdx)

        intervalOrderLabel.stringValue = l.t("Thứ tự chọn cảnh:", "Scene order:")
        intervalOrderPopup.removeAllItems()
        intervalOrderPopup.addItems(withTitles: [
            l.t("Tuần tự theo danh sách", "Sequential"),
            l.t("Ngẫu nhiên (không lặp lại ngay)", "Random (no immediate repeat)")
        ])
        intervalOrderPopup.selectItem(at: cfg.intervalOrder == .sequential ? 0 : 1)

        if let nextDate = manager.nextIntervalSwitchDate {
            let fmt = DateFormatter()
            fmt.dateFormat = "HH:mm"
            let ts = fmt.string(from: nextDate)
            nextSwitchInfoLabel.stringValue = l.t("Chuyển cảnh tiếp theo lúc \(ts)", "Next scene switch at \(ts)")
        } else {
            let est = Date().addingTimeInterval(TimeInterval(cfg.intervalMinutes * 60))
            let fmt = DateFormatter()
            fmt.dateFormat = "HH:mm"
            let ts = fmt.string(from: est)
            nextSwitchInfoLabel.stringValue = l.t("Chuyển cảnh tiếp theo dự kiến lúc \(ts)", "Next switch scheduled around \(ts)")
        }
    }

    @objc private func languageChanged() {
        manager.config.language = (langSegment.selectedSegment == 0) ? .vi : .en
        manager.config.save()
        refreshAll()
        manager.onStateChanged?()
    }

    @objc private func rescanTapped() {
        manager.rescanScenes(notify: true)
    }

    @objc private func nextSceneTapped() {
        manager.activateNextScene(order: manager.config.switchMode == .interval ? manager.config.intervalOrder : .sequential)
    }

    @objc private func reapplyTapped() {
        manager.reapplyActiveWallpaper()
    }

    @objc private func stopAllTapped() {
        manager.stopAllScenes(restoreWallpaper: true)
    }

    @objc private func modeChanged() {
        switch modeSegment.selectedSegment {
        case 1:
            manager.config.switchMode = .timeOfDay
            manager.nextIntervalSwitchDate = nil
        case 2:
            manager.config.switchMode = .interval
            manager.nextIntervalSwitchDate = Date().addingTimeInterval(TimeInterval(manager.config.intervalMinutes * 60))
        default:
            manager.config.switchMode = .fixed
            manager.nextIntervalSwitchDate = nil
        }
        manager.config.save()
        manager.evaluateSchedulerTick(forceImmediate: manager.config.switchMode == .timeOfDay)
        refreshAll()
        manager.onStateChanged?()
    }

    @objc private func scheduleRowChanged(_ sender: NSButton) {
        let idx = sender.tag
        guard idx >= 0 && idx < manager.scenes.count else { return }
        let sid = manager.scenes[idx].id
        var rule = manager.config.timeSchedules[sid] ?? SceneScheduleRule(enabled: false, startHour: 12)
        rule.enabled = (sender.state == .on)
        manager.config.timeSchedules[sid] = rule
        manager.config.save()
        manager.evaluateSchedulerTick(forceImmediate: true)
        refreshModePanels()
    }

    @objc private func scheduleHourChanged(_ sender: NSPopUpButton) {
        let idx = sender.tag - 1000
        guard idx >= 0 && idx < manager.scenes.count else { return }
        let sid = manager.scenes[idx].id
        var rule = manager.config.timeSchedules[sid] ?? SceneScheduleRule(enabled: true, startHour: 12)
        rule.startHour = max(0, min(23, sender.indexOfSelectedItem))
        manager.config.timeSchedules[sid] = rule
        manager.config.save()
        manager.evaluateSchedulerTick(forceImmediate: true)
        refreshModePanels()
    }

    @objc private func intervalSettingChanged() {
        let mins = [15, 30, 60, 120, 240]
        let idx = max(0, min(mins.count - 1, intervalPopup.indexOfSelectedItem))
        manager.config.intervalMinutes = mins[idx]
        manager.config.intervalOrder = (intervalOrderPopup.indexOfSelectedItem == 1) ? .random : .sequential
        manager.nextIntervalSwitchDate = Date().addingTimeInterval(TimeInterval(manager.config.intervalMinutes * 60))
        manager.config.save()
        refreshModePanels()
    }

    @objc private func optionsChanged() {
        manager.config.autoChangeWallpaper = (autoWallpaperCheck.state == .on)
        manager.config.syncAllSpacesBackdrop = (syncSpacesCheck.state == .on)
        manager.config.autoActivateOnLaunch = (autoLaunchCheck.state == .on)
        manager.config.save()

        if manager.config.autoChangeWallpaper,
           let aid = manager.config.activeSceneId,
           let activeScene = manager.scenes.first(where: { $0.id == aid }) {
            manager.applyWallpaper(for: activeScene, forceRefresh: true)
        } else {
            manager.backdropController.hideAndRelease()
        }
        manager.onStateChanged?()
    }
}

// MARK: - Main Application Delegate
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var manager: SceneManager!
    private var mainWindowController: MainWindowController?
    private var schedulerTimer: Timer?
    private var spaceSyncDebounceItem: DispatchWorkItem?
    private var isScreenAsleep: Bool = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        manager = SceneManager()
        manager.captureOriginalWallpaperIfNeeded()
        manager.onStateChanged = { [weak self] in
            self?.rebuildMenu()
            self?.mainWindowController?.refreshAll()
        }

        // Adopt running scene on first clean startup if no activeSceneId recorded yet
        if manager.config.activeSceneId == nil, let running = manager.currentlyRunningScene() {
            manager.config.activeSceneId = running.id
            manager.config.save()
        }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = makeMenuBarWorldIcon()
            btn.imagePosition = .imageOnly
            btn.toolTip = "MacWorld"
        }
        rebuildMenu()

        // Space switch, sleep/wake & display change notifications for Multi-Space wallpaper sync
        let wsnc = NSWorkspace.shared.notificationCenter
        wsnc.addObserver(self, selector: #selector(activeSpaceDidChange), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        wsnc.addObserver(self, selector: #selector(screensDidSleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        wsnc.addObserver(self, selector: #selector(screensDidWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screenParametersChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        // Launch scene automatically if enabled
        if manager.config.autoActivateOnLaunch {
            switch manager.config.switchMode {
            case .timeOfDay:
                manager.evaluateSchedulerTick(forceImmediate: true)
            case .interval:
                manager.nextIntervalSwitchDate = Date().addingTimeInterval(TimeInterval(manager.config.intervalMinutes * 60))
                if let aid = manager.config.activeSceneId ?? manager.scenes.first?.id {
                    manager.activateScene(id: aid)
                }
            case .fixed:
                if let aid = manager.config.activeSceneId ?? manager.currentlyRunningScene()?.id ?? manager.scenes.first?.id {
                    manager.activateScene(id: aid)
                }
            }
        } else if manager.config.switchMode == .interval {
            manager.nextIntervalSwitchDate = Date().addingTimeInterval(TimeInterval(manager.config.intervalMinutes * 60))
        }

        startSchedulerTimer()
        openManagerWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openManagerWindow()
        return true
    }

    private func startSchedulerTimer() {
        schedulerTimer?.invalidate()
        guard !isScreenAsleep else { return }
        let t = Timer(timeInterval: 30.0, repeats: true) { [weak self] _ in
            self?.manager.evaluateSchedulerTick()
        }
        t.tolerance = 5.0
        RunLoop.main.add(t, forMode: .common)
        schedulerTimer = t
    }

    @objc private func activeSpaceDidChange() {
        spaceSyncDebounceItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.manager.syncCurrentSpaceWallpaperIfNeeded()
        }
        spaceSyncDebounceItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    @objc private func screenParametersChanged() {
        manager.backdropController.updateWindowFramesIfNeeded()
        manager.syncCurrentSpaceWallpaperIfNeeded()
    }

    @objc private func screensDidSleep() {
        isScreenAsleep = true
        schedulerTimer?.invalidate()
        schedulerTimer = nil
    }

    @objc private func screensDidWake() {
        isScreenAsleep = false
        manager.evaluateSchedulerTick()
        manager.syncCurrentSpaceWallpaperIfNeeded()
        startSchedulerTimer()
    }

    private func rebuildMenu() {
        let l = L10n(lang: manager.config.language)
        let menu = NSMenu()
        let activeId = manager.config.activeSceneId

        for (idx, scene) in manager.scenes.enumerated() {
            let isRunning = (scene.id == activeId) && manager.isSceneRunning(scene)
            let title = "\(scene.displayName(for: manager.config.language)) (\(scene.id))"
            let item = NSMenuItem(title: title, action: #selector(menuSelectScene(_:)), keyEquivalent: "")
            item.tag = idx
            item.target = self
            item.state = isRunning ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(NSMenuItem.separator())

        let nextItem = NSMenuItem(title: l.t("Chuyển cảnh tiếp theo", "Next Scene"), action: #selector(menuNextScene), keyEquivalent: "n")
        nextItem.target = self
        menu.addItem(nextItem)

        let reapplyItem = NSMenuItem(title: l.t("Áp lại ảnh nền", "Reapply Wallpaper"), action: #selector(menuReapplyWallpaper), keyEquivalent: "w")
        reapplyItem.target = self
        menu.addItem(reapplyItem)

        let openItem = NSMenuItem(title: l.t("Mở Bảng Quản Lý MacWorld...", "Open MacWorld Manager..."), action: #selector(menuOpenManager), keyEquivalent: ",")
        openItem.target = self
        menu.addItem(openItem)

        let rescanItem = NSMenuItem(title: l.t("Quét lại thư mục cảnh", "Rescan Scenes"), action: #selector(menuRescanScenes), keyEquivalent: "r")
        rescanItem.target = self
        menu.addItem(rescanItem)

        let stopItem = NSMenuItem(title: l.t("Tắt cảnh đang chạy", "Stop Active Scene"), action: #selector(menuStopScenes), keyEquivalent: "")
        stopItem.target = self
        menu.addItem(stopItem)

        menu.addItem(NSMenuItem.separator())

        let quitOnly = NSMenuItem(title: l.t("Thoát MacWorld", "Quit MacWorld"), action: #selector(menuQuitOnly), keyEquivalent: "q")
        quitOnly.target = self
        menu.addItem(quitOnly)

        let quitAll = NSMenuItem(title: l.t("Thoát MacWorld & Tắt cảnh", "Quit All"), action: #selector(menuQuitAll), keyEquivalent: "")
        quitAll.target = self
        menu.addItem(quitAll)

        statusItem.menu = menu
    }

    @objc private func menuSelectScene(_ sender: NSMenuItem) {
        let idx = sender.tag
        guard idx >= 0 && idx < manager.scenes.count else { return }
        manager.activateScene(id: manager.scenes[idx].id)
    }

    @objc private func menuNextScene() {
        let order: IntervalOrder = manager.config.switchMode == .interval ? manager.config.intervalOrder : .sequential
        manager.activateNextScene(order: order)
    }

    @objc private func menuReapplyWallpaper() {
        manager.reapplyActiveWallpaper()
    }

    @objc private func menuOpenManager() {
        openManagerWindow()
    }

    @objc private func menuRescanScenes() {
        manager.rescanScenes(notify: true)
    }

    @objc private func menuStopScenes() {
        manager.stopAllScenes(restoreWallpaper: true)
    }

    @objc private func menuQuitOnly() {
        NSApp.terminate(nil)
    }

    @objc private func menuQuitAll() {
        manager.stopAllScenes(restoreWallpaper: true)
        NSApp.terminate(nil)
    }

    func openManagerWindow() {
        if mainWindowController == nil {
            mainWindowController = MainWindowController(manager: manager)
        }
        mainWindowController?.refreshAll()
        mainWindowController?.showWindow(nil)
        mainWindowController?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - Entry Point
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
