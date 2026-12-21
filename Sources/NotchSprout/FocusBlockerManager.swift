import AppKit
import Foundation
import Observation
import SwiftUI
import UniformTypeIdentifiers

enum StudyDestinationMode: String, CaseIterable, Identifiable {
    case chromeURL = "Study Website (Chrome)"
    case app = "Study App on Mac"
    case dashboard = "NotchSprout Dashboard"

    var id: String { rawValue }
}

struct BrowserProfileOption: Identifiable, Hashable {
    let id: String
    let displayName: String
}

private struct BrowserTabInfo: Sendable {
    let url: String
    let title: String
    let permissionDenied: Bool
}

private final class BlockerOverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
@Observable
final class FocusBlockerManager {
    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "NotchSprout.StrictBlockerEnabled")
            if isEnabled {
                startMonitoring()
            } else {
                stopMonitoring()
                hideBlockOverlay(animated: true)
            }
        }
    }

    var customKeywordsText: String {
        didSet {
            UserDefaults.standard.set(customKeywordsText, forKey: "NotchSprout.CustomAllowedKeywords")
        }
    }

    var destinationModeRaw: String {
        didSet { UserDefaults.standard.set(destinationModeRaw, forKey: "NotchSprout.DestinationMode") }
    }
    var destinationURL: String {
        didSet { UserDefaults.standard.set(destinationURL, forKey: "NotchSprout.DestinationURL") }
    }
    var selectedBrowserProfile: String {
        didSet { UserDefaults.standard.set(selectedBrowserProfile, forKey: "NotchSprout.ChromeProfile") }
    }
    var destinationAppPath: String {
        didSet { UserDefaults.standard.set(destinationAppPath, forKey: "NotchSprout.DestinationAppPath") }
    }
    var destinationAppName: String {
        didSet { UserDefaults.standard.set(destinationAppName, forKey: "NotchSprout.DestinationAppName") }
    }

    let browserProfileOptions: [BrowserProfileOption] = [
        BrowserProfileOption(id: "Default", displayName: "Default (Main)"),
        BrowserProfileOption(id: "Profile 1", displayName: "Profile 1"),
        BrowserProfileOption(id: "Profile 2", displayName: "Profile 2"),
        BrowserProfileOption(id: "Profile 3", displayName: "Profile 3"),
        BrowserProfileOption(id: "Profile 4", displayName: "Profile 4"),
        BrowserProfileOption(id: "Profile 5", displayName: "Profile 5"),
        BrowserProfileOption(id: "Profile 6", displayName: "Profile 6")
    ]

    var destinationMode: StudyDestinationMode {
        get { StudyDestinationMode(rawValue: destinationModeRaw) ?? .chromeURL }
        set { destinationModeRaw = newValue.rawValue }
    }

    var selectedProfileDisplayName: String {
        browserProfileOptions.first(where: { $0.id == selectedBrowserProfile })?.displayName ?? selectedBrowserProfile
    }

    var destinationSummaryLabel: String {
        switch destinationMode {
        case .chromeURL:
            let cleanHost = normalizedDestinationURL()?.host ?? destinationURL
            return "Opens \(cleanHost) in \(selectedProfileDisplayName)"
        case .app:
            return "Opens \(destinationAppName.isEmpty ? "Study App" : destinationAppName)"
        case .dashboard:
            return "Opens NotchSprout Study Dashboard"
        }
    }

    var isBlockingOverlayVisible: Bool = false
    var isPreviewMode: Bool = false
    var blockedAppName: String = ""
    var blockedDetail: String = ""
    var blockedReason: String = ""
    var lastCheckedApp: String = "NotchSprout"
    var lastCheckedDetail: String = "Ready to monitor"
    var lastCheckAllowed: Bool = true
    var blockedCountToday: Int = 0
    var permissionNeedsGrant: Bool = false

    var onReturnToStudy: (() -> Void)? = nil
    var shouldSuppressBlocking: (() -> Bool)? = nil

    private var blockedCountDayKey: String = ""
    private var monitorTimer: Timer?
    private var isPollingBrowser: Bool = false
    private var overlayWindows: [NSWindow] = []
    private var blockedAppPID: pid_t? = nil
    private var blockedAppBundleID: String? = nil
    private var graceUntil: Date = Date().addingTimeInterval(3.0)

    // Allowed macOS system & pure study reading/note apps (NO coding IDEs, terminals, social, or entertainment)
    private let allowedBundleIDs: Set<String> = [
        "com.local.NotchSprout",
        "com.apple.finder",
        "com.apple.systempreferences",
        "com.apple.SystemSettings",
        "com.apple.Spotlight",
        "com.apple.loginwindow",
        "com.apple.SecurityAgent",
        "com.apple.UserNotificationCenter",
        "com.apple.Preview",
        "com.apple.iBooksX",
        "com.apple.Notes",
        "com.apple.iWork.Pages",
        "com.microsoft.Word",
        "notion.id",
        "md.obsidian",
        "net.ankiweb.dtop",
        "com.readdle.PDFExpert-Mac",
        "com.goodnotesapp.x"
    ]

    private let browserBundleIDs: Set<String> = [
        "com.google.Chrome",
        "com.apple.Safari",
        "com.brave.Browser",
        "company.thebrowser.Browser"
    ]

    // Strictly allowed Bible / Christian study keywords & domains
    private let bibleKeywords: [String] = [
        "bible", "biblegateway", "youversion", "biblehub", "blueletterbible",
        "bibleproject", "gotquestions", "desiringgod", "thegospelcoalition",
        "christian", "christianity", "gospel", "jesus", "christ", "scripture",
        "psalm", "psalms", "proverbs", "genesis", "exodus", "leviticus",
        "deuteronomy", "joshua", "judges", "ruth", "samuel", "chronicles",
        "nehemiah", "esther", "ecclesiastes", "isaiah", "jeremiah", "ezekiel",
        "daniel", "matthew", "mark", "luke", "john", "acts", "romans",
        "corinthians", "galatians", "ephesians", "philippians", "colossians",
        "thessalonians", "timothy", "hebrews", "james", "peter", "revelation",
        "testament", "sermon", "worship", "devotional", "prayer", "church",
        "pastor", "theology", "apologetics", "hymn", "faith", "holy spirit",
        "biblestudy", "bible study", "verse of the day", "daily bread", "our daily bread"
    ]

    // Strictly allowed UPSC exam study keywords & domains
    private let upscKeywords: [String] = [
        "upsc", "ias", "ips", "ifs", "cse", "prelims", "mains", "csat", "pyq",
        "ncert", "laxmikanth", "laxmikant", "spectrum", "shankar ias", "shankarias",
        "ramesh singh", "polity", "economy", "economics", "geography", "history",
        "environment", "ecology", "current affairs", "editorial", "thehindu",
        "the hindu", "indianexpress", "indian express", "pib.gov", "prsindia",
        "visionias", "vision ias", "drishtiias", "drishti", "forumias",
        "insightsias", "insightsonindia", "vajiram", "nextias", "iasbaba",
        "mrunal", "sleepyclasses", "studyiq", "civilsdaily", "clearias", "pmfias",
        "sociology", "ethics", "gs1", "gs2", "gs3", "gs4", "capf", "epfo",
        "niti.gov", "rbi.org", "indiabudget", "economic survey", "union budget",
        "constitution of india", "yojana", "kurukshetra", "epw.in", "12am.study",
        "tutori", "notebooklm", "sansad", "loksabha", "rajyasabha", "onlyias",
        "pwonlyias", "edukemy", "rauias", "civil services", "sarkari", "upsc.gov",
        "spreadsheets", "apps script", "target tracker"
    ]

    init() {
        let savedEnabled = UserDefaults.standard.object(forKey: "NotchSprout.StrictBlockerEnabled") as? Bool ?? true
        self.isEnabled = savedEnabled
        self.customKeywordsText = UserDefaults.standard.string(forKey: "NotchSprout.CustomAllowedKeywords") ?? ""
        self.destinationModeRaw = UserDefaults.standard.string(forKey: "NotchSprout.DestinationMode") ?? StudyDestinationMode.chromeURL.rawValue
        self.destinationURL = UserDefaults.standard.string(forKey: "NotchSprout.DestinationURL") ?? "https://www.biblegateway.com"
        self.selectedBrowserProfile = UserDefaults.standard.string(forKey: "NotchSprout.ChromeProfile") ?? "Default"
        let defaultAppURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Preview")
        self.destinationAppPath = UserDefaults.standard.string(forKey: "NotchSprout.DestinationAppPath") ?? (defaultAppURL?.path ?? "")
        self.destinationAppName = UserDefaults.standard.string(forKey: "NotchSprout.DestinationAppName") ?? "Preview"
        let todayKey = Self.currentDayKey()
        self.blockedCountDayKey = todayKey
        self.blockedCountToday = UserDefaults.standard.integer(forKey: "NotchSprout.BlockedCount.\(todayKey)")
        if savedEnabled {
            startMonitoring()
        }
    }

    private static func currentDayKey() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }

    private func syncDayRolloverIfNeeded() {
        let todayKey = Self.currentDayKey()
        if blockedCountDayKey != todayKey {
            blockedCountDayKey = todayKey
            blockedCountToday = UserDefaults.standard.integer(forKey: "NotchSprout.BlockedCount.\(todayKey)")
        }
    }

    private func saveBlockedCount() {
        syncDayRolloverIfNeeded()
        UserDefaults.standard.set(blockedCountToday, forKey: "NotchSprout.BlockedCount.\(blockedCountDayKey)")
    }

    func chooseDestinationApp() {
        let panel = NSOpenPanel()
        panel.title = "Choose Your Study App"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.application]
        if panel.runModal() == .OK, let url = panel.url {
            destinationAppPath = url.path
            destinationAppName = url.deletingPathExtension().lastPathComponent
            destinationMode = .app
        }
    }

    func testOpenDestination() {
        let mode = destinationMode
        let targetURLString = normalizedDestinationURL()?.absoluteString ?? "https://www.biblegateway.com"
        let profileDir = selectedBrowserProfile.isEmpty ? "Default" : selectedBrowserProfile
        let appPath = destinationAppPath
        graceUntil = Date().addingTimeInterval(2.6)

        switch mode {
        case .chromeURL:
            if let chromeURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.Chrome") {
                let config = NSWorkspace.OpenConfiguration()
                config.activates = true
                config.createsNewApplicationInstance = false
                config.arguments = ["--profile-directory=\(profileDir)", targetURLString]
                NSWorkspace.shared.openApplication(at: chromeURL, configuration: config)
            } else if let url = URL(string: targetURLString) {
                NSWorkspace.shared.open(url)
            }
        case .app:
            let appURL = URL(fileURLWithPath: appPath)
            if !appPath.isEmpty && FileManager.default.fileExists(atPath: appPath) {
                let config = NSWorkspace.OpenConfiguration()
                config.activates = true
                NSWorkspace.shared.openApplication(at: appURL, configuration: config)
            } else {
                onReturnToStudy?()
            }
        case .dashboard:
            onReturnToStudy?()
        }
    }

    private func normalizedDestinationURL() -> URL? {
        let trimmed = destinationURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            return URL(string: trimmed)
        }
        return URL(string: "https://\(trimmed)")
    }

    private var destinationAppBundleID: String? {
        guard destinationMode == .app, !destinationAppPath.isEmpty else { return nil }
        return Bundle(path: destinationAppPath)?.bundleIdentifier
    }


    func startMonitoring() {
        stopMonitoring()
        monitorTimer = Timer.scheduledTimer(withTimeInterval: 1.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkActiveScreen()
            }
        }
        if let monitorTimer {
            RunLoop.main.add(monitorTimer, forMode: .common)
        }
    }

    func stopMonitoring() {
        monitorTimer?.invalidate()
        monitorTimer = nil
    }

    func requestBrowserPermissions() {
        Task.detached { [weak self] in
            let chromeRes = Self.queryBrowserTab(bundleID: "com.google.Chrome")
            let safariRes = Self.queryBrowserTab(bundleID: "com.apple.Safari")
            await MainActor.run {
                self?.permissionNeedsGrant = chromeRes.permissionDenied || safariRes.permissionDenied
            }
        }
    }

    func previewBlockScreen() {
        isPreviewMode = true
        blockedAppName = "Google Chrome"
        blockedDetail = "YouTube · Entertainment / Vlog"
        blockedReason = "Only UPSC Exam Study and Bible / Christian Study are allowed while Strict Focus Blocker is on."
        blockedAppPID = nil
        blockedAppBundleID = nil
        showBlockOverlay()
    }


    func goBackToStudy() {
        if isPreviewMode {
            isPreviewMode = false
            hideBlockOverlay(animated: true)
            return
        }
        let pidToHide = blockedAppPID
        let bundleToClean = blockedAppBundleID
        let mode = destinationMode

        blockedAppPID = nil
        blockedAppBundleID = nil
        graceUntil = Date().addingTimeInterval(2.6)

        if let bundle = bundleToClean, browserBundleIDs.contains(bundle) {
            Task.detached {
                Self.closeOrClearBlockedBrowserTab(bundleID: bundle)
            }
        }

        let shouldHideBlockedApp = !(mode == .chromeURL && bundleToClean == "com.google.Chrome")
        if shouldHideBlockedApp,
           let pid = pidToHide,
           let runningApp = NSRunningApplication(processIdentifier: pid),
           runningApp.bundleIdentifier != "com.local.NotchSprout" {
            runningApp.hide()
        }

        hideBlockOverlay(animated: true)
        testOpenDestination()
    }

    // MARK: - Active Screen & Browser Evaluation

    private func checkActiveScreen() {
        syncDayRolloverIfNeeded()
        guard isEnabled else { return }
        guard Date() >= graceUntil else { return }
        if shouldSuppressBlocking?() == true { return }

        guard !isBlockingOverlayVisible else { return }

        guard let frontApp = NSWorkspace.shared.frontmostApplication else { return }
        let bundleID = frontApp.bundleIdentifier ?? ""
        let appName = frontApp.localizedName ?? "Unknown App"

        // Always allow NotchSprout, core system/study apps, and the chosen study destination app
        if allowedBundleIDs.contains(bundleID) || bundleID.isEmpty || (destinationAppBundleID != nil && bundleID == destinationAppBundleID) {
            lastCheckedApp = appName
            lastCheckedDetail = bundleID == "com.local.NotchSprout" ? "Study Dashboard / Notch" : "Allowed study app"
            lastCheckAllowed = true
            return
        }

        // If Chrome / Safari / Brave / Arc is active, inspect the active tab URL + Title
        if browserBundleIDs.contains(bundleID) {
            guard !isPollingBrowser else { return }
            isPollingBrowser = true
            let pid = frontApp.processIdentifier

            Task.detached { [weak self] in
                let tab = Self.queryBrowserTab(bundleID: bundleID)
                await MainActor.run {
                    guard let self else { return }
                    self.isPollingBrowser = false

                    // Ignore stale result if overlay already appeared while polling
                    guard self.isEnabled, !self.isBlockingOverlayVisible, Date() >= self.graceUntil else {
                        return
                    }

                    if tab.permissionDenied {
                        self.permissionNeedsGrant = true
                        self.lastCheckedApp = appName
                        self.lastCheckedDetail = "Needs Automation permission to read tabs"
                        self.lastCheckAllowed = true
                        return
                    }

                    self.permissionNeedsGrant = false
                    let decision = self.evaluateBrowserTab(url: tab.url, title: tab.title)
                    self.lastCheckedApp = appName
                    self.lastCheckedDetail = tab.title.isEmpty ? (tab.url.isEmpty ? "New Tab" : tab.url) : tab.title
                    self.lastCheckAllowed = decision.allowed

                    if !decision.allowed {
                        self.blockedAppName = appName
                        self.blockedDetail = self.lastCheckedDetail
                        self.blockedReason = decision.reason
                        self.blockedAppPID = pid
                        self.blockedAppBundleID = bundleID
                        self.showBlockOverlay()
                    }
                }
            }
            return
        }

        // Any other app (coding IDEs, terminals, social media, games, entertainment) is strictly blocked
        lastCheckedApp = appName
        lastCheckedDetail = "Blocked outside UPSC & Bible study"
        lastCheckAllowed = false
        blockedAppName = appName
        blockedDetail = appName
        blockedReason = "Coding, social, and entertainment apps are blocked. Only UPSC Exam Study and Bible / Christian Study are allowed."
        blockedAppPID = frontApp.processIdentifier
        blockedAppBundleID = bundleID
        showBlockOverlay()
    }

    private func evaluateBrowserTab(url rawURL: String, title rawTitle: String) -> (allowed: Bool, reason: String) {
        let url = rawURL.lowercased()
        let title = rawTitle.lowercased()
        let combined = "\(url) \(title)"

        // Allow empty/new tab while user is typing a study address
        if url.isEmpty || url == "about:blank" || url.hasPrefix("chrome://newtab") || url.hasPrefix("favorites://") {
            return (true, "")
        }

        // Allow local PDF files (study notes / textbooks)
        if url.hasPrefix("file://") && url.contains(".pdf") {
            return (true, "")
        }

        // Always allow the user's configured custom Study Destination URL host
        if let destHost = normalizedDestinationURL()?.host?.lowercased(), !destHost.isEmpty {
            let cleanHost = destHost.replacingOccurrences(of: "www.", with: "")
            if url.contains(cleanHost) {
                return (true, "")
            }
        }

        // Check custom user-added allowed keywords
        let customWords = customKeywordsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }

        let matchesBible = bibleKeywords.contains { combined.contains($0) }
        let matchesUPSC = upscKeywords.contains { combined.contains($0) }
        let matchesCustom = customWords.contains { combined.contains($0) }

        // Special strict handling for YouTube
        if url.contains("youtube.com") || url.contains("youtu.be") {
            if url.contains("/shorts/") {
                return (false, "YouTube Shorts are blocked. Go back to UPSC or Bible study.")
            }
            if matchesBible || matchesUPSC || matchesCustom {
                return (true, "")
            }
            return (false, "This YouTube video or feed is not Bible/Christian or UPSC study related.")
        }

        // All other websites: strictly allow ONLY Bible/Christian, UPSC study, or custom study keywords
        if matchesBible || matchesUPSC || matchesCustom {
            return (true, "")
        }

        return (false, "This website is not UPSC Exam Study or Bible / Christian Study.")
    }

    // MARK: - Full-Screen Smooth Block Overlay Window

    private func showBlockOverlay() {
        if isBlockingOverlayVisible {
            return
        }
        isBlockingOverlayVisible = true
        if !isPreviewMode {
            blockedCountToday += 1
            saveBlockedCount()
        }

        let screens = NSScreen.screens.isEmpty ? [NSScreen.main].compactMap { $0 } : NSScreen.screens

        for screen in screens {
            let content = FocusBlockerOverlayView(manager: self)
            let hosting = NSHostingView(rootView: content)
            hosting.frame = CGRect(origin: .zero, size: screen.frame.size)

            let win = BlockerOverlayWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            win.isReleasedWhenClosed = false
            win.setFrame(screen.frame, display: true)
            win.isOpaque = false
            win.backgroundColor = .clear
            win.hasShadow = false
            win.level = .screenSaver
            win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            win.contentView = hosting
            win.alphaValue = 0.0
            win.makeKeyAndOrderFront(nil)
            overlayWindows.append(win)

            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.28
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                win.animator().alphaValue = 1.0
            }
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    func hideBlockOverlay(animated: Bool) {
        let windowsToClose = overlayWindows
        overlayWindows.removeAll()
        isBlockingOverlayVisible = false
        isPreviewMode = false

        guard !windowsToClose.isEmpty else { return }

        if animated {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.22
                ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
                for win in windowsToClose {
                    win.animator().alphaValue = 0.0
                }
            }, completionHandler: {
                Task { @MainActor in
                    for win in windowsToClose {
                        win.orderOut(nil)
                        win.contentView = nil
                    }
                }
            })
        } else {
            for win in windowsToClose {
                win.orderOut(nil)
                win.contentView = nil
            }
        }
    }

    // MARK: - AppleScript Browser Inspection & Tab Closing (Runs off Main Thread)

    nonisolated private static func queryBrowserTab(bundleID: String) -> BrowserTabInfo {
        let script: String
        switch bundleID {
        case "com.google.Chrome":
            script = """
            tell application "Google Chrome"
                if (count of windows) > 0 then
                    set t to active tab of front window
                    return (URL of t) & "|||" & (title of t)
                end if
            end tell
            """
        case "com.apple.Safari":
            script = """
            tell application "Safari"
                if (count of windows) > 0 then
                    set t to current tab of front window
                    return (URL of t) & "|||" & (name of t)
                end if
            end tell
            """
        case "com.brave.Browser":
            script = """
            tell application "Brave Browser"
                if (count of windows) > 0 then
                    set t to active tab of front window
                    return (URL of t) & "|||" & (title of t)
                end if
            end tell
            """
        case "company.thebrowser.Browser":
            script = """
            tell application "Arc"
                if (count of windows) > 0 then
                    set t to active tab of front window
                    return (URL of t) & "|||" & (title of t)
                end if
            end tell
            """
        default:
            return BrowserTabInfo(url: "", title: "", permissionDenied: false)
        }

        let result = runOsascript(script)
        if result.stderr.contains("-1743") || result.stderr.lowercased().contains("not authorized") {
            return BrowserTabInfo(url: "", title: "", permissionDenied: true)
        }

        let parts = result.stdout.components(separatedBy: "|||")
        let url = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let title = parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines) : ""
        return BrowserTabInfo(url: url, title: title, permissionDenied: false)
    }

    nonisolated private static func closeOrClearBlockedBrowserTab(bundleID: String) {
        let script: String
        switch bundleID {
        case "com.google.Chrome":
            script = """
            tell application "Google Chrome"
                if (count of windows) > 0 then
                    if (count of tabs of front window) > 1 then
                        close active tab of front window
                    else
                        set URL of active tab of front window to "about:blank"
                    end if
                end if
            end tell
            """
        case "com.apple.Safari":
            script = """
            tell application "Safari"
                if (count of windows) > 0 then
                    if (count of tabs of front window) > 1 then
                        close current tab of front window
                    else
                        set URL of current tab of front window to "about:blank"
                    end if
                end if
            end tell
            """
        case "com.brave.Browser":
            script = """
            tell application "Brave Browser"
                if (count of windows) > 0 then
                    if (count of tabs of front window) > 1 then
                        close active tab of front window
                    else
                        set URL of active tab of front window to "about:blank"
                    end if
                end if
            end tell
            """
        case "company.thebrowser.Browser":
            script = """
            tell application "Arc"
                if (count of windows) > 0 then
                    close active tab of front window
                end if
            end tell
            """
        default:
            return
        }
        _ = runOsascript(script)
    }

    nonisolated private static func runOsascript(_ script: String) -> (stdout: String, stderr: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]

        let outPipe = Pipe()
        let errPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = errPipe

        do {
            try proc.run()
            proc.waitUntilExit()
        } catch {
            return ("", error.localizedDescription)
        }

        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        let outStr = String(data: outData, encoding: .utf8) ?? ""
        let errStr = String(data: errData, encoding: .utf8) ?? ""
        return (outStr, errStr)
    }
}

// MARK: - Full-Screen Smooth Focus Block View

private struct FocusBlockerOverlayView: View {
    var manager: FocusBlockerManager

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.11, blue: 0.07).opacity(0.96),
                    Color(red: 0.07, green: 0.16, blue: 0.10).opacity(0.97),
                    Color(red: 0.04, green: 0.09, blue: 0.06).opacity(0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .fill(Color(red: 0.22, green: 0.54, blue: 0.20).opacity(0.22))
                        .frame(width: 96, height: 96)
                    PixelTreeView(species: .oak, status: .completed, size: 54)
                }

                VStack(spacing: 8) {
                    Text("Distraction Blocked")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(.white)

                    Text("Stay locked in on what truly matters.")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                }

                VStack(spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "hand.raised.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.28))
                        Text("\(manager.blockedAppName) · \(manager.blockedDetail)")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }

                    Text(manager.blockedReason)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.white.opacity(0.70))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .frame(maxWidth: 500)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                )

                HStack(spacing: 12) {
                    allowedPill(icon: "book.closed.fill", text: "UPSC Exam Study")
                    allowedPill(icon: "sparkles", text: "Bible / Christian Study")
                }

                VStack(spacing: 8) {
                    Button {
                        manager.goBackToStudy()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: manager.isPreviewMode ? "xmark.circle.fill" : "arrow.uturn.backward.circle.fill")
                                .font(.system(size: 18))
                            Text(manager.isPreviewMode ? "Close Preview" : "Go Back to Study")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 34)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.25, green: 0.62, blue: 0.22),
                                    Color(red: 0.18, green: 0.48, blue: 0.17)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                        .shadow(color: Color(red: 0.22, green: 0.56, blue: 0.20).opacity(0.45), radius: 16, y: 6)
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.defaultAction)

                    if manager.isPreviewMode {
                        Button("") {
                            manager.goBackToStudy()
                        }
                        .buttonStyle(.plain)
                        .keyboardShortcut(.cancelAction)
                        .frame(width: 0, height: 0)
                        .opacity(0)
                    }

                    Text(manager.isPreviewMode ? "Press Return, Esc, or click above to close this preview." : manager.destinationSummaryLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                }
                .padding(.top, 4)

            }
            .padding(40)
            .frame(maxWidth: 600)
        }
    }

    private func allowedPill(icon: String, text: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(red: 0.55, green: 0.88, blue: 0.36))
            Text(text)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.92))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(red: 0.22, green: 0.54, blue: 0.20).opacity(0.24), in: Capsule())
        .overlay(Capsule().stroke(Color(red: 0.55, green: 0.88, blue: 0.36).opacity(0.35), lineWidth: 1))
    }
}
