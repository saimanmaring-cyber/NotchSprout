import AppKit
import Foundation
import Observation
import SwiftUI
import UniformTypeIdentifiers

// MARK: - PURE Core Enums & Models

enum PureEventType: String, Codable, CaseIterable, Identifiable {
    case urge = "Urge"
    case resistedUrge = "Resisted Urge"
    case relapse = "Relapse"
    case copingActivity = "Coping Activity"
    case reflection = "Reflection"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .urge:           return "bolt.fill"
        case .resistedUrge:   return "shield.checkered"
        case .relapse:        return "arrow.counterclockwise.circle.fill"
        case .copingActivity: return "figure.walk"
        case .reflection:     return "book.pages.fill"
        }
    }

    var tint: Color {
        switch self {
        case .urge:           return Color(red: 1.0, green: 0.78, blue: 0.30)
        case .resistedUrge:   return Color(red: 0.44, green: 0.90, blue: 0.62)
        case .relapse:        return Color(red: 1.0, green: 0.42, blue: 0.40)
        case .copingActivity: return Color(red: 0.48, green: 0.80, blue: 1.0)
        case .reflection:     return Color(red: 0.78, green: 0.66, blue: 1.0)
        }
    }
}

enum PureTimeframe: String, CaseIterable, Identifiable {
    case hourly = "Hourly"
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"
    case quarterly = "Quarterly"
    case halfYear = "Half-Year"
    case yearly = "Yearly"
    case lifetime = "Lifetime"

    var id: String { rawValue }
}

enum PureComparisonPreset: String, CaseIterable, Identifiable {
    case monthVsPrev = "This Month vs Last Month"
    case q1VsQ2 = "Q1 vs Q2"
    case h1VsH2 = "Jan–Jun vs Jul–Dec"
    case yearVsPrev = "This Year vs Last Year"
    case last30VsPrior30 = "Last 30d vs Prior 30d"

    var id: String { rawValue }
}

struct PureScripture: Identifiable, Hashable {
    let id: String
    let reference: String
    let text: String
    let prayerPrompt: String
}

struct PureEvent: Codable, Identifiable, Equatable {
    let id: UUID
    var type: PureEventType
    var startTime: Date
    var endTime: Date
    var durationSeconds: Int
    var timeZoneID: String
    var intensity: Int                  // 1-10
    var triggers: [String]
    var emotion: String
    var environment: String
    var behaviourCategory: String       // e.g., Urge, Pornography, Masturbation, Lustful Thoughts
    var outcome: String                 // Resisted, Relapsed, In Progress, Completed
    var copingStrategies: [String]
    var scriptureRef: String
    var notes: String
    var lessonLearned: String           // "What could have been done differently"
    var linkedUrgeID: UUID?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        type: PureEventType,
        startTime: Date = Date(),
        endTime: Date? = nil,
        durationSeconds: Int = 0,
        timeZoneID: String = TimeZone.current.identifier,
        intensity: Int = 5,
        triggers: [String] = [],
        emotion: String = "Bored",
        environment: String = "Bedroom",
        behaviourCategory: String = "General Urge",
        outcome: String = "",
        copingStrategies: [String] = [],
        scriptureRef: String = "",
        notes: String = "",
        lessonLearned: String = "",
        linkedUrgeID: UUID? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.startTime = startTime
        self.endTime = endTime ?? startTime.addingTimeInterval(TimeInterval(max(0, durationSeconds)))
        self.durationSeconds = max(0, durationSeconds)
        self.timeZoneID = timeZoneID
        self.intensity = max(1, min(10, intensity))
        self.triggers = triggers
        self.emotion = emotion
        self.environment = environment
        self.behaviourCategory = behaviourCategory
        self.outcome = outcome.isEmpty ? Self.defaultOutcome(for: type) : outcome
        self.copingStrategies = copingStrategies
        self.scriptureRef = scriptureRef
        self.notes = notes
        self.lessonLearned = lessonLearned
        self.linkedUrgeID = linkedUrgeID
        self.createdAt = createdAt
    }

    static func defaultOutcome(for type: PureEventType) -> String {
        switch type {
        case .resistedUrge: return "Resisted"
        case .relapse:      return "Relapsed"
        case .urge:         return "Recorded"
        case .copingActivity: return "Completed"
        case .reflection:   return "Logged"
        }
    }
}

struct PureSpiritualEntry: Codable, Identifiable, Equatable {
    let id: UUID
    var date: Date
    var prayedToday: Bool
    var bibleReadToday: Bool
    var chaptersCompleted: Int
    var scriptureReference: String
    var gratitude: String
    var prayerRequest: String
    var commitment: String
    var reflection: String

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        prayedToday: Bool = true,
        bibleReadToday: Bool = false,
        chaptersCompleted: Int = 0,
        scriptureReference: String = "",
        gratitude: String = "",
        prayerRequest: String = "",
        commitment: String = "",
        reflection: String = ""
    ) {
        self.id = id
        self.date = date
        self.prayedToday = prayedToday
        self.bibleReadToday = bibleReadToday
        self.chaptersCompleted = max(0, chaptersCompleted)
        self.scriptureReference = scriptureReference
        self.gratitude = gratitude
        self.prayerRequest = prayerRequest
        self.commitment = commitment
        self.reflection = reflection
    }
}

struct PureStreakRecord: Identifiable {
    let id = UUID()
    let startedAt: Date
    let endedAt: Date?
    let durationSeconds: Int
    let isCurrent: Bool
}

struct PurePeriodSummary {
    let label: String
    let totalEvents: Int
    let urgeCount: Int
    let resistedCount: Int
    let relapseCount: Int
    let copingCount: Int
    let reflectionCount: Int
    let resistancePercent: Int
    let totalUrgeSeconds: Int
    let avgUrgeSeconds: Int
    let shortestUrgeSeconds: Int
    let longestUrgeSeconds: Int
    let topTrigger: String
    let topEmotion: String
    let topCoping: String
    let longestStreakSeconds: Int
}

enum PureMasterLogKind: String, CaseIterable, Identifiable {
    case urge = "Urge"
    case relapse = "Relapse"
    case reflection = "Note / Reflection"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .urge:       return "Feeling tempted or resisted a wave"
        case .relapse:    return "Log honestly & get a calm reset plan"
        case .reflection: return "Write a note, prayer, or daily win"
        }
    }

    var symbol: String {
        switch self {
        case .urge:       return "flame.fill"
        case .relapse:    return "sunrise.fill"
        case .reflection: return "pencil.and.outline"
        }
    }

    var secondaryTint: Color {
        switch self {
        case .urge:       return Color(red: 1.0, green: 0.48, blue: 0.22)
        case .relapse:    return Color(red: 1.0, green: 0.64, blue: 0.38)
        case .reflection: return Color(red: 0.48, green: 0.72, blue: 1.0)
        }
    }

    var tint: Color {
        switch self {
        case .urge:       return Color(red: 1.0, green: 0.78, blue: 0.30)
        case .relapse:    return Color(red: 1.0, green: 0.42, blue: 0.40)
        case .reflection: return Color(red: 0.78, green: 0.66, blue: 1.0)
        }
    }
}

enum PureReceiptStyle: Equatable {
    case activeUrge
    case resistedUrge
    case relapseReset
    case reflectionNote
}

struct PureReceiptTask: Identifiable, Equatable {
    let id: UUID
    let title: String
    let durationTag: String
    let researcherTag: String
    var isDone: Bool

    init(id: UUID = UUID(), title: String, durationTag: String, researcherTag: String = "", isDone: Bool = false) {
        self.id = id
        self.title = title
        self.durationTag = durationTag
        self.researcherTag = researcherTag
        self.isDone = isDone
    }
}

struct PureReceiptSlip: Equatable {
    let receiptNumber: String
    let loggedAt: Date
    let style: PureReceiptStyle
    let kindLabel: String
    let place: String
    let intensity: Int?
    let triggers: [String]
    let headline: String
    var tasks: [PureReceiptTask]
    let insightLine: String?
    let notePreview: String?
    let footerStat: String?
    let encouragement: String
    let providerName: String
}

struct PureMindAnchorQuestion: Codable, Equatable, Identifiable {
    let id: String
    let pillar: String
    let prompt: String
}

private struct PureOfflineQuestionFile: Codable {
    let version: Int
    let total_questions: Int
    let pillars: [String]
    let questions: [PureMindAnchorQuestion]
}

private struct PureDatabasePayload: Codable {
    var recoveryStartedAt: Date
    var events: [PureEvent]
    var spiritualEntries: [PureSpiritualEntry]
    var customTriggers: [String]
}

// MARK: - PURE Recovery Store & Analytics Engine

@MainActor
@Observable
final class PureRecoveryStore {
    static let builtInTriggers: [String] = [
        "Boredom", "Loneliness", "Stress", "Anxiety", "Low Mood",
        "Social Media", "Instagram", "YouTube", "Pornography Exposure",
        "Sexual Thoughts", "Being Alone", "Staying in Bed", "Late-Night Phone",
        "Lack of Sleep", "Emotional Distress", "Relationship Stress", "Free Time"
    ]

    static let emotions: [String] = [
        "Happy", "Sad", "Lonely", "Stressed", "Anxious",
        "Angry", "Bored", "Tired", "Frustrated", "Disturbed", "Other"
    ]

    static let environments: [String] = [
        "Bedroom", "Bathroom", "Living Room", "Outside",
        "Workplace", "Travelling", "Alone", "With Others"
    ]

    static let copingOptions: [String] = [
        "Prayer", "Bible Reading", "Walking", "Exercise", "Leaving Room",
        "Calling Someone", "Reading", "Cold Shower", "Phone Off",
        "Breathing", "Meditation", "Other"
    ]

    static let behaviourCategories: [String] = [
        "Lustful Thoughts", "Urge / Temptation", "Pornography", "Masturbation", "Both (P+M)"
    ]

    static let milestonesDays: [Int] = [1, 3, 7, 14, 21, 30, 60, 90, 180, 365]

    static let scriptures: [PureScripture] = [
        PureScripture(
            id: "1cor1013",
            reference: "1 Corinthians 10:13",
            text: "No temptation has overtaken you except what is common to mankind. And God is faithful; he will provide a way out so that you can endure it.",
            prayerPrompt: "Lord, show me the way out right now and give me strength to take it."
        ),
        PureScripture(
            id: "2tim222",
            reference: "2 Timothy 2:22",
            text: "Flee the evil desires of youth and pursue righteousness, faith, love and peace, along with those who call on the Lord out of a pure heart.",
            prayerPrompt: "Father, help me step away immediately and guard my mind in peace."
        ),
        PureScripture(
            id: "james47",
            reference: "James 4:7",
            text: "Submit yourselves, then, to God. Resist the devil, and he will flee from you.",
            prayerPrompt: "God, I submit this moment to You. Give me steady courage to ride this wave out."
        ),
        PureScripture(
            id: "phil48",
            reference: "Philippians 4:8",
            text: "Whatever is true, whatever is noble, whatever is right, whatever is pure, whatever is lovely—think about such things.",
            prayerPrompt: "Renew my thoughts right now and anchor my mind on what is pure and true."
        ),
        PureScripture(
            id: "psalm5110",
            reference: "Psalm 51:10",
            text: "Create in me a pure heart, O God, and renew a steadfast spirit within me.",
            prayerPrompt: "Create a clean heart in me today and keep my spirit steadfast."
        ),
        PureScripture(
            id: "rom122",
            reference: "Romans 12:2",
            text: "Do not conform to the pattern of this world, but be transformed by the renewing of your mind.",
            prayerPrompt: "Transform my habits one faithful decision at a time."
        ),
        PureScripture(
            id: "matt2641",
            reference: "Matthew 26:41",
            text: "Watch and pray so that you will not fall into temptation. The spirit is willing, but the flesh is weak.",
            prayerPrompt: "Help me stay alert, step away from triggers, and pray through this urge."
        ),
        PureScripture(
            id: "gal522",
            reference: "Galatians 5:22–23",
            text: "The fruit of the Spirit is love, joy, peace, forbearance, kindness, goodness, faithfulness, gentleness and self-control.",
            prayerPrompt: "Fill me with self-control and peace in this exact minute."
        )
    ]

    // Persisted Data
    var recoveryStartedAt: Date = Date()
    var events: [PureEvent] = []
    var spiritualEntries: [PureSpiritualEntry] = []
    var customTriggers: [String] = []

    // Live Verified Quotes & Peer-Reviewed PubMed Research Engine (rotates every 5m)
    let wisdom = PureVerifiedWisdomEngine()

    // Live 1-second clock tick
    var nowTick: Date = Date()

    // Discreet privacy mode (blurs sensitive numbers/labels on shared screens)
    var isPrivacyMasked: Bool {
        didSet { UserDefaults.standard.set(isPrivacyMasked, forKey: "NotchSprout.PurePrivacyMasked") }
    }

    // Always show mini streak badge in the right corner of the collapsed notch (without hovering)
    var showStreakOnNotch: Bool {
        didSet { UserDefaults.standard.set(showStreakOnNotch, forKey: "NotchSprout.PureShowStreakOnNotch") }
    }

    // Notch UI sub-mode (0 = Overview/Chart, 2 = Guided Log Wizard, 3 = In-Notch Full Analytics)
    var notchSubMode: Int = 0
    var hoveredDayIndex: Int? = nil
    var lastHoveredDayIndex: Int = 6
    var hoveredPieSliceIndex: Int? = nil
    var hoveredFormulaTip: Bool = false

    // Expanded Journal & History detail state + Delete confirmation + Export panel pin state
    var expandedEventID: UUID? = nil
    var expandedSpiritualID: UUID? = nil
    var confirmDeleteEventID: UUID? = nil
    var confirmDeleteSpiritualID: UUID? = nil
    var isExportingPanelOpen: Bool = false

    // Quick Log Form State (no @State in views!)
    var draftType: PureEventType = .urge
    var draftDate: Date = Date()
    var draftHour: Int = Calendar.current.component(.hour, from: Date())
    var draftMinute: Int = Calendar.current.component(.minute, from: Date())
    var draftSecond: Int = Calendar.current.component(.second, from: Date())
    var draftDurationMinutes: Int = 5
    var draftIntensity: Int = 6
    var draftSelectedTriggers: Set<String> = []
    var draftEmotion: String = ""
    var draftEnvironment: String = "Bedroom"
    var draftBehaviour: String = "Urge"
    var draftCoping: Set<String> = ["Prayer"]
    var draftScriptureRef: String = "1 Corinthians 10:13"
    var draftNotes: String = ""
    var draftLesson: String = ""

    // Master Guided Log Wizard + Viral Checkout Receipt State (zero @State in views)
    var wizardStep: Int = 0 // 0=Kind, 1=Triggers/Mood, 2=Time/Note, 3=Place, 4=Intensity Dial, 5=Urge Mind-Anchor or Relapse Lesson, 6=Relapse Overcome Plan, 7=Receipt Slip
    var wizardKind: PureMasterLogKind = .urge
    var wizardUrgeResisted: Bool = false
    var wizardTriggerCategoryIndex: Int = -1 // -1 = Popular, 0...9 = 10 Evidence Categories
    var wizardTriggerSearchText: String = ""
    var wizardCustomTriggersText: String = ""
    var wizardCustomPlaceText: String = ""
    var wizardUserEditedTime: Bool = false
    var wizardRelapseCount: Int = 1
    var wizardReflectionMood: String = "Reflective"
    var wizardDialPosition: Double = 6.0
    var wizardUrgeQuestions: [PureMindAnchorQuestion] = []
    var wizardUrgeAnswers: [String] = []
    var wizardUrgeQuestionIndex: Int = 0
    var wizardRelapseLessonText: String = ""
    var wizardRelapseOvercomeText: String = ""
    var wizardHoveredKind: PureMasterLogKind? = nil
    var pureTabRevealed: Bool = false
    var pureLogButtonHovered: Bool = false
    var wizardSessionStartedAt: Date = Date()
    var wizardActiveUrgeEventID: UUID? = nil
    var wizardReceiptLoading: Bool = false
    var wizardReceiptPrintProgress: Double = 0.0
    var wizardActiveReceipt: PureReceiptSlip? = nil
    var wizardReceiptTask: Task<Void, Never>? = nil

    // Spiritual / Journal Quick Form State
    var journalPrayed: Bool = true
    var journalBibleRead: Bool = true
    var journalChapters: Int = 1
    var journalScripture: String = "Psalm 51:10"
    var journalGratitude: String = ""
    var journalPrayerRequest: String = ""
    var journalCommitment: String = ""
    var journalReflection: String = ""

    // Full Analytics Window State
    var analyticsTab: Int = 0 // 0 Overview, 1 Patterns, 2 Compare, 3 Calendar & History, 4 Spiritual & Journal, 5 Export & Privacy
    var selectedTimeframe: PureTimeframe = .weekly
    var selectedComparison: PureComparisonPreset = .monthVsPrev
    var calendarYear: Int = Calendar.current.component(.year, from: Date())
    var calendarMonthDate: Date = Date()
    var selectedCalendarDate: Date = Calendar.current.startOfDay(for: Date())
    var selectedCalendarDay: Date? = nil
    var hoveredHourlyIndex: Int? = nil
    var hoveredWeekdayIndex: Int? = nil
    var searchQuery: String = ""
    var filterEventType: PureEventType? = nil
    var filterTrigger: String = ""
    var filterEmotion: String = ""
    var filterEnvironment: String = ""
    var exportStatusMessage: String = ""
    var confirmDeleteAllArmed: Bool = false

    // Inline Log History & Journal Editor State (zero @State in views)
    var editingEventID: UUID? = nil
    var editEventTitle: String = ""
    var editEventType: PureEventType = .urge
    var editEventDate: Date = Date()
    var editEventIntensity: Int = 5
    var editEventPlace: String = ""
    var editEventTriggersText: String = ""
    var editEventEmotion: String = ""
    var editEventNotes: String = ""

    var editingSpiritualID: UUID? = nil
    var editSpiritualTitle: String = ""
    var editSpiritualReflection: String = ""

    private var tickTimer: Timer?
    private let storageURL: URL

    var allTriggers: [String] {
        Self.builtInTriggers + customTriggers.filter { !Self.builtInTriggers.contains($0) }
    }

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = appSupport.appendingPathComponent("NotchSprout", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.storageURL = dir.appendingPathComponent("pure_database.json")
        self.isPrivacyMasked = UserDefaults.standard.bool(forKey: "NotchSprout.PurePrivacyMasked")
        if UserDefaults.standard.object(forKey: "NotchSprout.PureShowStreakOnNotch") == nil {
            self.showStreakOnNotch = true
        } else {
            self.showStreakOnNotch = UserDefaults.standard.bool(forKey: "NotchSprout.PureShowStreakOnNotch")
        }
        loadDatabase()

        // Clean up any legacy AI API keys stored locally
        let legacyAIKeys = [
            "NotchSprout.Pure.GroqAPIKey",
            "NotchSprout.Pure.GroqBackupAPIKey",
            "NotchSprout.Pure.OpenRouterAPIKey",
            "NotchSprout.Pure.GeminiAPIKey",
            "NotchSprout.Pure.AIAutoSave"
        ]
        for key in legacyAIKeys {
            UserDefaults.standard.removeObject(forKey: key)
        }

        let pureWipeKey = "NotchSprout.DidWipePureKeepStreakV1"
        if !UserDefaults.standard.bool(forKey: pureWipeKey) {
            let preservedStreakStart = currentStreakStartDate
            recoveryStartedAt = preservedStreakStart
            events = []
            spiritualEntries = []
            customTriggers = []
            saveDatabase()
            UserDefaults.standard.set(true, forKey: pureWipeKey)
        }

        startClock()
    }

    private func startClock() {
        tickTimer?.invalidate()
        let t = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.nowTick = Date()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        tickTimer = t
    }

    // MARK: - Live Counters & Streak Engine

    var sortedRelapses: [PureEvent] {
        events.filter { $0.type == .relapse }.sorted { $0.startTime < $1.startTime }
    }

    var latestRelapseDate: Date? {
        sortedRelapses.last?.startTime
    }

    var currentStreakStartDate: Date {
        if let latest = latestRelapseDate {
            return max(recoveryStartedAt, latest)
        }
        return recoveryStartedAt
    }

    var secondsSinceLastRelapse: Int {
        max(0, Int(nowTick.timeIntervalSince(currentStreakStartDate)))
    }

    var secondsSinceRecoveryStart: Int {
        max(0, Int(nowTick.timeIntervalSince(recoveryStartedAt)))
    }

    var secondsSinceLastUrge: Int? {
        guard let last = events
            .filter({ $0.type == .urge || $0.type == .resistedUrge || $0.type == .relapse })
            .max(by: { $0.startTime < $1.startTime }) else { return nil }
        return max(0, Int(nowTick.timeIntervalSince(last.startTime)))
    }

    var secondsSinceLastResistance: Int? {
        guard let last = events
            .filter({ $0.type == .resistedUrge })
            .max(by: { $0.startTime < $1.startTime }) else { return nil }
        return max(0, Int(nowTick.timeIntervalSince(last.startTime)))
    }

    var streakHistory: [PureStreakRecord] {
        let relapses = sortedRelapses
        var records: [PureStreakRecord] = []
        var cursor = recoveryStartedAt
        for r in relapses {
            let dur = max(0, Int(r.startTime.timeIntervalSince(cursor)))
            records.append(PureStreakRecord(startedAt: cursor, endedAt: r.startTime, durationSeconds: dur, isCurrent: false))
            cursor = r.startTime
        }
        let currentDur = max(0, Int(nowTick.timeIntervalSince(cursor)))
        records.append(PureStreakRecord(startedAt: cursor, endedAt: nil, durationSeconds: currentDur, isCurrent: true))
        return records.reversed()
    }

    var longestStreakSeconds: Int {
        streakHistory.map(\.durationSeconds).max() ?? secondsSinceLastRelapse
    }

    var averageStreakSeconds: Int {
        let all = streakHistory
        guard !all.isEmpty else { return 0 }
        return all.reduce(0) { $0 + $1.durationSeconds } / all.count
    }

    var currentMilestoneInfo: (currentDays: Int, nextMilestoneDays: Int, progress: Double) {
        let days = secondsSinceLastRelapse / 86400
        let next = Self.milestonesDays.first(where: { $0 > days }) ?? 365
        let prev = Self.milestonesDays.last(where: { $0 <= days }) ?? 0
        let span = max(1, (next - prev) * 86400)
        let into = max(0, secondsSinceLastRelapse - prev * 86400)
        return (days, next, min(1.0, Double(into) / Double(span)))
    }

    // MARK: - Core Calculation Rules (§21)

    /// Resistance % = Resisted urges ÷ (Resisted urges + Relapses) × 100
    func resistanceStats(in list: [PureEvent]) -> (resisted: Int, relapses: Int, percent: Int) {
        let resisted = list.filter { $0.type == .resistedUrge }.count
        let relapses = list.filter { $0.type == .relapse }.count
        let denom = resisted + relapses
        guard denom > 0 else { return (0, 0, 100) }
        let pct = max(0, min(100, Int((Double(resisted) / Double(denom) * 100.0).rounded())))
        return (resisted, relapses, pct)
    }

    var lifetimeResistance: (resisted: Int, relapses: Int, percent: Int) {
        resistanceStats(in: events)
    }

    /// Urge duration buckets (<1m, 1-5m, 5-15m, 15-30m, >30m)
    func urgeDurationBuckets(in list: [PureEvent]) -> [(label: String, count: Int)] {
        let valid = list.filter { ($0.type == .urge || $0.type == .resistedUrge || $0.type == .relapse) && $0.durationSeconds > 0 }
        let b1 = valid.filter { $0.durationSeconds < 60 }.count
        let b2 = valid.filter { $0.durationSeconds >= 60 && $0.durationSeconds < 300 }.count
        let b3 = valid.filter { $0.durationSeconds >= 300 && $0.durationSeconds < 900 }.count
        let b4 = valid.filter { $0.durationSeconds >= 900 && $0.durationSeconds < 1800 }.count
        let b5 = valid.filter { $0.durationSeconds >= 1800 }.count
        return [
            ("<1m", b1), ("1–5m", b2), ("5–15m", b3), ("15–30m", b4), (">30m", b5)
        ]
    }

    func averageSecondsBetweenUrges(in list: [PureEvent]) -> Int? {
        let urges = list
            .filter { $0.type == .urge || $0.type == .resistedUrge || $0.type == .relapse }
            .sorted { $0.startTime < $1.startTime }
        guard urges.count >= 2 else { return nil }
        var totalGap: TimeInterval = 0
        for i in 1..<urges.count {
            totalGap += max(0, urges[i].startTime.timeIntervalSince(urges[i - 1].startTime))
        }
        return Int(totalGap / Double(urges.count - 1))
    }

    func summarize(events subset: [PureEvent], label: String) -> PurePeriodSummary {
        let urges = subset.filter { $0.type == .urge || $0.type == .resistedUrge || $0.type == .relapse }
        let res = resistanceStats(in: subset)
        let durations = urges.map(\.durationSeconds).filter { $0 > 0 }
        let totalDur = durations.reduce(0, +)
        let avgDur = durations.isEmpty ? 0 : totalDur / durations.count

        var trigCounts: [String: Int] = [:]
        var emoCounts: [String: Int] = [:]
        var copeCounts: [String: Int] = [:]
        for e in subset {
            for t in e.triggers { trigCounts[t, default: 0] += 1 }
            if !e.emotion.isEmpty { emoCounts[e.emotion, default: 0] += 1 }
            for c in e.copingStrategies { copeCounts[c, default: 0] += 1 }
        }

        return PurePeriodSummary(
            label: label,
            totalEvents: subset.count,
            urgeCount: urges.count,
            resistedCount: res.resisted,
            relapseCount: res.relapses,
            copingCount: subset.filter { $0.type == .copingActivity }.count,
            reflectionCount: subset.filter { $0.type == .reflection }.count,
            resistancePercent: res.percent,
            totalUrgeSeconds: totalDur,
            avgUrgeSeconds: avgDur,
            shortestUrgeSeconds: durations.min() ?? 0,
            longestUrgeSeconds: durations.max() ?? 0,
            topTrigger: trigCounts.max(by: { $0.value < $1.value })?.key ?? "—",
            topEmotion: emoCounts.max(by: { $0.value < $1.value })?.key ?? "—",
            topCoping: copeCounts.max(by: { $0.value < $1.value })?.key ?? "—",
            longestStreakSeconds: longestStreakSeconds
        )
    }

    func events(from start: Date, to end: Date) -> [PureEvent] {
        events.filter { $0.startTime >= start && $0.startTime < end }
    }

    func comparisonSummaries(for preset: PureComparisonPreset) -> (PurePeriodSummary, PurePeriodSummary) {
        let cal = Calendar.current
        let now = Date()
        let year = cal.component(.year, from: now)

        switch preset {
        case .monthVsPrev:
            let thisStart = cal.date(from: cal.dateComponents([.year, .month], from: now)) ?? now
            let nextStart = cal.date(byAdding: .month, value: 1, to: thisStart) ?? now
            let prevStart = cal.date(byAdding: .month, value: -1, to: thisStart) ?? now
            return (
                summarize(events: events(from: thisStart, to: nextStart), label: "This Month"),
                summarize(events: events(from: prevStart, to: thisStart), label: "Last Month")
            )
        case .q1VsQ2:
            let q1Start = cal.date(from: DateComponents(year: year, month: 1, day: 1)) ?? now
            let q2Start = cal.date(from: DateComponents(year: year, month: 4, day: 1)) ?? now
            let q3Start = cal.date(from: DateComponents(year: year, month: 7, day: 1)) ?? now
            return (
                summarize(events: events(from: q1Start, to: q2Start), label: "Q1 (Jan–Mar)"),
                summarize(events: events(from: q2Start, to: q3Start), label: "Q2 (Apr–Jun)")
            )
        case .h1VsH2:
            let h1Start = cal.date(from: DateComponents(year: year, month: 1, day: 1)) ?? now
            let h2Start = cal.date(from: DateComponents(year: year, month: 7, day: 1)) ?? now
            let nextY = cal.date(from: DateComponents(year: year + 1, month: 1, day: 1)) ?? now
            return (
                summarize(events: events(from: h1Start, to: h2Start), label: "H1 (Jan–Jun)"),
                summarize(events: events(from: h2Start, to: nextY), label: "H2 (Jul–Dec)")
            )
        case .yearVsPrev:
            let yStart = cal.date(from: DateComponents(year: year, month: 1, day: 1)) ?? now
            let nextY = cal.date(from: DateComponents(year: year + 1, month: 1, day: 1)) ?? now
            let prevY = cal.date(from: DateComponents(year: year - 1, month: 1, day: 1)) ?? now
            return (
                summarize(events: events(from: yStart, to: nextY), label: "\(year)"),
                summarize(events: events(from: prevY, to: yStart), label: "\(year - 1)")
            )
        case .last30VsPrior30:
            let d30 = cal.date(byAdding: .day, value: -30, to: now) ?? now
            let d60 = cal.date(byAdding: .day, value: -60, to: now) ?? now
            return (
                summarize(events: events(from: d30, to: now.addingTimeInterval(1)), label: "Last 30 Days"),
                summarize(events: events(from: d60, to: d30), label: "Prior 30 Days")
            )
        }
    }

    func triggerBreakdown() -> [(trigger: String, total: Int, resisted: Int, relapses: Int)] {
        var map: [String: (total: Int, resisted: Int, relapses: Int)] = [:]
        for e in events {
            for t in e.triggers {
                var cur = map[t] ?? (0, 0, 0)
                cur.total += 1
                if e.type == .resistedUrge { cur.resisted += 1 }
                if e.type == .relapse { cur.relapses += 1 }
                map[t] = cur
            }
        }
        return map.map { ($0.key, $0.value.total, $0.value.resisted, $0.value.relapses) }
            .sorted { $0.total > $1.total }
    }

    func detailedTriggerBreakdown() -> [(trigger: String, total: Int, urges: Int, resisted: Int, relapses: Int)] {
        var map: [String: (total: Int, urges: Int, resisted: Int, relapses: Int)] = [:]
        for e in events {
            let trigs = e.triggers.isEmpty ? ["Unspecified"] : e.triggers
            for t in trigs {
                var cur = map[t] ?? (0, 0, 0, 0)
                cur.total += 1
                if e.type == .urge { cur.urges += 1 }
                if e.type == .resistedUrge { cur.resisted += 1 }
                if e.type == .relapse { cur.relapses += 1 }
                map[t] = cur
            }
        }
        return map.map { ($0.key, $0.value.total, $0.value.urges, $0.value.resisted, $0.value.relapses) }
            .sorted { $0.total > $1.total }
    }

    func timeOfDayBreakdown() -> [(label: String, range: String, total: Int, urges: Int, resisted: Int, relapses: Int)] {
        let cal = Calendar.current
        let windows: [(String, String, (Int) -> Bool)] = [
            ("Morning", "5–11h", { $0 >= 5 && $0 <= 11 }),
            ("Afternoon", "12–16h", { $0 >= 12 && $0 <= 16 }),
            ("Evening", "17–21h", { $0 >= 17 && $0 <= 21 }),
            ("Night", "22–4h", { $0 >= 22 || $0 <= 4 })
        ]
        return windows.map { label, range, pred in
            let matching = events.filter { pred(cal.component(.hour, from: $0.startTime)) }
            return (
                label,
                range,
                matching.count,
                matching.filter { $0.type == .urge }.count,
                matching.filter { $0.type == .resistedUrge }.count,
                matching.filter { $0.type == .relapse }.count
            )
        }
    }

    func weekdayBreakdown() -> [(label: String, total: Int, urges: Int, resisted: Int, relapses: Int)] {
        let cal = Calendar.current
        let ordered: [(Int, String)] = [(2, "Mon"), (3, "Tue"), (4, "Wed"), (5, "Thu"), (6, "Fri"), (7, "Sat"), (1, "Sun")]
        return ordered.map { wd, label in
            let matching = events.filter { cal.component(.weekday, from: $0.startTime) == wd }
            return (
                label,
                matching.count,
                matching.filter { $0.type == .urge }.count,
                matching.filter { $0.type == .resistedUrge }.count,
                matching.filter { $0.type == .relapse }.count
            )
        }
    }

    func copingEffectiveness() -> [(strategy: String, uses: Int, resistedRate: Int, avgDurationSecs: Int)] {
        var map: [String: (uses: Int, resisted: Int, relapses: Int, totalSecs: Int, durCount: Int)] = [:]
        for e in events {
            for c in e.copingStrategies {
                var cur = map[c] ?? (0, 0, 0, 0, 0)
                cur.uses += 1
                if e.type == .resistedUrge { cur.resisted += 1 }
                if e.type == .relapse { cur.relapses += 1 }
                if e.durationSeconds > 0 {
                    cur.totalSecs += e.durationSeconds
                    cur.durCount += 1
                }
                map[c] = cur
            }
        }
        return map.map { key, val in
            let denom = val.resisted + val.relapses
            let rate = denom > 0 ? Int((Double(val.resisted) / Double(denom) * 100.0).rounded()) : 100
            let avg = val.durCount > 0 ? val.totalSecs / val.durCount : 0
            return (key, val.uses, rate, avg)
        }.sorted { $0.uses > $1.uses }
    }

    func triggerEnvironmentCombinations() -> [(combo: String, count: Int, relapses: Int)] {
        var map: [String: (count: Int, relapses: Int)] = [:]
        for e in events where e.type == .urge || e.type == .resistedUrge || e.type == .relapse {
            let place = e.environment.trimmingCharacters(in: .whitespacesAndNewlines)
            let safePlace = place.isEmpty ? "Unspecified" : place
            let trigList = e.triggers.isEmpty ? ["General Urge"] : e.triggers
            for t in trigList {
                let key = "\(t) · \(safePlace)"
                var cur = map[key] ?? (0, 0)
                cur.count += 1
                if e.type == .relapse { cur.relapses += 1 }
                map[key] = cur
            }
        }
        return map.map { ($0.key, $0.value.count, $0.value.relapses) }
            .sorted { $0.count > $1.count }
    }

    func emotionEnvironmentCombinations() -> [(combo: String, count: Int, relapses: Int)] {
        triggerEnvironmentCombinations()
    }

    func hourlyDistribution() -> [(hour: Int, resisted: Int, relapses: Int, urges: Int)] {
        let cal = Calendar.current
        return (0..<24).map { h in
            let matching = events.filter { cal.component(.hour, from: $0.startTime) == h }
            let res = matching.filter { $0.type == .resistedUrge }.count
            let rel = matching.filter { $0.type == .relapse }.count
            let urg = matching.filter { $0.type == .urge }.count
            return (h, res, rel, urg)
        }
    }

    func filteredEvents() -> [PureEvent] {
        events
            .filter { e in
                if let ft = filterEventType, e.type != ft { return false }
                if !filterTrigger.isEmpty && !e.triggers.contains(filterTrigger) { return false }
                if !filterEmotion.isEmpty && e.emotion != filterEmotion { return false }
                if !filterEnvironment.isEmpty && e.environment != filterEnvironment { return false }
                let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if !q.isEmpty {
                    let hay = "\(e.type.rawValue) \(e.triggers.joined(separator: " ")) \(e.emotion) \(e.environment) \(e.notes) \(e.lessonLearned) \(e.scriptureRef)".lowercased()
                    if !hay.contains(q) { return false }
                }
                return true
            }
            .sorted { $0.startTime > $1.startTime }
    }

    // MARK: - CRUD Operations

    func addEvent(_ event: PureEvent) {
        events.append(event)
        if event.type != .relapse && event.startTime < recoveryStartedAt {
            recoveryStartedAt = event.startTime
        }
        nowTick = Date()
        saveDatabase()
    }

    func setDraftToNow() {
        let now = Date()
        let cal = Calendar.current
        draftDate = now
        draftHour = cal.component(.hour, from: now)
        draftMinute = cal.component(.minute, from: now)
        draftSecond = cal.component(.second, from: now)
        wizardUserEditedTime = false
    }

    func resolvedDraftDate() -> Date {
        let now = Date()
        if !wizardUserEditedTime {
            return now
        }
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: draftDate)
        comps.hour = min(23, max(0, draftHour))
        comps.minute = min(59, max(0, draftMinute))
        comps.second = min(59, max(0, draftSecond))
        let candidate = cal.date(from: comps) ?? draftDate
        return min(now, candidate)
    }

    func saveDraftEvent() {
        let exactStart = resolvedDraftDate()
        let durSecs = max(0, draftDurationMinutes * 60)
        let event = PureEvent(
            type: draftType,
            startTime: exactStart,
            endTime: exactStart.addingTimeInterval(TimeInterval(durSecs)),
            durationSeconds: durSecs,
            intensity: draftIntensity,
            triggers: Array(draftSelectedTriggers).sorted(),
            emotion: draftEmotion,
            environment: draftEnvironment,
            behaviourCategory: draftType.rawValue,
            copingStrategies: Array(draftCoping).sorted(),
            scriptureRef: draftScriptureRef,
            notes: draftNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            lessonLearned: draftLesson.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        addEvent(event)
        draftNotes = ""
        draftLesson = ""
        setDraftToNow()
        notchSubMode = 0
    }

    // MARK: - Master Guided Log Wizard Actions

    func openMasterLogWizard() {
        wizardReceiptTask?.cancel()
        wizardStep = 0
        wizardKind = .urge
        wizardUrgeResisted = false
        wizardTriggerCategoryIndex = -1
        wizardTriggerSearchText = ""
        wizardCustomTriggersText = ""
        wizardCustomPlaceText = ""
        wizardRelapseCount = 1
        wizardReflectionMood = "Reflective"
        draftSelectedTriggers = []
        draftEmotion = ""
        draftEnvironment = "Bedroom"
        draftIntensity = 6
        wizardDialPosition = 6.0
        draftNotes = ""
        draftLesson = ""
        journalReflection = ""
        prepareUrgeQuestionSession()
        wizardRelapseLessonText = ""
        wizardRelapseOvercomeText = ""
        wizardSessionStartedAt = Date()
        wizardActiveUrgeEventID = nil
        setDraftToNow()
        wizardReceiptLoading = false
        wizardReceiptPrintProgress = 0.0
        wizardActiveReceipt = nil
        notchSubMode = 2
    }

    private static let shownUrgeQuestionIDsKey = "NotchSprout.Pure.ShownUrgeQuestionIDsV3"
    private static var cachedOfflineUrgeQuestions: [PureMindAnchorQuestion]? = nil

    private static let fallbackUrgeQuestions: [PureMindAnchorQuestion] = [
        PureMindAnchorQuestion(id: "PF01", pillar: "UPSC & Exam Near", prompt: "Your UPSC exam is coming closer with every single day that passes. What single study target is worth protecting right now instead of giving in?"),
        PureMindAnchorQuestion(id: "PF02", pillar: "Parents at Home", prompt: "Picture your parents back at home waiting quietly and praying for you. Why is seeing your parents smile worth infinitely more than this temporary urge?"),
        PureMindAnchorQuestion(id: "PF03", pillar: "Partner Vili", prompt: "Think of Vili and the real love, trust, and loyalty Vili deserves from you. What promise of purity are you choosing to keep for Vili right now?"),
        PureMindAnchorQuestion(id: "PF04", pillar: "Brother's PG & Bank Work", prompt: "Think of your brother struggling through his PG studies and demanding bank work. How can you honor your brother's hard effort right now?"),
        PureMindAnchorQuestion(id: "PF05", pillar: "My Sister", prompt: "Think of your sister back home believing in you and praying for your success. How can you be the strong, honorable brother she believes in right now?"),
        PureMindAnchorQuestion(id: "PF06", pillar: "Niece & Nephew", prompt: "Picture your little niece and nephew smiling and looking up to you. What kind of uncle and role model do you want to be for them right now?"),
        PureMindAnchorQuestion(id: "PF07", pillar: "Family Back at Home", prompt: "Picture your whole family back at home standing behind you with quiet love and hope. How can you honor everyone back at home in this exact minute?"),
        PureMindAnchorQuestion(id: "PF08", pillar: "Society Waiting for Me", prompt: "Think of your society and community back home watching and hoping to see you rise. How does winning this private battle prepare you to serve them?"),
        PureMindAnchorQuestion(id: "PF09", pillar: "Jesus & Rapture", prompt: "Think about the Rapture — Jesus could return in the twinkling of an eye, even tonight. If Jesus returned within this hour, what do you want Him to find you doing?"),
        PureMindAnchorQuestion(id: "PF10", pillar: "Spiritual Life", prompt: "Think about how peaceful and alive your spiritual life feels when your conscience is clean. What spiritual habit will you turn to right now?"),
        PureMindAnchorQuestion(id: "PF11", pillar: "My Health", prompt: "Think about the heavy brain fog and poor sleep that always follow a relapse. What real care does your body actually need right now?"),
        PureMindAnchorQuestion(id: "PF12", pillar: "My Confidence", prompt: "Think about how steady your posture, voice, and eye contact feel on your cleanest days. How strong will you feel 10 minutes from now after beating this wave?")
    ]

    private static func loadOfflineUrgeQuestionBank() -> [PureMindAnchorQuestion] {
        if let cached = cachedOfflineUrgeQuestions, !cached.isEmpty {
            return cached
        }
        let execDir = Bundle.main.bundleURL.deletingLastPathComponent()
        let cwdDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
        let candidateURLs: [URL?] = [
            Bundle.main.url(forResource: "pure_2000_urge_questions", withExtension: "json"),
            Bundle.main.resourceURL?.appendingPathComponent("pure_2000_urge_questions.json"),
            execDir.appendingPathComponent("Resources/pure_2000_urge_questions.json"),
            cwdDir.appendingPathComponent("Resources/pure_2000_urge_questions.json")
        ]
        for maybeURL in candidateURLs {
            guard let url = maybeURL,
                  let data = try? Data(contentsOf: url),
                  let decoded = try? JSONDecoder().decode(PureOfflineQuestionFile.self, from: data),
                  !decoded.questions.isEmpty else { continue }
            cachedOfflineUrgeQuestions = decoded.questions
            return decoded.questions
        }
        cachedOfflineUrgeQuestions = fallbackUrgeQuestions
        return fallbackUrgeQuestions
    }

    private func loadShownUrgeQuestionIDs() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: Self.shownUrgeQuestionIDsKey) ?? [])
    }

    private func recordShownUrgeQuestionIDs(_ ids: [String], resetPool: Bool) {
        var shown = resetPool ? Set<String>() : loadShownUrgeQuestionIDs()
        for id in ids { shown.insert(id) }
        UserDefaults.standard.set(Array(shown), forKey: Self.shownUrgeQuestionIDsKey)
    }

    func prepareUrgeQuestionSession() {
        let bank = Self.loadOfflineUrgeQuestionBank()
        // Random count per urge: minimum 5, usually 5-7, occasionally up to 8-10
        let countOptions = [5, 5, 6, 6, 6, 7, 7, 8, 9, 10]
        let targetCount = min(bank.count, countOptions.randomElement() ?? 5)

        var shown = loadShownUrgeQuestionIDs()
        var unused = bank.filter { !shown.contains($0.id) }
        if unused.count < targetCount {
            // Only cycles back once all 2,025 questions have been used
            shown.removeAll()
            unused = bank
        }

        // Group unused questions by pillar so every session spans diverse pillars with no back-to-back repeats
        var byPillar: [String: [PureMindAnchorQuestion]] = [:]
        for q in unused {
            byPillar[q.pillar, default: []].append(q)
        }
        var pillarKeys = Array(byPillar.keys).shuffled()
        for key in pillarKeys {
            byPillar[key]?.shuffle()
        }

        var picked: [PureMindAnchorQuestion] = []
        var round = 0
        while picked.count < targetCount {
            var addedThisRound = false
            for key in pillarKeys {
                guard picked.count < targetCount else { break }
                if let list = byPillar[key], round < list.count {
                    picked.append(list[round])
                    addedThisRound = true
                }
            }
            if !addedThisRound { break }
            round += 1
            pillarKeys.shuffle()
        }

        wizardUrgeQuestions = picked
        wizardUrgeAnswers = Array(repeating: "", count: picked.count)
        wizardUrgeQuestionIndex = 0
    }

    func selectWizardKind(_ kind: PureMasterLogKind) {
        ChartHapticTickEngine.shared.playTick(step: 2)
        wizardKind = kind
        wizardStep = 1
    }

    func toggleWizardTrigger(_ trigger: String) {
        ChartHapticTickEngine.shared.playTick(step: 1)
        if draftSelectedTriggers.contains(trigger) {
            draftSelectedTriggers.remove(trigger)
        } else {
            draftSelectedTriggers.insert(trigger)
        }
    }

    func absorbCustomCommaTriggers() {
        let parts = wizardCustomTriggersText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !parts.isEmpty else { return }
        var addedCustom = false
        for item in parts {
            draftSelectedTriggers.insert(item)
            if !allTriggers.contains(where: { $0.caseInsensitiveCompare(item) == .orderedSame }) {
                customTriggers.append(item)
                addedCustom = true
            }
        }
        wizardCustomTriggersText = ""
        if addedCustom {
            saveDatabase()
        }
    }

    func applyQuickTimeOffset(minutesAgo: Int) {
        ChartHapticTickEngine.shared.playTick(step: 1)
        let target = Date().addingTimeInterval(-Double(minutesAgo * 60))
        let cal = Calendar.current
        draftDate = target
        draftHour = cal.component(.hour, from: target)
        draftMinute = cal.component(.minute, from: target)
        draftSecond = cal.component(.second, from: target)
        wizardUserEditedTime = (minutesAgo > 0)
    }

    func scrubWizardDial(to position: Double) {
        let clampedPos = max(1.0, min(10.0, position))
        wizardDialPosition = clampedPos
        let rounded = Int(clampedPos.rounded())
        if rounded != draftIntensity {
            draftIntensity = rounded
            ChartHapticTickEngine.shared.playTick(step: rounded)
        }
    }

    func snapWizardDial() {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
            wizardDialPosition = Double(draftIntensity)
        }
    }

    func toggleReceiptTask(id: UUID) {
        guard var slip = wizardActiveReceipt,
              let idx = slip.tasks.firstIndex(where: { $0.id == id }) else { return }
        slip.tasks[idx].isDone.toggle()
        wizardActiveReceipt = slip
        ChartHapticTickEngine.shared.playCheckChime()
    }

    func markActiveSlipUrgeAsResisted() {
        if let targetID = wizardActiveUrgeEventID,
           let idx = events.firstIndex(where: { $0.id == targetID }) {
            let elapsedSecs = max(30, min(3600, Int(Date().timeIntervalSince(wizardSessionStartedAt))))
            var updated = events[idx]
            updated.type = .resistedUrge
            updated.behaviourCategory = PureEventType.resistedUrge.rawValue
            updated.durationSeconds = max(updated.durationSeconds, elapsedSecs)
            updated.endTime = updated.startTime.addingTimeInterval(TimeInterval(updated.durationSeconds))
            events[idx] = updated
            nowTick = Date()
            saveDatabase()
        }
        wizardActiveUrgeEventID = nil
        ChartHapticTickEngine.shared.playCheckChime()
        notchSubMode = 0
    }

    func submitMasterLogAndPrintReceipt() {
        absorbCustomCommaTriggers()
        let exactStart = resolvedDraftDate()
        let isBackdated = wizardUserEditedTime && Date().timeIntervalSince(exactStart) > 90
        let customPlace = wizardCustomPlaceText.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalPlace = customPlace.isEmpty ? draftEnvironment : customPlace
        let finalTriggers = Array(draftSelectedTriggers).sorted()
        let receiptNo = String(format: "PURE-%04d", events.count + spiritualEntries.count + 1)
        let realElapsedSecs = max(30, min(3600, Int(Date().timeIntervalSince(wizardSessionStartedAt))))
        wizardActiveUrgeEventID = nil

        let entryLabel: String
        let loggedIntensity: Int?
        let loggedNotes: String
        let loggedCount: Int

        switch wizardKind {
        case .urge:
            let resolvedType: PureEventType = wizardUrgeResisted ? .resistedUrge : .urge
            let formattedNote: String
            var lastAnswerSummary = ""
            if !wizardUrgeResisted && !wizardUrgeQuestions.isEmpty {
                let bankCount = Self.loadOfflineUrgeQuestionBank().count
                let alreadyShown = loadShownUrgeQuestionIDs().count
                let shouldReset = (alreadyShown + wizardUrgeQuestions.count) >= bankCount
                recordShownUrgeQuestionIDs(wizardUrgeQuestions.map(\.id), resetPool: shouldReset)

                var qaBlocks: [String] = []
                for idx in wizardUrgeQuestions.indices {
                    let q = wizardUrgeQuestions[idx]
                    let rawA = idx < wizardUrgeAnswers.count ? wizardUrgeAnswers[idx] : ""
                    let cleanA = rawA.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !cleanA.isEmpty {
                        qaBlocks.append("\(idx + 1). \(q.prompt)\n→ \(cleanA)")
                        lastAnswerSummary = cleanA
                    }
                }
                formattedNote = qaBlocks.joined(separator: "\n\n")
                if !formattedNote.isEmpty {
                    let journalEntry = PureSpiritualEntry(
                        date: exactStart,
                        prayedToday: false,
                        bibleReadToday: false,
                        chaptersCompleted: 0,
                        scriptureReference: "Urge Reflection · \(qaBlocks.count) Questions",
                        gratitude: "",
                        prayerRequest: "",
                        commitment: lastAnswerSummary,
                        reflection: formattedNote
                    )
                    spiritualEntries.insert(journalEntry, at: 0)
                }
            } else {
                formattedNote = draftNotes.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            let event = PureEvent(
                type: resolvedType,
                startTime: exactStart,
                durationSeconds: realElapsedSecs,
                intensity: draftIntensity,
                triggers: finalTriggers,
                emotion: "",
                environment: finalPlace,
                behaviourCategory: resolvedType.rawValue,
                notes: formattedNote,
                lessonLearned: lastAnswerSummary
            )
            addEvent(event)
            if resolvedType == .urge {
                wizardActiveUrgeEventID = event.id
            }
            entryLabel = wizardUrgeResisted ? "Resisted Urge" : "Urge"
            loggedIntensity = draftIntensity
            loggedNotes = formattedNote
            loggedCount = 1

        case .relapse:
            let count = max(1, min(5, wizardRelapseCount))
            let cleanLesson = wizardRelapseLessonText.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanOvercome = wizardRelapseOvercomeText.trimmingCharacters(in: .whitespacesAndNewlines)
            var noteBlocks: [String] = []
            if !cleanLesson.isEmpty {
                noteBlocks.append("Lesson Learned:\n\(cleanLesson)")
            }
            if !cleanOvercome.isEmpty {
                noteBlocks.append("How I'll Overcome Next Time:\n\(cleanOvercome)")
            }
            let combinedRelapseReflection = noteBlocks.joined(separator: "\n\n")

            for i in 0..<count {
                // Keep every multi-relapse timestamp at or before exactStart (never in the future!)
                let offsetBack = Double((count - 1 - i) * 60)
                let stamp = exactStart.addingTimeInterval(-offsetBack)
                let event = PureEvent(
                    type: .relapse,
                    startTime: stamp,
                    durationSeconds: realElapsedSecs,
                    intensity: draftIntensity,
                    triggers: finalTriggers,
                    emotion: "",
                    environment: finalPlace,
                    behaviourCategory: "Relapse",
                    notes: combinedRelapseReflection,
                    lessonLearned: cleanLesson
                )
                addEvent(event)
            }
            // Also save the organized Lesson & Overcome Plan directly into the Journal
            if !combinedRelapseReflection.isEmpty {
                let titleSuffix = finalTriggers.first ?? finalPlace
                let journalCopy = PureSpiritualEntry(
                    date: exactStart,
                    prayedToday: false,
                    bibleReadToday: false,
                    chaptersCompleted: 0,
                    scriptureReference: "Relapse Plan · \(titleSuffix)",
                    gratitude: "",
                    prayerRequest: "",
                    commitment: cleanOvercome,
                    reflection: combinedRelapseReflection
                )
                spiritualEntries.insert(journalCopy, at: 0)
                saveDatabase()
            }
            // Guarantee live streak clock resets immediately to 00:00:00 (or counts cleanly from backdated relapse)
            if recoveryStartedAt > exactStart {
                recoveryStartedAt = exactStart
                saveDatabase()
            }
            nowTick = Date()
            entryLabel = count > 1 ? "Relapse (\(count)x)" : "Relapse"
            loggedIntensity = draftIntensity
            loggedNotes = cleanOvercome.isEmpty ? cleanLesson : cleanOvercome
            loggedCount = count

        case .reflection:
            let noteText = journalReflection.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !noteText.isEmpty else { return }
            let spiritual = PureSpiritualEntry(
                date: exactStart,
                prayedToday: journalPrayed,
                bibleReadToday: journalBibleRead,
                chaptersCompleted: journalBibleRead ? max(1, journalChapters) : 0,
                scriptureReference: wizardReflectionMood,
                gratitude: "",
                prayerRequest: "",
                commitment: "",
                reflection: noteText
            )
            spiritualEntries.insert(spiritual, at: 0)
            let refEvent = PureEvent(
                type: .reflection,
                startTime: exactStart,
                durationSeconds: 0,
                intensity: 3,
                triggers: [],
                emotion: wizardReflectionMood,
                environment: "",
                behaviourCategory: "Reflection",
                notes: noteText
            )
            addEvent(refEvent)
            journalReflection = ""
            entryLabel = "Note / Reflection"
            loggedIntensity = nil
            loggedNotes = noteText
            loggedCount = 1
        }

        wizardStep = 7
        wizardReceiptLoading = false
        wizardReceiptPrintProgress = 0.0

        let shownQuotes = loadShownReceiptQuotes()
        let finalSlip = buildScienceBackedOfflineSlip(
            receiptNumber: receiptNo,
            loggedAt: exactStart,
            kindLabel: entryLabel,
            place: finalPlace,
            intensity: loggedIntensity,
            triggers: finalTriggers,
            notes: loggedNotes,
            relapseCount: loggedCount,
            isBackdated: isBackdated,
            shownQuotes: shownQuotes
        )
        recordShownReceiptQuote(finalSlip.encouragement)
        wizardActiveReceipt = finalSlip

        wizardReceiptTask?.cancel()
        wizardReceiptTask = Task { @MainActor in
            // Give SwiftUI one frame to mount the slip tucked inside the top printer slot,
            // then slowly feed it out top-to-bottom like a real shop receipt printer!
            try? await Task.sleep(nanoseconds: 65_000_000)
            guard !Task.isCancelled else { return }
            ChartHapticTickEngine.shared.playReceiptPrint()
            withAnimation(.easeOut(duration: 1.45)) {
                self.wizardReceiptPrintProgress = 1.0
            }
        }
    }

    private static let shownReceiptQuotesKey = "NotchSprout.Pure.ShownReceiptQuotes"
    private static let shownPlaybookActionsKey = "NotchSprout.Pure.ShownPlaybookActionsV1"

    private static let uniqueAntiRelapseQuoteBank: [String] = [
        "Five minutes of fake dopamine costs hours of peace and clarity.",
        "You never regret walking away from an urge; you only regret giving in.",
        "Don't trade your real streak for a counterfeit thrill that vanishes in seconds.",
        "The urge promises relief but always leaves heavier fog behind.",
        "Your future self tonight is silently thanking you for holding the line.",
        "A cheap click steals the focus you worked all week to build.",
        "Say no to this ten-minute impulse and keep your whole day clean.",
        "Strength is built in the exact second you choose discipline over escape.",
        "The craving is loud, not permanent; let it shout without obeying it.",
        "Every urge you outlast weakens the old wiring in your brain.",
        "Guard your mind now so you can sleep tonight with a clear conscience.",
        "Temporary numbness is never worth losing your self-respect.",
        "You didn't come this far just to hand control back to a habit.",
        "Step back from the screen — real freedom feels better than any pixel.",
        "Discipline hurts for two minutes; regret lingers all evening.",
        "Your body wants comfort, not sin — give it water, movement, and rest.",
        "One decisive walk across the room beats ten minutes of arguing with temptation.",
        "Keep your eyes clean today; peace of heart is worth more than a rush.",
        "The devil sells a highlight reel and hides the hangover.",
        "Refuse to let boredom make decisions for your character.",
        "Protect the streak you earned — it's proof you are stronger than this wave.",
        "Close the door on the first thought before it builds a nest.",
        "Real rest comes from stillness and prayer, never from a screen.",
        "Win this next sixty seconds and the momentum flips back to you.",
        "A moment of surrender breaks what weeks of steady courage built.",
        "You are not powerless — you just paused and chose awareness over autopilot.",
        "Let this urge pass like weather; you are the sky, not the storm.",
        "Don't feed a craving that only grows hungrier every time you obey it.",
        "Your calling is too important to waste energy on an empty loop.",
        "Choose the harder right now so tomorrow morning starts proud and clear.",
        "God always provides a way out — stand up and take the exit right now.",
        "A clean conscience tonight is the greatest reward you can give yourself.",
        "Boredom is just quiet time asking for purpose, not a relapse.",
        "Leave the urge unanswered and watch how fast it loses its power.",
        "Hold steady for five minutes; clarity always returns faster than you think.",
        "Every time you resist, you prove the old cycle no longer owns you."
    ]

    private func loadShownReceiptQuotes() -> [String] {
        UserDefaults.standard.stringArray(forKey: Self.shownReceiptQuotesKey) ?? []
    }

    private func recordShownReceiptQuote(_ quote: String) {
        let trimmed = quote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var shown = loadShownReceiptQuotes()
        if !shown.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            shown.append(trimmed)
            UserDefaults.standard.set(shown, forKey: Self.shownReceiptQuotesKey)
        }
    }

    private func resolveNeverRepeatedQuote(candidate: String, shownQuotes: [String]) -> String {
        let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        let alreadyUsed = trimmed.isEmpty || shownQuotes.contains { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        if !alreadyUsed {
            return trimmed
        }
        return nextUnusedVaultQuote(shownQuotes: shownQuotes)
    }

    private func nextUnusedVaultQuote(shownQuotes: [String]) -> String {
        let unused = Self.uniqueAntiRelapseQuoteBank.filter { quote in
            !shownQuotes.contains { $0.caseInsensitiveCompare(quote) == .orderedSame }
        }
        if let pick = unused.randomElement() {
            return pick
        }
        let dayName = DateFormatter().weekdaySymbols[Calendar.current.component(.weekday, from: Date()) - 1]
        return "Keep this \(dayName) clean — your peace is worth far more than a five-second rush."
    }

    private static let uniqueResetQuoteBank: [String] = [
        "A slip is a data point, not a life sentence — rise right back up.",
        "Honesty today is already stronger than hiding yesterday.",
        "You don't lose everything you learned; you start the next streak wiser.",
        "Grace meets you at the exact second you refuse to stay down.",
        "One stumble never defines your character; getting back up does.",
        "Close the shame door right now — the next clean hour starts immediately.",
        "Every steady recovery includes moments of honest resetting.",
        "Drop the guilt, keep the lesson, and walk cleanly into this next hour.",
        "Tomorrow morning will thank you for stopping the spiral right here.",
        "A righteous person falls and rises again — stand up steady today.",
        "You caught it honestly; now let peace, not shame, lead your next step.",
        "The strongest streak of your life can begin at this exact minute."
    ]

    private static let uniqueVictoryQuoteBank: [String] = [
        "Every urge you outlast makes the next one quieter and easier to beat.",
        "You just proved in real time that the impulse does not own you.",
        "That quiet pride you feel right now is what real freedom tastes like.",
        "One clean decision like this protects hours of focus and peace.",
        "You stood your ground when it counted — celebrate that strength.",
        "Your brain just saved a brand-new pathway of self-control.",
        "Walking away from temptation is a real victory worth honoring.",
        "Each resisted wave adds another brick to a stronger life.",
        "You chose your long-term peace over a five-second illusion.",
        "Well done — carry this clear mind straight into what matters today."
    ]

    private static let uniqueReflectionQuoteBank: [String] = [
        "Naming what you feel turns fog into clarity.",
        "Quiet honesty with yourself is where lasting growth takes root.",
        "A calm, examined mind makes wiser choices all day long.",
        "Gratitude and awareness keep your heart steady through every season.",
        "Writing it down clears space for peace and purpose.",
        "Small moments of reflection build unshakable self-knowledge.",
        "Keep returning to stillness — clarity is always closer than it feels.",
        "Your awareness today is quietly shaping a stronger tomorrow."
    ]

    private func nextUnusedQuote(from bank: [String], shownQuotes: [String], fallback: String) -> String {
        let unused = bank.filter { quote in
            !shownQuotes.contains { $0.caseInsensitiveCompare(quote) == .orderedSame }
        }
        return unused.randomElement() ?? fallback
    }

    private func loadShownPlaybookActions() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: Self.shownPlaybookActionsKey) ?? [])
    }

    private func recordShownPlaybookActions(_ titles: [String], resetPool: Bool) {
        var set = resetPool ? Set<String>() : loadShownPlaybookActions()
        for t in titles { set.insert(t) }
        UserDefaults.standard.set(Array(set), forKey: Self.shownPlaybookActionsKey)
    }

    private func buildScienceBackedOfflineSlip(
        receiptNumber: String,
        loggedAt: Date,
        kindLabel: String,
        place: String,
        intensity: Int?,
        triggers: [String],
        notes: String,
        relapseCount: Int,
        isBackdated: Bool,
        shownQuotes: [String]
    ) -> PureReceiptSlip {
        let playbook = PureEvidencePlaybook.shared

        switch wizardKind {
        case .reflection:
            let uniqueQuote = nextUnusedQuote(
                from: Self.uniqueReflectionQuoteBank,
                shownQuotes: shownQuotes,
                fallback: "Quiet honesty with yourself keeps your mind clear and steady."
            )
            let cleanPreview = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            let previewText = cleanPreview.isEmpty
                ? "Saved quietly to your journal."
                : (cleanPreview.count > 160 ? String(cleanPreview.prefix(157)) + "…" : cleanPreview)
            return PureReceiptSlip(
                receiptNumber: receiptNumber,
                loggedAt: loggedAt,
                style: .reflectionNote,
                kindLabel: "Reflection Saved",
                place: wizardReflectionMood,
                intensity: nil,
                triggers: [],
                headline: "Your note is safely saved in your recovery journal.",
                tasks: [],
                insightLine: nil,
                notePreview: previewText,
                footerStat: "Mood: \(wizardReflectionMood)",
                encouragement: uniqueQuote,
                providerName: "Evidence Library"
            )

        case .relapse:
            let uniqueQuote = nextUnusedQuote(
                from: Self.uniqueResetQuoteBank,
                shownQuotes: shownQuotes,
                fallback: "Drop the guilt, keep the lesson, and walk cleanly into this next hour."
            )
            let summary = playbook.buildRelapseResetSummary(
                triggers: triggers,
                place: place,
                intensity: intensity ?? 6,
                count: relapseCount,
                isBackdated: isBackdated
            )
            return PureReceiptSlip(
                receiptNumber: receiptNumber,
                loggedAt: loggedAt,
                style: .relapseReset,
                kindLabel: relapseCount > 1 ? "Relapse (\(relapseCount)x) Logged" : "Relapse Logged",
                place: place,
                intensity: intensity,
                triggers: triggers,
                headline: summary.headline,
                tasks: [],
                insightLine: summary.insight,
                notePreview: notes.isEmpty ? nil : (notes.count > 120 ? String(notes.prefix(117)) + "…" : notes),
                footerStat: isBackdated ? "Streak updated from log time" : "Streak reset · 0m fresh start",
                encouragement: uniqueQuote,
                providerName: "Evidence Library"
            )

        case .urge:
            if wizardUrgeResisted {
                let uniqueQuote = nextUnusedQuote(
                    from: Self.uniqueVictoryQuoteBank,
                    shownQuotes: shownQuotes,
                    fallback: "Every urge you outlast makes the next one quieter and easier to beat."
                )
                let totalResisted = events.filter { $0.type == .resistedUrge }.count
                let summary = playbook.buildResistedVictorySummary(
                    triggers: triggers,
                    place: place,
                    intensity: intensity ?? 6,
                    totalResisted: totalResisted
                )
                let totalWaves = events.filter { $0.type == .resistedUrge || $0.type == .relapse }.count
                let pct = totalWaves > 0 ? Int((Double(totalResisted) / Double(totalWaves) * 100.0).rounded()) : 100
                return PureReceiptSlip(
                    receiptNumber: receiptNumber,
                    loggedAt: loggedAt,
                    style: .resistedUrge,
                    kindLabel: "Urge Resisted · Win",
                    place: place,
                    intensity: intensity,
                    triggers: triggers,
                    headline: summary.headline,
                    tasks: [],
                    insightLine: summary.insight,
                    notePreview: nil,
                    footerStat: "+1 Win Logged · \(pct)% Resistance Rate",
                    encouragement: uniqueQuote,
                    providerName: "Evidence Library"
                )
            } else {
                let uniqueQuote = nextUnusedVaultQuote(shownQuotes: shownQuotes)
                let shownActions = loadShownPlaybookActions()
                let pick = playbook.pickFourFreshActions(
                    selectedTriggers: triggers,
                    place: place,
                    intensity: intensity ?? 6,
                    shownActionTitles: shownActions
                )
                recordShownPlaybookActions(pick.newlyUsedTitles, resetPool: pick.didResetPool)
                let usedTotal = min(1000, (pick.didResetPool ? pick.newlyUsedTitles.count : shownActions.count + pick.newlyUsedTitles.count))
                return PureReceiptSlip(
                    receiptNumber: receiptNumber,
                    loggedAt: loggedAt,
                    style: .activeUrge,
                    kindLabel: "Active Urge",
                    place: place,
                    intensity: intensity,
                    triggers: triggers,
                    headline: "Urge caught at \(intensity ?? 6)/10 — break the loop right here in your room.",
                    tasks: pick.tasks,
                    insightLine: nil,
                    notePreview: nil,
                    footerStat: "Fresh #\(usedTotal)/1000",
                    encouragement: uniqueQuote,
                    providerName: "Evidence Library"
                )
            }
        }
    }

    func deleteEvent(id: UUID) {
        if editingEventID == id { editingEventID = nil }
        if expandedEventID == id { expandedEventID = nil }
        if confirmDeleteEventID == id { confirmDeleteEventID = nil }
        if wizardActiveUrgeEventID == id { wizardActiveUrgeEventID = nil }
        events.removeAll { $0.id == id }
        nowTick = Date()
        saveDatabase()
    }

    func beginEditingEvent(_ ev: PureEvent) {
        confirmDeleteEventID = nil
        editingEventID = ev.id
        let customTitle = ev.behaviourCategory.trimmingCharacters(in: .whitespacesAndNewlines)
        editEventTitle = customTitle.isEmpty ? ev.type.rawValue : customTitle
        editEventType = ev.type
        editEventDate = ev.startTime
        editEventIntensity = ev.intensity
        editEventPlace = ev.environment
        editEventTriggersText = ev.triggers.joined(separator: ", ")
        editEventEmotion = ev.emotion
        editEventNotes = ev.notes
    }

    func cancelEditingEvent() {
        editingEventID = nil
    }

    func saveEditedEvent() {
        guard let targetID = editingEventID,
              let idx = events.firstIndex(where: { $0.id == targetID }) else { return }
        let clampedDate = min(Date(), editEventDate)
        let trimmedTitle = editEventTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedTriggers = editEventTriggersText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        var updated = events[idx]
        updated.type = editEventType
        updated.behaviourCategory = trimmedTitle.isEmpty ? editEventType.rawValue : trimmedTitle
        updated.startTime = clampedDate
        updated.endTime = clampedDate.addingTimeInterval(TimeInterval(max(0, updated.durationSeconds)))
        updated.intensity = min(10, max(1, editEventIntensity))
        updated.environment = editEventPlace.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.triggers = parsedTriggers
        updated.emotion = editEventEmotion.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.notes = editEventNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        events[idx] = updated
        if updated.type == .relapse && clampedDate < recoveryStartedAt {
            recoveryStartedAt = clampedDate
        }
        editingEventID = nil
        nowTick = Date()
        saveDatabase()
    }

    func beginEditingSpiritual(_ entry: PureSpiritualEntry) {
        confirmDeleteSpiritualID = nil
        editingSpiritualID = entry.id
        editSpiritualTitle = entry.scriptureReference.trimmingCharacters(in: .whitespacesAndNewlines)
        editSpiritualReflection = entry.reflection
    }

    func cancelEditingSpiritual() {
        editingSpiritualID = nil
    }

    func saveEditedSpiritual() {
        guard let targetID = editingSpiritualID,
              let idx = spiritualEntries.firstIndex(where: { $0.id == targetID }) else { return }
        var updated = spiritualEntries[idx]
        updated.scriptureReference = editSpiritualTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.reflection = editSpiritualReflection.trimmingCharacters(in: .whitespacesAndNewlines)
        spiritualEntries[idx] = updated
        editingSpiritualID = nil
        saveDatabase()
    }

    func saveJournalEntry() {
        let cleanScripture = journalScripture.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanReflection = journalReflection.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanGratitude = journalGratitude.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPrayer = journalPrayerRequest.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCommit = journalCommitment.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanScripture.isEmpty || !cleanReflection.isEmpty || !cleanGratitude.isEmpty || !cleanPrayer.isEmpty || !cleanCommit.isEmpty else {
            return
        }
        let entry = PureSpiritualEntry(
            date: Date(),
            prayedToday: journalPrayed,
            bibleReadToday: journalBibleRead,
            chaptersCompleted: journalChapters,
            scriptureReference: cleanScripture,
            gratitude: cleanGratitude,
            prayerRequest: cleanPrayer,
            commitment: cleanCommit,
            reflection: cleanReflection
        )
        spiritualEntries.insert(entry, at: 0)
        journalScripture = ""
        journalGratitude = ""
        journalPrayerRequest = ""
        journalCommitment = ""
        journalReflection = ""
        saveDatabase()
    }

    func deleteSpiritualEntry(id: UUID) {
        if editingSpiritualID == id { editingSpiritualID = nil }
        if expandedSpiritualID == id { expandedSpiritualID = nil }
        if confirmDeleteSpiritualID == id { confirmDeleteSpiritualID = nil }
        spiritualEntries.removeAll { $0.id == id }
        saveDatabase()
    }

    func shiftCalendarMonth(by offset: Int) {
        let cal = Calendar.current
        if let next = cal.date(byAdding: .month, value: offset, to: calendarMonthDate) {
            calendarMonthDate = next
            selectedCalendarDay = nil
        }
    }

    func permanentlyDeleteAllData() {
        events.removeAll()
        spiritualEntries.removeAll()
        customTriggers.removeAll()
        recoveryStartedAt = Date()
        confirmDeleteAllArmed = false
        editingEventID = nil
        editingSpiritualID = nil
        expandedEventID = nil
        expandedSpiritualID = nil
        confirmDeleteEventID = nil
        confirmDeleteSpiritualID = nil
        wizardActiveReceipt = nil
        wizardActiveUrgeEventID = nil
        UserDefaults.standard.removeObject(forKey: Self.shownUrgeQuestionIDsKey)
        try? FileManager.default.removeItem(at: storageURL)
        saveDatabase()
        exportStatusMessage = "All PURE personal records permanently deleted."
    }

    // MARK: - Exports (JSON / CSV / Printable HTML-PDF Report)

    func exportJSON() {
        isExportingPanelOpen = true
        defer { isExportingPanelOpen = false }
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "PURE-Backup-\(Self.fileStamp()).json"
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let payload = PureDatabasePayload(
            recoveryStartedAt: recoveryStartedAt,
            events: events,
            spiritualEntries: spiritualEntries,
            customTriggers: customTriggers
        )
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(payload) {
            try? data.write(to: url, options: .atomic)
            exportStatusMessage = "Saved JSON backup to \(url.lastPathComponent)"
        }
    }

    func importJSONBackup() {
        isExportingPanelOpen = true
        defer { isExportingPanelOpen = false }
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let data = try? Data(contentsOf: url) else {
            exportStatusMessage = "Could not read \(url.lastPathComponent)."
            return
        }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        guard let payload = try? dec.decode(PureDatabasePayload.self, from: data) else {
            exportStatusMessage = "Invalid PURE backup file: \(url.lastPathComponent)."
            return
        }
        recoveryStartedAt = payload.recoveryStartedAt
        events = payload.events
        spiritualEntries = payload.spiritualEntries
        customTriggers = payload.customTriggers
        editingEventID = nil
        editingSpiritualID = nil
        expandedEventID = nil
        expandedSpiritualID = nil
        confirmDeleteEventID = nil
        confirmDeleteSpiritualID = nil
        wizardActiveReceipt = nil
        wizardActiveUrgeEventID = nil
        nowTick = Date()
        saveDatabase()
        exportStatusMessage = "Restored \(events.count) logs & \(spiritualEntries.count) journal entries."
    }

    func exportCSV() {
        isExportingPanelOpen = true
        defer { isExportingPanelOpen = false }
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "PURE-History-\(Self.fileStamp()).csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let iso = ISO8601DateFormatter()
        var lines = ["ID,Type,StartTime,EndTime,DurationSeconds,TimeZone,Intensity,Triggers,Emotion,Environment,Category,Outcome,Coping,Scripture,Notes,Lesson"]
        for e in events.sorted(by: { $0.startTime < $1.startTime }) {
            let row: [String] = [
                e.id.uuidString,
                e.type.rawValue,
                iso.string(from: e.startTime),
                iso.string(from: e.endTime),
                "\(e.durationSeconds)",
                e.timeZoneID,
                "\(e.intensity)",
                e.triggers.joined(separator: "; "),
                e.emotion,
                e.environment,
                e.behaviourCategory,
                e.outcome,
                e.copingStrategies.joined(separator: "; "),
                e.scriptureRef,
                e.notes,
                e.lessonLearned
            ].map { "\"\($0.replacingOccurrences(of: "\"", with: "\"\""))\"" }
            lines.append(row.joined(separator: ","))
        }
        try? lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        exportStatusMessage = "Saved CSV export to \(url.lastPathComponent)"
    }

    private static func htmlEscape(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "\n", with: "<br>")
    }

    func exportPDFReport() {
        isExportingPanelOpen = true
        defer { isExportingPanelOpen = false }
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "PURE-Report-\(Self.fileStamp()).pdf"
        panel.allowedContentTypes = [.pdf]
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let lifetime = summarize(events: events, label: "Lifetime")
        let eventRows = events.sorted(by: { $0.startTime > $1.startTime }).map { e in
            let safeDate = Self.htmlEscape(e.startTime.formatted(date: .abbreviated, time: .standard))
            let safeType = Self.htmlEscape(e.type.rawValue)
            let safePlace = Self.htmlEscape(e.environment.isEmpty ? "—" : e.environment)
            let safeTriggers = Self.htmlEscape(e.triggers.isEmpty ? "—" : e.triggers.joined(separator: ", "))
            let safeNotes = Self.htmlEscape(e.notes.isEmpty ? "—" : e.notes)
            return "<tr><td>\(safeDate)</td><td>\(safeType)</td><td>\(e.intensity)/10</td><td>\(Self.formatCompactDuration(e.durationSeconds))</td><td>\(safePlace)</td><td>\(safeTriggers)</td><td>\(safeNotes)</td></tr>"
        }.joined()

        let journalRows = spiritualEntries.sorted(by: { $0.date > $1.date }).map { j in
            let safeDate = Self.htmlEscape(j.date.formatted(date: .abbreviated, time: .shortened))
            let safeTitle = Self.htmlEscape(j.scriptureReference.isEmpty ? "Reflection" : j.scriptureReference)
            let safeBody = Self.htmlEscape(j.reflection.isEmpty ? "—" : j.reflection)
            return "<tr><td>\(safeDate)</td><td>\(safeTitle)</td><td>\(safeBody)</td></tr>"
        }.joined()

        let journalSection = spiritualEntries.isEmpty ? "" : """
        <h2>Journal &amp; Reflection Entries (\(spiritualEntries.count) total)</h2>
        <table>
        <tr><th>Date</th><th>Title / Scripture</th><th>Reflection</th></tr>
        \(journalRows)
        </table>
        """

        let html = """
        <html><head><meta charset="utf-8"><style>
        body { font-family: -apple-system, Helvetica, sans-serif; padding: 28px; color: #1a1a1a; }
        h1 { font-size: 22px; margin-bottom: 4px; }
        h2 { font-size: 15px; margin-top: 20px; margin-bottom: 6px; }
        .meta { color: #555; font-size: 12px; margin-bottom: 18px; }
        table { width: 100%; border-collapse: collapse; margin-top: 8px; font-size: 11px; }
        th, td { border: 1px solid #ddd; padding: 6px 8px; text-align: left; vertical-align: top; }
        th { background: #f4f4f6; }
        </style></head><body>
        <h1>PURE — Personal Recovery Report</h1>
        <div class="meta">Generated: \(Self.htmlEscape(Date().formatted(date: .abbreviated, time: .shortened))) · Current Streak: \(Self.formatCompactDuration(secondsSinceLastRelapse)) · Longest Streak: \(Self.formatCompactDuration(longestStreakSeconds))</div>
        <h2>Lifetime Summary</h2>
        <table>
        <tr><th>Total Events</th><th>Resisted Urges</th><th>Relapses</th><th>Resistance %</th><th>Avg Urge Duration</th><th>Top Trigger</th></tr>
        <tr><td>\(lifetime.totalEvents)</td><td>\(lifetime.resistedCount)</td><td>\(lifetime.relapseCount)</td><td>\(lifetime.resistancePercent)%</td><td>\(Self.formatCompactDuration(lifetime.avgUrgeSeconds))</td><td>\(Self.htmlEscape(lifetime.topTrigger))</td></tr>
        </table>
        <h2>Complete Event Log (\(events.count) total)</h2>
        <table>
        <tr><th>Date &amp; Time</th><th>Type</th><th>Intensity</th><th>Duration</th><th>Place</th><th>Triggers</th><th>Notes</th></tr>
        \(eventRows)
        </table>
        \(journalSection)
        </body></html>
        """

        if let data = html.data(using: .utf8),
           let attr = try? NSAttributedString(
                data: data,
                options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue],
                documentAttributes: nil
           ) {
            let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 540, height: 740))
            textView.textStorage?.setAttributedString(attr)
            if let lm = textView.layoutManager, let tc = textView.textContainer {
                lm.ensureLayout(for: tc)
                let used = lm.usedRect(for: tc)
                textView.frame.size.height = max(740, ceil(used.height) + 40)
            }
            let pdfData = textView.dataWithPDF(inside: textView.bounds)
            try? pdfData.write(to: url, options: .atomic)
            exportStatusMessage = "Saved PDF report to \(url.lastPathComponent)"
        }
    }

    // MARK: - Formatting Helpers

    static func formatLiveClock(_ totalSeconds: Int) -> String {
        let s = max(0, totalSeconds)
        let days = s / 86400
        let hrs = (s % 86400) / 3600
        let mins = (s % 3600) / 60
        let secs = s % 60
        if days > 0 {
            return String(format: "%dd %02dh %02dm %02ds", days, hrs, mins, secs)
        }
        return String(format: "%02d:%02d:%02d", hrs, mins, secs)
    }

    /// Ultra-compact live streak label for the small right corner of the collapsed notch.
    static func formatNotchMiniStreak(_ totalSeconds: Int) -> String {
        let s = max(0, totalSeconds)
        if s < 3600 {
            return String(format: "%02d:%02d", s / 60, s % 60)
        }
        let hrs = s / 3600
        if hrs < 24 {
            let mins = (s % 3600) / 60
            return "\(hrs)h \(mins)m"
        }
        let days = hrs / 24
        let remH = hrs % 24
        return remH == 0 ? "\(days)d" : "\(days)d \(remH)h"
    }

    static func formatCompactDuration(_ totalSeconds: Int) -> String {
        let s = max(0, totalSeconds)
        if s < 60 { return "\(s)s" }
        let mins = s / 60
        if mins < 60 { return "\(mins)m" }
        let hrs = mins / 60
        if hrs < 24 {
            let remM = mins % 60
            return remM == 0 ? "\(hrs)h" : "\(hrs)h \(remM)m"
        }
        let days = hrs / 24
        let remH = hrs % 24
        return remH == 0 ? "\(days)d" : "\(days)d \(remH)h"
    }

    private static func fileStamp() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }

    // MARK: - Persistence

    private func loadDatabase() {
        guard let data = try? Data(contentsOf: storageURL) else { return }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        if let payload = try? dec.decode(PureDatabasePayload.self, from: data) {
            recoveryStartedAt = payload.recoveryStartedAt
            events = payload.events
            spiritualEntries = payload.spiritualEntries
            customTriggers = payload.customTriggers
        }
    }

    func saveDatabase() {
        let payload = PureDatabasePayload(
            recoveryStartedAt: recoveryStartedAt,
            events: events,
            spiritualEntries: spiritualEntries,
            customTriggers: customTriggers
        )
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(payload) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }
}

// MARK: - Verified Quote & Peer-Reviewed Research Insight Model

struct PureWisdomItem: Codable, Identifiable, Equatable {
    enum Kind: String, Codable {
        case quote
        case research
    }

    let id: String
    let kind: Kind
    let text: String
    let author: String
    let reference: String
    let sourceURL: String?
}

@MainActor
@Observable
final class PureVerifiedWisdomEngine {
    var items: [PureWisdomItem] = []
    var currentIndex: Int = 0
    var isFetching: Bool = false

    private var rotateTimer: Timer?
    private let targetPoolSize = 500
    private let cacheKey = "NotchSprout.PureVerifiedWisdomPool"

    private static let verifiedStarterSeed: [PureWisdomItem] = [
        PureWisdomItem(
            id: "seed-lembke-1",
            kind: .quote,
            text: "The relentless pursuit of pleasure and avoidance of pain leads to pain.",
            author: "Dr. Anna Lembke",
            reference: "Stanford University · Dopamine Nation",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-marlatt-1",
            kind: .research,
            text: "Surfing the urge: brief mindfulness-based urge surfing helps ride out cravings like a wave without obeying them.",
            author: "S. Bowen & Dr. Alan Marlatt",
            reference: "Univ. of Washington · Psychol Addict Behav (2009)",
            sourceURL: "https://pubmed.ncbi.nlm.nih.gov/20025372/"
        ),
        PureWisdomItem(
            id: "seed-lembke-2",
            kind: .quote,
            text: "Abstinence resets the brain's reward pathway and with it our capacity to take joy in simpler pleasures.",
            author: "Dr. Anna Lembke",
            reference: "Stanford University · Dopamine Nation",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-mcgonigal-1",
            kind: .quote,
            text: "The biggest enemies of willpower: temptation, self-criticism, and stress.",
            author: "Dr. Kelly McGonigal",
            reference: "Stanford University · The Willpower Instinct",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-lembke-3",
            kind: .quote,
            text: "Self-binding creates literal and metacognitive space between desire and consumption.",
            author: "Dr. Anna Lembke",
            reference: "Stanford University · Dopamine Nation",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-mcgonigal-2",
            kind: .quote,
            text: "When your mind is preoccupied, your impulses—not your long-term goals—will guide your choices.",
            author: "Dr. Kelly McGonigal",
            reference: "Stanford University · The Willpower Instinct",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-mcgonigal-3",
            kind: .quote,
            text: "Coming back to the breath, again and again, kicks the prefrontal cortex into high gear and quiets the craving centers of your brain.",
            author: "Dr. Kelly McGonigal",
            reference: "Stanford University · The Willpower Instinct",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-solomon-1",
            kind: .research,
            text: "Opponent-process theory: any prolonged or repeated departures from hedonic neutrality carry an opposite after-reaction cost.",
            author: "R. Solomon & J. Corbit",
            reference: "Psychological Review (1974)",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-brewer-1",
            kind: .research,
            text: "Notice the urge, get curious, feel the joy of letting go, and repeat.",
            author: "Dr. Judson Brewer",
            reference: "Brown University · The Craving Mind",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-james-1",
            kind: .research,
            text: "Never suffer an exception to occur till the new habit is securely rooted in your life.",
            author: "William James",
            reference: "Harvard · The Principles of Psychology (1890)",
            sourceURL: "https://psychclassics.yorku.ca/James/Principles/prin4.htm"
        ),
        PureWisdomItem(
            id: "seed-james-2",
            kind: .research,
            text: "Keep the faculty of effort alive in you by a little gratuitous exercise every day.",
            author: "William James",
            reference: "Harvard · The Principles of Psychology (1890)",
            sourceURL: "https://psychclassics.yorku.ca/James/Principles/prin4.htm"
        ),
        PureWisdomItem(
            id: "seed-james-3",
            kind: .research,
            text: "Seize the very first possible opportunity to act on every resolution you make.",
            author: "William James",
            reference: "Harvard · The Principles of Psychology (1890)",
            sourceURL: "https://psychclassics.yorku.ca/James/Principles/prin4.htm"
        ),
        PureWisdomItem(
            id: "seed-marcus-1",
            kind: .quote,
            text: "You have power over your mind—not outside events. Realize this, and you will find strength.",
            author: "Marcus Aurelius",
            reference: "Meditations",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-epictetus-1",
            kind: .quote,
            text: "Some things are in our control and others not. Things in our control are opinion, pursuit, desire, aversion, and whatever are our own actions.",
            author: "Epictetus",
            reference: "Enchiridion 1",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-seneca-1",
            kind: .quote,
            text: "We suffer more often in imagination than in reality.",
            author: "Seneca",
            reference: "Moral Letters 13.4–5",
            sourceURL: nil
        ),
        PureWisdomItem(
            id: "seed-seneca-2",
            kind: .quote,
            text: "He suffers more than is necessary, who suffers before it is necessary.",
            author: "Seneca",
            reference: "Moral Letters 98.8",
            sourceURL: nil
        )
    ]

    init() {
        loadCache()
        startAutoRotation()
        Task { [weak self] in
            await self?.fetchLiveVerifiedBatch()
        }
    }

    var currentItem: PureWisdomItem {
        guard !items.isEmpty else { return Self.verifiedStarterSeed[0] }
        let safeIdx = ((currentIndex % items.count) + items.count) % items.count
        return items[safeIdx]
    }

    var displayIndex: Int {
        guard !items.isEmpty else { return 1 }
        return (((currentIndex % items.count) + items.count) % items.count) + 1
    }

    func goForward() {
        guard !items.isEmpty else { return }
        currentIndex = (currentIndex + 1) % items.count
    }

    func goBack() {
        guard !items.isEmpty else { return }
        currentIndex = (currentIndex - 1 + items.count) % items.count
    }

    func openCurrentSource() {
        guard let urlStr = currentItem.sourceURL, let url = URL(string: urlStr) else { return }
        NSWorkspace.shared.open(url)
    }

    private func startAutoRotation() {
        rotateTimer?.invalidate()
        let timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.goForward()
                if self.items.count < self.targetPoolSize && !self.isFetching {
                    await self.fetchLiveVerifiedBatch()
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        rotateTimer = timer
    }

    func fetchLiveVerifiedBatch() async {
        // Live verified PubMed & quotes hook
    }

    private func mergeAndCache(newItems: [PureWisdomItem]) {
        var seenTexts = Set(items.map { $0.text.lowercased() })
        var merged = items
        for item in newItems {
            let key = item.text.lowercased()
            if seenTexts.insert(key).inserted {
                merged.append(item)
            }
            if merged.count >= targetPoolSize { break }
        }
        items = merged
        saveCache()
    }

    private func loadCache() {
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let decoded = try? JSONDecoder().decode([PureWisdomItem].self, from: data),
           !decoded.isEmpty {
            items = decoded
            mergeAndCache(newItems: Self.verifiedStarterSeed)
        } else {
            items = Self.verifiedStarterSeed
        }
    }

    private func saveCache() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: cacheKey)
        }
    }
}
