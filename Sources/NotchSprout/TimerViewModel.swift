import AppKit
import Foundation
import Observation

enum NotchFaithDisplayMode: String, CaseIterable, Identifiable {
    case off = "Off (Clean)"
    case bibleOnly = "Bible Only"
    case affirmationsOnly = "Proclamations Only"
    case both = "Bible + Proclamations"

    var id: String { rawValue }
}

enum NotchSceneTheme: String, CaseIterable, Identifiable {
    case christian = "Christian Faith (11)"
    case classic = "Classic Retro (9)"
    case all = "All (20)"

    var id: String { rawValue }

    var scenes: [NotchRetroScene] {
        switch self {
        case .christian: return NotchRetroScene.allCases.filter { $0.isChristian }
        case .classic:   return NotchRetroScene.allCases.filter { !$0.isChristian }
        case .all:       return NotchRetroScene.allCases
        }
    }
}

@MainActor
@Observable
final class TimerViewModel {
    enum State: Equatable {
        case idle
        case running
        case paused
        case finished
    }

    let studyStore = StudyStore()
    let livingWorld = LivingNotchEnvironment()
    let portal = NotchPortalStore()
    let focusBlocker = FocusBlockerManager()
    let coach = FocusAccountabilityCoach()
    let confettiController = ConfettiController()
    let sessionCoverController = SessionCompleteOverlayController()
    let deepRestSanctuaryController = DeepRestSanctuaryController()
    let animations = NotchAnimationDirector()
    private let audioEngine = FocusAudioEngine()

    var totalSeconds: Int = 25 * 60
    var remainingSeconds: Int = 25 * 60
    var state: State = .idle

    var isHovered: Bool = false
    /// Liquid-water smart dodge: when the cursor enters the tab-bar zone beneath a collapsed dropdown banner,
    /// the banner fluidly melts back up into the notch and becomes 100% click-through so app/Chrome tabs are never blocked.
    var isLiquidDodging: Bool = false
    /// Normalized horizontal cursor position (0.0...1.0) across the dodge zone so the liquid meniscus shimmer tracks the cursor.
    var liquidDodgeCursorX: Double = 0.5
    var liquidDodgePulseID: Int = 0
    var isShowingMoodPicker: Bool = false
    /// Multi-step pre-session flow: 0 = Tag, 1 = Task, 2 = Music & Mood
    var sessionSetupStep: Int = 0
    var sessionSetupNewTagText: String = ""
    var sessionSetupNewTaskText: String = ""
    var isExpanded: Bool { isHovered || isAddingInlineTask || isRenamingInlineTask || isAddingInlineTag || isShowingMoodPicker || isHardwareSetupWizardOpen || isAddingHardwareTag || isAddingHardwareTask }

    var soundEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: "NotchSprout.SoundEnabled")
            syncAmbientAudio()
        }
    }
    var ambientMode: AmbientSoundMode = .lofi8Bit {
        didSet {
            UserDefaults.standard.set(ambientMode.rawValue, forKey: "NotchSprout.AmbientMode")
            syncAmbientAudio()
        }
    }
    var isPreviewingMusic: Bool = false {
        didSet { syncAmbientAudio() }
    }
    var musicVolume: Double = 0.28 {
        didSet {
            UserDefaults.standard.set(musicVolume, forKey: "NotchSprout.MusicVolume")
            audioEngine.musicVolume = Float(musicVolume)
        }
    }
    var spatialAudioMode: SpatialAudioMode = .spatial8D {
        didSet {
            UserDefaults.standard.set(spatialAudioMode.rawValue, forKey: "NotchSprout.SpatialAudioMode")
            audioEngine.spatialAudioMode = spatialAudioMode
        }
    }
    var typingSoundProfile: TypingSoundProfile = .creamyMarble {
        didSet {
            UserDefaults.standard.set(typingSoundProfile.rawValue, forKey: "NotchSprout.TypingSoundProfile")
            audioEngine.typingSoundProfile = typingSoundProfile
        }
    }
    var typingVolume: Double = 0.42 {
        didSet {
            let clamped = max(0.0, min(1.0, typingVolume))
            if clamped != typingVolume { typingVolume = clamped; return }
            UserDefaults.standard.set(typingVolume, forKey: "NotchSprout.TypingVolume")
            audioEngine.typingVolume = typingVolume
        }
    }
    var selectedCharacter: FocusCompanion = .jar {
        didSet {
            UserDefaults.standard.set(selectedCharacter.rawValue, forKey: "NotchSprout.SelectedCompanion")
        }
    }
    var notchBarStyle: NotchBarStyle = .classic {
        didSet {
            UserDefaults.standard.set(notchBarStyle.rawValue, forKey: "NotchSprout.NotchBarStyle")
        }
    }
    var notchSizeScale: Double = 1.0 {
        didSet {
            UserDefaults.standard.set(notchSizeScale, forKey: "NotchSprout.NotchSizeScale")
        }
    }
    var notchWidthPadding: Double = 0.0 {
        didSet {
            UserDefaults.standard.set(notchWidthPadding, forKey: "NotchSprout.NotchWidthPadding")
        }
    }
    var notchAccentTheme: NotchAccentTheme = .lime {
        didSet {
            UserDefaults.standard.set(notchAccentTheme.rawValue, forKey: "NotchSprout.NotchAccentTheme")
        }
    }
    var timerFontStyle: TimerFontStyle = .pixel {
        didSet {
            UserDefaults.standard.set(timerFontStyle.rawValue, forKey: "NotchSprout.TimerFontStyle")
        }
    }
    var timerNumberColor: TimerNumberColor = .dynamic {
        didSet {
            UserDefaults.standard.set(timerNumberColor.rawValue, forKey: "NotchSprout.TimerNumberColor")
        }
    }
    var onMoveNotchToPosition: ((NotchScreenPosition) -> Void)? = nil
    var selectedStudyMood: StudyMood = .nightDrive
    var askMoodBeforeSession: Bool = true {
        didSet {
            UserDefaults.standard.set(askMoodBeforeSession, forKey: "NotchSprout.AskMoodBeforeSession")
        }
    }
    var motivationBannersEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(motivationBannersEnabled, forKey: "NotchSprout.MotivationBannersEnabled")
        }
    }
    var fullScreenScenesEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(fullScreenScenesEnabled, forKey: "NotchSprout.FullScreenScenesEnabled")
        }
    }
    var notchSceneTheme: NotchSceneTheme = .christian {
        didSet {
            UserDefaults.standard.set(notchSceneTheme.rawValue, forKey: "NotchSprout.NotchSceneTheme")
            previewSceneCursor = 0
        }
    }
    var faithDisplayMode: NotchFaithDisplayMode = .both {
        didSet {
            UserDefaults.standard.set(faithDisplayMode.rawValue, forKey: "NotchSprout.FaithDisplayMode")
            bibleVersesEnabled = (faithDisplayMode != .off)
            if faithDisplayMode != .off {
                startStickyBibleCycle(immediateNext: true)
            } else {
                dismissBibleVerse()
            }
        }
    }
    var bibleVersesEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(bibleVersesEnabled, forKey: "NotchSprout.BibleVersesEnabled")
        }
    }
    var bibleRotationMinutes: Int = 5 {
        didSet {
            UserDefaults.standard.set(bibleRotationMinutes, forKey: "NotchSprout.BibleRotationMinutes")
            if faithDisplayMode != .off {
                startStickyBibleCycle(immediateNext: false)
            }
        }
    }
    var isShowingBibleVerse: Bool = false
    var bibleVerseIsAffirmation: Bool = false
    var bibleVerseReference: String = ""
    var bibleVerseFullText: String = ""
    var bibleVerseTypedCount: Int = 0
    var bibleVerseCursorOn: Bool = true
    var breakBibleVerseRef: String = "PHILIPPIANS 4:13"
    var breakBibleVerseText: String = "I can do all things through Christ who strengthens me."
    private var bibleVerseTask: Task<Void, Never>? = nil
    private var remainingBibleIndices: [Int] = []
    private var remainingAffirmationIndices: [Int] = []
    private var nextIsAffirmation: Bool = false
    var activeNotchScene: NotchRetroScene? = nil
    var notchSceneStartedAt: Double = 0
    let notchSceneDuration: Double = 7.5
    private var notchSceneTask: Task<Void, Never>? = nil
    var motivationPhase: NotchMotivationPhase = .hidden
    var motivationIntroStyle: NotchIntroAnimation = .spaceshipWarp
    var motivationFullText: String = ""
    var motivationTypedCount: Int = 0
    var motivationCursorOn: Bool = true
    var motivationPhaseStartedAt: Double = 0
    private var lastIntroStyleIndex: Int = -1
    private var motivationTask: Task<Void, Never>? = nil
    private var nextMotivationAtElapsed: Int = 240
    private var lastMotivationIndex: Int = -1
    private var nextFullScreenSceneAtElapsed: Int = 180
    private var lastFullScreenSceneIndex: Int = -1
    private var previewSceneCursor: Int = 0
    var notchTaskFilter: String = "Today"
    var focusHubAtmosphereTab: Int = 0 // 0 = Sound, 1 = Look (Design 4 Smart Compact Hub)
    /// Revamped Design 3 Hardware Desk guided multi-step setup & live beat-synced telemetry (zero @State)
    var isHardwareSetupWizardOpen: Bool = false
    var hardwareDeckStep: Int = 0 // 0 = Tag, 1 = Task, 2 = Music, 3 = Theme, 4 = Time
    var hardwareDeckStepDirection: Int = 1 // +1 forward, -1 backward
    var hardwareDialVisualOffset: Double = 0.0 // continuous sub-minute offset & soft boundary rubber-band
    var hardwareDialDirection: Int = 1 // +1 up, -1 down for rolling odometer digits
    var hardwareLaunchPulse: Double = 0.0 // 1.0 -> 0.0 studio rim bloom on Begin Focus / Resume
    var hardwareMilestonePulse: Double = 0.0 // 1.0 -> 0.0 bezel detent pulse on every 5-min mark
    var hardwareDeskPointerX: Double = 0.5 // normalized 0...1 cursor X for brushed-metal sheen
    var isHardwareDeskHovered: Bool = false
    var hardwareVinylAngle: Double = 0.0 // continuous turntable angle in degrees
    var hardwareVinylSpeed: Double = 0.0 // angular velocity in deg/sec (0...112)
    var isHoveringTimerDial: Bool = false
    var liveAudioLevel: Float = 0.0
    var liveAudioBands: [Float] = [0, 0, 0, 0, 0, 0, 0]
    var liveAudioPeakDots: [Float] = [0, 0, 0, 0, 0, 0, 0]
    var liveBeatPulse: Float = 0.0
    private var targetAudioBands: [Float] = [0, 0, 0, 0, 0, 0, 0]
    private var liveAudioBandVelocities: [Float] = [0, 0, 0, 0, 0, 0, 0]
    private var liveAudioPeakVelocities: [Float] = [0, 0, 0, 0, 0, 0, 0]
    private var liveAudioPeakHoldTimers: [Float] = [0, 0, 0, 0, 0, 0, 0]
    private var musicPhysicsTask: Task<Void, Never>? = nil
    var hardwareNewTagText: String = ""
    var hardwareNewTaskText: String = ""
    var isAddingHardwareTag: Bool = false
    var isAddingHardwareTask: Bool = false
    private var vinylInertiaTask: Task<Void, Never>? = nil
    private var launchPulseTask: Task<Void, Never>? = nil
    private var milestonePulseTask: Task<Void, Never>? = nil
    var newTaskText: String = ""
    var buddyTick: Bool = false
    var selectedTag: String = ""
    var isFilteringTasksByTag: Bool = false
    /// Calm Apple Minimal Tasks Tab UI state (stored on @Observable ViewModel — never @State)
    var hoveredTaskID: UUID? = nil
    var isQuickAddOptionsExpanded: Bool = false
    var quickAddDuePreset: Int = 0 // 0 = Today, 1 = Tomorrow, 2 = Next Week
    var quickAddTargetSessions: Int = 2
    var collapsedTaskTagGroups: Set<String> = []
    var isShowingStudyAnalyticsInNotch: Bool = false
    var studyAnalyticsTab: Int = 0
    var selectedAnalyticsTag: String = ""
    var studyAnalyticsRange: Int = 3
    var studyReportStatusMessage: String = ""
    /// 0 = normal notch, 1 = Full Study Analytics & Notch Settings inside notch drawer, 2 = Full PURE Analytics inside notch drawer
    var activeNotchDrawer: Int = 0
    var selectedRange: ForestRange = .today
    var selectedSessionID: UUID?
    var isBreakMode: Bool = false
    var dailyGoalMinutes: Int = 120 {
        didSet { UserDefaults.standard.set(dailyGoalMinutes, forKey: "NotchSprout.DailyGoalMinutes") }
    }
    var autoStartBreak: Bool = true {
        didSet { UserDefaults.standard.set(autoStartBreak, forKey: "NotchSprout.AutoStartBreak") }
    }
    var autoStartNextSession: Bool = false {
        didSet { UserDefaults.standard.set(autoStartNextSession, forKey: "NotchSprout.AutoStartNextSession") }
    }
    var showFullScreenSessionCover: Bool = false {
        didSet { UserDefaults.standard.set(showFullScreenSessionCover, forKey: "NotchSprout.ShowSessionCover") }
    }
    var sessionCoverTheme: SessionCoverTheme = .dark {
        didSet { UserDefaults.standard.set(sessionCoverTheme.rawValue, forKey: "NotchSprout.SessionCoverTheme") }
    }
    var shortBreakMinutes: Int = 5 {
        didSet { UserDefaults.standard.set(shortBreakMinutes, forKey: "NotchSprout.ShortBreakMinutes") }
    }
    var longBreakMinutes: Int = 15 {
        didSet { UserDefaults.standard.set(longBreakMinutes, forKey: "NotchSprout.LongBreakMinutes") }
    }
    var smartAdaptiveBreaksEnabled: Bool = true {
        didSet { UserDefaults.standard.set(smartAdaptiveBreaksEnabled, forKey: "NotchSprout.SmartAdaptiveBreaks") }
    }
    var eyeRestMicroBreaksEnabled: Bool = true {
        didSet { UserDefaults.standard.set(eyeRestMicroBreaksEnabled, forKey: "NotchSprout.EyeRestMicroBreaks") }
    }
    var cleanBreakGuardEnabled: Bool = true {
        didSet { UserDefaults.standard.set(cleanBreakGuardEnabled, forKey: "NotchSprout.CleanBreakGuard") }
    }
    var activeBreakMode: SmartBreakMode = .memoryLockIn {
        didSet {
            if activeBreakMode == .deepRecharge {
                deepRestElapsedAnchor = Date()
                DeepRestAudioGuide.shared.resetSession()
                syncDeepRestGuideLoop()
            } else {
                dismissDeepRestSanctuary()
                stopDeepRestGuideLoop()
            }
        }
    }
    var deepRestPattern: DeepRestBreathPattern = .autoReset {
        didSet {
            UserDefaults.standard.set(deepRestPattern.rawValue, forKey: "NotchSprout.DeepRestPattern")
            deepRestElapsedAnchor = Date()
            DeepRestAudioGuide.shared.resetSession()
        }
    }
    var deepRestPace: DeepRestBreathPace = .standard {
        didSet {
            UserDefaults.standard.set(deepRestPace.rawValue, forKey: "NotchSprout.DeepRestPace")
            deepRestElapsedAnchor = Date()
        }
    }
    var deepRestAudioGuideEnabled: Bool = false {
        didSet {
            UserDefaults.standard.set(deepRestAudioGuideEnabled, forKey: "NotchSprout.DeepRestAudioGuide")
            if !deepRestAudioGuideEnabled {
                DeepRestAudioGuide.shared.stopAll()
            }
            syncDeepRestGuideLoop()
        }
    }
    var isDeepRestSanctuaryActive: Bool = false
    var isHoveringDeepRestStudio: Bool = false
    var deepRestElapsedAnchor: Date = Date()
    private var deepRestGuideTask: Task<Void, Never>? = nil
    var isShowingFlowGrace: Bool = false
    var flowGraceSecondsRemaining: Int = 0
    var pendingEarnedBreakMinutes: Int = 5
    var recommendedBreakModeForPending: SmartBreakMode = .memoryLockIn
    var isShowingEyeRestMicroBreak: Bool = false
    var eyeRestSecondsRemaining: Int = 0
    var isRestingAwayFromScreen: Bool = false
    var breakTrueRestSeconds: Int = 0
    var breakActiveScreenStreakSeconds: Int = 0
    var breakTotalElapsedSeconds: Int = 0
    var todayTrueRestSeconds: Int = 0
    var breakCompletedChecklistIDs: Set<String> = []
    var breakEyeTimerRemaining: Int = 0
    var isShowingStatsDuringBreak: Bool = false
    private var breakEyeTimerTask: Task<Void, Never>? = nil
    private var flowGraceTask: Task<Void, Never>? = nil
    private var eyeRestTask: Task<Void, Never>? = nil
    private var lastEyeRestMilestoneSeconds: Int = 0
    var sessionsBeforeLongBreak: Int = 4
    var completedFocusSessionsInCycle: Int = 0
    var lastFocusDurationMinutes: Int = 25
    var lastCompletedMinutes: Int = 25
    var lastCompletedSpecies: TreeSpecies = .pine

    // Inline notch & Task manager UI state
    var activeWindowTab: Int = 0
    var selectedDashboardNav: String = "Dashboard"
    var selectedDashboardDate: Date = Date()
    var distractionBlockEnabled: Bool = false
    var newTaskTitle: String = ""
    var newTaskTargetSessions: Int = 2
    var newTaskPriority: TaskPriority = .normal
    var newTaskDueDatePreset: Int = 0
    var taskDateFilter: TaskDateFilter = .today
    var taskFilterTag: String = ""
    var taskPickedDate: Date = Date()
    var newTagTitle: String = ""
    var isAddingInlineTask: Bool = false
    var isRenamingInlineTask: Bool = false
    var isAddingInlineTag: Bool = false
    var renamingTagOriginal: String? = nil

    private var timer: Timer?
    private var sessionStartedAt: Date?
    private var runStartedAt: Date?
    private var targetEndDate: Date?
    var activeTargetEndDate: Date? { targetEndDate }
    private var elapsedBeforeRun: Int = 0
    private var elapsedSeconds: Int = 0

    init() {
        let savedGoal = UserDefaults.standard.integer(forKey: "NotchSprout.DailyGoalMinutes")
        if savedGoal >= 15 {
            self.dailyGoalMinutes = savedGoal
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.SoundEnabled") != nil {
            self.soundEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.SoundEnabled")
        }
        if let savedMode = UserDefaults.standard.string(forKey: "NotchSprout.AmbientMode"),
           let mode = AmbientSoundMode(rawValue: savedMode) {
            self.ambientMode = mode
        }
        let savedVol = UserDefaults.standard.double(forKey: "NotchSprout.MusicVolume")
        if savedVol >= 0.05 {
            self.musicVolume = savedVol
        }
        if let savedSpatial = UserDefaults.standard.string(forKey: "NotchSprout.SpatialAudioMode"),
           let mode = SpatialAudioMode(rawValue: savedSpatial) {
            self.spatialAudioMode = mode
        }
        if let savedTypingProfile = UserDefaults.standard.string(forKey: "NotchSprout.TypingSoundProfile"),
           let profile = TypingSoundProfile(rawValue: savedTypingProfile) {
            self.typingSoundProfile = profile
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.TypingVolume") != nil {
            self.typingVolume = max(0.0, min(1.0, UserDefaults.standard.double(forKey: "NotchSprout.TypingVolume")))
        }
        self.audioEngine.spatialAudioMode = self.spatialAudioMode
        self.audioEngine.typingSoundProfile = self.typingSoundProfile
        self.audioEngine.typingVolume = self.typingVolume
        if let savedComp = UserDefaults.standard.string(forKey: "NotchSprout.SelectedCompanion"),
           let comp = FocusCompanion(rawValue: savedComp) {
            self.selectedCharacter = comp
        }
        if let savedBarStyle = UserDefaults.standard.string(forKey: "NotchSprout.NotchBarStyle"),
           let style = NotchBarStyle(rawValue: savedBarStyle) {
            self.notchBarStyle = style
        }
        let savedScale = UserDefaults.standard.double(forKey: "NotchSprout.NotchSizeScale")
        if savedScale >= 0.80 && savedScale <= 1.35 {
            self.notchSizeScale = savedScale
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.NotchWidthPadding") != nil {
            let savedPad = UserDefaults.standard.double(forKey: "NotchSprout.NotchWidthPadding")
            self.notchWidthPadding = max(-30, min(60, savedPad))
        }
        if let savedAccent = UserDefaults.standard.string(forKey: "NotchSprout.NotchAccentTheme"),
           let theme = NotchAccentTheme(rawValue: savedAccent) {
            self.notchAccentTheme = theme
        }
        if let savedFont = UserDefaults.standard.string(forKey: "NotchSprout.TimerFontStyle"),
           let font = TimerFontStyle(rawValue: savedFont) {
            self.timerFontStyle = font
        }
        if let savedNumColor = UserDefaults.standard.string(forKey: "NotchSprout.TimerNumberColor"),
           let numColor = TimerNumberColor(rawValue: savedNumColor) {
            self.timerNumberColor = numColor
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.AskMoodBeforeSession") != nil {
            self.askMoodBeforeSession = UserDefaults.standard.bool(forKey: "NotchSprout.AskMoodBeforeSession")
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.MotivationBannersEnabled") != nil {
            self.motivationBannersEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.MotivationBannersEnabled")
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.FullScreenScenesEnabled") != nil {
            self.fullScreenScenesEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.FullScreenScenesEnabled")
        }
        if let savedSceneTheme = UserDefaults.standard.string(forKey: "NotchSprout.NotchSceneTheme"),
           let theme = NotchSceneTheme(rawValue: savedSceneTheme) {
            self.notchSceneTheme = theme
        }
        if let savedFaith = UserDefaults.standard.string(forKey: "NotchSprout.FaithDisplayMode"),
           let mode = NotchFaithDisplayMode(rawValue: savedFaith) {
            self.faithDisplayMode = mode
            self.bibleVersesEnabled = (mode != .off)
        } else if UserDefaults.standard.object(forKey: "NotchSprout.BibleVersesEnabled") != nil {
            let enabled = UserDefaults.standard.bool(forKey: "NotchSprout.BibleVersesEnabled")
            self.bibleVersesEnabled = enabled
            self.faithDisplayMode = enabled ? .both : .off
        }
        let savedRot = UserDefaults.standard.integer(forKey: "NotchSprout.BibleRotationMinutes")
        if savedRot >= 1 && savedRot <= 30 {
            self.bibleRotationMinutes = savedRot
        }
        pickFreshBreakBibleVerse()
        if self.faithDisplayMode != .off {
            startStickyBibleCycle(immediateNext: true)
        }
        if let currentMood = ambientMode.mood {
            self.selectedStudyMood = currentMood
        }

        if UserDefaults.standard.object(forKey: "NotchSprout.AutoStartBreak") != nil {
            self.autoStartBreak = UserDefaults.standard.bool(forKey: "NotchSprout.AutoStartBreak")
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.AutoStartNextSession") != nil {
            self.autoStartNextSession = UserDefaults.standard.bool(forKey: "NotchSprout.AutoStartNextSession")
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.ShowSessionCover") != nil {
            self.showFullScreenSessionCover = UserDefaults.standard.bool(forKey: "NotchSprout.ShowSessionCover")
        }
        if let savedCoverTheme = UserDefaults.standard.string(forKey: "NotchSprout.SessionCoverTheme"),
           let coverTheme = SessionCoverTheme(rawValue: savedCoverTheme) {
            self.sessionCoverTheme = coverTheme
        }
        let savedShort = UserDefaults.standard.integer(forKey: "NotchSprout.ShortBreakMinutes")
        if savedShort >= 1 { self.shortBreakMinutes = savedShort }
        let savedLong = UserDefaults.standard.integer(forKey: "NotchSprout.LongBreakMinutes")
        if savedLong >= 5 { self.longBreakMinutes = savedLong }
        if UserDefaults.standard.object(forKey: "NotchSprout.SmartAdaptiveBreaks") != nil {
            self.smartAdaptiveBreaksEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.SmartAdaptiveBreaks")
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.EyeRestMicroBreaks") != nil {
            self.eyeRestMicroBreaksEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.EyeRestMicroBreaks")
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.CleanBreakGuard") != nil {
            self.cleanBreakGuardEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.CleanBreakGuard")
        }
        if let savedPattern = UserDefaults.standard.string(forKey: "NotchSprout.DeepRestPattern"),
           let pattern = DeepRestBreathPattern(rawValue: savedPattern) {
            self.deepRestPattern = pattern
        }
        if let savedPace = UserDefaults.standard.string(forKey: "NotchSprout.DeepRestPace"),
           let pace = DeepRestBreathPace(rawValue: savedPace) {
            self.deepRestPace = pace
        }
        if UserDefaults.standard.object(forKey: "NotchSprout.DeepRestAudioGuide") != nil {
            self.deepRestAudioGuideEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.DeepRestAudioGuide")
        }
        self.focusBlocker.shouldSuppressBlocking = { [weak self] in
            (self?.sessionCoverController.isVisible ?? false) || (self?.coach.isShieldVisible ?? false)
        }
        self.coach.isSessionActivelyFocusing = { [weak self] in
            guard let self else { return false }
            if self.isBreakMode { return false }
            return self.state == .running || (self.state == .paused && self.coach.didAutoPauseForDistraction)
        }
        self.coach.shouldSuppressShield = { [weak self] in
            (self?.sessionCoverController.isVisible ?? false) || (self?.focusBlocker.isBlockingOverlayVisible ?? false)
        }
        self.coach.isTimerActivelyRunning = { [weak self] in
            guard let self else { return false }
            return self.state == .running && !self.isBreakMode
        }
        self.coach.activeTaskTitleProvider = { [weak self] in
            self?.studyStore.activeTask?.title
        }
        self.coach.activeTagProvider = { [weak self] in
            guard let self else { return nil }
            let tag = self.resolvedSessionTag(for: self.studyStore.activeTask)
            return tag.isEmpty ? nil : tag
        }
        self.coach.onAutoPauseForDistraction = { [weak self] in
            guard let self, self.state == .running, !self.isBreakMode else { return }
            self.pause()
        }
        self.coach.onAutoResumeFromDistraction = { [weak self] in
            guard let self, self.state == .paused, !self.isBreakMode else { return }
            self.start()
        }
        self.coach.onFallbackReturnToStudy = { [weak self] in
            self?.focusBlocker.testOpenDestination()
        }
        self.audioEngine.onAudioLevelsUpdate = { [weak self] level, bands, beat in
            guard let self else { return }
            self.liveAudioLevel = level
            var nextTargets = self.targetAudioBands
            for i in 0..<7 {
                nextTargets[i] = i < bands.count ? bands[i] : 0
            }
            self.targetAudioBands = nextTargets
            if beat > 0.01 {
                self.liveBeatPulse = max(self.liveBeatPulse, beat)
            }
            self.startMusicVisualizerPhysicsIfNeeded()
        }
    }

    var isFinalCountdownSplitFlap: Bool {
        state == .running && !isBreakMode && remainingSeconds <= 10 && remainingSeconds > 0
    }

    var isStudyMusicActivelyPlaying: Bool {
        state == .running && !isBreakMode && soundEnabled && ambientMode != .off
    }

    var shouldShowBibleVerseTray: Bool {
        isShowingBibleVerse && state == .running && !isBreakMode
    }

    var canFinishEarly: Bool {
        !isBreakMode && (state == .running || state == .paused) && elapsedSeconds >= 60
    }

    var isLongBreak: Bool {
        completedFocusSessionsInCycle > 0 && completedFocusSessionsInCycle % sessionsBeforeLongBreak == 0
    }

    var nextBreakMinutes: Int {
        if smartAdaptiveBreaksEnabled {
            return SmartBreakMode.recommendedMinutes(
                forFocusMinutes: max(1, lastCompletedMinutes),
                completedInCycle: completedFocusSessionsInCycle,
                sessionsBeforeLongBreak: sessionsBeforeLongBreak,
                longBreakMinutes: longBreakMinutes
            )
        }
        return isLongBreak ? longBreakMinutes : shortBreakMinutes
    }

    var recommendedBreakMinutesForCurrentSession: Int {
        if smartAdaptiveBreaksEnabled {
            return SmartBreakMode.recommendedMinutes(
                forFocusMinutes: max(1, lastFocusDurationMinutes),
                completedInCycle: completedFocusSessionsInCycle,
                sessionsBeforeLongBreak: sessionsBeforeLongBreak,
                longBreakMinutes: longBreakMinutes
            )
        }
        return shortBreakMinutes
    }

    var currentBreakTrueRestPercent: Int {
        guard breakTotalElapsedSeconds >= 10 else { return 0 }
        return min(100, Int((Double(breakTrueRestSeconds) / Double(breakTotalElapsedSeconds) * 100.0).rounded()))
    }

    var shouldShowCleanBreakNudge: Bool {
        isBreakMode && state == .running && cleanBreakGuardEnabled && !isRestingAwayFromScreen && breakActiveScreenStreakSeconds >= 45
    }

    var isBreakWarmReturnActive: Bool {
        isBreakMode && ((state == .running && remainingSeconds <= 15 && remainingSeconds > 0) || state == .finished)
    }

    var dailyGoalProgress: Double {
        guard dailyGoalMinutes > 0 else { return 0 }
        let todayMins = Double(studyStore.todayFocusSeconds) / 60.0
        return min(1.0, todayMins / Double(dailyGoalMinutes))
    }

    var formattedTime: String {
        let clamped = max(0, remainingSeconds)
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let seconds = clamped % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    // Session editor / manual entry state
    var editingSessionID: UUID?
    var isShowingSessionEditor: Bool = false
    var editorDate: Date = Date()
    var editorMinutes: Int = 25
    var editorTaskTitle: String = ""
    var editorTag: String = ""
    var editorCompleted: Bool = true

    // Task rename state
    var renamingTaskID: UUID?
    var renameTaskText: String = ""

    func setHovering(_ hovering: Bool) {
        if isHovered != hovering {
            isHovered = hovering
        }
    }

    func openNewCustomSessionEditor() {
        editingSessionID = nil
        editorDate = Date()
        editorMinutes = 25
        editorTaskTitle = studyStore.activeTask?.title ?? ""
        editorTag = selectedTag
        editorCompleted = true
        isShowingSessionEditor = true
    }

    func openEditSessionEditor(_ session: StudySession) {
        editingSessionID = session.id
        editorDate = session.startedAt
        editorMinutes = session.actualMinutes
        editorTaskTitle = session.taskTitle ?? ""
        editorTag = session.tag
        editorCompleted = (session.status == .completed)
        isShowingSessionEditor = true
    }

    func saveSessionEditor() {
        let mins = max(1, min(999, editorMinutes))
        if let id = editingSessionID {
            studyStore.updateSession(
                id: id,
                startedAt: editorDate,
                actualMinutes: mins,
                tag: editorTag.trimmingCharacters(in: .whitespacesAndNewlines),
                taskTitle: editorTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines),
                completed: editorCompleted
            )
        } else {
            studyStore.addCustomSession(
                startedAt: editorDate,
                minutes: mins,
                tag: editorTag.trimmingCharacters(in: .whitespacesAndNewlines),
                taskTitle: editorTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines),
                completed: editorCompleted
            )
        }
        isShowingSessionEditor = false
    }

    func collapse() {
        isHovered = false
        isAddingInlineTask = false
        isRenamingInlineTask = false
        isAddingInlineTag = false
        isPreviewingMusic = false
    }

    func setDuration(minutes: Int, isBreak: Bool = false) {
        let clampedMinutes = max(1, min(999, minutes))
        recordAbandonedIfNeeded()
        coach.endFocusSession()
        stopTimer()
        animations.scatterFireflies()
        isBreakMode = isBreak
        if !isBreak {
            lastFocusDurationMinutes = clampedMinutes
        }
        totalSeconds = clampedMinutes * 60
        remainingSeconds = totalSeconds
        elapsedSeconds = 0
        sessionStartedAt = nil
        state = .idle
        syncAmbientAudio()
    }

    func adjustMinutes(by delta: Int) {
        if state == .running || state == .paused {
            // Smoothly adjust remaining time mid-session without stopping or abandoning!
            let deltaSecs = delta * 60
            let newRemaining = max(10, min(999 * 60, remainingSeconds + deltaSecs))
            let appliedDelta = newRemaining - remainingSeconds
            remainingSeconds = newRemaining
            totalSeconds = max(60, totalSeconds + appliedDelta)
            if state == .running {
                targetEndDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
            }
        } else {
            let currentMinutes = max(1, remainingSeconds / 60)
            let next = max(1, min(999, currentMinutes + delta))
            setDuration(minutes: next, isBreak: isBreakMode)
        }
    }

    func togglePlayPause() {
        switch state {
        case .idle:
            if !isBreakMode && askMoodBeforeSession {
                openPreSessionSetup()
            } else {
                start()
            }
        case .paused:
            start()
        case .running:
            pause()
        case .finished:
            reset()
            if !isBreakMode && askMoodBeforeSession {
                openPreSessionSetup()
            } else {
                start()
            }
        }
    }

    /// Opens the guided 5-step Hardware Desk pre-session ritual (Tag -> Task -> Music -> Theme -> Time) without starting immediately.
    func openHardwareSetupWizard() {
        isPreviewingMusic = false
        isShowingMoodPicker = false
        isAddingHardwareTag = false
        isAddingHardwareTask = false
        if state == .finished {
            reset()
        }
        hardwareDeckStepDirection = 1
        hardwareDialVisualOffset = 0.0
        hardwareDeckStep = 0
        isHardwareSetupWizardOpen = true
        ChartHapticTickEngine.shared.playTick(step: 0)
    }

    func setHardwareDeckStep(_ nextStep: Int) {
        let clamped = max(0, min(4, nextStep))
        hardwareDeckStepDirection = (clamped >= hardwareDeckStep) ? 1 : -1
        if clamped != 2 {
            stopStudyMusicPreview()
        }
        hardwareDeckStep = clamped
    }

    func cancelHardwareSetupWizard() {
        isPreviewingMusic = false
        isAddingHardwareTag = false
        isAddingHardwareTask = false
        hardwareDialVisualOffset = 0.0
        isHardwareSetupWizardOpen = false
    }

    /// Direct start/pause from the Hardware Desk (used on final Launch step & Live Run Mode)
    func startDirectFromHardwareDeck() {
        let isFreshLaunch = (state == .idle || state == .finished)
        let isResuming = (state == .paused)
        isPreviewingMusic = false
        isShowingMoodPicker = false
        isHardwareSetupWizardOpen = false
        isAddingHardwareTag = false
        isAddingHardwareTask = false
        hardwareDialVisualOffset = 0.0
        switch state {
        case .idle, .paused:
            start()
            if isFreshLaunch {
                triggerHardwareLaunchLockIn(intensity: 1.0)
            } else if isResuming {
                triggerHardwareLaunchLockIn(intensity: 0.65)
            }
        case .running:
            pause()
        case .finished:
            reset()
            start()
            triggerHardwareLaunchLockIn(intensity: 1.0)
        }
    }

    /// Studio rim indicator bloom when locking in a fresh focus session or resuming from pause.
    func triggerHardwareLaunchLockIn(intensity: Double = 1.0) {
        launchPulseTask?.cancel()
        hardwareLaunchPulse = intensity
        launchPulseTask = Task { @MainActor [weak self] in
            let totalSteps = 28
            for step in 1...totalSteps {
                try? await Task.sleep(nanoseconds: 25_000_000)
                if Task.isCancelled { return }
                let t = Double(step) / Double(totalSteps)
                let eased = pow(1.0 - t, 2.4) * intensity
                self?.hardwareLaunchPulse = eased
            }
            if !Task.isCancelled {
                self?.hardwareLaunchPulse = 0.0
                self?.launchPulseTask = nil
            }
        }
    }

    /// Brief watch-bezel detent pulse when crossing a 5-minute milestone on the curved dial.
    func triggerHardwareMilestonePulse() {
        milestonePulseTask?.cancel()
        hardwareMilestonePulse = 1.0
        milestonePulseTask = Task { @MainActor [weak self] in
            let totalSteps = 14
            for step in 1...totalSteps {
                try? await Task.sleep(nanoseconds: 18_000_000)
                if Task.isCancelled { return }
                let t = Double(step) / Double(totalSteps)
                self?.hardwareMilestonePulse = pow(1.0 - t, 2.0)
            }
            if !Task.isCancelled {
                self?.hardwareMilestonePulse = 0.0
                self?.milestonePulseTask = nil
            }
        }
    }

    /// Drives realistic turntable motor spin-up (0 -> 112 deg/sec) and flywheel coast-down (112 -> 0 deg/sec).
    /// Stops automatically once settled at 0 so idle CPU usage is 0%.
    private func updateVinylInertiaLoop() {
        let target: Double = isStudyMusicActivelyPlaying ? 112.0 : 0.0
        if target == 0.0 && hardwareVinylSpeed < 0.3 {
            vinylInertiaTask?.cancel()
            vinylInertiaTask = nil
            hardwareVinylSpeed = 0.0
            return
        }
        guard vinylInertiaTask == nil else { return }
        vinylInertiaTask = Task { @MainActor [weak self] in
            var lastTime = Date().timeIntervalSinceReferenceDate
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_666_667) // ~60fps
                if Task.isCancelled { return }
                guard let self else { return }
                let now = Date().timeIntervalSinceReferenceDate
                let dt = max(0.001, min(0.05, now - lastTime))
                lastTime = now

                let targetSpeed: Double = self.isStudyMusicActivelyPlaying ? 112.0 : 0.0
                let rate: Double = (targetSpeed > self.hardwareVinylSpeed) ? 6.4 : 4.6
                self.hardwareVinylSpeed += (targetSpeed - self.hardwareVinylSpeed) * min(1.0, rate * dt)
                self.hardwareVinylAngle = (self.hardwareVinylAngle + self.hardwareVinylSpeed * dt).truncatingRemainder(dividingBy: 360.0)

                if targetSpeed == 0.0 && self.hardwareVinylSpeed < 0.35 {
                    self.hardwareVinylSpeed = 0.0
                    self.vinylInertiaTask = nil
                    return
                }
            }
        }
    }

    /// 60 FPS mass-spring-damper + elastic neighbor coupling + real-gravity peak-hold physics loop.
    /// Auto-stops cleanly at 0% CPU once music is paused/muted and all bars & peaks settle to rest.
    private func startMusicVisualizerPhysicsIfNeeded() {
        guard musicPhysicsTask == nil else { return }
        musicPhysicsTask = Task { @MainActor [weak self] in
            var lastTime = Date().timeIntervalSinceReferenceDate
            // Heavier bass cone inertia on left, snappier presence/air response on right
            let stiffness: [Float] = [460, 500, 540, 580, 610, 640, 660]
            let damping: [Float]   = [26,  28,  30,  32,  34,  36,  38]

            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_666_667) // ~60fps
                if Task.isCancelled { return }
                guard let self else { return }
                let now = Date().timeIntervalSinceReferenceDate
                let dt = Float(max(0.001, min(0.04, now - lastTime)))
                lastTime = now

                let isAudioActive = self.isStudyMusicActivelyPlaying || self.isPreviewingMusic
                var bands = self.liveAudioBands
                var vels = self.liveAudioBandVelocities
                var peaks = self.liveAudioPeakDots
                var peakVels = self.liveAudioPeakVelocities
                var peakHolds = self.liveAudioPeakHoldTimers
                let targets = self.targetAudioBands
                let prevBands = bands

                var maxEnergy: Float = 0

                for i in 0..<7 {
                    let rawTarget: Float = isAudioActive ? targets[i] : 0.0
                    // Subtle 6% elastic neighbor coupling so bars move like a connected liquid wave
                    var neighborAvg = prevBands[i]
                    if i == 0 {
                        neighborAvg = prevBands[1]
                    } else if i == 6 {
                        neighborAvg = prevBands[5]
                    } else {
                        neighborAvg = (prevBands[i - 1] + prevBands[i + 1]) * 0.5
                    }
                    let coupledTarget = isAudioActive ? (rawTarget * 0.94 + neighborAvg * 0.06) : 0.0

                    let current = bands[i]
                    let diff = coupledTarget - current
                    let accel: Float
                    if diff >= 0 {
                        // Fast ~12ms PPM-style attack
                        accel = stiffness[i] * diff - damping[i] * vels[i]
                    } else {
                        // Natural weighted release
                        accel = (stiffness[i] * 0.28) * diff - (damping[i] * 0.55) * vels[i]
                    }
                    vels[i] += accel * dt
                    var nextVal = current + vels[i] * dt
                    if nextVal < 0 {
                        nextVal = 0
                        vels[i] = 0
                    } else if nextVal > 1 {
                        nextVal = 1
                        vels[i] = min(0, vels[i])
                    }
                    bands[i] = nextVal

                    // Real-gravity floating peak-hold gems: hang weightlessly ~0.24s, then accelerate down
                    if nextVal >= peaks[i] {
                        peaks[i] = nextVal
                        peakVels[i] = 0
                        peakHolds[i] = 0.24
                    } else if peakHolds[i] > 0 {
                        peakHolds[i] = max(0, peakHolds[i] - dt)
                    } else {
                        peakVels[i] += 4.2 * dt
                        peaks[i] = max(nextVal, peaks[i] - peakVels[i] * dt)
                        if peaks[i] <= nextVal {
                            peakVels[i] = 0
                        }
                    }

                    maxEnergy = max(maxEnergy, max(nextVal, peaks[i]))
                }

                self.liveAudioBands = bands
                self.liveAudioBandVelocities = vels
                self.liveAudioPeakDots = peaks
                self.liveAudioPeakVelocities = peakVels
                self.liveAudioPeakHoldTimers = peakHolds
                self.liveBeatPulse *= exp(-9.5 * dt)
                if self.liveBeatPulse < 0.004 { self.liveBeatPulse = 0 }

                if !isAudioActive && maxEnergy < 0.004 && self.liveBeatPulse == 0 {
                    self.liveAudioBands = [0, 0, 0, 0, 0, 0, 0]
                    self.liveAudioBandVelocities = [0, 0, 0, 0, 0, 0, 0]
                    self.liveAudioPeakDots = [0, 0, 0, 0, 0, 0, 0]
                    self.liveAudioPeakVelocities = [0, 0, 0, 0, 0, 0, 0]
                    self.liveAudioPeakHoldTimers = [0, 0, 0, 0, 0, 0, 0]
                    self.musicPhysicsTask = nil
                    return
                }
            }
        }
    }

    /// Arms a Study Music track silently (used when switching tracks in Live Run Mode or non-preview flows).
    func armStudyMusicTrack(_ mode: AmbientSoundMode) {
        isPreviewingMusic = false
        if mode == .off {
            ambientMode = .off
        } else {
            if let mood = mode.mood {
                selectedStudyMood = mood
            }
            ambientMode = mode
            if !soundEnabled {
                soundEnabled = true
            }
        }
    }

    /// Previews a Study Music track smoothly when tapped inside the Music setup step.
    func previewStudyMusicTrack(_ mode: AmbientSoundMode) {
        if mode == .off {
            isPreviewingMusic = false
            ambientMode = .off
        } else {
            if let mood = mode.mood {
                selectedStudyMood = mood
            }
            if !soundEnabled {
                soundEnabled = true
            }
            ambientMode = mode
            isPreviewingMusic = true
        }
    }

    func stopStudyMusicPreview() {
        if isPreviewingMusic {
            isPreviewingMusic = false
        }
    }

    func addHardwareDeskTag() {
        let trimmed = hardwareNewTagText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        studyStore.addCustomTag(trimmed)
        selectedTag = trimmed
        hardwareNewTagText = ""
        isAddingHardwareTag = false
        ChartHapticTickEngine.shared.playTick(step: 2)
    }

    func addHardwareDeskTask() {
        let trimmed = hardwareNewTaskText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        studyStore.addTask(title: trimmed, tag: selectedTag, targetSessions: 2, priority: .normal, dueDate: Date())
        if let newest = studyStore.tasks.first {
            studyStore.selectTask(id: newest.id)
        }
        hardwareNewTaskText = ""
        isAddingHardwareTask = false
        ChartHapticTickEngine.shared.playTick(step: 3)
    }

    func openPreSessionSetup() {
        sessionSetupStep = 0
        sessionSetupNewTagText = ""
        sessionSetupNewTaskText = ""
        isShowingMoodPicker = true
    }

    func selectPreSessionTag(_ tag: String) {
        selectedTag = tag
        ChartHapticTickEngine.shared.playTick(step: 0)
        sessionSetupStep = 1
    }

    func addAndSelectPreSessionTag() {
        let trimmed = sessionSetupNewTagText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        studyStore.addCustomTag(trimmed)
        selectedTag = trimmed
        sessionSetupNewTagText = ""
        ChartHapticTickEngine.shared.playTick(step: 0)
        sessionSetupStep = 1
    }

    func selectPreSessionTask(_ task: StudyTask?) {
        studyStore.selectTask(id: task?.id)
        if let t = task, !t.tag.isEmpty, selectedTag.isEmpty {
            selectedTag = t.tag
        }
        ChartHapticTickEngine.shared.playTick(step: 1)
        sessionSetupStep = 2
    }

    func addAndSelectPreSessionTask() {
        let trimmed = sessionSetupNewTaskText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        studyStore.addTask(title: trimmed, tag: selectedTag, targetSessions: 2, priority: .normal, dueDate: Date())
        if let newest = studyStore.tasks.first {
            studyStore.selectTask(id: newest.id)
        }
        sessionSetupNewTaskText = ""
        ChartHapticTickEngine.shared.playTick(step: 1)
        sessionSetupStep = 2
    }

    func resolvedSessionTag(for task: StudyTask?) -> String {
        if !selectedTag.isEmpty { return selectedTag }
        if let t = task, !t.tag.isEmpty { return t.tag }
        return ""
    }

    func confirmMoodAndStartSession() {
        isPreviewingMusic = false
        isShowingMoodPicker = false
        sessionSetupStep = 0
        isHovered = false
        start()
    }

    func skipMoodAndStartSession() {
        isPreviewingMusic = false
        ambientMode = .off
        isShowingMoodPicker = false
        sessionSetupStep = 0
        isHovered = false
        start()
    }

    func cancelMoodPicker() {
        isPreviewingMusic = false
        isShowingMoodPicker = false
        sessionSetupStep = 0
    }

    func start() {
        cancelFlowGrace()
        coach.didAutoPauseForDistraction = false
        coach.hideEntertainmentShield(animated: true)
        let isFreshStart = (elapsedSeconds == 0 && !isBreakMode)
        if isFreshStart {
            coach.beginFocusSession()
            lastEyeRestMilestoneSeconds = 0
            dismissEyeRestMicroBreak()
        }
        if isBreakMode && elapsedSeconds == 0 {
            activeBreakMode = SmartBreakMode.recommendedMode(
                forBreakMinutes: max(1, totalSeconds / 60),
                isLongCycleBreak: isLongBreak
            )
            isRestingAwayFromScreen = false
            breakTrueRestSeconds = 0
            breakActiveScreenStreakSeconds = 0
            breakTotalElapsedSeconds = 0
            resetBreakStudioState()
        }
        if remainingSeconds <= 0 {
            remainingSeconds = totalSeconds
            elapsedSeconds = 0
        }
        let now = Date()
        if sessionStartedAt == nil {
            sessionStartedAt = now
        }
        runStartedAt = now
        elapsedBeforeRun = elapsedSeconds
        targetEndDate = now.addingTimeInterval(TimeInterval(remainingSeconds))
        state = .running
        if soundEnabled {
            audioEngine.playStartCue()
        }
        syncAmbientAudio()
        syncDeepRestGuideLoop()
        if isFreshStart && faithDisplayMode != .off {
            startStickyBibleCycle(immediateNext: true, silentFirstTyping: false)
        }
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    func pause() {
        if state == .running, let runStartedAt {
            elapsedSeconds = elapsedBeforeRun + max(0, Int(Date().timeIntervalSince(runStartedAt)))
        }
        runStartedAt = nil
        targetEndDate = nil
        stopTimer()
        if state == .running {
            state = .paused
            animations.scatterFireflies()
            if soundEnabled {
                audioEngine.playPauseCue()
            }
        }
        isPreviewingMusic = false
        dismissDeepRestSanctuary()
        stopDeepRestGuideLoop()
        syncAmbientAudio()
    }

    func clearTransientNotchOverlays() {
        motivationTask?.cancel()
        motivationTask = nil
        motivationPhase = .hidden
        notchSceneTask?.cancel()
        notchSceneTask = nil
        activeNotchScene = nil
        dismissEyeRestMicroBreak()
    }

    func reset() {
        recordAbandonedIfNeeded()
        coach.endFocusSession()
        stopTimer()
        clearTransientNotchOverlays()
        resetBreakStudioState()
        animations.scatterFireflies()
        remainingSeconds = totalSeconds
        elapsedSeconds = 0
        sessionStartedAt = nil
        state = .idle
        isPreviewingMusic = false
        syncAmbientAudio()
    }

    func addTaskFromInput() {
        let trimmed = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let offset: Int = (newTaskDueDatePreset == 1) ? 1 : (newTaskDueDatePreset == 2 ? 3 : (newTaskDueDatePreset == 3 ? 7 : 0))
        let due = cal.date(byAdding: .day, value: offset, to: today) ?? Date()
        studyStore.addTask(title: trimmed, tag: selectedTag, targetSessions: newTaskTargetSessions, priority: newTaskPriority, dueDate: due)
        if let newest = studyStore.tasks.first {
            studyStore.selectTask(id: newest.id)
        }
        newTaskTitle = ""
        newTaskPriority = .normal
        isAddingInlineTask = false
    }

    func addTagFromInput() {
        let trimmed = newTagTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let oldTag = renamingTagOriginal {
            studyStore.renameCustomTag(from: oldTag, to: trimmed)
            if selectedTag == oldTag {
                selectedTag = trimmed
            }
            if taskFilterTag == oldTag {
                taskFilterTag = trimmed
            }
            renamingTagOriginal = nil
        } else {
            studyStore.addCustomTag(trimmed)
            selectedTag = trimmed
        }
        newTagTitle = ""
        isAddingInlineTag = false
    }

    func startRenamingTag(_ tag: String) {
        renamingTagOriginal = tag
        newTagTitle = tag
        isAddingInlineTag = true
    }

    func deleteTag(_ tag: String) {
        studyStore.removeCustomTag(tag)
        if selectedTag == tag {
            selectedTag = ""
        }
        if taskFilterTag == tag {
            taskFilterTag = ""
        }
    }

    private static let retroMotivationLines: [String] = [
        "LOCK IN. GO!",
        "YOU GOT THIS.",
        "STAY SHARP.",
        "DEEP FOCUS.",
        "KEEP GOING!",
        "NO EXCUSES.",
        "PURE FOCUS.",
        "LEVEL UP!",
        "CRUSH IT!",
        "STAY STEADY.",
        "ONE MORE PAGE.",
        "EYES FORWARD.",
        "TRUST THE WORK.",
        "SHOW UP NOW.",
        "DO THE WORK.",
        "BUILT TO WIN.",
        "STAY HUNGRY.",
        "ZERO LIMITS.",
        "OWN THIS HOUR.",
        "WARP SPEED!",
        "LOCKED ON.",
        "SILENT GRIND.",
        "KEEP PUSHING.",
        "MAKE IT COUNT.",
        "ALL IN NOW.",
        "STAY CALM.",
        "CLEAR MIND.",
        "NEXT LEVEL!",
        "NO SHORTCUTS.",
        "FINISH STRONG.",
        "RISE & GRIND.",
        "UNSTOPPABLE.",
        "FUTURE YOU.",
        "STEP BY STEP.",
        "STAY DRIVEN.",
        "HOLD THE LINE.",
        "WIN THE DAY.",
        "DREAM BIG.",
        "GRIND QUIET.",
        "SHINE BRIGHT.",
        "KEEP CLIMBING.",
        "STAY FOCUSED.",
        "POWER THROUGH.",
        "YOU ARE READY.",
        "FULL THROTTLE!",
        "MIND ON GOAL.",
        "KEEP THE PACE.",
        "EARN YOUR RANK.",
        "STRONG MIND.",
        "LET'S GO!"
    ]

    func triggerMotivationBanner() {
        motivationTask?.cancel()
        var idx = Int.random(in: 0..<Self.retroMotivationLines.count)
        if idx == lastMotivationIndex {
            idx = (idx + 1) % Self.retroMotivationLines.count
        }
        lastMotivationIndex = idx
        let line = Self.retroMotivationLines[idx]

        let allStyles = NotchIntroAnimation.allCases
        var styleIdx = Int.random(in: 0..<allStyles.count)
        if styleIdx == lastIntroStyleIndex {
            styleIdx = (styleIdx + 1) % allStyles.count
        }
        lastIntroStyleIndex = styleIdx
        motivationIntroStyle = allStyles[styleIdx]

        motivationFullText = line
        motivationTypedCount = 0
        motivationCursorOn = true
        motivationPhaseStartedAt = Date().timeIntervalSinceReferenceDate
        motivationPhase = .spaceshipBeam

        motivationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            // Phase 1: Retro spaceship warp/beam streaks across (~1.3s)
            try? await Task.sleep(nanoseconds: 1_300_000_000)
            if Task.isCancelled { return }

            // Phase 2: Smooth letter-by-letter retro typewriter with creamy soft sound + red | cursor
            self.motivationPhase = .typing
            let lineChars = Array(line)
            for i in 1...lineChars.count {
                if Task.isCancelled { return }
                let ch = lineChars[i - 1]
                self.motivationTypedCount = i
                self.motivationCursorOn = true
                if self.soundEnabled && ch != " " {
                    self.audioEngine.playTypewriterTick(character: ch, gain: 0.85)
                }
                try? await Task.sleep(nanoseconds: self.typingDelayNanoseconds(for: ch))
            }

            // Hold with blinking red cursor (~2.4s)
            for _ in 0..<6 {
                if Task.isCancelled { return }
                self.motivationCursorOn.toggle()
                try? await Task.sleep(nanoseconds: 400_000_000)
            }

            // Phase 3: Smooth slide-out across the notch
            if Task.isCancelled { return }
            self.motivationPhase = .slidingOut
            try? await Task.sleep(nanoseconds: 500_000_000)
            if Task.isCancelled { return }
            self.motivationPhase = .hidden
        }
    }

    private func tick() {
        guard state == .running else { return }
        let now = Date()
        if let runStartedAt {
            elapsedSeconds = elapsedBeforeRun + max(0, Int(now.timeIntervalSince(runStartedAt)))
        } else {
            elapsedSeconds += 1
        }
        animations.syncDeepFocusFireflies(elapsedSeconds: elapsedSeconds, isRunning: state == .running, isBreakMode: isBreakMode)
        let newRemaining: Int
        if let targetEndDate {
            newRemaining = max(0, Int(ceil(targetEndDate.timeIntervalSince(now))))
        } else {
            newRemaining = max(0, remainingSeconds - 1)
        }
        if newRemaining != remainingSeconds {
            buddyTick.toggle()
            remainingSeconds = newRemaining
            if !isBreakMode {
                // 20-20-20 Eye Micro-Rest every 20 minutes during longer focus sessions
                if eyeRestMicroBreaksEnabled && elapsedSeconds >= 1200 && remainingSeconds > 45 {
                    let milestone = (elapsedSeconds / 1200) * 1200
                    if milestone > lastEyeRestMilestoneSeconds {
                        lastEyeRestMilestoneSeconds = milestone
                        triggerEyeRestMicroBreak()
                    }
                }
            } else {
                // Screen-off True Rest detection + Phone-Trap Guard during active breaks
                breakTotalElapsedSeconds += 1
                if isBreakWarmReturnActive && activeBreakMode == .deepRecharge {
                    syncDeepRestGuideLoop()
                }
                let idleSecs = CGEventSource.secondsSinceLastEventType(
                    .combinedSessionState,
                    eventType: CGEventType(rawValue: UInt32.max)!
                )
                if idleSecs >= 15.0 {
                    isRestingAwayFromScreen = true
                    breakTrueRestSeconds += 1
                    todayTrueRestSeconds += 1
                    breakActiveScreenStreakSeconds = 0
                } else {
                    isRestingAwayFromScreen = false
                    breakActiveScreenStreakSeconds += 1
                }
            }
        }
        if remainingSeconds <= 0 {
            remainingSeconds = 0
            runStartedAt = nil
            targetEndDate = nil
            completeTimer()
        }
    }

    func triggerEyeRestMicroBreak() {
        eyeRestTask?.cancel()
        eyeRestSecondsRemaining = 20
        isShowingEyeRestMicroBreak = true
        eyeRestTask = Task { @MainActor [weak self] in
            for sec in stride(from: 19, through: 0, by: -1) {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                guard let self, self.state == .running, !self.isBreakMode else {
                    self?.dismissEyeRestMicroBreak()
                    return
                }
                self.eyeRestSecondsRemaining = sec
            }
            if !Task.isCancelled {
                self?.isShowingEyeRestMicroBreak = false
                self?.eyeRestTask = nil
            }
        }
    }

    func dismissEyeRestMicroBreak() {
        eyeRestTask?.cancel()
        eyeRestTask = nil
        isShowingEyeRestMicroBreak = false
        eyeRestSecondsRemaining = 0
    }

    private func beginFlowGraceTransition(earnedMinutes: Int, mode: SmartBreakMode) {
        flowGraceTask?.cancel()
        pendingEarnedBreakMinutes = earnedMinutes
        recommendedBreakModeForPending = mode
        flowGraceSecondsRemaining = 15
        isShowingFlowGrace = true

        flowGraceTask = Task { @MainActor [weak self] in
            for sec in stride(from: 14, through: 0, by: -1) {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                guard let self, self.isShowingFlowGrace else { return }
                self.flowGraceSecondsRemaining = sec
            }
            if !Task.isCancelled, let self, self.isShowingFlowGrace {
                self.isShowingFlowGrace = false
                self.flowGraceTask = nil
                if self.autoStartBreak {
                    self.startBreakInternal(minutes: earnedMinutes, mode: mode)
                }
            }
        }
    }

    func cancelFlowGrace() {
        flowGraceTask?.cancel()
        flowGraceTask = nil
        isShowingFlowGrace = false
        flowGraceSecondsRemaining = 0
    }

    func extendFlowFromGrace(extraMinutes: Int) {
        cancelFlowGrace()
        let mins = max(1, extraMinutes)
        isBreakMode = false
        totalSeconds = mins * 60
        remainingSeconds = totalSeconds
        elapsedSeconds = 0
        sessionStartedAt = nil
        state = .idle
        start()
    }

    func startPendingSmartBreakNow() {
        let mins = pendingEarnedBreakMinutes
        let mode = recommendedBreakModeForPending
        cancelFlowGrace()
        startBreakInternal(minutes: mins, mode: mode)
    }

    func toggleBreakChecklistItem(_ id: String) {
        ChartHapticTickEngine.shared.playTick(step: 1)
        if breakCompletedChecklistIDs.contains(id) {
            breakCompletedChecklistIDs.remove(id)
        } else {
            breakCompletedChecklistIDs.insert(id)
        }
    }

    func startBreakEyeResetTimer() {
        if breakEyeTimerRemaining > 0 {
            stopBreakEyeResetTimer()
            return
        }
        ChartHapticTickEngine.shared.playTick(step: 2)
        breakEyeTimerTask?.cancel()
        breakEyeTimerRemaining = 20
        breakEyeTimerTask = Task { @MainActor [weak self] in
            for sec in stride(from: 19, through: 0, by: -1) {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                guard let self, self.isBreakMode else {
                    self?.stopBreakEyeResetTimer()
                    return
                }
                self.breakEyeTimerRemaining = sec
            }
            if !Task.isCancelled, let self {
                self.breakEyeTimerTask = nil
                if self.soundEnabled {
                    self.audioEngine.playStartCue()
                }
            }
        }
    }

    func stopBreakEyeResetTimer() {
        breakEyeTimerTask?.cancel()
        breakEyeTimerTask = nil
        breakEyeTimerRemaining = 0
    }

    func resetBreakStudioState() {
        breakCompletedChecklistIDs.removeAll()
        stopBreakEyeResetTimer()
        isShowingStatsDuringBreak = false
        deepRestElapsedAnchor = Date()
        DeepRestAudioGuide.shared.resetSession()
        dismissDeepRestSanctuary()
        stopDeepRestGuideLoop()
    }

    func cycleDeepRestPattern() {
        deepRestPattern = deepRestPattern.next
    }

    func cycleDeepRestPace() {
        deepRestPace = deepRestPace.next
    }

    func toggleDeepRestAudioGuide() {
        deepRestAudioGuideEnabled.toggle()
    }

    func toggleDeepRestSanctuary() {
        if isDeepRestSanctuaryActive {
            dismissDeepRestSanctuary()
        } else {
            guard isBreakMode && state == .running else { return }
            isDeepRestSanctuaryActive = true
            deepRestSanctuaryController.show(viewModel: self) { [weak self] in
                self?.dismissDeepRestSanctuary()
            }
        }
    }

    func dismissDeepRestSanctuary() {
        if isDeepRestSanctuaryActive || deepRestSanctuaryController.isVisible {
            isDeepRestSanctuaryActive = false
            deepRestSanctuaryController.dismiss(animated: true)
        }
    }

    func syncDeepRestGuideLoop() {
        let shouldRun = isBreakMode && state == .running && activeBreakMode == .deepRecharge && (deepRestAudioGuideEnabled || isBreakWarmReturnActive)
        if !shouldRun {
            stopDeepRestGuideLoop()
            return
        }
        guard deepRestGuideTask == nil else { return }
        deepRestGuideTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self, self.isBreakMode, self.state == .running, self.activeBreakMode == .deepRecharge else {
                    self?.stopDeepRestGuideLoop()
                    return
                }
                let elapsed = max(0.0, Date().timeIntervalSince(self.deepRestElapsedAnchor))
                let snap = DeepRestBreathSnapshot.evaluate(
                    elapsed: elapsed,
                    pattern: self.deepRestPattern,
                    pace: self.deepRestPace,
                    isWarmReturn: self.isBreakWarmReturnActive
                )
                DeepRestAudioGuide.shared.handleSnapshot(snap, audioEnabled: self.deepRestAudioGuideEnabled)
                try? await Task.sleep(nanoseconds: 120_000_000)
            }
        }
    }

    private func stopDeepRestGuideLoop() {
        deepRestGuideTask?.cancel()
        deepRestGuideTask = nil
        DeepRestAudioGuide.shared.stopAll()
    }

    func addExtraBreakMinutes(_ mins: Int) {
        guard isBreakMode else { return }
        let addSecs = max(1, mins) * 60
        if state == .finished {
            let now = Date()
            totalSeconds = addSecs
            remainingSeconds = addSecs
            elapsedSeconds = 0
            elapsedBeforeRun = 0
            runStartedAt = now
            targetEndDate = now.addingTimeInterval(TimeInterval(addSecs))
            state = .running
            stopTimer()
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.tick()
                }
            }
            if let timer {
                RunLoop.main.add(timer, forMode: .common)
            }
        } else {
            adjustMinutes(by: mins)
        }
    }

    private func nextNonRepeatingBibleVerse() -> FaithEntry {
        if remainingBibleIndices.isEmpty {
            remainingBibleIndices = Array(0..<StudyScriptureLibrary.bibleVerses.count).shuffled()
        }
        let idx = remainingBibleIndices.removeLast()
        return StudyScriptureLibrary.bibleVerses[idx]
    }

    private func nextNonRepeatingAffirmation() -> FaithEntry {
        if remainingAffirmationIndices.isEmpty {
            remainingAffirmationIndices = Array(0..<StudyScriptureLibrary.faithAffirmations.count).shuffled()
        }
        let idx = remainingAffirmationIndices.removeLast()
        return StudyScriptureLibrary.faithAffirmations[idx]
    }

    func pickFreshBreakBibleVerse() {
        let verse = nextNonRepeatingBibleVerse()
        breakBibleVerseRef = verse.ref
        breakBibleVerseText = verse.text
    }

    /// Sticky continuous cycle: alternates Bible Verse -> Faith Proclamation in Jesus' Name every `bibleRotationMinutes` without vanishing or repeating.
    func startStickyBibleCycle(immediateNext: Bool = true, silentFirstTyping: Bool = false) {
        bibleVerseTask?.cancel()
        guard faithDisplayMode != .off else {
            isShowingBibleVerse = false
            return
        }
        isShowingBibleVerse = true

        bibleVerseTask = Task { @MainActor [weak self] in
            guard let self else { return }
            var shouldAdvanceNow = immediateNext || self.bibleVerseFullText.isEmpty
            var muteThisEntry = silentFirstTyping
            while !Task.isCancelled && self.faithDisplayMode != .off {
                // Pause ALL background typing & rotation whenever not in an active study session
                while !Task.isCancelled && (self.state != .running || self.isBreakMode || self.sessionCoverController.isVisible) {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                }
                if Task.isCancelled || self.faithDisplayMode == .off { return }

                if shouldAdvanceNow {
                    let entry: FaithEntry
                    switch self.faithDisplayMode {
                    case .bibleOnly:
                        entry = self.nextNonRepeatingBibleVerse()
                    case .affirmationsOnly:
                        entry = self.nextNonRepeatingAffirmation()
                    case .both:
                        entry = self.nextIsAffirmation
                            ? self.nextNonRepeatingAffirmation()
                            : self.nextNonRepeatingBibleVerse()
                        self.nextIsAffirmation.toggle()
                    case .off:
                        return
                    }

                    self.bibleVerseReference = entry.ref
                    self.bibleVerseFullText = entry.text
                    self.bibleVerseIsAffirmation = entry.isAffirmation
                    self.bibleVerseTypedCount = 0
                    self.bibleVerseCursorOn = true
                    self.isShowingBibleVerse = true

                    let chars = Array(entry.text)
                    for i in 1...chars.count {
                        if Task.isCancelled || self.faithDisplayMode == .off { return }
                        if self.state != .running || self.isBreakMode || self.sessionCoverController.isVisible {
                            self.bibleVerseTypedCount = chars.count
                            break
                        }
                        let ch = chars[i - 1]
                        self.bibleVerseTypedCount = i
                        self.bibleVerseCursorOn = true
                        if self.soundEnabled && !muteThisEntry && self.state == .running && !self.isBreakMode && self.motivationPhase == .hidden && ch != " " {
                            self.audioEngine.playTypewriterTick(character: ch, gain: 0.78)
                        }
                        try? await Task.sleep(nanoseconds: self.typingDelayNanoseconds(for: ch))
                    }
                    self.bibleVerseCursorOn = false
                    muteThisEntry = false
                }
                self.bibleVerseCursorOn = false
                shouldAdvanceNow = true
                let holdSeconds = max(60, self.bibleRotationMinutes * 60)
                for _ in 0..<holdSeconds {
                    if Task.isCancelled || self.faithDisplayMode == .off { return }
                    while !Task.isCancelled && (self.state != .running || self.isBreakMode || self.sessionCoverController.isVisible) {
                        try? await Task.sleep(nanoseconds: 500_000_000)
                    }
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                }
            }
        }
    }

    func previewTypingSound(burst: Bool = false) {
        guard typingSoundProfile != .off, typingVolume > 0.005 else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            let sample = Array(burst ? "peaceful focus, calm mind." : "fk")
            for ch in sample {
                if ch != " " {
                    self.audioEngine.playTypewriterTick(character: ch, gain: 0.88)
                }
                try? await Task.sleep(nanoseconds: self.typingDelayNanoseconds(for: ch))
            }
        }
    }

    private func typingDelayNanoseconds(for ch: Character) -> UInt64 {
        switch ch {
        case " ":
            return UInt64.random(in: 135_000_000...165_000_000)
        case ",", ";", ":", "—", "–":
            return UInt64.random(in: 210_000_000...255_000_000)
        case ".", "!", "?":
            return UInt64.random(in: 260_000_000...310_000_000)
        default:
            return UInt64.random(in: 94_000_000...118_000_000)
        }
    }

    func triggerBibleVerse() {
        if faithDisplayMode == .off {
            faithDisplayMode = .both
        } else {
            startStickyBibleCycle(immediateNext: true)
        }
    }

    func dismissBibleVerse() {
        bibleVerseTask?.cancel()
        bibleVerseTask = nil
        isShowingBibleVerse = false
    }

    func triggerRandomNotchScene() {
        let scenes = notchSceneTheme.scenes
        guard !scenes.isEmpty else { return }
        var idx = Int.random(in: 0..<scenes.count)
        if idx == lastFullScreenSceneIndex && scenes.count > 1 {
            idx = (idx + 1) % scenes.count
        }
        lastFullScreenSceneIndex = idx
        playNotchScene(scenes[idx])
    }

    func previewNextNotchScene() {
        let scenes = notchSceneTheme.scenes
        guard !scenes.isEmpty else { return }
        let scene = scenes[previewSceneCursor % scenes.count]
        previewSceneCursor = (previewSceneCursor + 1) % scenes.count
        playNotchScene(scene)
    }

    private func playNotchScene(_ scene: NotchRetroScene) {
        notchSceneTask?.cancel()
        motivationTask?.cancel()
        motivationPhase = .hidden
        notchSceneStartedAt = Date().timeIntervalSinceReferenceDate
        activeNotchScene = scene
        let waitNs = UInt64(notchSceneDuration * 1_000_000_000)
        notchSceneTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: waitNs)
            if Task.isCancelled { return }
            self?.activeNotchScene = nil
        }
    }

    func triggerTestConfetti() {
        confettiController.trigger()
    }

    func previewSessionCover() {
        lastCompletedMinutes = max(1, lastFocusDurationMinutes)
        lastCompletedSpecies = TreeSpecies.forMinutes(lastCompletedMinutes)
        pickFreshBreakBibleVerse()
        focusBlocker.hideBlockOverlay(animated: false)
        coach.hideEntertainmentShield(animated: false)
        sessionCoverController.show(viewModel: self)
        confettiController.trigger()
    }

    func finishEarly() {
        guard canFinishEarly else { return }
        coach.endFocusSession()
        stopTimer()
        clearTransientNotchOverlays()
        pickFreshBreakBibleVerse()
        let actualSecs = max(60, elapsedSeconds)
        let actualMins = max(1, actualSecs / 60)
        let start = sessionStartedAt ?? Date().addingTimeInterval(-Double(actualSecs))
        let task = studyStore.activeTask

        studyStore.recordSession(
            startedAt: start,
            endedAt: Date(),
            plannedMinutes: actualMins,
            actualSeconds: actualSecs,
            tag: resolvedSessionTag(for: task),
            completed: true,
            taskID: task?.id,
            taskTitle: task?.title
        )

        lastCompletedMinutes = actualMins
        lastCompletedSpecies = TreeSpecies.forMinutes(actualMins)
        completedFocusSessionsInCycle += 1
        sessionStartedAt = nil
        elapsedSeconds = 0
        state = .finished
        animations.scatterFireflies()
        syncAmbientAudio()
        confettiController.trigger()
        if soundEnabled {
            audioEngine.playCompleteChime()
        }
        if autoStartBreak {
            let earnedMins = nextBreakMinutes
            let earnedMode = SmartBreakMode.recommendedMode(forBreakMinutes: earnedMins, isLongCycleBreak: isLongBreak)
            startBreakInternal(minutes: earnedMins, mode: earnedMode)
        }
    }

    func startNextFocusSessionFromCover() {
        cancelFlowGrace()
        sessionCoverController.dismiss(animated: true)
        dismissDeepRestSanctuary()
        stopDeepRestGuideLoop()
        stopTimer()
        isBreakMode = false
        totalSeconds = max(1, lastFocusDurationMinutes) * 60
        remainingSeconds = totalSeconds
        elapsedSeconds = 0
        sessionStartedAt = nil
        state = .idle
        start()
    }

    func startBreakFromCover() {
        let earnedMins = nextBreakMinutes
        let earnedMode = SmartBreakMode.recommendedMode(forBreakMinutes: earnedMins, isLongCycleBreak: isLongBreak)
        startBreakInternal(minutes: earnedMins, mode: earnedMode)
    }

    func stopAndDismissCover() {
        cancelFlowGrace()
        sessionCoverController.dismiss(animated: true)
        dismissDeepRestSanctuary()
        stopDeepRestGuideLoop()
        stopTimer()
        isBreakMode = false
        totalSeconds = max(1, lastFocusDurationMinutes) * 60
        remainingSeconds = totalSeconds
        elapsedSeconds = 0
        sessionStartedAt = nil
        state = .idle
        syncAmbientAudio()
    }

    private func startBreakInternal(minutes: Int, mode: SmartBreakMode? = nil) {
        cancelFlowGrace()
        coach.hideEntertainmentShield(animated: true)
        stopTimer()
        clearTransientNotchOverlays()
        pickFreshBreakBibleVerse()
        let now = Date()
        isBreakMode = true
        activeBreakMode = mode ?? SmartBreakMode.recommendedMode(forBreakMinutes: minutes, isLongCycleBreak: isLongBreak)
        isRestingAwayFromScreen = false
        breakTrueRestSeconds = 0
        breakActiveScreenStreakSeconds = 0
        breakTotalElapsedSeconds = 0
        resetBreakStudioState()
        totalSeconds = max(1, minutes) * 60
        remainingSeconds = totalSeconds
        elapsedSeconds = 0
        elapsedBeforeRun = 0
        sessionStartedAt = now
        runStartedAt = now
        targetEndDate = now.addingTimeInterval(TimeInterval(totalSeconds))
        state = .running
        syncAmbientAudio()
        syncDeepRestGuideLoop()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func completeTimer() {
        if !isBreakMode {
            coach.endFocusSession()
        }
        stopTimer()
        clearTransientNotchOverlays()
        pickFreshBreakBibleVerse()
        if !isBreakMode {
            let start = sessionStartedAt ?? Date().addingTimeInterval(-Double(totalSeconds))
            let task = studyStore.activeTask
            let actualSecs = max(elapsedSeconds, totalSeconds)
            let actualMins = max(1, actualSecs / 60)
            studyStore.recordSession(
                startedAt: start,
                endedAt: Date(),
                plannedMinutes: max(1, totalSeconds / 60),
                actualSeconds: actualSecs,
                tag: resolvedSessionTag(for: task),
                completed: true,
                taskID: task?.id,
                taskTitle: task?.title
            )
            lastCompletedMinutes = actualMins
            lastCompletedSpecies = TreeSpecies.forMinutes(actualMins)
            completedFocusSessionsInCycle += 1
            sessionStartedAt = nil
            elapsedSeconds = 0
            state = .finished
            animations.scatterFireflies()
            isPreviewingMusic = false
            syncAmbientAudio()
            confettiController.trigger()
            if soundEnabled {
                audioEngine.playCompleteChime()
            }
            let earnedMins = nextBreakMinutes
            let earnedMode = SmartBreakMode.recommendedMode(forBreakMinutes: earnedMins, isLongCycleBreak: isLongBreak)
            beginFlowGraceTransition(earnedMinutes: earnedMins, mode: earnedMode)
        } else {
            // Break finished!
            sessionStartedAt = nil
            elapsedSeconds = 0
            state = .finished
            isPreviewingMusic = false
            dismissDeepRestSanctuary()
            stopDeepRestGuideLoop()
            syncAmbientAudio()
            if soundEnabled {
                audioEngine.playStartCue()
            }
            if autoStartNextSession {
                startNextFocusSessionFromCover()
            }
        }
    }

    private func recordAbandonedIfNeeded() {
        guard !isBreakMode,
              (state == .running || state == .paused),
              let start = sessionStartedAt,
              elapsedSeconds >= 15 else {
            return
        }
        let task = studyStore.activeTask
        studyStore.recordSession(
            startedAt: start,
            endedAt: Date(),
            plannedMinutes: max(1, totalSeconds / 60),
            actualSeconds: elapsedSeconds,
            tag: resolvedSessionTag(for: task),
            completed: false,
            taskID: task?.id,
            taskTitle: task?.title
        )
    }

    private func syncAmbientAudio() {
        audioEngine.musicVolume = Float(musicVolume)
        // Pause retro study music during breaks and resume where it left off when study resumes
        let shouldPlayStudyMusic = (state == .running && !isBreakMode) || isPreviewingMusic
        audioEngine.updateAmbient(
            isRunning: shouldPlayStudyMusic,
            mode: ambientMode,
            soundEnabled: soundEnabled
        )
        updateVinylInertiaLoop()
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
