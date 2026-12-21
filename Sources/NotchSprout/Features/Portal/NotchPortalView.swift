import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum NotchPortalPage: Int, CaseIterable, Identifiable {
    case focus = 0
    case clipboard = 1
    case notes = 2
    case tasks = 3
    case pure = 4

    var id: Int { rawValue }

    var icon: String {
        switch self {
        case .focus:     return "timer"
        case .clipboard: return "tray.and.arrow.down.fill"
        case .notes:     return "note.text"
        case .tasks:     return "checklist"
        case .pure:      return "flame.fill"
        }
    }

    var title: String {
        switch self {
        case .focus:     return "Focus"
        case .clipboard: return "Screenshots & Shelf"
        case .notes:     return "Quick Notes"
        case .tasks:     return "Tasks"
        case .pure:      return "PURE"
        }
    }
}

enum ShelfCategory: String, CaseIterable, Identifiable {
    case all = "All"
    case screenshots = "Shots"
    case files = "Files"
    case clips = "Clips"

    var id: String { rawValue }
}

enum ShelfItemKind: Equatable {
    case image(fileURL: URL, title: String, isOwnedTempFile: Bool)
    case file(fileURL: URL, title: String, isOwnedTempFile: Bool)
    case text(String)
}

struct ShelfItem: Identifiable, Equatable {
    let id: UUID
    let kind: ShelfItemKind
    let createdAt: Date
    var expiresAt: Date?
    var isPinned: Bool

    init(
        id: UUID = UUID(),
        kind: ShelfItemKind,
        createdAt: Date = Date(),
        expiresAt: Date? = nil,
        isPinned: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.isPinned = isPinned
    }

    var isImage: Bool {
        if case .image = kind { return true }
        return false
    }

    var displayTitle: String {
        switch kind {
        case .image(_, let title, _): return title
        case .file(_, let title, _):  return title
        case .text(let s):            return s.replacingOccurrences(of: "\n", with: " ")
        }
    }

    var fileURL: URL? {
        switch kind {
        case .image(let url, _, _), .file(let url, _, _): return url
        case .text: return nil
        }
    }
}

/// Manages the 5-Page Swipeable Notch Portal:
/// 1. Focus Timer
/// 2. Winged Screenshots & Auto-Organized Drop Shelf (auto-detects macOS screenshots, flies them into the notch with realistic wings, floats them ready to copy/drag, and auto-vanishes after 2 minutes unless pinned)
/// 3. Organized Rich Text Quick Notes
/// 4. Dedicated Tasks Page
/// 5. PURE Recovery Portal
@MainActor
@Observable
final class NotchPortalStore {
    static let defaultFileTTLSeconds: TimeInterval = 48 * 3600
    static let floatingScreenshotTTLSeconds: TimeInterval = 24 * 3600 // 24 hours auto-delete
    static let topNotchQuickBarTTLSeconds: TimeInterval = 20 // 20 seconds quick-copy strip under top notch

    var activePage: NotchPortalPage = .focus
    let quickNotes = QuickNotesStore()
    let pure = PureRecoveryStore()

    // Auto-Organized Drop Shelf & Floating Screenshots
    var shelfItems: [ShelfItem] = []
    var shelfCategory: ShelfCategory = .all
    var justCopiedID: UUID? = nil
    var isDropTargeted: Bool = false
    var isScreenshotLandingGlow: Bool = false
    var shelfNow: Date = Date()

    // 20-second Quick-Copy Strip under collapsed main top notch
    var quickNotchScreenshotID: UUID? = nil
    var quickNotchScreenshotExpiresAt: Date? = nil

    var activeQuickNotchScreenshot: ShelfItem? {
        guard let id = quickNotchScreenshotID,
              let exp = quickNotchScreenshotExpiresAt,
              exp > shelfNow else { return nil }
        return shelfItems.first { $0.id == id }
    }

    var quickNotchRemainingSeconds: Int {
        guard let exp = quickNotchScreenshotExpiresAt else { return 0 }
        return max(0, Int(ceil(exp.timeIntervalSince(shelfNow))))
    }

    var quickNotchRemainingFraction: Double {
        guard let exp = quickNotchScreenshotExpiresAt else { return 0 }
        let secs = max(0, exp.timeIntervalSince(shelfNow))
        return min(1.0, secs / Self.topNotchQuickBarTTLSeconds)
    }

    func dismissQuickNotchScreenshot() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            quickNotchScreenshotID = nil
            quickNotchScreenshotExpiresAt = nil
        }
    }

    // Prevents 2-finger page swiping while user is scrolling a horizontal strip (Music / Bar / Tags)
    var isHoveringHorizontalScrollRow: Bool = false

    var activeFloatingScreenshotsCount: Int {
        shelfItems.filter { $0.isImage && $0.expiresAt != nil && !$0.isPinned }.count
    }

    var filteredShelfItems: [ShelfItem] {
        let sorted = shelfItems.sorted { $0.createdAt > $1.createdAt }
        switch shelfCategory {
        case .all:
            return sorted
        case .screenshots:
            return sorted.filter { $0.isImage }
        case .files:
            return sorted.filter {
                if case .file = $0.kind { return true }
                return false
            }
        case .clips:
            return sorted.filter {
                if case .text = $0.kind { return true }
                return false
            }
        }
    }

    // Internal monitors
    private var pasteboardTimer: Timer?
    private var screenshotWatchTimer: Timer?
    private var countdownTimer: Timer?
    private var cleanupTimer: Timer?
    private var lastChangeCount: Int = NSPasteboard.general.changeCount
    private var seenScreenshotPaths: Set<String> = []
    private var pendingMacFolderCleanups: [(dir: URL, canonicalName: String, until: Date)] = []
    private var hasSwipedThisGesture: Bool = false
    private var scrollAccumX: CGFloat = 0.0
    private var swipeCooldownUntil: Double = 0.0
    private var landingGlowWorkItem: DispatchWorkItem?
    @ObservationIgnored nonisolated(unsafe) private var scrollMonitor: Any?

    /// Closure checked before handling two-finger swipes (only swipe pages while expanded notch is visible)
    @ObservationIgnored var isExpandedProvider: (() -> Bool)?

    private var shelfDirectoryURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("NotchSprout/Shelf", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var watchedScreenshotDirectories: [URL] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        var dirs: [URL] = []

        // 1. User's custom macOS screenshot location (if configured in com.apple.screencapture)
        if let customPath = UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "location"),
           !customPath.isEmpty {
            let expanded = (customPath as NSString).expandingTildeInPath
            let url = URL(fileURLWithPath: expanded, isDirectory: true)
            if fm.fileExists(atPath: url.path) {
                dirs.append(url)
            }
        }

        // 2. Standard macOS Desktop & Pictures/Screenshots folders
        let desktop = home.appendingPathComponent("Desktop", isDirectory: true)
        if !dirs.contains(desktop), fm.fileExists(atPath: desktop.path) {
            dirs.append(desktop)
        }
        let picShots = home.appendingPathComponent("Pictures/Screenshots", isDirectory: true)
        if !dirs.contains(picShots), fm.fileExists(atPath: picShots.path) {
            dirs.append(picShots)
        }
        return dirs
    }

    init() {
        restoreSavedShelfFiles()
        purgeExpiredShelfItems()
        snapshotExistingScreenshots()
        if let current = NSPasteboard.general.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
           !current.isEmpty {
            shelfItems.append(ShelfItem(kind: .text(current)))
        }
        shelfItems.sort { $0.createdAt > $1.createdAt }
        startMonitors()
    }

    deinit {
        if let scrollMonitor {
            NSEvent.removeMonitor(scrollMonitor)
        }
    }

    private func restoreSavedShelfFiles() {
        let fm = FileManager.default
        let cutoff = Date().addingTimeInterval(-Self.defaultFileTTLSeconds)
        guard let urls = try? fm.contentsOfDirectory(at: shelfDirectoryURL, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles]) else {
            return
        }
        let sorted = urls.sorted { a, b in
            let da = (try? a.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
            let db = (try? b.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
            return da > db
        }
        for url in sorted {
            let created = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date()
            if created < cutoff {
                try? fm.removeItem(at: url)
                continue
            }
            // Don't resurrect expired 2-minute auto-captured floating screenshots across app restarts
            if url.lastPathComponent.hasPrefix("FloatShot_") && Date().timeIntervalSince(created) >= Self.floatingScreenshotTTLSeconds {
                try? fm.removeItem(at: url)
                continue
            }
            let ext = url.pathExtension.lowercased()
            let isImg = ["png", "jpg", "jpeg", "tiff", "heic", "webp", "gif"].contains(ext)
            let isFloat = url.lastPathComponent.hasPrefix("FloatShot_")
            let item = ShelfItem(
                kind: isImg
                    ? .image(fileURL: url, title: Self.prettyScreenshotTitle(from: url.lastPathComponent), isOwnedTempFile: true)
                    : .file(fileURL: url, title: url.lastPathComponent, isOwnedTempFile: true),
                createdAt: created,
                expiresAt: isFloat ? created.addingTimeInterval(Self.floatingScreenshotTTLSeconds) : nil,
                isPinned: !isFloat
            )
            shelfItems.append(item)
        }
    }

    private func canonicalScreenshotKey(for url: URL) -> String {
        let rawName = url.lastPathComponent
        let cleanName = rawName.hasPrefix(".") ? String(rawName.dropFirst()) : rawName
        return url.deletingLastPathComponent().path + "/" + cleanName
    }

    private func snapshotExistingScreenshots() {
        let fm = FileManager.default
        for dir in watchedScreenshotDirectories {
            guard let urls = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: []) else { continue }
            for url in urls {
                seenScreenshotPaths.insert(canonicalScreenshotKey(for: url))
            }
        }
    }

    private func startMonitors() {
        let pbTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pollClipboard()
            }
        }
        RunLoop.main.add(pbTimer, forMode: .common)
        pasteboardTimer = pbTimer

        let shotTimer = Timer.scheduledTimer(withTimeInterval: 0.20, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pollScreenshotFolders()
            }
        }
        RunLoop.main.add(shotTimer, forMode: .common)
        screenshotWatchTimer = shotTimer

        let tickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickFloatingExpirations()
            }
        }
        RunLoop.main.add(tickTimer, forMode: .common)
        countdownTimer = tickTimer

        let cleanTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.purgeExpiredShelfItems()
            }
        }
        RunLoop.main.add(cleanTimer, forMode: .common)
        cleanupTimer = cleanTimer

        // Bulletproof 1-step two-finger horizontal trackpad swipe (never skips a page!)
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handleScrollWheel(event)
            }
            return event
        }
    }

    /// Watches macOS screenshot directories (including hidden `.Screenshot ...` temp files written immediately
    /// while macOS's floating thumbnail is still visible!) so winged flight launches right away without a 5-second wait.
    private func pollScreenshotFolders() {
        let fm = FileManager.default
        let now = Date()
        let allowedExts: Set<String> = ["png", "jpg", "jpeg", "heic", "tiff"]

        // Sweep any leftover screenshot files macOS may flush after its 5s floating thumbnail closes
        if !pendingMacFolderCleanups.isEmpty {
            for entry in pendingMacFolderCleanups {
                let visibleURL = entry.dir.appendingPathComponent(entry.canonicalName)
                let hiddenURL = entry.dir.appendingPathComponent(".\(entry.canonicalName)")
                if fm.fileExists(atPath: visibleURL.path) {
                    try? fm.removeItem(at: visibleURL)
                }
                if fm.fileExists(atPath: hiddenURL.path) {
                    try? fm.removeItem(at: hiddenURL)
                }
            }
            pendingMacFolderCleanups.removeAll { $0.until <= now }
        }

        for dir in watchedScreenshotDirectories {
            let isDedicatedShotsDir = dir.lastPathComponent.lowercased().contains("screenshot")
            guard let urls = try? fm.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.creationDateKey, .contentModificationDateKey, .fileSizeKey],
                options: []
            ) else { continue }

            for url in urls {
                let key = canonicalScreenshotKey(for: url)
                if seenScreenshotPaths.contains(key) { continue }

                let rawName = url.lastPathComponent
                let cleanName = rawName.hasPrefix(".") ? String(rawName.dropFirst()) : rawName
                let ext = url.pathExtension.lowercased()
                guard allowedExts.contains(ext) else {
                    seenScreenshotPaths.insert(key)
                    continue
                }

                let lower = cleanName.lowercased()
                let looksLikeScreenshot = isDedicatedShotsDir
                    || lower.hasPrefix("screenshot")
                    || lower.hasPrefix("screen shot")
                    || lower.hasPrefix("cleanshot")
                    || lower.contains("capture")

                guard looksLikeScreenshot else {
                    seenScreenshotPaths.insert(key)
                    continue
                }

                let values = try? url.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey, .fileSizeKey])
                let fileSize = values?.fileSize ?? 0
                // Wait briefly until macOS finishes writing bytes into the file
                guard fileSize > 256 else { continue }

                let created = values?.creationDate ?? values?.contentModificationDate ?? now
                guard now.timeIntervalSince(created) <= 15.0 else {
                    seenScreenshotPaths.insert(key)
                    continue
                }

                guard let img = NSImage(contentsOf: url),
                      let tiff = img.tiffRepresentation,
                      let rep = NSBitmapImageRep(data: tiff),
                      let png = rep.representation(using: .png, properties: [:]) else {
                    continue
                }

                seenScreenshotPaths.insert(key)
                captureFloatingScreenshot(pngData: png, previewImage: img, displayTitle: Self.prettyScreenshotTitle(from: cleanName))

                // Never leave screenshots sitting in Mac folders (Desktop / Pictures/Screenshots): remove immediately & sweep for 12s
                try? fm.removeItem(at: url)
                pendingMacFolderCleanups.append((dir: dir, canonicalName: cleanName, until: now.addingTimeInterval(12.0)))
            }
        }
    }

    private func tickFloatingExpirations() {
        let now = Date()
        let hasQuickBar = (quickNotchScreenshotExpiresAt != nil)
        let hasExpiring = shelfItems.contains { $0.expiresAt != nil && !$0.isPinned }
        guard hasQuickBar || hasExpiring else { return }

        shelfNow = now

        if let quickExp = quickNotchScreenshotExpiresAt, quickExp <= now {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                quickNotchScreenshotID = nil
                quickNotchScreenshotExpiresAt = nil
            }
        }

        let expired = shelfItems.filter { item in
            guard !item.isPinned, let exp = item.expiresAt else { return false }
            return exp <= now
        }
        guard !expired.isEmpty else { return }
        let expiredIDs = Set(expired.map(\.id))
        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            shelfItems.removeAll { expiredIDs.contains($0.id) }
        }
        for item in expired {
            cleanupOwnedFile(for: item)
        }
    }

    private func captureFloatingScreenshot(pngData: Data, previewImage: NSImage, displayTitle: String) {
        let stamp = Self.shortTimestamp()
        let filename = "FloatShot_\(stamp).png"
        let destURL = shelfDirectoryURL.appendingPathComponent(filename)
        do {
            try pngData.write(to: destURL, options: .atomic)
            let now = Date()
            let item = ShelfItem(
                kind: .image(fileURL: destURL, title: displayTitle, isOwnedTempFile: true),
                createdAt: now,
                expiresAt: now.addingTimeInterval(Self.floatingScreenshotTTLSeconds),
                isPinned: false
            )
            // Fly the screenshot with realistic wings straight into the Notch!
            WingedScreenshotFlightController.shared.flyScreenshotToNotch(image: previewImage) { [weak self] in
                guard let self else { return }
                let arrivedNow = Date()
                withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
                    self.shelfItems.insert(item, at: 0)
                    self.shelfNow = arrivedNow
                    self.quickNotchScreenshotID = item.id
                    self.quickNotchScreenshotExpiresAt = arrivedNow.addingTimeInterval(Self.topNotchQuickBarTTLSeconds)
                    self.trimShelfIfNeeded()
                }
                self.triggerNotchCatchGlow()
            }
        } catch {}
    }

    private func triggerNotchCatchGlow() {
        landingGlowWorkItem?.cancel()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            isScreenshotLandingGlow = true
        }
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor [weak self] in
                withAnimation(.easeOut(duration: 0.45)) {
                    self?.isScreenshotLandingGlow = false
                }
            }
        }
        landingGlowWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95, execute: work)
    }

    private func handleScrollWheel(_ event: NSEvent) {
        guard isExpandedProvider?() == true else { return }
        guard !isHoveringHorizontalScrollRow else { return }

        if event.phase == .began {
            hasSwipedThisGesture = false
            scrollAccumX = 0
        } else if event.phase == .ended || event.phase == .cancelled {
            hasSwipedThisGesture = false
            scrollAccumX = 0
            return
        }

        guard event.momentumPhase.isEmpty else { return }
        guard !hasSwipedThisGesture else { return }
        guard abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) * 1.35 else { return }

        let now = Date.timeIntervalSinceReferenceDate
        guard now >= swipeCooldownUntil else { return }

        scrollAccumX += event.scrollingDeltaX
        if abs(scrollAccumX) >= 26 {
            let goingRight = scrollAccumX < 0
            let all = NotchPortalPage.allCases
            if let idx = all.firstIndex(of: activePage) {
                let nextIdx = goingRight ? min(all.count - 1, idx + 1) : max(0, idx - 1)
                if nextIdx != idx {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                        activePage = all[nextIdx]
                    }
                }
            }
            hasSwipedThisGesture = true
            scrollAccumX = 0
            swipeCooldownUntil = now + 0.28
        }
    }

    private func pollClipboard() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        // 1. Automatically capture copied screenshots / images with realistic winged flight + 2-min auto-vanish!
        if let img = NSImage(pasteboard: pb),
           let tiff = img.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            captureFloatingScreenshot(pngData: png, previewImage: img, displayTitle: "Screenshot · \(Self.prettyClockTime())")
            return
        }

        // 2. Automatically capture copied text clips (newest first!)
        guard let raw = pb.string(forType: .string) else { return }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        shelfItems.removeAll { item in
            if case .text(let s) = item.kind { return s == trimmed }
            return false
        }
        shelfItems.insert(ShelfItem(kind: .text(trimmed), createdAt: Date()), at: 0)
        trimShelfIfNeeded()
    }

    /// Handles dropping screenshots, images, files, or text onto the notch.
    func handleDrop(providers: [NSItemProvider]) -> Bool {
        var accepted = false
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                accepted = true
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { [weak self] item, _ in
                    let url: URL?
                    if let data = item as? Data {
                        url = URL(dataRepresentation: data, relativeTo: nil)
                    } else if let directURL = item as? URL {
                        url = directURL
                    } else {
                        url = nil
                    }
                    guard let sourceURL = url else { return }
                    Task { @MainActor [weak self] in
                        self?.ingestDroppedFile(sourceURL)
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                accepted = true
                provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { [weak self] data, _ in
                    guard let data, let img = NSImage(data: data),
                          let tiff = img.tiffRepresentation,
                          let rep = NSBitmapImageRep(data: tiff),
                          let png = rep.representation(using: .png, properties: [:]) else { return }
                    Task { @MainActor [weak self] in
                        self?.captureFloatingScreenshot(pngData: png, previewImage: img, displayTitle: "Screenshot · \(Self.prettyClockTime())")
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.utf8PlainText.identifier) {
                accepted = true
                provider.loadItem(forTypeIdentifier: UTType.utf8PlainText.identifier, options: nil) { [weak self] item, _ in
                    let text = (item as? String) ?? (item as? Data).flatMap { String(data: $0, encoding: .utf8) }
                    guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return }
                    if trimmed.hasPrefix("qn-") { return }
                    Task { @MainActor [weak self] in
                        self?.shelfItems.insert(ShelfItem(kind: .text(trimmed), createdAt: Date()), at: 0)
                        self?.trimShelfIfNeeded()
                    }
                }
            }
        }
        if accepted {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                activePage = .clipboard
            }
        }
        return accepted
    }

    private func ingestDroppedFile(_ sourceURL: URL) {
        let fm = FileManager.default
        let filename = sourceURL.lastPathComponent
        let ext = sourceURL.pathExtension.lowercased()
        let isImg = ["png", "jpg", "jpeg", "tiff", "heic", "webp", "gif"].contains(ext)

        if sourceURL.deletingLastPathComponent() == shelfDirectoryURL { return }

        let destURL = shelfDirectoryURL.appendingPathComponent("\(Self.shortTimestamp())_\(filename)")
        let lowerName = filename.lowercased()
        let isDesktopScreenshot = sourceURL.path.contains("/Desktop/") && (lowerName.hasPrefix("screenshot") || lowerName.hasPrefix("screen shot"))

        do {
            if isDesktopScreenshot {
                try fm.moveItem(at: sourceURL, to: destURL)
            } else {
                try fm.copyItem(at: sourceURL, to: destURL)
            }
            let item = ShelfItem(
                kind: isImg
                    ? .image(fileURL: destURL, title: Self.prettyScreenshotTitle(from: filename), isOwnedTempFile: true)
                    : .file(fileURL: destURL, title: filename, isOwnedTempFile: true),
                createdAt: Date(),
                expiresAt: isImg ? Date().addingTimeInterval(Self.floatingScreenshotTTLSeconds) : nil,
                isPinned: !isImg
            )
            shelfItems.insert(item, at: 0)
            trimShelfIfNeeded()
        } catch {}
    }

    func togglePin(for itemID: UUID) {
        guard let idx = shelfItems.firstIndex(where: { $0.id == itemID }) else { return }
        withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
            if shelfItems[idx].isPinned {
                shelfItems[idx].isPinned = false
                if shelfItems[idx].isImage {
                    shelfItems[idx].expiresAt = Date().addingTimeInterval(Self.floatingScreenshotTTLSeconds)
                }
            } else {
                shelfItems[idx].isPinned = true
                shelfItems[idx].expiresAt = nil
            }
        }
    }

    func purgeExpiredShelfItems() {
        let now = Date()
        let cutoff = now.addingTimeInterval(-Self.defaultFileTTLSeconds)
        let expired = shelfItems.filter { item in
            if !item.isPinned, let exp = item.expiresAt {
                return exp <= now
            }
            return item.createdAt < cutoff
        }
        guard !expired.isEmpty else { return }
        let expiredIDs = Set(expired.map(\.id))
        shelfItems.removeAll { expiredIDs.contains($0.id) }
        for item in expired {
            cleanupOwnedFile(for: item)
        }
    }

    private func trimShelfIfNeeded() {
        while shelfItems.count > 24 {
            let removed = shelfItems.removeLast()
            cleanupOwnedFile(for: removed)
        }
    }

    func sendShelfItemToActiveNote(_ item: ShelfItem) {
        switch item.kind {
        case .image(let url, _, _):
            quickNotes.insertImageIntoActiveNote(url: url)
        case .file(let url, _, _):
            if let folderID = quickNotes.selectedFolderID ?? quickNotes.folders.first?.id {
                quickNotes.attachExternalFile(url, toFolderID: folderID)
            }
        case .text(let s):
            quickNotes.insertTextIntoActiveNote(s)
        }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            activePage = .notes
        }
    }

    func remainingTimeLabel(for item: ShelfItem) -> String {
        if item.isPinned { return "Pinned" }
        if let exp = item.expiresAt {
            let secs = max(0, Int(ceil(exp.timeIntervalSince(shelfNow))))
            if secs >= 3600 {
                let h = secs / 3600
                let m = (secs % 3600) / 60
                return "\(h)h \(m)m"
            } else if secs >= 60 {
                let m = secs / 60
                return "\(m)m left"
            } else {
                return String(format: "0:%02d", secs)
            }
        }
        let remaining = Self.defaultFileTTLSeconds - shelfNow.timeIntervalSince(item.createdAt)
        if remaining <= 3600 { return "<1h left" }
        let hrs = Int(ceil(remaining / 3600.0))
        return "\(hrs)h left"
    }

    func remainingFraction(for item: ShelfItem) -> Double {
        guard !item.isPinned, let exp = item.expiresAt else { return 1.0 }
        let secs = max(0, exp.timeIntervalSince(shelfNow))
        return min(1.0, secs / Self.floatingScreenshotTTLSeconds)
    }

    func copyItemToClipboard(_ item: ShelfItem) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.kind {
        case .image(let url, _, _):
            if let img = NSImage(contentsOf: url) {
                pb.writeObjects([img, url as NSURL])
            } else {
                pb.writeObjects([url as NSURL])
            }
        case .file(let url, _, _):
            pb.writeObjects([url as NSURL])
        case .text(let s):
            pb.setString(s, forType: .string)
        }
        lastChangeCount = pb.changeCount
        justCopiedID = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            if self?.justCopiedID == item.id {
                self?.justCopiedID = nil
            }
        }
        if quickNotchScreenshotID == item.id {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) { [weak self] in
                if self?.quickNotchScreenshotID == item.id {
                    self?.dismissQuickNotchScreenshot()
                }
            }
        }
    }

    func deleteShelfItem(_ item: ShelfItem) {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
            shelfItems.removeAll { $0.id == item.id }
            if quickNotchScreenshotID == item.id {
                quickNotchScreenshotID = nil
                quickNotchScreenshotExpiresAt = nil
            }
        }
        cleanupOwnedFile(for: item)
    }

    func clearAllShelfItems() {
        let old = shelfItems
        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
            shelfItems.removeAll()
            quickNotchScreenshotID = nil
            quickNotchScreenshotExpiresAt = nil
        }
        for item in old {
            cleanupOwnedFile(for: item)
        }
    }

    private func cleanupOwnedFile(for item: ShelfItem) {
        switch item.kind {
        case .image(let url, _, true), .file(let url, _, true):
            try? FileManager.default.removeItem(at: url)
        default:
            break
        }
    }

    private static func shortTimestamp() -> String {
        let f = DateFormatter()
        f.dateFormat = "HHmmss"
        return f.string(from: Date())
    }

    private static func prettyClockTime() -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: Date())
    }

    private static func prettyScreenshotTitle(from filename: String) -> String {
        if filename.hasPrefix("FloatShot_") || filename.lowercased().hasPrefix("screenshot") {
            return "Screenshot · \(prettyClockTime())"
        }
        return (filename as NSString).deletingPathExtension
    }
}

/// Ultra-minimal centered icon pill indicator bar (Focus · Screenshots & Shelf · Quick Notes · Tasks · PURE)
struct NotchPortalTabBar: View {
    var portal: NotchPortalStore

    var body: some View {
        HStack(spacing: 6) {
            ForEach(NotchPortalPage.allCases) { page in
                let active = portal.activePage == page
                let showShotBadge = (page == .clipboard && portal.activeFloatingScreenshotsCount > 0 && !active)

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        portal.activePage = page
                    }
                } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: page.icon)
                            .font(.system(size: active ? 9.5 : 8.5, weight: .semibold))
                            .foregroundStyle(active ? .black : .white.opacity(0.50))
                            .frame(width: active ? 28 : 20, height: 18)
                            .background(
                                active ? Color.white.opacity(0.92) : Color.white.opacity(0.08),
                                in: Capsule()
                            )

                        if showShotBadge {
                            Circle()
                                .fill(Color(red: 0.44, green: 0.92, blue: 0.98))
                                .frame(width: 5.5, height: 5.5)
                                .offset(x: 1, y: -1)
                        }
                    }
                }
                .buttonStyle(.plain)
                .help(page.title)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 14)
        .padding(.bottom, 3)
    }
}

/// Page 2 of Notch Portal: Elevated Floating Screenshots Gallery & Auto-Organized Drop Shelf
struct NotchClipboardPortalView: View {
    var portal: NotchPortalStore

    private let cyanAccent = Color(red: 0.44, green: 0.92, blue: 0.98)
    private let limeAccent = Color(red: 0.56, green: 0.92, blue: 0.34)

    var body: some View {
        let visibleItems = portal.filteredShelfItems
        let imageItems = visibleItems.filter { $0.isImage }
        let otherItems = visibleItems.filter { !$0.isImage }

        VStack(alignment: .leading, spacing: 7) {
            // Clean segmented header + live 2-minute floating indicator
            HStack(spacing: 5) {
                HStack(spacing: 2) {
                    ForEach(ShelfCategory.allCases) { cat in
                        let active = portal.shelfCategory == cat
                        let hasLiveShot = (cat == .screenshots && portal.activeFloatingScreenshotsCount > 0)

                        Button {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                                portal.shelfCategory = cat
                            }
                        } label: {
                            HStack(spacing: 3.5) {
                                Text(cat.rawValue)
                                    .font(.system(size: 9.0, weight: active ? .bold : .medium, design: .rounded))
                                if hasLiveShot {
                                    Circle()
                                        .fill(active ? .black.opacity(0.75) : cyanAccent)
                                        .frame(width: 4.5, height: 4.5)
                                }
                            }
                            .foregroundStyle(active ? .black : .white.opacity(0.68))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.2)
                            .background(active ? Color.white.opacity(0.94) : Color.clear, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(Color.white.opacity(0.06), in: Capsule())

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "wind")
                        .font(.system(size: 8.2, weight: .semibold))
                        .foregroundStyle(cyanAccent.opacity(0.85))
                    Text("24h auto-clean")
                        .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.46))
                }

                if !portal.shelfItems.isEmpty {
                    Button("Clear") {
                        portal.clearAllShelfItems()
                    }
                    .font(.system(size: 8.4, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
                    .buttonStyle(.plain)
                }
            }

            if visibleItems.isEmpty {
                VStack(spacing: 7) {
                    ZStack {
                        Circle()
                            .fill(cyanAccent.opacity(portal.isDropTargeted ? 0.18 : 0.08))
                            .frame(width: 44, height: 44)
                        Image(systemName: "sparkles")
                            .font(.system(size: 18, weight: .light))
                            .foregroundStyle(portal.isDropTargeted ? cyanAccent : .white.opacity(0.55))
                    }
                    Text("Take a screenshot — it flies right here")
                        .font(.system(size: 11.2, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(portal.isDropTargeted ? 0.96 : 0.78))
                    Text("Stays for 24 hours to copy or drag out · Auto-deletes after 24h")
                        .font(.system(size: 9.0, design: .rounded))
                        .foregroundStyle(.white.opacity(0.44))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 298)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(portal.isDropTargeted ? cyanAccent.opacity(0.10) : Color.white.opacity(0.032))
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .strokeBorder(
                                    portal.isDropTargeted ? cyanAccent.opacity(0.65) : Color.white.opacity(0.10),
                                    style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                                )
                        )
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        // Visual Floating Screenshot Gallery (2-column glass preview cards!)
                        if !imageItems.isEmpty {
                            let columns = [
                                GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8)
                            ]
                            LazyVGrid(columns: columns, spacing: 8) {
                                ForEach(imageItems) { item in
                                    FloatingScreenshotCardView(item: item, portal: portal)
                                }
                            }
                        }

                        // Compact Files & Text Clips list below screenshots
                        if !otherItems.isEmpty {
                            if !imageItems.isEmpty {
                                Text("FILES & CLIPS")
                                    .font(.system(size: 7.8, weight: .bold, design: .rounded))
                                    .tracking(0.6)
                                    .foregroundStyle(.white.opacity(0.36))
                                    .padding(.horizontal, 2)
                                    .padding(.top, 2)
                            }
                            LazyVStack(spacing: 5.5) {
                                ForEach(otherItems) { item in
                                    ShelfItemRowView(item: item, portal: portal)
                                }
                            }
                        }
                    }
                    .padding(4)
                }
                .frame(height: 298)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(portal.isDropTargeted ? cyanAccent.opacity(0.08) : Color.white.opacity(0.025))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(
                                    portal.isDropTargeted ? cyanAccent.opacity(0.65) : Color.white.opacity(0.07),
                                    lineWidth: 0.9
                                )
                        )
                )
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
    }
}

/// Gorgeous floating glass screenshot preview card:
/// Crisp large thumbnail, live 2-minute circular countdown badge, drag-out anywhere, 1-tap Copy, Pin, Send to Note, and Delete.
struct FloatingScreenshotCardView: View {
    let item: ShelfItem
    var portal: NotchPortalStore

    private let limeAccent = Color(red: 0.56, green: 0.92, blue: 0.34)
    private let cyanAccent = Color(red: 0.44, green: 0.92, blue: 0.98)
    private let amberAccent = Color(red: 1.0, green: 0.76, blue: 0.28)

    var body: some View {
        let isCopied = (portal.justCopiedID == item.id)
        let frac = portal.remainingFraction(for: item)
        let isUrgent = (!item.isPinned && item.expiresAt != nil && frac <= (1.0 / 24.0))
        let ringColor: Color = item.isPinned ? amberAccent : (isUrgent ? amberAccent : cyanAccent)

        VStack(spacing: 0) {
            // Top Preview Image with Floating Countdown Pill
            ZStack(alignment: .topTrailing) {
                if case .image(let url, _, _) = item.kind, let nsImg = NSImage(contentsOf: url) {
                    Image(nsImage: nsImg)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 92)
                        .frame(maxWidth: .infinity)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 92)
                        .overlay(
                            Image(systemName: "photo")
                                .font(.system(size: 18))
                                .foregroundStyle(.white.opacity(0.35))
                        )
                }

                // Subtle top scrim for legible badge
                LinearGradient(
                    colors: [Color.black.opacity(0.45), .clear],
                    startPoint: .top,
                    endPoint: .center
                )
                .frame(height: 40)

                // Live 2-Minute Countdown Ring Pill (or Pinned badge)
                HStack(spacing: 4) {
                    if item.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 7.5, weight: .bold))
                            .foregroundStyle(amberAccent)
                    } else {
                        ZStack {
                            Circle()
                                .stroke(Color.white.opacity(0.22), lineWidth: 1.6)
                            Circle()
                                .trim(from: 0, to: frac)
                                .stroke(ringColor, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .frame(width: 10, height: 10)
                    }

                    Text(portal.remainingTimeLabel(for: item))
                        .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.95))
                }
                .padding(.horizontal, 6.5)
                .padding(.vertical, 3)
                .background(Color.black.opacity(0.68), in: Capsule())
                .overlay(Capsule().strokeBorder(ringColor.opacity(0.45), lineWidth: 0.65))
                .padding(6)
            }

            // Frosted Action Strip
            HStack(spacing: 4) {
                // 1-tap Copy pill
                Button {
                    portal.copyItemToClipboard(item)
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc.fill")
                            .font(.system(size: 8.4, weight: .bold))
                        Text(isCopied ? "Copied" : "Copy")
                            .font(.system(size: 8.8, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(isCopied ? .black : .white.opacity(0.92))
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 4)
                    .background(
                        isCopied ? limeAccent : Color.white.opacity(0.11),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)

                Spacer(minLength: 2)

                // Pin / Unpin (keeps permanently or returns to 2m float)
                Button {
                    portal.togglePin(for: item.id)
                } label: {
                    Image(systemName: item.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 8.6, weight: .semibold))
                        .foregroundStyle(item.isPinned ? amberAccent : .white.opacity(0.55))
                        .frame(width: 21, height: 21)
                        .background(
                            item.isPinned ? amberAccent.opacity(0.14) : Color.white.opacity(0.06),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .help(item.isPinned ? "Pinned (tap to auto-vanish in 24h)" : "Pin to keep permanently")

                // Send to Quick Note
                Button {
                    portal.sendShelfItemToActiveNote(item)
                } label: {
                    Image(systemName: "note.text.badge.plus")
                        .font(.system(size: 8.6, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.62))
                        .frame(width: 21, height: 21)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Insert into Quick Note")

                // Dismiss / Delete
                Button {
                    portal.deleteShelfItem(item)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.0, weight: .bold))
                        .foregroundStyle(.white.opacity(0.46))
                        .frame(width: 20, height: 20)
                        .background(Color.white.opacity(0.05), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Remove screenshot")
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.045))
        }
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(
                    isCopied ? limeAccent.opacity(0.65) : ringColor.opacity(0.24),
                    lineWidth: 0.9
                )
        )
        .shadow(color: Color.black.opacity(0.28), radius: 6, y: 3)
        .onDrag {
            if case .image(let url, _, _) = item.kind {
                return NSItemProvider(contentsOf: url) ?? NSItemProvider(object: url as NSURL)
            }
            return NSItemProvider()
        }
    }
}

/// Individual Shelf row for Files & Text Clips.
struct ShelfItemRowView: View {
    let item: ShelfItem
    var portal: NotchPortalStore

    var body: some View {
        let isCopied = portal.justCopiedID == item.id

        HStack(spacing: 8) {
            thumbnailView

            VStack(alignment: .leading, spacing: 2) {
                Text(item.displayTitle)
                    .font(.system(size: 10.4, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)

                Text(subtitleText)
                    .font(.system(size: 8.4, weight: .medium, design: .rounded))
                    .foregroundStyle(isCopied ? Color(red: 0.45, green: 0.94, blue: 0.52) : .white.opacity(0.42))
            }

            Spacer(minLength: 4)

            Button {
                portal.sendShelfItemToActiveNote(item)
            } label: {
                Image(systemName: "note.text.badge.plus")
                    .font(.system(size: 9.2, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.68))
                    .frame(width: 23, height: 21)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
            .help("Insert into Quick Note")

            Button {
                portal.copyItemToClipboard(item)
            } label: {
                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 9.8, weight: .semibold))
                    .foregroundStyle(isCopied ? Color(red: 0.45, green: 0.94, blue: 0.52) : .white.opacity(0.75))
                    .frame(width: 23, height: 21)
                    .background(Color.white.opacity(isCopied ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
            .help("Copy")

            Button {
                portal.deleteShelfItem(item)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 9.2, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.50))
                    .frame(width: 21, height: 21)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
            .help("Delete")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            isCopied ? Color(red: 0.45, green: 0.94, blue: 0.52).opacity(0.12) : Color.white.opacity(0.05),
            in: RoundedRectangle(cornerRadius: 9)
        )
        .onDrag {
            switch item.kind {
            case .image(let url, _, _), .file(let url, _, _):
                return NSItemProvider(contentsOf: url) ?? NSItemProvider(object: url as NSURL)
            case .text(let s):
                return NSItemProvider(object: s as NSString)
            }
        }
    }

    @ViewBuilder
    private var thumbnailView: some View {
        switch item.kind {
        case .image(let url, _, _):
            if let nsImg = NSImage(contentsOf: url) {
                Image(nsImage: nsImg)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 34, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.65))
                    .frame(width: 34, height: 24)
            }
        case .file:
            Image(systemName: "doc.fill")
                .font(.system(size: 12.5))
                .foregroundStyle(Color(red: 0.58, green: 0.80, blue: 1.0))
                .frame(width: 28, height: 24)
                .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 5))
        case .text:
            Image(systemName: "text.quote")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.62))
                .frame(width: 26, height: 24)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 5))
        }
    }

    private var subtitleText: String {
        if portal.justCopiedID == item.id { return "Copied!" }
        let ttl = portal.remainingTimeLabel(for: item)
        switch item.kind {
        case .image: return "Screenshot · \(ttl)"
        case .file:  return "File · \(ttl)"
        case .text:  return "Clip · \(ttl)"
        }
    }
}
