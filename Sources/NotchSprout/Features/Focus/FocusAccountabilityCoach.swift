import AppKit
import CoreGraphics
import Darwin
import Foundation
import Observation
import SwiftUI

// MARK: - Accountability Data Models

struct DistractionTrapLog: Codable, Identifiable {
    let id: UUID
    let date: Date
    let targetName: String
    var durationSeconds: Int

    init(id: UUID = UUID(), date: Date = Date(), targetName: String, durationSeconds: Int) {
        self.id = id
        self.date = date
        self.targetName = targetName
        self.durationSeconds = durationSeconds
    }
}

struct DailyPurityRecord: Codable {
    let dayKey: String // yyyy-MM-dd
    var cleanSeconds: Int
    var driftSeconds: Int
    var distractionCount: Int

    var totalTrackedSeconds: Int { cleanSeconds + driftSeconds }

    var purityPercent: Int {
        guard totalTrackedSeconds > 0 else { return 100 }
        return max(0, min(100, Int((Double(cleanSeconds) / Double(totalTrackedSeconds) * 100.0).rounded())))
    }
}

private struct AccountabilityPersistencePayload: Codable {
    var dailyRecords: [String: DailyPurityRecord]
    var trapLogs: [DistractionTrapLog]
    var savedStudyChannels: [String]? = nil
    var savedStudyKeys: [String]? = nil
}

private struct YouTubeVideoMeta: Sendable {
    let title: String
    let authorName: String
}

enum CoachAlertState: Equatable {
    case focused
    case amberNudge(target: String, secondsDrifted: Int)
    case urgeSurf(target: String, countdownRemaining: Int, totalCountdown: Int)
    case permissionNeeded(browserName: String)

    var isShowingBanner: Bool {
        switch self {
        case .focused: return false
        case .amberNudge, .urgeSurf, .permissionNeeded: return true
        }
    }

    var isWarmAmberGlow: Bool {
        switch self {
        case .amberNudge, .urgeSurf, .permissionNeeded: return true
        case .focused: return false
        }
    }
}

private struct CoachBrowserSnapshot: Sendable {
    let url: String
    let title: String
    let permissionDenied: Bool
}

struct LastStudyContext: Sendable {
    let appPID: pid_t
    let bundleID: String
    let appName: String
    let browserURL: String?
    let browserTitle: String?
}

// MARK: - Focus Accountability Coach

@MainActor
@Observable
final class FocusAccountabilityCoach {
    // User-configurable settings
    var isCoachEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isCoachEnabled, forKey: "NotchSprout.CoachEnabled")
            if !isCoachEnabled {
                didAutoPauseForDistraction = false
                hideEntertainmentShield(animated: true)
                clearDriftState()
            }
        }
    }

    var isEntertainmentShieldEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEntertainmentShieldEnabled, forKey: "NotchSprout.EntertainmentShieldEnabled")
            if !isEntertainmentShieldEnabled {
                hideEntertainmentShield(animated: true)
            }
        }
    }

    // Thresholds (seconds)
    let shortsShieldThreshold: Int = 2            // Instant shield on YouTube Shorts
    let entertainmentShieldThreshold: Int = 3     // Fast shield on social / streaming / entertainment apps
    let youtubeVideoShieldThreshold: Int = 4      // Lets YouTube title/channel lookup finish before shielding
    let driftNudgeThreshold: Int = 15
    let urgeSurfThreshold: Int = 45
    let urgeSurfDuration: Int = 10

    // Live state
    var alertState: CoachAlertState = .focused
    var currentTargetDisplay: String = ""
    var currentTargetKey: String = ""
    var currentChannelName: String = ""
    var lastStudyAppName: String = ""
    var browserPermissionNeeded: Bool = false
    var permissionBannerDismissed: Bool = false
    var isWatchingStudyMedia: Bool = false
    var didAutoPauseForDistraction: Bool = false

    // Full-screen Entertainment & Shorts Focus Shield state
    var isShieldVisible: Bool = false
    var isShieldPreviewMode: Bool = false
    var shieldTargetTitle: String = ""
    var shieldCategory: String = ""
    var shieldMediaWasPaused: Bool = false
    var shieldAppearedAt: TimeInterval = 0

    // Live session counters
    var sessionCleanSeconds: Int = 0
    var sessionDriftSeconds: Int = 0
    var sessionDistractionHits: Int = 0

    // Persisted analytics & permanently learned study sources
    var dailyRecords: [String: DailyPurityRecord] = [:]
    var trapLogs: [DistractionTrapLog] = []
    var savedStudyChannels: Set<String> = []
    var savedStudyKeys: Set<String> = []

    // Callbacks wired by TimerViewModel
    var isSessionActivelyFocusing: (() -> Bool)? = nil
    var isTimerActivelyRunning: (() -> Bool)? = nil
    var shouldSuppressShield: (() -> Bool)? = nil
    var activeTaskTitleProvider: (() -> String?)? = nil
    var activeTagProvider: (() -> String?)? = nil
    var onAutoPauseForDistraction: (() -> Void)? = nil
    var onAutoResumeFromDistraction: (() -> Void)? = nil
    var onFallbackReturnToStudy: (() -> Void)? = nil

    // Internal tracking
    private let shieldController = FocusShieldWindowController()
    private var shieldSnoozeUntil: Date = .distantPast
    private var pollTimer: Timer?
    private var isPollingBrowser: Bool = false
    private var lastStudyContext: LastStudyContext? = nil
    private var lastDistractingBundleID: String = ""
    private var lastDistractingPID: pid_t? = nil
    private var returnGraceUntil: Date = .distantPast
    private var currentDriftSeconds: Int = 0
    private var currentDriftTargetName: String = ""
    private var currentDriftCategoryName: String = ""
    private var currentDriftTargetKey: String = ""
    private var loggedCurrentDriftEvent: Bool = false
    private var currentDriftLogID: UUID? = nil
    private var secondsSinceLastFlush: Int = 0
    private var urgeSurfRemaining: Int = 10
    private var sessionWhitelistedKeys: Set<String> = []
    private var ytMetaCache: [String: YouTubeVideoMeta] = [:]
    private var ytMetaFetching: Set<String> = []
    private var isPreviewingBanner: Bool = false

    nonisolated(unsafe) private var appSwitchObserver: NSObjectProtocol?

    private let browserBundleIDs: Set<String> = [
        "com.google.Chrome",
        "com.google.Chrome.beta",
        "com.google.Chrome.canary",
        "com.apple.Safari",
        "com.brave.Browser",
        "company.thebrowser.Browser",
        "company.thebrowser.dia",
        "com.microsoft.edgemac",
        "com.vivaldi.Vivaldi",
        "com.operasoftware.Opera",
        "ai.perplexity.comet"
    ]

    private let distractingAppBundleIDs: [String: String] = [
        "com.hnc.Discord": "Discord",
        "ru.keepcoder.Telegram": "Telegram",
        "net.whatsapp.WhatsApp": "WhatsApp",
        "com.apple.MobileSMS": "Messages",
        "com.valvesoftware.steam": "Steam",
        "com.spotify.client": "Spotify",
        "com.apple.TV": "Apple TV",
        "com.reddit.Reddit": "Reddit",
        "com.facebook.archon": "Messenger"
    ]

    private let distractingDomains: [(domain: String, label: String)] = [
        ("youtube.com", "YouTube"),
        ("youtu.be", "YouTube"),
        ("instagram.com", "Instagram"),
        ("twitter.com", "X / Twitter"),
        ("x.com", "X / Twitter"),
        ("reddit.com", "Reddit"),
        ("tiktok.com", "TikTok"),
        ("facebook.com", "Facebook"),
        ("netflix.com", "Netflix"),
        ("twitch.tv", "Twitch"),
        ("hotstar.com", "Hotstar"),
        ("primevideo.com", "Prime Video"),
        ("jiocinema.com", "JioCinema"),
        ("sonyliv.com", "SonyLIV"),
        ("pinterest.com", "Pinterest"),
        ("threads.net", "Threads"),
        ("9gag.com", "9GAG"),
        ("web.whatsapp.com", "WhatsApp"),
        ("discord.com", "Discord"),
        ("web.telegram.org", "Telegram"),
        ("messenger.com", "Messenger"),
        ("snapchat.com", "Snapchat"),
        ("quora.com", "Quora"),
        ("cricbuzz.com", "Cricbuzz"),
        ("espncricinfo.com", "ESPNcricinfo")
    ]

    private let educationalTitleHints: [String] = [
        // UPSC, IAS & Indian Competitive Exams
        "upsc", "cse", "ias", "ips", "capf", "cds", "nda", "ssc", "pcs", "ncert",
        "prelims", "mains", "gs1", "gs2", "gs3", "gs4", "gs paper", "csat",
        "pyq", "pyqs", "previous year", "mock test", "test series", "answer writing",
        "editorial", "the hindu", "indian express", "current affairs", "daily news",
        "news analysis", "pib", "yojana", "kurukshetra", "economic survey", "union budget",
        "polity", "constitution", "article ", "parliament", "supreme court", "judiciary",
        "governance", "international relations", "economy", "economics", "rbi",
        "monetary policy", "fiscal policy", "geography", "climatology", "geomorphology",
        "mapping", "environment", "ecology", "biodiversity", "climate change",
        "history", "ancient india", "medieval india", "modern india", "art and culture",
        "post independence", "world history", "ethics", "case study", "internal security",
        "science and tech", "disaster management", "laxmikanth", "laxmikant", "spectrum",
        "ramesh singh", "nitin singhania", "gc leong", "shankar ias", "mrunal",
        "drishti", "vision ias", "onlyias", "studyiq", "sansad tv", "bookstawa",
        // General Study, Classes & Academics
        "lecture", "tutorial", "course", "class ", "chapter ", "unit ", "syllabus",
        "revision", "marathon", "one shot", "crash course", "explained", "concept",
        "summary", "notes", "strategy", "topper", "booklist", "study with me",
        "pomodoro", "focus music", "lofi study", "documentary", "khan academy",
        "mit opencourseware", "stanford", "harvard", "crashcourse", "physics",
        "chemistry", "biology", "mathematics", "math", "calculus", "statistics",
        "reasoning", "aptitude", "comprehension", "grammar",
        // Coding, Tech & Building
        "programming", "coding", "swift", "swiftui", "python", "javascript",
        "typescript", "react", "nextjs", "next.js", "supabase", "sql", "database",
        "algorithm", "system design", "xcode", "indie hacker", "micro saas",
        // Faith & Devotional
        "bible", "sermon", "scripture", "gospel", "devotional", "prayer", "worship",
        "psalm", "proverbs", "theology", "christian", "jesus", "preaching"
    ]

    private let trustedStudyChannels: [String] = [
        "studyiq", "vision ias", "drishti ias", "onlyias", "pw onlyias", "mrunal",
        "unacademy", "vajiram", "insights ias", "forumias", "sleepy classes",
        "sansad tv", "rajya sabha", "khan academy", "crashcourse", "3blue1brown",
        "mit opencourseware", "harvard", "stanford", "freecodecamp", "fireship",
        "hacking with swift", "paul hudson", "bibleproject", "desiring god",
        "got questions", "anuj garg", "prashant dhawan", "amit sengupta",
        "bookstawa", "next ias", "sarrthi ias", "clearias", "rau's ias",
        "shankar ias", "dhyeya ias", "khan global studies", "vikas divyakirti",
        "physics wallah", "veritasium", "kurzgesagt", "ted-ed", "cs50"
    ]

    private let entertainmentTitleHints: [String] = [
        "vlog", "prank", "roast", "funny", "meme", "memes", "reaction",
        "reacts to", "official trailer", "teaser", "gameplay", "walkthrough",
        "highlights", "full match", "official video", "music video", "lyrical",
        "comedy", "standup", "stand-up", "gossip", "unboxing", "mukbang",
        "try not to laugh", "compilation", "best moments", "stream highlights",
        "bollywood", "tollywood", "movie scene"
    ]

    private let studyLearningDomains: [String] = [
        "coursera.org", "udemy.com", "unacademy.com", "visionias.in", "drishtiias.com",
        "pw.live", "studyiq.com", "khanacademy.org", "edx.org", "notion.so",
        "docs.google.com", "drive.google.com", "wikipedia.org", "arxiv.org",
        "github.com", "stackoverflow.com", "developer.apple.com", "ncert.nic.in",
        "upsc.gov.in", "thehindu.com", "indianexpress.com", "pib.gov.in",
        "insightsonindia.com", "forumias.com", "clearias.com", "chatgpt.com",
        "claude.ai", "gemini.google.com", "notebooklm.google.com"
    ]

    private let storageURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = appSupport.appendingPathComponent("NotchSprout", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.storageURL = dir.appendingPathComponent("accountability.json")

        if UserDefaults.standard.object(forKey: "NotchSprout.CoachEnabled") != nil {
            self.isCoachEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.CoachEnabled")
        } else {
            self.isCoachEnabled = true
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.EntertainmentShieldEnabled") != nil {
            self.isEntertainmentShieldEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.EntertainmentShieldEnabled")
        } else {
            self.isEntertainmentShieldEnabled = true
        }

        loadPersistence()
        installWorkspaceObservers()
        startPolling()
    }

    deinit {
        if let appSwitchObserver { NSWorkspace.shared.notificationCenter.removeObserver(appSwitchObserver) }
    }

    // MARK: - Computed Analytics

    var currentSessionPurity: Int {
        let total = sessionCleanSeconds + sessionDriftSeconds
        guard total > 0 else { return 100 }
        return max(0, min(100, Int((Double(sessionCleanSeconds) / Double(total) * 100.0).rounded())))
    }

    var todayPurityPercent: Int {
        let key = Self.dayKey(for: Date())
        let rec = dailyRecords[key]
        let clean = (rec?.cleanSeconds ?? 0) + sessionCleanSeconds
        let drift = (rec?.driftSeconds ?? 0) + sessionDriftSeconds
        let total = clean + drift
        guard total > 0 else { return 100 }
        return max(0, min(100, Int((Double(clean) / Double(total) * 100.0).rounded())))
    }

    var weeklyPurityPercent: Int {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var clean = sessionCleanSeconds
        var drift = sessionDriftSeconds
        for offset in 0..<7 {
            if let day = cal.date(byAdding: .day, value: -offset, to: today) {
                let key = Self.dayKey(for: day)
                if let rec = dailyRecords[key] {
                    clean += rec.cleanSeconds
                    drift += rec.driftSeconds
                }
            }
        }
        let total = clean + drift
        guard total > 0 else { return 100 }
        return max(0, min(100, Int((Double(clean) / Double(total) * 100.0).rounded())))
    }

    var hasTrackedPurityData: Bool {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        if sessionCleanSeconds + sessionDriftSeconds > 0 { return true }
        for offset in 0..<7 {
            if let day = cal.date(byAdding: .day, value: -offset, to: today),
               let rec = dailyRecords[Self.dayKey(for: day)],
               rec.totalTrackedSeconds > 0 {
                return true
            }
        }
        return false
    }

    // Interactive chart hover state (stored here to avoid @State macro issues on SDK 27.2)
    var hoveredDayIndex: Int? = nil
    var lastHoveredDayIndex: Int = 6
    var hoveredInfoMode: String? = nil // "todayPure", "weeklyPure", "trap"

    var todayTrackedBreakdown: (cleanSeconds: Int, driftSeconds: Int) {
        let key = Self.dayKey(for: Date())
        let rec = dailyRecords[key]
        return ((rec?.cleanSeconds ?? 0) + sessionCleanSeconds, (rec?.driftSeconds ?? 0) + sessionDriftSeconds)
    }

    var weeklyTrackedBreakdown: (cleanSeconds: Int, driftSeconds: Int) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var clean = sessionCleanSeconds
        var drift = sessionDriftSeconds
        for offset in 0..<7 {
            if let day = cal.date(byAdding: .day, value: -offset, to: today),
               let rec = dailyRecords[Self.dayKey(for: day)] {
                clean += rec.cleanSeconds
                drift += rec.driftSeconds
            }
        }
        return (clean, drift)
    }

    func purityForDay(_ date: Date) -> Int? {
        let cal = Calendar.current
        let key = Self.dayKey(for: date)
        let rec = dailyRecords[key]
        let isToday = cal.isDateInToday(date)
        let clean = (rec?.cleanSeconds ?? 0) + (isToday ? sessionCleanSeconds : 0)
        let drift = (rec?.driftSeconds ?? 0) + (isToday ? sessionDriftSeconds : 0)
        let total = clean + drift
        guard total > 0 else { return nil }
        return max(0, min(100, Int((Double(clean) / Double(total) * 100.0).rounded())))
    }

    var todayTotalTrackedSeconds: Int {
        let bd = todayTrackedBreakdown
        return bd.cleanSeconds + bd.driftSeconds
    }

    var weeklyTotalTrackedSeconds: Int {
        let bd = weeklyTrackedBreakdown
        return bd.cleanSeconds + bd.driftSeconds
    }

    var weeklyTotalDistractions: Int {
        weeklyTrapBreakdown.reduce(0) { $0 + $1.count }
    }

    var weeklyTotalDistractionSeconds: Int {
        weeklyTrapBreakdown.reduce(0) { $0 + $1.seconds }
    }

    var weeklyTrapBreakdown: [(name: String, count: Int, seconds: Int)] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let recent = trapLogs.filter { $0.date >= cutoff }
        guard !recent.isEmpty else { return [] }
        var map: [String: (count: Int, seconds: Int)] = [:]
        for item in recent {
            let canonical = Self.canonicalTrapName(from: item.targetName)
            let prev = map[canonical] ?? (0, 0)
            map[canonical] = (prev.count + 1, prev.seconds + item.durationSeconds)
        }
        return map
            .map { (name: $0.key, count: $0.value.count, seconds: $0.value.seconds) }
            .sorted { $0.seconds != $1.seconds ? $0.seconds > $1.seconds : $0.count > $1.count }
    }

    var topWeeklyTrap: (name: String, count: Int)? {
        guard let first = weeklyTrapBreakdown.first else { return nil }
        return (first.name, first.count)
    }

    nonisolated static func canonicalTrapName(from raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        if lower.hasPrefix("shorts:") || lower.contains("youtube shorts") {
            return "YouTube Shorts"
        }
        if lower.hasPrefix("youtube") || lower.contains("youtu.be") {
            return "YouTube"
        }
        if lower.hasPrefix("instagram") { return "Instagram" }
        if lower.hasPrefix("x / twitter") || lower.hasPrefix("twitter") { return "X / Twitter" }
        if lower.hasPrefix("reddit") { return "Reddit" }
        if lower.hasPrefix("tiktok") { return "TikTok" }
        if lower.hasPrefix("facebook") { return "Facebook" }
        if lower.hasPrefix("netflix") { return "Netflix" }
        if lower.hasPrefix("twitch") { return "Twitch" }
        if lower.hasPrefix("hotstar") { return "Hotstar" }
        if lower.hasPrefix("prime video") { return "Prime Video" }
        if lower.hasPrefix("jiocinema") { return "JioCinema" }
        if lower.hasPrefix("sonyliv") { return "SonyLIV" }
        if lower.hasPrefix("pinterest") { return "Pinterest" }
        if lower.hasPrefix("threads") { return "Threads" }
        if lower.hasPrefix("whatsapp") { return "WhatsApp" }
        if lower.hasPrefix("discord") { return "Discord" }
        if lower.hasPrefix("telegram") { return "Telegram" }
        if lower.hasPrefix("messenger") { return "Messenger" }
        if lower.hasPrefix("snapchat") { return "Snapchat" }
        if lower.hasPrefix("messages") { return "Messages" }
        if lower.hasPrefix("spotify") { return "Spotify" }
        if lower.hasPrefix("quora") { return "Quora" }
        if lower.hasPrefix("cricbuzz") { return "Cricbuzz" }
        if lower.hasPrefix("espncricinfo") { return "ESPNcricinfo" }
        if let colonIdx = trimmed.firstIndex(of: ":") {
            let prefix = String(trimmed[..<colonIdx]).trimmingCharacters(in: .whitespaces)
            if !prefix.isEmpty { return prefix }
        }
        if let parenIdx = trimmed.firstIndex(of: "(") {
            let prefix = String(trimmed[..<parenIdx]).trimmingCharacters(in: .whitespaces)
            if !prefix.isEmpty { return prefix }
        }
        return trimmed.isEmpty ? "Distraction" : trimmed
    }

    // MARK: - Session Lifecycle Hooks

    var shieldReturnDestinationLabel: String {
        if let ctx = lastStudyContext {
            if let title = ctx.browserTitle?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
                let shortTitle = title.count > 36 ? String(title.prefix(35)) + "…" : title
                return "\(shortTitle) · \(ctx.appName)"
            }
            return ctx.appName
        }
        if !lastStudyAppName.isEmpty {
            return lastStudyAppName
        }
        return "Your Recent Study Tab"
    }

    var shieldReturnButtonTitle: String {
        if let ctx = lastStudyContext {
            let raw: String = {
                if let title = ctx.browserTitle?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
                    return title
                }
                return ctx.appName
            }()
            return raw.count > 24 ? String(raw.prefix(23)).trimmingCharacters(in: .whitespaces) + "…" : raw
        }
        return "Study"
    }

    func previewEntertainmentShield() {
        shieldTargetTitle = "Shorts: Entertainment Video"
        shieldCategory = "YouTube Shorts"
        shieldMediaWasPaused = true
        isShieldPreviewMode = true
        shieldAppearedAt = Date().timeIntervalSinceReferenceDate
        isShieldVisible = true
        shieldController.show(coach: self)
    }

    func snoozeShield(minutes: Int = 2) {
        shieldSnoozeUntil = Date().addingTimeInterval(TimeInterval(max(1, minutes) * 60))
        hideEntertainmentShield(animated: true)
        clearDriftState()
        resumeTimerIfAutoPausedForDistraction()
    }

    func hideEntertainmentShield(animated: Bool = true) {
        guard isShieldVisible || shieldController.isVisible else { return }
        isShieldVisible = false
        isShieldPreviewMode = false
        shieldController.hide(animated: animated)
    }

    func beginFocusSession() {
        sessionWhitelistedKeys.removeAll()
        sessionCleanSeconds = 0
        sessionDriftSeconds = 0
        sessionDistractionHits = 0
        shieldSnoozeUntil = .distantPast
        hideEntertainmentShield(animated: false)
        clearDriftState()
        isPreviewingBanner = false
    }

    func endFocusSession() {
        flushSessionToDailyRecord()
        didAutoPauseForDistraction = false
        hideEntertainmentShield(animated: true)
        clearDriftState()
        isPreviewingBanner = false
    }

    private func flushSessionToDailyRecord() {
        guard sessionCleanSeconds > 0 || sessionDriftSeconds > 0 else { return }
        let key = Self.dayKey(for: Date())
        var rec = dailyRecords[key] ?? DailyPurityRecord(dayKey: key, cleanSeconds: 0, driftSeconds: 0, distractionCount: 0)
        rec.cleanSeconds += sessionCleanSeconds
        rec.driftSeconds += sessionDriftSeconds
        rec.distractionCount += sessionDistractionHits
        dailyRecords[key] = rec

        sessionCleanSeconds = 0
        sessionDriftSeconds = 0
        sessionDistractionHits = 0
        savePersistence()
    }

    // MARK: - User Actions on Coach Banners & Focus Shield

    func returnToStudyApp() {
        isPreviewingBanner = false
        returnGraceUntil = Date().addingTimeInterval(3.0)

        let distractingBundle = !lastDistractingBundleID.isEmpty
            ? lastDistractingBundleID
            : (NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "")
        let distractingPID = lastDistractingPID ?? NSWorkspace.shared.frontmostApplication?.processIdentifier
        let savedContext = lastStudyContext

        hideEntertainmentShield(animated: true)
        clearDriftState()
        resumeTimerIfAutoPausedForDistraction()

        // Path 1: Last study screen was a specific browser tab -> switch right back to that exact tab & window!
        if let ctx = savedContext, browserBundleIDs.contains(ctx.bundleID), let targetURL = ctx.browserURL, !targetURL.isEmpty {
            let bundleID = ctx.bundleID
            let pid = ctx.appPID
            if let app = NSRunningApplication(processIdentifier: pid), !app.isTerminated {
                app.activate(options: [.activateAllWindows])
            } else if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
                let config = NSWorkspace.OpenConfiguration()
                config.activates = true
                NSWorkspace.shared.openApplication(at: appURL, configuration: config)
            }
            Task.detached {
                Self.focusBrowserTab(bundleID: bundleID, targetURL: targetURL)
            }
            return
        }

        // Path 2: Last study screen was a desktop study/work app (Preview, Notes, Obsidian, VS Code, etc.)
        if let ctx = savedContext, ctx.bundleID != Bundle.main.bundleIdentifier {
            if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: ctx.bundleID) {
                let config = NSWorkspace.OpenConfiguration()
                config.activates = true
                NSWorkspace.shared.openApplication(at: appURL, configuration: config)
            } else if let app = NSRunningApplication(processIdentifier: ctx.appPID), !app.isTerminated {
                app.activate(options: [.activateAllWindows])
            }
            // If user was on a separate distracting desktop app, gently hide it so the study window is clearly front
            if let distractingPID, distractingPID != ctx.appPID, distractingAppBundleIDs[distractingBundle] != nil,
               let distractingApp = NSRunningApplication(processIdentifier: distractingPID) {
                distractingApp.hide()
            }
            return
        }

        // Path 3: User started the timer while already on a distracting tab -> switch to the nearest non-distracting tab in this browser!
        if browserBundleIDs.contains(distractingBundle) {
            if let distractingPID, let browserApp = NSRunningApplication(processIdentifier: distractingPID), !browserApp.isTerminated {
                browserApp.activate(options: [.activateAllWindows])
            }
            let domains = distractingDomains.map(\.domain)
            Task.detached { [weak self] in
                let switched = Self.switchToFirstNonDistractingTab(bundleID: distractingBundle, distractingDomains: domains)
                if !switched {
                    await MainActor.run {
                        self?.onFallbackReturnToStudy?()
                    }
                }
            }
            return
        }

        // Path 4: Final fallback -> open configured study destination or hide distracting app
        if let onFallbackReturnToStudy {
            onFallbackReturnToStudy()
        } else if let distractingPID,
                  let distractingApp = NSRunningApplication(processIdentifier: distractingPID),
                  distractingApp.bundleIdentifier != Bundle.main.bundleIdentifier {
            distractingApp.hide()
        } else if let front = NSWorkspace.shared.frontmostApplication,
                  front.bundleIdentifier != Bundle.main.bundleIdentifier {
            front.hide()
        }
    }

    func markCurrentAsStudyForSession() {
        isPreviewingBanner = false
        if !currentChannelName.isEmpty {
            savedStudyChannels.insert(currentChannelName.lowercased())
            savePersistence()
        } else if !currentTargetKey.isEmpty {
            sessionWhitelistedKeys.insert(currentTargetKey)
            savedStudyKeys.insert(currentTargetKey)
            savePersistence()
        }
        // Refund the brief drift seconds and remove any distraction log from this false positive
        if currentDriftSeconds > 0 {
            let refund = min(sessionDriftSeconds, currentDriftSeconds)
            sessionDriftSeconds -= refund
            sessionCleanSeconds += refund
        }
        if let logID = currentDriftLogID {
            trapLogs.removeAll { $0.id == logID }
            sessionDistractionHits = max(0, sessionDistractionHits - 1)
            currentDriftLogID = nil
            savePersistence()
        }
        isWatchingStudyMedia = true
        clearDriftState()
        resumeTimerIfAutoPausedForDistraction()
    }

    func dismissBanner() {
        isPreviewingBanner = false
        alertState = .focused
    }

    func openAutomationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
            NSWorkspace.shared.open(url)
        }
    }

    func retryBrowserPermission() {
        permissionBannerDismissed = false
        browserPermissionNeeded = false
        if case .permissionNeeded = alertState {
            alertState = .focused
        }
    }

    func dismissPermissionBanner() {
        permissionBannerDismissed = true
        if case .permissionNeeded = alertState {
            alertState = .focused
        }
    }

    // MARK: - Polling & Detection Loop

    private func startPolling() {
        pollTimer?.invalidate()
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.evaluateTick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        pollTimer = timer
    }

    private func evaluateTick() {
        guard !isPreviewingBanner else { return }
        if isShieldPreviewMode { return }
        if Date() < returnGraceUntil { return }

        guard isSessionActivelyFocusing?() == true else {
            if isShieldVisible {
                hideEntertainmentShield(animated: true)
            }
            if alertState.isShowingBanner {
                alertState = .focused
            }
            return
        }

        // While the full-screen Focus Shield is active, keep it steady until the user clicks Back to Study / Allow / Snooze
        if isShieldVisible {
            if shouldSuppressShield?() == true {
                hideEntertainmentShield(animated: true)
            }
            return
        }

        // Check Distraction Accountability Coach
        guard isCoachEnabled else {
            if isTimerActivelyRunning?() == true {
                sessionCleanSeconds += 1
            }
            return
        }

        guard let frontApp = NSWorkspace.shared.frontmostApplication else {
            if isTimerActivelyRunning?() == true {
                sessionCleanSeconds += 1
            }
            return
        }
        let bundleID = frontApp.bundleIdentifier ?? ""
        let appName = frontApp.localizedName ?? "App"

        // Ignore NotchSprout itself
        if bundleID == Bundle.main.bundleIdentifier || bundleID == "com.local.NotchSprout" {
            if isTimerActivelyRunning?() == true {
                sessionCleanSeconds += 1
            }
            return
        }

        // Check known distracting desktop apps
        if let label = distractingAppBundleIDs[bundleID] {
            isWatchingStudyMedia = false
            currentChannelName = ""
            let key = "app:\(bundleID)"
            if sessionWhitelistedKeys.contains(key) || savedStudyKeys.contains(key) {
                recordCleanFocus(app: frontApp, appName: appName, browserSnap: nil)
            } else {
                let shownApp = appName.isEmpty ? label : appName
                let isMediaApp = (bundleID == "com.spotify.client" || bundleID == "com.apple.TV")
                recordDistractionSecond(
                    targetName: shownApp,
                    categoryName: label,
                    targetKey: key,
                    bundleID: bundleID,
                    pid: frontApp.processIdentifier,
                    isBrowser: false,
                    isShorts: false,
                    isYouTube: false,
                    isMediaCapable: isMediaApp
                )
            }
            return
        }

        // Check supported browsers off-main-thread
        if browserBundleIDs.contains(bundleID) {
            guard !isPollingBrowser else { return }
            isPollingBrowser = true
            Task.detached { [weak self] in
                let snap = Self.queryBrowserTab(bundleID: bundleID)
                await MainActor.run {
                    guard let self else { return }
                    self.isPollingBrowser = false
                    guard self.isSessionActivelyFocusing?() == true else { return }

                    if snap.permissionDenied {
                        self.browserPermissionNeeded = true
                        if !self.permissionBannerDismissed {
                            self.alertState = .permissionNeeded(browserName: appName)
                        }
                        return
                    }
                    self.browserPermissionNeeded = false
                    if case .permissionNeeded = self.alertState {
                        self.alertState = .focused
                    }
                    self.evaluateBrowserSnapshot(snap, app: frontApp, appName: appName)
                }
            }
            return
        }

        // Otherwise, productive / study app!
        isWatchingStudyMedia = false
        currentChannelName = ""
        recordCleanFocus(app: frontApp, appName: appName, browserSnap: nil)
    }

    private func evaluateBrowserSnapshot(_ snap: CoachBrowserSnapshot, app: NSRunningApplication, appName: String) {
        let lowerURL = snap.url.lowercased()
        let lowerTitle = snap.title.lowercased()

        // Match against distracting domains
        guard let matched = distractingDomains.first(where: { lowerURL.contains($0.domain) }) else {
            currentChannelName = ""
            isWatchingStudyMedia = lowerURL.contains(".pdf") || studyLearningDomains.contains { lowerURL.contains($0) }
            recordCleanFocus(app: app, appName: appName, browserSnap: snap)
            return
        }

        // YouTube URL & Channel Intelligence
        var resolvedChannel = ""
        var resolvedVideoTitle = ""
        var combinedTitle = lowerTitle
        let isYouTube = (matched.label == "YouTube")
        let isShorts = isYouTube && lowerURL.contains("/shorts/")
        let isYouTubeVideo = isYouTube && !isShorts && (lowerURL.contains("/watch") || lowerURL.contains("youtu.be/") || lowerURL.contains("/live/"))

        if isYouTubeVideo, let videoID = Self.extractYouTubeVideoID(from: snap.url) {
            if let meta = ytMetaCache[videoID] {
                resolvedChannel = meta.authorName
                resolvedVideoTitle = meta.title
                if !meta.title.isEmpty {
                    combinedTitle = "\(lowerTitle) \(meta.title.lowercased())"
                }
            } else {
                fetchYouTubeMetadataIfNeeded(videoID: videoID)
            }
        }
        currentChannelName = resolvedChannel

        // Build specific whitelist key
        let targetKey: String = {
            if isYouTube {
                if let videoID = Self.extractYouTubeVideoID(from: snap.url) {
                    return "ytid:\(videoID)"
                }
                let cleanTitle = lowerTitle.prefix(48)
                return "yt:\(cleanTitle.isEmpty ? lowerURL.prefix(64) : cleanTitle)"
            }
            return "domain:\(matched.domain)"
        }()

        let lowerChannel = resolvedChannel.lowercased()
        let isSavedChannel = !lowerChannel.isEmpty && savedStudyChannels.contains { lowerChannel.contains($0) || $0.contains(lowerChannel) }
        if sessionWhitelistedKeys.contains(targetKey) || savedStudyKeys.contains(targetKey) || isSavedChannel {
            isWatchingStudyMedia = isYouTubeVideo
            recordCleanFocus(app: app, appName: appName, browserSnap: snap)
            return
        }

        // Auto-allow educational YouTube lectures (never Shorts) based on Channel Name, Study Dictionary, Active Task, or Subject Tag
        if isYouTubeVideo {
            let isExplicitEntertainment = entertainmentTitleHints.contains { combinedTitle.contains($0) }
            let isTrustedChannel = !lowerChannel.isEmpty && trustedStudyChannels.contains { lowerChannel.contains($0) }

            let activeContextText = [activeTaskTitleProvider?() ?? "", activeTagProvider?() ?? ""]
                .joined(separator: " ")
                .lowercased()
            let taskWords = activeContextText
                .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
                .map(String.init)
                .filter { $0.count >= 3 }
            let matchesTaskOrTag = taskWords.contains { combinedTitle.contains($0) || lowerChannel.contains($0) }
            let matchesEduTitle = educationalTitleHints.contains { combinedTitle.contains($0) }

            if isTrustedChannel || (!isExplicitEntertainment && (matchesTaskOrTag || matchesEduTitle)) {
                isWatchingStudyMedia = true
                recordCleanFocus(app: app, appName: appName, browserSnap: snap)
                return
            }
        }

        isWatchingStudyMedia = false
        let rawDisplayTitle = !resolvedVideoTitle.isEmpty ? resolvedVideoTitle : snap.title
        let cleanTitle = Self.cleanDisplayTitle(rawDisplayTitle, siteLabel: matched.label)
        let categoryName = isShorts ? "YouTube Shorts" : matched.label
        let displayName: String = {
            if isShorts {
                return cleanTitle.isEmpty ? "YouTube Shorts" : "Shorts: \(cleanTitle)"
            }
            if isYouTube {
                if !cleanTitle.isEmpty { return "YouTube: \(cleanTitle)" }
                if !resolvedChannel.isEmpty { return "YouTube · \(resolvedChannel)" }
                return "YouTube (\(appName))"
            }
            if !cleanTitle.isEmpty {
                return "\(matched.label): \(cleanTitle)"
            }
            return "\(matched.label) (\(appName))"
        }()
        let mediaDomains = ["youtube.com", "youtu.be", "instagram.com", "tiktok.com", "netflix.com", "twitch.tv", "hotstar.com", "primevideo.com", "jiocinema.com", "sonyliv.com", "facebook.com", "x.com", "twitter.com", "reddit.com"]
        let isMediaSite = mediaDomains.contains { lowerURL.contains($0) }
        recordDistractionSecond(
            targetName: displayName,
            categoryName: categoryName,
            targetKey: targetKey,
            bundleID: app.bundleIdentifier ?? "",
            pid: app.processIdentifier,
            isBrowser: true,
            isShorts: isShorts,
            isYouTube: isYouTube,
            isMediaCapable: isMediaSite
        )
    }

    nonisolated private static func cleanDisplayTitle(_ raw: String, siteLabel: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // Strip leading browser notification badge like "(3) "
        if s.hasPrefix("("), let closeIdx = s.firstIndex(of: ")") {
            let inside = s[s.index(after: s.startIndex)..<closeIdx]
            if !inside.isEmpty && inside.allSatisfy(\.isNumber) {
                s = String(s[s.index(after: closeIdx)...]).trimmingCharacters(in: .whitespaces)
            }
        }
        let suffixes = [" - YouTube", " | YouTube", " - Instagram", " / X", " / Twitter", " - Reddit", " - Netflix", " - Twitch", " - Facebook"]
        for suf in suffixes {
            if s.lowercased().hasSuffix(suf.lowercased()) {
                s = String(s.dropLast(suf.count)).trimmingCharacters(in: .whitespaces)
            }
        }
        if s.lowercased() == siteLabel.lowercased() || s.lowercased() == "youtube" || s.lowercased() == "home" {
            return ""
        }
        if s.count > 40 {
            return String(s.prefix(39)).trimmingCharacters(in: .whitespaces) + "…"
        }
        return s
    }

    private func fetchYouTubeMetadataIfNeeded(videoID: String) {
        guard ytMetaCache[videoID] == nil, !ytMetaFetching.contains(videoID) else { return }
        ytMetaFetching.insert(videoID)
        Task.detached { [weak self] in
            let meta = await Self.fetchYouTubeOEmbed(videoID: videoID)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.ytMetaFetching.remove(videoID)
                if let meta {
                    self.ytMetaCache[videoID] = meta
                } else {
                    self.ytMetaCache[videoID] = YouTubeVideoMeta(title: "", authorName: "")
                }
            }
        }
    }

    nonisolated private static func extractYouTubeVideoID(from rawURL: String) -> String? {
        guard let comps = URLComponents(string: rawURL) else { return nil }
        let host = (comps.host ?? "").lowercased()
        if host.contains("youtu.be") {
            let id = comps.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            return id.isEmpty ? nil : String(id.prefix(16))
        }
        if let v = comps.queryItems?.first(where: { $0.name == "v" })?.value, !v.isEmpty {
            return String(v.prefix(16))
        }
        let parts = comps.path.split(separator: "/").map(String.init)
        if parts.count >= 2 && (parts[0] == "live" || parts[0] == "embed" || parts[0] == "shorts") {
            return String(parts[1].prefix(16))
        }
        return nil
    }

    nonisolated private static func fetchYouTubeOEmbed(videoID: String) async -> YouTubeVideoMeta? {
        guard let url = URL(string: "https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=\(videoID)&format=json") else {
            return nil
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 3.5
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else { return nil }
            if let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let title = (obj["title"] as? String) ?? ""
                let author = (obj["author_name"] as? String) ?? ""
                return YouTubeVideoMeta(title: title, authorName: author)
            }
        } catch {
            return nil
        }
        return nil
    }

    private func recordCleanFocus(app: NSRunningApplication, appName: String, browserSnap: CoachBrowserSnapshot?) {
        resumeTimerIfAutoPausedForDistraction()
        if isTimerActivelyRunning?() == true {
            sessionCleanSeconds += 1
            secondsSinceLastFlush += 1
            if secondsSinceLastFlush >= 60 {
                secondsSinceLastFlush = 0
                flushSessionToDailyRecord()
            }
        }
        let bundleID = app.bundleIdentifier ?? ""
        updateLastStudyContext(app: app, bundleID: bundleID, appName: appName, browserSnap: browserSnap)
        if currentDriftSeconds > 0 || alertState.isWarmAmberGlow {
            clearDriftState()
        }
    }

    private func resumeTimerIfAutoPausedForDistraction() {
        guard didAutoPauseForDistraction else { return }
        didAutoPauseForDistraction = false
        onAutoResumeFromDistraction?()
    }

    private func updateLastStudyContext(app: NSRunningApplication, bundleID: String, appName: String, browserSnap: CoachBrowserSnapshot?) {
        guard !bundleID.isEmpty, bundleID != Bundle.main.bundleIdentifier, bundleID != "com.local.NotchSprout" else { return }
        guard distractingAppBundleIDs[bundleID] == nil else { return }

        if let snap = browserSnap {
            let lower = snap.url.lowercased()
            let isBlankTab = lower.isEmpty || lower == "about:blank" || lower.hasPrefix("chrome://newtab") || lower.hasPrefix("favorites://") || lower.hasPrefix("brave://newtab")
            if isBlankTab { return }
            lastStudyContext = LastStudyContext(
                appPID: app.processIdentifier,
                bundleID: bundleID,
                appName: appName,
                browserURL: snap.url,
                browserTitle: snap.title
            )
            lastStudyAppName = snap.title.isEmpty ? appName : snap.title
        } else if !browserBundleIDs.contains(bundleID) {
            lastStudyContext = LastStudyContext(
                appPID: app.processIdentifier,
                bundleID: bundleID,
                appName: appName,
                browserURL: nil,
                browserTitle: nil
            )
            lastStudyAppName = appName
        }
    }

    private func recordDistractionSecond(
        targetName: String,
        categoryName: String,
        targetKey: String,
        bundleID: String,
        pid: pid_t,
        isBrowser: Bool,
        isShorts: Bool,
        isYouTube: Bool,
        isMediaCapable: Bool
    ) {
        lastDistractingBundleID = bundleID
        lastDistractingPID = pid

        // Keep counting real distracted time even after the timer auto-pauses
        if isTimerActivelyRunning?() == true || didAutoPauseForDistraction {
            sessionDriftSeconds += 1
            secondsSinceLastFlush += 1
            if secondsSinceLastFlush >= 60 {
                secondsSinceLastFlush = 0
                flushSessionToDailyRecord()
            }
        }
        if currentDriftTargetKey != targetKey {
            if currentDriftLogID != nil {
                savePersistence()
            }
            currentDriftTargetName = targetName
            currentDriftCategoryName = categoryName
            currentDriftTargetKey = targetKey
            currentDriftSeconds = 1
            loggedCurrentDriftEvent = false
            currentDriftLogID = nil
            urgeSurfRemaining = urgeSurfDuration
        } else {
            currentDriftSeconds += 1
        }
        currentTargetDisplay = targetName
        currentTargetKey = targetKey

        // Respect an active 2-minute shield snooze so banners and auto-pause do not immediately re-trigger
        if Date() < shieldSnoozeUntil {
            return
        }

        // Fast Auto-Pause & Animated Entertainment Focus Shield
        let shieldThreshold: Int = isShorts
            ? shortsShieldThreshold
            : (isYouTube ? youtubeVideoShieldThreshold : entertainmentShieldThreshold)
        let canTriggerShield = isEntertainmentShieldEnabled
            && Date() >= shieldSnoozeUntil
            && !(shouldSuppressShield?() ?? false)

        if canTriggerShield && currentDriftSeconds >= shieldThreshold && !isShieldVisible {
            if !didAutoPauseForDistraction && isTimerActivelyRunning?() == true {
                didAutoPauseForDistraction = true
                onAutoPauseForDistraction?()
            }
            if !loggedCurrentDriftEvent {
                logTrapEvent(categoryName: categoryName, duration: currentDriftSeconds)
            } else {
                updateActiveTrapEventDuration(currentDriftSeconds)
            }
            if isMediaCapable {
                let targetBundle = bundleID
                Task.detached {
                    Self.pausePlayingMedia(bundleID: targetBundle, isBrowser: isBrowser)
                }
            }
            shieldTargetTitle = targetName
            shieldCategory = categoryName
            shieldMediaWasPaused = isMediaCapable
            isShieldPreviewMode = false
            shieldAppearedAt = Date().timeIntervalSinceReferenceDate
            isShieldVisible = true
            alertState = .amberNudge(target: targetName, secondsDrifted: currentDriftSeconds)
            shieldController.show(coach: self)
            return
        }

        if currentDriftSeconds >= driftNudgeThreshold {
            if !didAutoPauseForDistraction && isTimerActivelyRunning?() == true {
                didAutoPauseForDistraction = true
                onAutoPauseForDistraction?()
            }
        }

        if currentDriftSeconds >= urgeSurfThreshold {
            if !loggedCurrentDriftEvent {
                logTrapEvent(categoryName: categoryName, duration: currentDriftSeconds)
            } else {
                updateActiveTrapEventDuration(currentDriftSeconds)
            }
            let elapsedSinceSurf = currentDriftSeconds - urgeSurfThreshold
            let remaining = max(0, urgeSurfDuration - (elapsedSinceSurf % (urgeSurfDuration + 4)))
            urgeSurfRemaining = remaining
            alertState = .urgeSurf(
                target: targetName,
                countdownRemaining: remaining,
                totalCountdown: urgeSurfDuration
            )
        } else if currentDriftSeconds >= driftNudgeThreshold {
            if !loggedCurrentDriftEvent {
                logTrapEvent(categoryName: categoryName, duration: currentDriftSeconds)
            } else {
                updateActiveTrapEventDuration(currentDriftSeconds)
            }
            alertState = .amberNudge(target: targetName, secondsDrifted: currentDriftSeconds)
        }
    }

    private func logTrapEvent(categoryName: String, duration: Int) {
        loggedCurrentDriftEvent = true
        sessionDistractionHits += 1
        let entry = DistractionTrapLog(date: Date(), targetName: categoryName, durationSeconds: duration)
        currentDriftLogID = entry.id
        trapLogs.append(entry)
        // Keep last 300 logs
        if trapLogs.count > 300 {
            trapLogs = Array(trapLogs.suffix(300))
        }
        savePersistence()
    }

    private func updateActiveTrapEventDuration(_ duration: Int) {
        guard let logID = currentDriftLogID,
              let idx = trapLogs.lastIndex(where: { $0.id == logID }) else { return }
        trapLogs[idx].durationSeconds = duration
        if duration % 15 == 0 {
            savePersistence()
        }
    }

    private func clearDriftState() {
        clearDriftStateOnly()
        if isShieldVisible && !isShieldPreviewMode {
            hideEntertainmentShield(animated: true)
        }
        if alertState.isWarmAmberGlow {
            alertState = .focused
        }
    }

    private func clearDriftStateOnly() {
        if currentDriftLogID != nil {
            savePersistence()
        }
        currentDriftSeconds = 0
        currentDriftTargetName = ""
        currentDriftCategoryName = ""
        currentDriftTargetKey = ""
        lastDistractingBundleID = ""
        lastDistractingPID = nil
        loggedCurrentDriftEvent = false
        currentDriftLogID = nil
        urgeSurfRemaining = urgeSurfDuration
    }

    // MARK: - Workspace Observers

    private func installWorkspaceObservers() {
        let nc = NSWorkspace.shared.notificationCenter
        // Passively remember the user's latest non-distracting study/work app or browser tab even before a session starts
        appSwitchObserver = nc.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                let bundleID = app.bundleIdentifier ?? ""
                let appName = app.localizedName ?? "App"
                guard !bundleID.isEmpty, bundleID != Bundle.main.bundleIdentifier, bundleID != "com.local.NotchSprout" else { return }
                guard self.distractingAppBundleIDs[bundleID] == nil else { return }
                if self.browserBundleIDs.contains(bundleID) {
                    Task.detached { [weak self] in
                        let snap = Self.queryBrowserTab(bundleID: bundleID)
                        await MainActor.run {
                            guard let self, !snap.permissionDenied, !snap.url.isEmpty else { return }
                            let lowerURL = snap.url.lowercased()
                            let isDistracting = self.distractingDomains.contains { lowerURL.contains($0.domain) }
                            if !isDistracting {
                                self.updateLastStudyContext(app: app, bundleID: bundleID, appName: appName, browserSnap: snap)
                            }
                        }
                    }
                } else {
                    self.updateLastStudyContext(app: app, bundleID: bundleID, appName: appName, browserSnap: nil)
                }
            }
        }
    }

    // MARK: - Persistence

    private static func dayKey(for date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: date)
    }

    private func loadPersistence() {
        guard let data = try? Data(contentsOf: storageURL),
              let payload = try? JSONDecoder().decode(AccountabilityPersistencePayload.self, from: data) else {
            return
        }
        dailyRecords = payload.dailyRecords
        trapLogs = payload.trapLogs
        savedStudyChannels = Set(payload.savedStudyChannels ?? [])
        savedStudyKeys = Set(payload.savedStudyKeys ?? [])
    }

    private func savePersistence() {
        let payload = AccountabilityPersistencePayload(
            dailyRecords: dailyRecords,
            trapLogs: trapLogs,
            savedStudyChannels: Array(savedStudyChannels),
            savedStudyKeys: Array(savedStudyKeys)
        )
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }

    // MARK: - Off-Main-Thread Browser Tab Reader

    nonisolated private static func appleScriptAppName(for bundleID: String) -> String? {
        switch bundleID {
        case "com.google.Chrome": return "Google Chrome"
        case "com.google.Chrome.beta": return "Google Chrome Beta"
        case "com.google.Chrome.canary": return "Google Chrome Canary"
        case "com.apple.Safari": return "Safari"
        case "com.brave.Browser": return "Brave Browser"
        case "company.thebrowser.Browser": return "Arc"
        case "company.thebrowser.dia": return "Dia"
        case "com.microsoft.edgemac": return "Microsoft Edge"
        case "com.vivaldi.Vivaldi": return "Vivaldi"
        case "com.operasoftware.Opera": return "Opera"
        case "ai.perplexity.comet": return "Comet"
        default: return nil
        }
    }

    nonisolated private static func queryBrowserTab(bundleID: String) -> CoachBrowserSnapshot {
        guard let appName = appleScriptAppName(for: bundleID) else {
            return CoachBrowserSnapshot(url: "", title: "", permissionDenied: false)
        }
        let script: String
        if bundleID == "com.apple.Safari" {
            script = """
            tell application "Safari"
                if (count of windows) > 0 then
                    set t to current tab of front window
                    return (URL of t) & "|||" & (name of t)
                end if
            end tell
            """
        } else {
            script = """
            tell application "\(appName)"
                if (count of windows) > 0 then
                    set t to active tab of front window
                    return (URL of t) & "|||" & (title of t)
                end if
            end tell
            """
        }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        let outPipe = Pipe()
        let errPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = errPipe

        let sem = DispatchSemaphore(value: 0)
        proc.terminationHandler = { _ in sem.signal() }

        do {
            try proc.run()
        } catch {
            return CoachBrowserSnapshot(url: "", title: "", permissionDenied: false)
        }

        if sem.wait(timeout: .now() + 3.0) == .timedOut {
            if proc.isRunning {
                proc.terminate()
            }
            return CoachBrowserSnapshot(url: "", title: "", permissionDenied: false)
        }

        let outStr = String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let errStr = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        if errStr.contains("-1743") || errStr.lowercased().contains("not authorized") {
            return CoachBrowserSnapshot(url: "", title: "", permissionDenied: true)
        }
        let parts = outStr.components(separatedBy: "|||")
        let url = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let title = parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines) : ""
        return CoachBrowserSnapshot(url: url, title: title, permissionDenied: false)
    }

    nonisolated private static func focusBrowserTab(bundleID: String, targetURL: String) {
        let escaped = targetURL
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let script: String
        switch bundleID {
        case "com.apple.Safari":
            script = """
            tell application "Safari"
                set targetURL to "\(escaped)"
                set foundTab to false
                repeat with w in windows
                    repeat with t in tabs of w
                        if (URL of t) is equal to targetURL then
                            set current tab of w to t
                            set index of w to 1
                            set foundTab to true
                            exit repeat
                        end if
                    end repeat
                    if foundTab then exit repeat
                end repeat
                if not foundTab then
                    open location targetURL
                end if
                activate
            end tell
            """
        case "company.thebrowser.Browser":
            script = """
            tell application "Arc"
                set targetURL to "\(escaped)"
                set foundTab to false
                repeat with w in windows
                    repeat with t in tabs of w
                        if (URL of t) is equal to targetURL then
                            select t
                            set index of w to 1
                            set foundTab to true
                            exit repeat
                        end if
                    end repeat
                    if foundTab then exit repeat
                end repeat
                if not foundTab then
                    open location targetURL
                end if
                activate
            end tell
            """
        default:
            guard let appName = appleScriptAppName(for: bundleID) else { return }
            script = """
            tell application "\(appName)"
                set targetURL to "\(escaped)"
                set foundTab to false
                repeat with w in windows
                    set tabIdx to 1
                    repeat with t in tabs of w
                        if (URL of t) is equal to targetURL then
                            set active tab index of w to tabIdx
                            set index of w to 1
                            set foundTab to true
                            exit repeat
                        end if
                        set tabIdx to tabIdx + 1
                    end repeat
                    if foundTab then exit repeat
                end repeat
                if not foundTab then
                    if (count of windows) > 0 then
                        set newTab to make new tab at end of tabs of front window with properties {URL:targetURL}
                    else
                        open location targetURL
                    end if
                end if
                activate
            end tell
            """
        }
        _ = runCoachOsascript(script)
    }

    nonisolated private static func switchToFirstNonDistractingTab(bundleID: String, distractingDomains: [String]) -> Bool {
        guard let appName = appleScriptAppName(for: bundleID) else { return false }
        let listScript = """
        tell application "\(appName)"
            if (count of windows) > 0 then
                set outText to ""
                repeat with t in tabs of front window
                    set outText to outText & (URL of t) & linefeed
                end repeat
                return outText
            end if
        end tell
        """

        let urls = runCoachOsascript(listScript)
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // Prefer the most recently opened non-distracting tab
        for url in urls.reversed() {
            let lower = url.lowercased()
            if lower == "about:blank" || lower.hasPrefix("chrome://") || lower.hasPrefix("favorites://") { continue }
            let isDistracting = distractingDomains.contains { lower.contains($0) }
            if !isDistracting {
                focusBrowserTab(bundleID: bundleID, targetURL: url)
                return true
            }
        }
        return false
    }

    /// Dual-layer idempotent media pause: pauses active browser HTML5 video/audio via JS if permitted,
    /// plus sends macOS MediaRemote `kMRPause` (command 1 — strictly pause, never toggle/unpause) as a universal fallback.
    nonisolated private static func pausePlayingMedia(bundleID: String, isBrowser: Bool) {
        if isBrowser, let appName = appleScriptAppName(for: bundleID) {
            let js = "document.querySelectorAll('video, audio').forEach(function(m){try{if(!m.paused)m.pause();}catch(e){}});"
            let script: String
            if bundleID == "com.apple.Safari" {
                script = """
                tell application "Safari"
                    if (count of windows) > 0 then
                        do JavaScript "\(js)" in current tab of front window
                    end if
                end tell
                """
            } else {
                script = """
                tell application "\(appName)"
                    if (count of windows) > 0 then
                        execute active tab of front window javascript "\(js)"
                    end if
                end tell
                """
            }
            _ = runCoachOsascript(script)
        }
        // Universal idempotent system pause (works even if browser JS Apple Events are off, and pauses Spotify / Apple TV)
        sendSystemMediaPauseCommand()
    }

    nonisolated private static func sendSystemMediaPauseCommand() {
        typealias SendCommandFn = @convention(c) (UInt32, UnsafeRawPointer?) -> DarwinBoolean
        guard let handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_LAZY) else {
            return
        }
        defer { dlclose(handle) }
        guard let sym = dlsym(handle, "MRMediaRemoteSendCommand") else { return }
        let sendCommand = unsafeBitCast(sym, to: SendCommandFn.self)
        // kMRPause = 1 (strictly pauses active media; never accidentally unpauses)
        _ = sendCommand(1, nil)
    }

    nonisolated private static func runCoachOsascript(_ script: String) -> String {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        let outPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
        } catch {
            return ""
        }
        return String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    }
}

// MARK: - Notch Accountability Coach Banner View

struct NotchCoachBannerView: View {
    var coach: FocusAccountabilityCoach
    var activeTaskTitle: String?

    var body: some View {
        switch coach.alertState {
        case .focused:
            EmptyView()

        case .amberNudge(let target, let drifted):
            HStack(spacing: 8) {
                Circle()
                    .fill(Color(red: 1.0, green: 0.68, blue: 0.22))
                    .frame(width: 7, height: 7)
                    .shadow(color: Color(red: 1.0, green: 0.68, blue: 0.22).opacity(0.8), radius: 4)

                VStack(alignment: .leading, spacing: 1.5) {
                    Text(target)
                        .font(.system(size: 10.2, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(coach.didAutoPauseForDistraction ? "Timer paused — switch back to resume" : "\(taskPromptTitle) · \(drifted)s · \(coach.currentSessionPurity)% Focus")
                        .font(.system(size: 8.6, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.36))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    coach.markCurrentAsStudyForSession()
                } label: {
                    Text(coach.currentChannelName.isEmpty ? "Always Study" : "Allow Channel")
                        .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.86))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    coach.returnToStudyApp()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 8.5, weight: .bold))
                        Text("Return")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 4)
                    .background(Color(red: 1.0, green: 0.74, blue: 0.26), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.32, green: 0.19, blue: 0.04).opacity(0.55),
                        Color(red: 0.18, green: 0.11, blue: 0.03).opacity(0.35)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

        case .urgeSurf(let target, let remaining, let total):
            VStack(spacing: 5) {
                HStack(spacing: 8) {
                    Image(systemName: "wind")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Color(red: 1.0, green: 0.74, blue: 0.28))

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Pause \(remaining)s · Worth dropping your \(coach.currentSessionPurity)% Focus?")
                            .font(.system(size: 9.8, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("Still on \(target) — take one breath and jump back.")
                            .font(.system(size: 8.5, weight: .medium, design: .rounded))
                            .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.40).opacity(0.9))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    Button {
                        coach.markCurrentAsStudyForSession()
                    } label: {
                        Text(coach.currentChannelName.isEmpty ? "Always Study" : "Allow Channel")
                            .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.82))
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 3.5)
                            .background(Color.white.opacity(0.10), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        coach.returnToStudyApp()
                    } label: {
                        Text("Back to Work")
                            .font(.system(size: 8.8, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Color(red: 0.55, green: 0.91, blue: 0.30), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                // Calm 10-second breathing countdown bar
                GeometryReader { geo in
                    let frac = total > 0 ? CGFloat(total - remaining) / CGFloat(total) : 1.0
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.10))
                        Capsule()
                            .fill(Color(red: 1.0, green: 0.74, blue: 0.28))
                            .frame(width: max(6, geo.size.width * frac))
                    }
                }
                .frame(height: 3)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 0.28, green: 0.16, blue: 0.04).opacity(0.58))

        case .permissionNeeded(let browserName):
            HStack(spacing: 7) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.76, blue: 0.30))

                VStack(alignment: .leading, spacing: 1.5) {
                    Text("Allow \(browserName) Tab Access")
                        .font(.system(size: 10.2, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text("Needed so Coach can spot distractions")
                        .font(.system(size: 8.4, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.42))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    coach.openAutomationSettings()
                } label: {
                    Text("Open Settings")
                        .font(.system(size: 8.8, weight: .bold, design: .rounded))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8.5)
                        .padding(.vertical, 4)
                        .background(Color(red: 1.0, green: 0.74, blue: 0.26), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    coach.retryBrowserPermission()
                } label: {
                    Text("Retry")
                        .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.88))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    coach.dismissPermissionBanner()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.60))
                        .padding(4)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 0.28, green: 0.17, blue: 0.04).opacity(0.58))
        }
    }

    private var taskPromptTitle: String {
        if let title = activeTaskTitle, !title.isEmpty {
            return "Still on \(title)?"
        }
        return "Gentle Focus Check"
    }
}
