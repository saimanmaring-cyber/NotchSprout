import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Pixel Tree Sprite

struct PixelTreeView: View {
    let species: TreeSpecies
    let status: SessionStatus
    var size: CGFloat = 32

    private var grid: [[Int]] {
        if status == .withered {
            return [
                [0, 0, 0, 6, 0, 0, 6, 0],
                [0, 0, 6, 0, 0, 6, 0, 0],
                [0, 0, 0, 6, 6, 0, 0, 0],
                [0, 0, 0, 6, 6, 0, 0, 0],
                [0, 0, 6, 6, 6, 6, 0, 0],
                [0, 0, 0, 6, 6, 0, 0, 0],
                [0, 0, 0, 6, 6, 0, 0, 0],
                [0, 0, 6, 6, 6, 6, 0, 0]
            ]
        }

        switch species {
        case .sprout:
            return [
                [0, 0, 0, 0, 0, 0, 0, 0],
                [0, 0, 2, 2, 0, 0, 0, 0],
                [0, 2, 1, 1, 0, 1, 2, 0],
                [0, 0, 0, 1, 1, 1, 0, 0],
                [0, 0, 0, 3, 1, 0, 0, 0],
                [0, 0, 0, 3, 0, 0, 0, 0],
                [0, 0, 0, 4, 0, 0, 0, 0],
                [0, 0, 4, 4, 4, 0, 0, 0]
            ]
        case .pine:
            return [
                [0, 0, 0, 2, 2, 0, 0, 0],
                [0, 0, 2, 1, 1, 3, 0, 0],
                [0, 0, 1, 1, 1, 3, 0, 0],
                [0, 2, 1, 1, 1, 1, 3, 0],
                [0, 1, 1, 1, 1, 1, 3, 0],
                [2, 1, 1, 3, 3, 1, 1, 3],
                [0, 0, 0, 4, 4, 0, 0, 0],
                [0, 0, 0, 4, 4, 0, 0, 0]
            ]
        case .oak:
            return [
                [0, 0, 2, 2, 1, 1, 0, 0],
                [0, 2, 2, 1, 1, 1, 3, 0],
                [2, 1, 1, 1, 1, 3, 3, 3],
                [1, 1, 1, 3, 1, 1, 3, 3],
                [0, 1, 3, 3, 3, 3, 3, 0],
                [0, 0, 0, 4, 4, 0, 0, 0],
                [0, 0, 0, 4, 4, 0, 0, 0],
                [0, 0, 4, 4, 4, 4, 0, 0]
            ]
        case .golden:
            return [
                [0, 5, 5, 2, 2, 5, 5, 0],
                [5, 2, 2, 1, 1, 2, 2, 5],
                [2, 1, 1, 5, 5, 1, 1, 3],
                [1, 1, 5, 1, 1, 5, 3, 3],
                [0, 1, 3, 3, 3, 3, 3, 0],
                [0, 0, 0, 4, 4, 0, 0, 0],
                [0, 0, 0, 4, 4, 0, 0, 0],
                [0, 0, 4, 4, 4, 4, 0, 0]
            ]
        }
    }

    var body: some View {
        Canvas { context, canvasSize in
            let rows = grid.count
            let cols = grid[0].count
            let cw = canvasSize.width / CGFloat(cols)
            let ch = canvasSize.height / CGFloat(rows)
            for r in 0..<rows {
                for c in 0..<cols {
                    let v = grid[r][c]
                    guard v != 0 else { continue }
                    let rect = CGRect(x: CGFloat(c) * cw, y: CGFloat(r) * ch, width: ceil(cw), height: ceil(ch))
                    context.fill(Path(rect), with: .color(color(for: v)))
                }
            }
        }
        .frame(width: size, height: size)
    }

    private func color(for val: Int) -> Color {
        switch val {
        case 1: return Color(red: 0.34, green: 0.72, blue: 0.18)
        case 2: return Color(red: 0.56, green: 0.86, blue: 0.28)
        case 3: return Color(red: 0.17, green: 0.48, blue: 0.14)
        case 4: return Color(red: 0.45, green: 0.27, blue: 0.12)
        case 5: return Color(red: 0.96, green: 0.78, blue: 0.22)
        case 6: return Color(red: 0.52, green: 0.48, blue: 0.44)
        default: return .clear
        }
    }
}

// MARK: - Dashboard Theme Tokens

private enum DashboardPalette {
    // NotchSprout Signature Obsidian Dark Brand Theme (Matches Notch & PURE)
    static let sidebarBg = Color(red: 0.055, green: 0.058, blue: 0.066)
    static let mainBg = Color(red: 0.072, green: 0.076, blue: 0.086)
    static let cardBg = Color.white.opacity(0.045)
    static let border = Color.white.opacity(0.095)
    static let softBorder = Color.white.opacity(0.065)
    static let pixelShadow = Color.clear
    static let subtleFill = Color.white.opacity(0.075)

    static let textPrimary = Color.white.opacity(0.94)
    static let textSecondary = Color.white.opacity(0.58)
    static let textMuted = Color.white.opacity(0.40)

    static let forestGreen = Color(red: 0.55, green: 0.91, blue: 0.30)
    static let leafGreen = Color(red: 0.44, green: 0.90, blue: 0.62)
    static let tagBarGreen = Color(red: 0.55, green: 0.91, blue: 0.30)
    static let activePillBg = Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.16)
    static let softGreenBg = Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.14)

    static let amberBg = Color(red: 1.0, green: 0.78, blue: 0.30).opacity(0.14)
    static let amberIcon = Color(red: 1.0, green: 0.80, blue: 0.32)

    static let blueBg = Color(red: 0.42, green: 0.78, blue: 1.0).opacity(0.14)
    static let blueIcon = Color(red: 0.46, green: 0.82, blue: 1.0)

    static let purpleBg = Color(red: 0.72, green: 0.54, blue: 1.0).opacity(0.14)
    static let purpleIcon = Color(red: 0.76, green: 0.60, blue: 1.0)
}

private enum SidebarDestination: String, Identifiable {
    case dashboard = "Dashboard"
    case sessions = "Sessions"
    case forest = "History"
    case tasks = "Tasks"
    case analytics = "Analytics"
    case liveCompanion = "Live Companion"
    case blockDistractions = "Focus Shield"
    case settings = "Settings"
    case help = "Help"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2"
        case .sessions: return "clock"
        case .forest: return "calendar.badge.clock"
        case .tasks: return "checkmark.square"
        case .analytics: return "chart.bar.xaxis"
        case .liveCompanion: return "person.2"
        case .blockDistractions: return "shield.checkered"
        case .settings: return "gearshape"
        case .help: return "questionmark.circle"
        }
    }
}

// MARK: - Main Study Dashboard Window View

struct StudyForestView: View {
    var viewModel: TimerViewModel

    private var selectedNav: SidebarDestination {
        get { SidebarDestination(rawValue: viewModel.selectedDashboardNav) ?? .dashboard }
        nonmutating set { viewModel.selectedDashboardNav = newValue.rawValue }
    }

    private var selectedDate: Date {
        get { viewModel.selectedDashboardDate }
        nonmutating set { viewModel.selectedDashboardDate = newValue }
    }

    private var store: StudyStore { viewModel.studyStore }
    private var filteredRangeSessions: [StudySession] { store.filteredSessions(for: viewModel.selectedRange) }

    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                sidebarView
                Rectangle()
                    .fill(DashboardPalette.border)
                    .frame(width: 1)
                    .ignoresSafeArea()

                mainContentArea
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(DashboardPalette.mainBg)
            }

            if viewModel.isShowingSessionEditor {
                sessionEditorOverlay
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DashboardPalette.mainBg)
        .fontDesign(.monospaced)
        .preferredColorScheme(.dark)
        .onChange(of: viewModel.activeWindowTab) { _, newVal in
            if newVal == 1 {
                selectedNav = .tasks
            }
        }
    }

    // MARK: - Left Sidebar

    private var sidebarView: some View {
        VStack(alignment: .leading, spacing: 0) {
            // NotchSprout Dark Brand Header with Pixel Tree Logo
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(DashboardPalette.forestGreen.opacity(0.12))
                        .frame(width: 30, height: 30)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(DashboardPalette.forestGreen.opacity(0.28), lineWidth: 1)
                        )
                    PixelTreeView(species: .oak, status: .completed, size: 22)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("NotchSprout")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(DashboardPalette.textPrimary)
                        .lineLimit(1)
                    Text("Focus OS")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(DashboardPalette.textSecondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 14)
            .padding(.bottom, 16)

            // Primary Navigation (Strict, structured, zero truncation)
            VStack(spacing: 3) {
                sidebarItem(.dashboard)
                sidebarItem(.sessions)
                sidebarItem(.forest)
                sidebarItem(.tasks, badgeCount: store.pendingTasks.count)
                sidebarItem(.analytics)
                sidebarItem(.blockDistractions)
            }
            .padding(.horizontal, 8)

            Divider()
                .overlay(DashboardPalette.border)
                .padding(.horizontal, 12)
                .padding(.vertical, 14)

            Spacer()

            // Bottom Utility Navigation
            VStack(spacing: 3) {
                sidebarItem(.settings)
                sidebarItem(.help)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 14)
        }
        .frame(width: 170)
        .frame(maxHeight: .infinity)
        .background(DashboardPalette.sidebarBg)
    }

    private func sidebarItem(_ destination: SidebarDestination, badgeCount: Int? = nil) -> some View {
        let isSelected = selectedNav == destination
        return Button {
            selectedNav = destination
            viewModel.activeWindowTab = (destination == .tasks) ? 1 : 0
        } label: {
            HStack(spacing: 9) {
                Image(systemName: destination.icon)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? DashboardPalette.forestGreen : DashboardPalette.textSecondary)
                    .frame(width: 16, alignment: .center)

                Text(destination.rawValue)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium, design: .rounded))
                    .foregroundStyle(isSelected ? DashboardPalette.textPrimary : DashboardPalette.textSecondary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let count = badgeCount, count > 0 {
                    Text("\(count)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(isSelected ? .black : DashboardPalette.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(
                            isSelected ? DashboardPalette.forestGreen : Color.white.opacity(0.08),
                            in: Capsule()
                        )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7.5)
            .background(
                isSelected ? DashboardPalette.activePillBg : Color.clear,
                in: RoundedRectangle(cornerRadius: 8)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Main Content Router

    @ViewBuilder
    private var mainContentArea: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                switch selectedNav {
                case .dashboard:
                    dashboardContent
                case .sessions:
                    studySessionsPage
                case .forest:
                    forestHistoryPage
                case .tasks:
                    tasksPage
                case .analytics:
                    analyticsPage
                case .liveCompanion:
                    liveCompanionPage
                case .blockDistractions:
                    blockDistractionsPage
                case .settings:
                    settingsPage
                case .help:
                    helpPage
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 24)
            .padding(.bottom, 28)
        }
    }

    // MARK: - 1. Study Dashboard Page (Matches Reference Mockup)

    private var dashboardContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            dashboardHeader
            liveDualTrackingStrip
            yourForestHeroCard
            kpiRow
            HStack(alignment: .top, spacing: 12) {
                last7DaysChartCard
                    .frame(maxWidth: .infinity)
                byTagCard
                    .frame(width: 265)
            }
            recentSessionsCard
                .frame(maxWidth: .infinity)
        }
    }

    private var liveDualTrackingStrip: some View {
        let blocker = viewModel.focusBlocker

        return HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: blocker.isEnabled ? "shield.checkered" : "shield.slash")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(blocker.isEnabled ? DashboardPalette.forestGreen : DashboardPalette.textMuted)
                Text("Screen Focus Shield: \(blocker.isEnabled ? (blocker.lastCheckAllowed ? "Study Mode" : "Blocked") : "Off")")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Text("(\(blocker.blockedCountToday) blocked today)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }

            Spacer()

            Button {
                selectedNav = .blockDistractions
            } label: {
                Text("Manage Blocker →")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(DashboardPalette.forestGreen)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(DashboardPalette.border, lineWidth: 1))
    }

    private var dashboardHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Study Dashboard")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Text("Deep focus, purity tracking, and structured daily progress.")
                    .font(.system(size: 11.5, design: .rounded))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }

            Spacer()

            // Date Navigator Pill (< | Today · Tue, 8 Dec 2026 | >)
            HStack(spacing: 8) {
                Button {
                    if let prev = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) {
                        selectedDate = prev
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DashboardPalette.textPrimary.opacity(0.75))
                        .frame(width: 34, height: 34)
                        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 9))
                        .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Previous day")

                Button {
                    selectedDate = Date()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(DashboardPalette.textPrimary.opacity(0.8))
                        Text(formattedHeaderDate(selectedDate))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(DashboardPalette.textPrimary)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 34)
                    .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Jump to Today")

                let isToday = Calendar.current.isDateInToday(selectedDate)
                Button {
                    if !isToday, let next = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) {
                        selectedDate = next
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isToday ? DashboardPalette.textMuted.opacity(0.45) : DashboardPalette.textPrimary.opacity(0.75))
                        .frame(width: 34, height: 34)
                        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 9))
                        .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(isToday)
                .help("Next day")
            }
        }
    }

    private var dashboardFocusTimerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 18) {
                FocusCompanionView(
                    companion: viewModel.selectedCharacter,
                    state: viewModel.state,
                    progress: viewModel.progress,
                    size: 52
                )

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        RetroGamingTimerText(
                            text: viewModel.formattedTime,
                            color: DashboardPalette.forestGreen,
                            pixelSize: 4.4
                        )
                        if let activeTask = store.activeTask {
                            Text("· \(activeTask.title)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(DashboardPalette.textSecondary)
                                .lineLimit(1)
                        }
                    }

                    HStack(spacing: 6) {
                        ForEach([15, 25, 45, 60], id: \.self) { mins in
                            let selected = !viewModel.isBreakMode && viewModel.totalSeconds == mins * 60
                            Button("\(mins)m") {
                                viewModel.setDuration(minutes: mins)
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(selected ? .white : DashboardPalette.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                selected ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                                in: Capsule()
                            )
                        }
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        viewModel.togglePlayPause()
                    } label: {
                        Label(
                            viewModel.state == .running ? "Pause" : "Start Focus",
                            systemImage: viewModel.state == .running ? "pause.fill" : "play.fill"
                        )
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)

                    Button {
                        viewModel.reset()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                            .padding(9)
                            .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .help("Reset Timer")

                    if viewModel.canFinishEarly {
                        Button {
                            viewModel.finishEarly()
                        } label: {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(DashboardPalette.forestGreen)
                                .padding(7)
                                .background(DashboardPalette.softGreenBg, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                        .help("Finish Early & Log Session")
                    }
                }
            }

            Divider().background(DashboardPalette.border)

            // Inline Retro Study Music bar
            HStack(spacing: 8) {
                Image(systemName: viewModel.soundEnabled ? "music.note" : "speaker.slash.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DashboardPalette.forestGreen)
                Text("Retro Music:")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(DashboardPalette.textSecondary)

                ForEach(AmbientSoundMode.allCases) { mode in
                    let selected = viewModel.ambientMode == mode
                    Button {
                        viewModel.ambientMode = mode
                    } label: {
                        Text(mode.rawValue)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(selected ? .white : DashboardPalette.textPrimary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                selected ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                Button {
                    viewModel.isPreviewingMusic.toggle()
                } label: {
                    Label(
                        viewModel.isPreviewingMusic ? "Stop" : "Preview",
                        systemImage: viewModel.isPreviewingMusic ? "stop.fill" : "play.fill"
                    )
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(viewModel.isPreviewingMusic ? .white : DashboardPalette.forestGreen)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        viewModel.isPreviewingMusic ? DashboardPalette.forestGreen : DashboardPalette.softGreenBg,
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(DashboardPalette.border, lineWidth: 1))
    }

    private var yourForestHeroCard: some View {
        let dayCompleted = store.completedSessions(on: selectedDate)
        let sessionCount = dayCompleted.count
        let progressInfo = nextTreeProgressInfo
        let pct = Int((progressInfo.fraction * 100.0).rounded())

        return HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("DAILY FOCUS GOAL")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    Text("· \(sessionCount) \(sessionCount == 1 ? "session" : "sessions") completed")
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(DashboardPalette.forestGreen)
                }

                HStack(alignment: .firstTextBaseline) {
                    Text(progressInfo.rightLabel)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    Spacer()
                    Text("\(pct)% of target")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(DashboardPalette.forestGreen)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.09))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [DashboardPalette.forestGreen, DashboardPalette.leafGreen],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(8, geo.size.width * progressInfo.fraction))
                    }
                }
                .frame(height: 7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Compact Focus Score & PURE Streak Summary (zero trees, structured metrics!)
            let hasWeekScore = viewModel.coach.weeklyTotalTrackedSeconds > 0
            let hasTodayScore = viewModel.coach.todayTotalTrackedSeconds > 0
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("FOCUS SCORE")
                        .font(.system(size: 8.5, weight: .bold, design: .rounded))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    Text(hasWeekScore ? "\(viewModel.coach.weeklyPurityPercent)%" : "—")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(hasWeekScore ? DashboardPalette.leafGreen : DashboardPalette.textSecondary)
                    Text(hasTodayScore ? "Today: \(viewModel.coach.todayPurityPercent)%" : "Today: —")
                        .font(.system(size: 9.5, design: .rounded))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 0.8))

                VStack(alignment: .leading, spacing: 2) {
                    Text("PURE STREAK")
                        .font(.system(size: 8.5, weight: .bold, design: .rounded))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    Text(viewModel.portal.pure.isPrivacyMasked ? "••:••" : PureRecoveryStore.formatNotchMiniStreak(viewModel.portal.pure.secondsSinceLastRelapse))
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundStyle(DashboardPalette.leafGreen)
                    Text("Live active")
                        .font(.system(size: 9.5, design: .rounded))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 0.8))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 11))
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(DashboardPalette.border, lineWidth: 1))
    }

    private func forestHeroTreesView(sessions: [StudySession]) -> some View {
        let displaySpecies: [TreeSpecies] = {
            if sessions.isEmpty {
                return [.sprout, .pine, .oak]
            }
            let recent = Array(sessions.prefix(3).reversed().map(\.species))
            if recent.count == 1 {
                return [recent[0]]
            }
            return recent
        }()
        let isEmptyPreview = sessions.isEmpty

        return VStack(spacing: 0) {
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 22) {
                ForEach(Array(displaySpecies.enumerated()), id: \.offset) { idx, species in
                    let treeSize: CGFloat = {
                        if displaySpecies.count == 1 { return 86 }
                        if displaySpecies.count == 2 { return idx == 0 ? 64 : 92 }
                        switch idx {
                        case 0: return 48
                        case 1: return 74
                        default: return 102
                        }
                    }()
                    PixelTreeView(species: species, status: .completed, size: treeSize)
                        .opacity(isEmptyPreview ? 0.35 : 1.0)
                }
            }
            .padding(.bottom, -4)

            // Soft green ground strip
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.57, green: 0.80, blue: 0.32).opacity(0.65),
                            Color(red: 0.45, green: 0.72, blue: 0.24).opacity(0.90),
                            Color(red: 0.57, green: 0.80, blue: 0.32).opacity(0.65)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 245, height: 5)
        }
    }

    private var nextTreeProgressInfo: (leftLabel: String, rightLabel: String, fraction: Double) {
        if !viewModel.isBreakMode && (viewModel.state == .running || viewModel.state == .paused) {
            let totalMins = max(1, viewModel.totalSeconds / 60)
            let elapsedMins = max(0, (viewModel.totalSeconds - viewModel.remainingSeconds) / 60)
            let targetSpecies = TreeSpecies.forMinutes(totalMins).label
            let remMins = max(1, totalMins - elapsedMins)
            return (
                "Growing: \(targetSpecies) (\(remMins)m left)",
                "\(elapsedMins)m / \(totalMins)m",
                max(0.05, min(1.0, viewModel.progress))
            )
        }

        let dayMins = store.focusSeconds(on: selectedDate) / 60
        let goal = max(15, viewModel.dailyGoalMinutes)
        let remaining = max(0, goal - dayMins)
        let fraction = min(1.0, Double(dayMins) / Double(goal))
        let leftText = remaining == 0
            ? "Daily Study Goal Reached!"
            : "Daily Study Goal (\(remaining)m to go)"
        return (
            leftText,
            "\(dayMins)m / \(goal)m",
            max(0.03, fraction)
        )
    }

    // MARK: - KPI Cards Row

    private var kpiRow: some View {
        let daySeconds = store.focusSeconds(on: selectedDate)
        let deltaMins = store.focusDeltaMinutesVsPreviousDay(for: selectedDate)
        let isToday = Calendar.current.isDateInToday(selectedDate)

        let deltaText: String = {
            let ref = isToday ? "yesterday" : "prev day"
            if deltaMins > 0 { return "↑ +\(deltaMins)m vs \(ref)" }
            if deltaMins < 0 { return "↓ \(deltaMins)m vs \(ref)" }
            return "Same as \(ref)"
        }()
        let deltaColor: Color = deltaMins > 0 ? DashboardPalette.forestGreen : DashboardPalette.textSecondary

        return HStack(spacing: 10) {
            kpiCard(
                icon: "timer",
                iconColor: DashboardPalette.forestGreen,
                iconBg: DashboardPalette.softGreenBg,
                title: isToday ? "Today Focus" : "Day Focus",
                value: StudyStore.formatDuration(seconds: daySeconds),
                footer: deltaText,
                footerColor: deltaColor
            )
            kpiCard(
                icon: "flame",
                iconColor: DashboardPalette.amberIcon,
                iconBg: DashboardPalette.amberBg,
                title: "Study Streak",
                value: "\(store.currentStreakDays) \(store.currentStreakDays == 1 ? "day" : "days")",
                footer: store.currentStreakDays > 0 ? "Active streak" : "Start today",
                footerColor: DashboardPalette.textSecondary
            )
            kpiCard(
                icon: "square.3.layers.3d",
                iconColor: DashboardPalette.blueIcon,
                iconBg: DashboardPalette.blueBg,
                title: "All-Time Focus",
                value: StudyStore.formatDuration(seconds: store.totalFocusSeconds),
                footer: "\(store.totalCompletedTrees) completed",
                footerColor: DashboardPalette.textSecondary
            )
            kpiCard(
                icon: "target",
                iconColor: DashboardPalette.purpleIcon,
                iconBg: DashboardPalette.purpleBg,
                title: "Completion",
                value: "\(store.completionRatePercent)%",
                footer: "\(store.sessions.count) sessions",
                footerColor: DashboardPalette.textSecondary
            )
        }
    }

    private func kpiCard(
        icon: String,
        iconColor: Color,
        iconBg: Color,
        title: String,
        value: String,
        footer: String,
        footerColor: Color
    ) -> some View {
        HStack(alignment: .center, spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(iconBg)
                    .frame(width: 30, height: 30)
                Image(systemName: icon)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(iconColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(DashboardPalette.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(value)
                    .font(.system(size: 17.5, weight: .bold, design: .rounded))
                    .foregroundStyle(DashboardPalette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(footer)
                    .font(.system(size: 9.8, weight: .medium, design: .rounded))
                    .foregroundStyle(footerColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(DashboardPalette.border, lineWidth: 0.9)
        )
    }

    // MARK: - Last 7 Days Bar Chart Card

    private var last7DaysChartCard: some View {
        let buckets = store.last7Days(endingOn: selectedDate)
        let peakMins = buckets.map(\.minutes).max() ?? 0
        let yMax = max(240, ((peakMins + 59) / 60) * 60)
        let yStep = yMax / 4
        let yTicks = [yMax, yStep * 3, yStep * 2, yStep, 0]

        return VStack(alignment: .leading, spacing: 16) {
            Text("Last 7 Days (Study Minutes)")
                .font(.system(size: 15.5, weight: .bold))
                .foregroundStyle(DashboardPalette.textPrimary)

            HStack(alignment: .bottom, spacing: 12) {
                // Y-axis labels
                VStack(alignment: .trailing, spacing: 0) {
                    ForEach(yTicks, id: \.self) { tick in
                        Text("\(tick)m")
                            .font(.system(size: 11, weight: .regular))
                            .foregroundStyle(DashboardPalette.textSecondary)
                        if tick != 0 {
                            Spacer()
                        }
                    }
                }
                .frame(width: 36, height: 132)
                .padding(.bottom, 22)

                // Gridlines + Bars
                ZStack(alignment: .bottom) {
                    // Horizontal grid lines
                    VStack(spacing: 0) {
                        ForEach(0..<5, id: \.self) { idx in
                            Rectangle()
                                .fill(Color.white.opacity(0.06))
                                .frame(height: 1)
                            if idx < 4 { Spacer() }
                        }
                    }
                    .frame(height: 132)
                    .padding(.bottom, 22)

                    HStack(alignment: .bottom, spacing: 10) {
                        ForEach(buckets) { bucket in
                            let isPeak = bucket.minutes > 0 && bucket.minutes == peakMins
                            let barHeight: CGFloat = bucket.minutes > 0
                                ? max(16, CGFloat(bucket.minutes) / CGFloat(yMax) * 116)
                                : 10

                            VStack(spacing: 5) {
                                Text(bucket.minutes > 0 ? "\(bucket.minutes)m" : "")
                                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(DashboardPalette.textPrimary)
                                    .frame(height: 14)

                                UnevenRoundedRectangle(
                                    topLeadingRadius: 6,
                                    bottomLeadingRadius: 3,
                                    bottomTrailingRadius: 3,
                                    topTrailingRadius: 6
                                )
                                .fill(
                                    bucket.minutes == 0
                                        ? Color.white.opacity(0.08)
                                        : (isPeak ? DashboardPalette.forestGreen : DashboardPalette.leafGreen)
                                )
                                .frame(height: barHeight)
                                .help("\(bucket.label): \(bucket.minutes)m")

                                Text(bucket.label)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(DashboardPalette.textSecondary)
                                    .frame(height: 17)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(height: 222)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(DashboardPalette.border, lineWidth: 1.5)
        )
    }

    // MARK: - By Tag Card

    private var byTagCard: some View {
        let dayTags = store.tagBreakdown(on: selectedDate)
        let items = dayTags.isEmpty ? store.tagBreakdown(for: .week) : dayTags
        let maxMins = max(1, items.first?.minutes ?? 1)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("By Tag")
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Spacer()
                Button {
                    selectedNav = .analytics
                } label: {
                    HStack(spacing: 4) {
                        Text("View All")
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(DashboardPalette.forestGreen)
                }
                .buttonStyle(.plain)
            }

            if items.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "tag")
                        .font(.system(size: 20))
                        .foregroundStyle(DashboardPalette.textMuted)
                    Text("No tagged sessions yet")
                        .font(.system(size: 12.5))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 14) {
                    ForEach(items.prefix(3), id: \.tag) { item in
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 9)
                                    .fill(DashboardPalette.softGreenBg)
                                    .frame(width: 34, height: 34)
                                Image(systemName: "book")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(DashboardPalette.forestGreen)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(item.tag)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundStyle(DashboardPalette.textPrimary)
                                        .lineLimit(1)
                                    Spacer()
                                    Text("\(item.minutes)m")
                                        .font(.system(size: 12.5, weight: .medium))
                                        .foregroundStyle(DashboardPalette.textSecondary)
                                }

                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule()
                                            .fill(Color.white.opacity(0.09))
                                        Capsule()
                                            .fill(DashboardPalette.tagBarGreen)
                                            .frame(width: max(8, geo.size.width * CGFloat(item.minutes) / CGFloat(maxMins)))
                                    }
                                }
                                .frame(height: 7)
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(20)
        .frame(height: 222)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(DashboardPalette.border, lineWidth: 1.5)
        )
    }

    // MARK: - Live Focus Companion Card

    private var liveCompanionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Live Focus Companion")
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Text("Choose companion to keep you focused.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }

            HStack(spacing: 10) {
                ForEach(FocusCompanion.allCases) { comp in
                    let isSelected = viewModel.selectedCharacter == comp
                    Button {
                        viewModel.selectedCharacter = comp
                    } label: {
                        VStack(spacing: 8) {
                            FocusCompanionView(
                                companion: comp,
                                state: .running,
                                progress: viewModel.state == .idle ? 0.62 : viewModel.progress,
                                size: 38
                            )
                            Text(comp.rawValue)
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                .foregroundStyle(DashboardPalette.textPrimary)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 94)
                        .background(
                            isSelected ? DashboardPalette.softGreenBg : DashboardPalette.mainBg,
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    isSelected ? DashboardPalette.forestGreen : DashboardPalette.border,
                                    lineWidth: isSelected ? 1.5 : 1
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(20)
        .frame(minHeight: 196, alignment: .top)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(DashboardPalette.border, lineWidth: 1.5)
        )
    }

    // MARK: - Recent Sessions Card

    private var recentSessionsCard: some View {
        let dayList = store.sessions(on: selectedDate)
        let displayList = Array((dayList.isEmpty ? store.sessions : dayList).prefix(3))

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Sessions")
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Spacer()
                Button {
                    selectedNav = .sessions
                } label: {
                    HStack(spacing: 4) {
                        Text("View All")
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(DashboardPalette.forestGreen)
                }
                .buttonStyle(.plain)
            }

            if displayList.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "clock.badge.checkmark")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(DashboardPalette.forestGreen)
                    Text("No sessions logged yet. Start a focus timer or add a manual session.")
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 110, alignment: .leading)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(displayList.enumerated()), id: \.element.id) { idx, session in
                        recentSessionRow(session)
                        if idx < displayList.count - 1 {
                            Divider()
                                .background(DashboardPalette.border)
                                .padding(.vertical, 8)
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(minHeight: 196, alignment: .top)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(DashboardPalette.border, lineWidth: 1.5)
        )
    }

    private func recentSessionRow(_ session: StudySession) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill((session.status == .completed ? DashboardPalette.forestGreen : DashboardPalette.amberIcon).opacity(0.14))
                    .frame(width: 26, height: 26)
                Image(systemName: session.status == .completed ? "checkmark.circle.fill" : "clock.badge.exclamationmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(session.status == .completed ? DashboardPalette.forestGreen : DashboardPalette.amberIcon)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(session.taskTitle ?? (session.tag.isEmpty ? "Study Session" : session.tag))
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(DashboardPalette.textPrimary)
                        .lineLimit(1)

                    if !session.tag.isEmpty {
                        Text(session.tag)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(DashboardPalette.textSecondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(DashboardPalette.subtleFill, in: Capsule())
                    }

                    Text(session.status == .completed ? "Completed" : "Interrupted")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(
                            session.status == .completed
                                ? DashboardPalette.forestGreen
                                : DashboardPalette.amberIcon
                        )
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(
                            session.status == .completed
                                ? DashboardPalette.softGreenBg
                                : DashboardPalette.amberBg,
                            in: Capsule()
                        )
                }

                Text(formatSessionTimestamp(session.startedAt))
                    .font(.system(size: 11.5))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }

            Spacer()

            Text("\(session.actualMinutes)m")
                .font(.system(size: 13.5, weight: .bold))
                .foregroundStyle(DashboardPalette.textPrimary)

            HStack(spacing: 4) {
                Button {
                    viewModel.openEditSessionEditor(session)
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(DashboardPalette.textSecondary)
                        .frame(width: 24, height: 24)
                        .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help("Edit Session")

                Button {
                    store.deleteSession(id: session.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(red: 1.0, green: 0.44, blue: 0.42))
                        .frame(width: 24, height: 24)
                        .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help("Delete Session")
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - 2. Study Sessions Page

    private var studySessionsPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Study Sessions")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    Text("Review, add, or edit your study history.")
                        .font(.system(size: 13.5))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                Spacer()
                rangePickerBar
                Button {
                    viewModel.openNewCustomSessionEditor()
                } label: {
                    Label("Add Session", systemImage: "plus")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 10) {
                if filteredRangeSessions.isEmpty {
                    VStack(spacing: 10) {
                        PixelTreeView(species: .sprout, status: .completed, size: 36)
                        Text("No study sessions in this range")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Start a timer from the notch or click Add Session above.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
                } else {
                    ForEach(Array(filteredRangeSessions.enumerated()), id: \.element.id) { idx, session in
                        recentSessionRow(session)
                        if idx < filteredRangeSessions.count - 1 {
                            Divider().background(DashboardPalette.border).padding(.vertical, 6)
                        }
                    }
                }
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))
        }
    }

    // MARK: - 3. Forest & History Page

    private var forestHistoryPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Session History")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    Text("Every logged focus block and yearly consistency map.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                Spacer()
                rangePickerBar
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Focus Blocks (\(filteredRangeSessions.count))")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    Spacer()
                    Text("Quick <15m · Standard 15m+ · Deep 30m+ · Ultra 60m+")
                        .font(.system(size: 10.5))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }

                if filteredRangeSessions.isEmpty {
                    HStack(spacing: 10) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(DashboardPalette.forestGreen)
                        Text("No focus sessions logged in this range yet.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    .padding(.vertical, 16)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 8)], spacing: 8) {
                        ForEach(filteredRangeSessions) { session in
                            VStack(spacing: 5) {
                                Image(systemName: session.status == .completed ? "bolt.fill" : "pause.circle.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(session.status == .completed ? DashboardPalette.forestGreen : DashboardPalette.amberIcon)
                                Text("\(session.actualMinutes)m")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(DashboardPalette.textPrimary)
                                if !session.tag.isEmpty {
                                    Text(session.tag)
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundStyle(DashboardPalette.textMuted)
                                        .lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 4)
                            .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 9))
                            .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 1))
                            .help("\(session.taskTitle ?? session.tag) · \(session.actualMinutes)m")
                        }
                    }
                }
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            yearlyHeatmapCard
        }
    }

    // MARK: - 4. Tasks Page

    private var tasksPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Tasks")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Text("Plan your study sessions and pick what to focus on next.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    TextField(
                        "Add a study task (e.g., Polity Chapter 4, Economics Revision)...",
                        text: Binding(
                            get: { viewModel.newTaskTitle },
                            set: { viewModel.newTaskTitle = $0 }
                        )
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 13.5))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(DashboardPalette.mainBg, in: RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 1))
                    .onSubmit { viewModel.addTaskFromInput() }

                    Stepper(
                        "\(viewModel.newTaskTargetSessions) sessions",
                        value: Binding(
                            get: { viewModel.newTaskTargetSessions },
                            set: { viewModel.newTaskTargetSessions = $0 }
                        ),
                        in: 1...12
                    )
                    .font(.system(size: 12.5, weight: .medium))

                    Button {
                        viewModel.addTaskFromInput()
                    } label: {
                        Text("Add Task")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 9))
                    }
                    .buttonStyle(.plain)
                }

                // Tags bar
                HStack(spacing: 6) {
                    Text("Tag:")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    ForEach(store.customTags, id: \.self) { tag in
                        let selected = viewModel.selectedTag == tag
                        HStack(spacing: 4) {
                            Button {
                                viewModel.selectedTag = selected ? "" : tag
                            } label: {
                                Text(tag)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(selected ? .white : DashboardPalette.textPrimary)
                            }
                            .buttonStyle(.plain)

                            if selected {
                                Button {
                                    viewModel.deleteTag(tag)
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.9))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            selected ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                            in: Capsule()
                        )
                    }

                    TextField(
                        "+ New tag",
                        text: Binding(
                            get: { viewModel.newTagTitle },
                            set: { viewModel.newTagTitle = $0 }
                        )
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .frame(width: 96)
                    .background(DashboardPalette.mainBg, in: Capsule())
                    .overlay(Capsule().stroke(DashboardPalette.border, lineWidth: 1))
                    .onSubmit { viewModel.addTagFromInput() }
                }

                // Due Date Preset bar
                HStack(spacing: 6) {
                    Text("Due:")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    ForEach([(0, "Today"), (1, "Tomorrow"), (2, "+3 Days"), (3, "Next Week")], id: \.0) { preset, label in
                        let active = viewModel.newTaskDueDatePreset == preset
                        Button {
                            viewModel.newTaskDueDatePreset = preset
                        } label: {
                            Text(label)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
            }
            .padding(18)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            // Smart Date Filter & Subject Filter Bar
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    ForEach(TaskDateFilter.allCases) { filter in
                        let isSelected = viewModel.taskDateFilter == filter
                        let count = store.taskCount(for: filter, pickedDate: viewModel.taskPickedDate, tagFilter: viewModel.taskFilterTag)
                        Button {
                            viewModel.taskDateFilter = filter
                        } label: {
                            HStack(spacing: 5) {
                                Text(filter.rawValue)
                                    .font(.system(size: 12, weight: .semibold))
                                if filter != .byDate || isSelected {
                                    Text("\(count)")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(
                                            isSelected ? Color.white.opacity(0.22) : DashboardPalette.cardBg,
                                            in: Capsule()
                                        )
                                }
                            }
                            .foregroundStyle(isSelected ? .white : DashboardPalette.textPrimary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(isSelected ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    if viewModel.taskDateFilter == .byDate {
                        taskDatePickerStrip
                    }
                }

                if !store.customTags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            let allTagsActive = viewModel.taskFilterTag.isEmpty
                            Button {
                                viewModel.taskFilterTag = ""
                            } label: {
                                Text("All Subjects")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(allTagsActive ? .black : DashboardPalette.textSecondary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(allTagsActive ? DashboardPalette.textPrimary : DashboardPalette.subtleFill, in: Capsule())
                            }
                            .buttonStyle(.plain)

                            ForEach(store.customTags, id: \.self) { tag in
                                let active = viewModel.taskFilterTag == tag
                                Button {
                                    viewModel.taskFilterTag = active ? "" : tag
                                } label: {
                                    Text(tag)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(14)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            // Date-Wise Grouped Task List
            let sections = store.groupedTaskSections(
                filter: viewModel.taskDateFilter,
                pickedDate: viewModel.taskPickedDate,
                tagFilter: viewModel.taskFilterTag
            )

            VStack(alignment: .leading, spacing: 12) {
                if sections.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: viewModel.taskDateFilter == .done ? "checkmark.seal" : "calendar")
                            .font(.system(size: 26))
                            .foregroundStyle(DashboardPalette.textMuted)
                        Text(emptyTasksHeadline)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text(emptyTasksSubtext)
                            .font(.system(size: 12.5))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                } else {
                    ForEach(Array(sections.enumerated()), id: \.element.id) { idx, section in
                        HStack(spacing: 6) {
                            Text("\(section.title) (\(section.tasks.count))")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(
                                    section.isOverdue
                                        ? DashboardPalette.amberIcon
                                        : (section.isCompletedSection ? DashboardPalette.forestGreen : DashboardPalette.textSecondary)
                                )
                            Spacer()
                        }
                        .padding(.top, idx == 0 ? 0 : 10)

                        ForEach(section.tasks) { task in
                            taskRow(task: task)
                        }
                    }
                }
            }
            .padding(18)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))
        }
    }

    private var taskDatePickerStrip: some View {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEE, d MMM"
        let label = Calendar.current.isDateInToday(viewModel.taskPickedDate)
            ? "Today · \(fmt.string(from: viewModel.taskPickedDate))"
            : fmt.string(from: viewModel.taskPickedDate)

        return HStack(spacing: 6) {
            Button {
                if let prev = Calendar.current.date(byAdding: .day, value: -1, to: viewModel.taskPickedDate) {
                    viewModel.taskPickedDate = prev
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                    .frame(width: 24, height: 24)
                    .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)

            Text(label)
                .font(.system(size: 11.5, weight: .bold))
                .foregroundStyle(DashboardPalette.textPrimary)
                .padding(.horizontal, 8)

            Button {
                if let next = Calendar.current.date(byAdding: .day, value: 1, to: viewModel.taskPickedDate) {
                    viewModel.taskPickedDate = next
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                    .frame(width: 24, height: 24)
                    .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)

            if !Calendar.current.isDateInToday(viewModel.taskPickedDate) {
                Button("Today") {
                    viewModel.taskPickedDate = Date()
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DashboardPalette.forestGreen)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(DashboardPalette.softGreenBg, in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }

    private var emptyTasksHeadline: String {
        switch viewModel.taskDateFilter {
        case .today: return "All clear for today"
        case .upcoming: return "No tasks scheduled for the next 7 days"
        case .byDate: return "No tasks scheduled on this date"
        case .all: return "No study tasks yet"
        case .done: return "No completed tasks yet"
        }
    }

    private var emptyTasksSubtext: String {
        switch viewModel.taskDateFilter {
        case .today: return "Add a task above to plan your study day."
        case .upcoming: return "Schedule tasks for Tomorrow or Next Week above."
        case .byDate: return "Use the arrows above to browse other dates."
        case .all: return "Add a task above to track your session progress."
        case .done: return "Tick off tasks as you finish them to see your completed log here."
        }
    }

    @ViewBuilder
    private func taskRow(task: StudyTask) -> some View {
        let isActive = store.activeTaskID == task.id && !task.isCompleted
        let isRenaming = viewModel.renamingTaskID == task.id

        HStack(spacing: 12) {
            Button {
                store.toggleTaskCompletion(id: task.id)
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.square.fill" : "square")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(task.isCompleted ? DashboardPalette.forestGreen : DashboardPalette.textMuted)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                if isRenaming {
                    TextField(
                        "Task name...",
                        text: Binding(
                            get: { viewModel.renameTaskText },
                            set: { viewModel.renameTaskText = $0 }
                        )
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 13.5, weight: .semibold))
                    .padding(5)
                    .background(DashboardPalette.mainBg, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(DashboardPalette.border, lineWidth: 1))
                    .onSubmit {
                        store.renameTask(id: task.id, newTitle: viewModel.renameTaskText)
                        viewModel.renamingTaskID = nil
                    }
                } else {
                    Text(task.title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .strikethrough(task.isCompleted)
                        .foregroundStyle(task.isCompleted ? DashboardPalette.textMuted : DashboardPalette.textPrimary)
                }

                HStack(spacing: 7) {
                    // Compact short date badge (click to reschedule active tasks)
                    Button {
                        if !task.isCompleted {
                            store.cycleTaskDueDate(id: task.id)
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "calendar")
                                .font(.system(size: 9, weight: .semibold))
                            Text(task.shortDateLabel)
                                .font(.system(size: 10, weight: .bold))
                        }
                        .foregroundStyle(
                            task.isOverdue
                                ? DashboardPalette.amberIcon
                                : (task.isDueToday && !task.isCompleted ? DashboardPalette.forestGreen : DashboardPalette.textSecondary)
                        )
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            task.isOverdue
                                ? DashboardPalette.amberBg
                                : (task.isDueToday && !task.isCompleted ? DashboardPalette.softGreenBg : DashboardPalette.subtleFill),
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                    .help(task.isCompleted ? "Completed date" : "Click to change due date")

                    if !task.isCompleted {
                        Button {
                            store.cycleTaskPriority(id: task.id)
                        } label: {
                            Text(task.effectivePriority.label)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(priorityColor(task.effectivePriority))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(priorityColor(task.effectivePriority).opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    if !task.tag.isEmpty {
                        Text(task.tag)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(DashboardPalette.forestGreen)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(DashboardPalette.softGreenBg, in: Capsule())
                    }

                    if let pyqs = task.sheetPYQCount, pyqs > 0 {
                        Text("\(pyqs) PYQs")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textSecondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(DashboardPalette.subtleFill, in: Capsule())
                    }

                    Text("\(task.completedSessions)/\(task.targetSessions) sessions · \(task.focusedMinutes)m")
                        .font(.system(size: 11))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
            }

            Spacer()

            if !task.isCompleted {
                Button {
                    store.selectTask(id: task.id)
                    if !task.tag.isEmpty { viewModel.selectedTag = task.tag }
                } label: {
                    Text(isActive ? "Active in Notch" : "Focus Now")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isActive ? .white : DashboardPalette.textPrimary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(
                            isActive ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }

            Button {
                if isRenaming {
                    store.renameTask(id: task.id, newTitle: viewModel.renameTaskText)
                    viewModel.renamingTaskID = nil
                } else {
                    viewModel.renamingTaskID = task.id
                    viewModel.renameTaskText = task.title
                }
            } label: {
                Image(systemName: isRenaming ? "checkmark" : "pencil")
                    .font(.system(size: 12))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }
            .buttonStyle(.plain)

            Button {
                store.deleteTask(id: task.id)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 12))
                    .foregroundStyle(DashboardPalette.textMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            isActive ? DashboardPalette.softGreenBg.opacity(0.65) : DashboardPalette.mainBg,
            in: RoundedRectangle(cornerRadius: 12)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isActive ? DashboardPalette.forestGreen.opacity(0.45) : DashboardPalette.border, lineWidth: 1)
        )
    }

    // MARK: - 5. Analytics Page

    private var analyticsPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Analytics")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    Text("Track your consistency, study tags, and yearly heatmap.")
                        .font(.system(size: 13.5))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                Spacer()
                rangePickerBar
            }

            kpiRow
            last7DaysChartCard
            yearlyHeatmapCard
            allTagsCard
        }
    }

    private var yearlyHeatmapCard: some View {
        let weeks = store.yearlyHeatmapWeeks
        let df = DateFormatter()
        df.dateStyle = .medium

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Yearly Study Heatmap (52 Weeks)")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Spacer()
                HStack(spacing: 4) {
                    Text("Less").font(.system(size: 10.5)).foregroundStyle(DashboardPalette.textSecondary)
                    ForEach([0, 20, 60, 100, 160], id: \.self) { mins in
                        RoundedRectangle(cornerRadius: 2.5)
                            .fill(lightHeatmapColor(minutes: mins))
                            .frame(width: 10, height: 10)
                    }
                    Text("More").font(.system(size: 10.5)).foregroundStyle(DashboardPalette.textSecondary)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 3.5) {
                    ForEach(0..<weeks.count, id: \.self) { wIdx in
                        VStack(spacing: 3.5) {
                            ForEach(weeks[wIdx]) { cell in
                                RoundedRectangle(cornerRadius: 2.5)
                                    .fill(lightHeatmapColor(minutes: cell.minutes))
                                    .frame(width: 10, height: 10)
                                    .help("\(df.string(from: cell.id)): \(cell.minutes)m")
                            }
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(DashboardPalette.border, lineWidth: 1))
    }

    private var allTagsCard: some View {
        let items = store.tagBreakdown(for: viewModel.selectedRange)
        let maxMins = max(1, items.first?.minutes ?? 1)

        return VStack(alignment: .leading, spacing: 14) {
            Text("All Tags (\(viewModel.selectedRange.rawValue))")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(DashboardPalette.textPrimary)

            if items.isEmpty {
                Text("No tag data in this range.")
                    .font(.system(size: 13))
                    .foregroundStyle(DashboardPalette.textSecondary)
            } else {
                VStack(spacing: 12) {
                    ForEach(items, id: \.tag) { item in
                        HStack(spacing: 12) {
                            Text(item.tag)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                                .frame(width: 130, alignment: .leading)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.09))
                                    Capsule()
                                        .fill(DashboardPalette.tagBarGreen)
                                        .frame(width: max(8, geo.size.width * CGFloat(item.minutes) / CGFloat(maxMins)))
                                }
                            }
                            .frame(height: 8)

                            Text("\(item.minutes)m")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(DashboardPalette.textSecondary)
                                .frame(width: 52, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(DashboardPalette.border, lineWidth: 1))
    }

    // MARK: - 6. Focus Timer Page

    private var focusTimerPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Focus Timer")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Text("Control your notch timer directly from the dashboard.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }

            VStack(spacing: 20) {
                FocusCompanionView(
                    companion: viewModel.selectedCharacter,
                    state: viewModel.state,
                    progress: viewModel.progress,
                    size: 76
                )

                RetroGamingTimerText(
                    text: viewModel.formattedTime,
                    color: DashboardPalette.forestGreen,
                    pixelSize: 6.5
                )
                .padding(.vertical, 6)

                HStack(spacing: 10) {
                    ForEach([15, 25, 45, 60], id: \.self) { mins in
                        Button("\(mins)m") {
                            viewModel.setDuration(minutes: mins)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(
                            viewModel.totalSeconds == mins * 60 ? .white : DashboardPalette.textPrimary
                        )
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(
                            viewModel.totalSeconds == mins * 60 ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                            in: Capsule()
                        )
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        viewModel.togglePlayPause()
                    } label: {
                        Label(
                            viewModel.state == .running ? "Pause" : "Start Focus",
                            systemImage: viewModel.state == .running ? "pause.fill" : "play.fill"
                        )
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)

                    Button {
                        viewModel.reset()
                    } label: {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)

                    if viewModel.canFinishEarly {
                        Button {
                            viewModel.finishEarly()
                        } label: {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(DashboardPalette.forestGreen)
                                .padding(9)
                                .background(DashboardPalette.softGreenBg, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                        .help("Finish Early & Log Session")
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(32)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            // Retro Study Music Selector Card
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Retro Study Music")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Plays automatically during focus sessions, or preview a track anytime.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    Spacer()
                    Button {
                        viewModel.isPreviewingMusic.toggle()
                    } label: {
                        Label(
                            viewModel.isPreviewingMusic ? "Stop Preview" : "Preview Track",
                            systemImage: viewModel.isPreviewingMusic ? "stop.fill" : "music.note"
                        )
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(viewModel.isPreviewingMusic ? .white : DashboardPalette.forestGreen)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            viewModel.isPreviewingMusic ? DashboardPalette.forestGreen : DashboardPalette.softGreenBg,
                            in: RoundedRectangle(cornerRadius: 6)
                        )
                    }
                    .buttonStyle(.plain)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 165), spacing: 10)], spacing: 10) {
                    ForEach(AmbientSoundMode.allCases) { mode in
                        let selected = viewModel.ambientMode == mode
                        Button {
                            viewModel.ambientMode = mode
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Image(systemName: mode == .off ? "speaker.slash.fill" : "music.note")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(selected ? DashboardPalette.forestGreen : DashboardPalette.textSecondary)
                                    Text(mode.rawValue)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(DashboardPalette.textPrimary)
                                    Spacer()
                                }
                                Text(mode.subtitle)
                                    .font(.system(size: 11))
                                    .foregroundStyle(DashboardPalette.textSecondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                selected ? DashboardPalette.activePillBg : DashboardPalette.mainBg,
                                in: RoundedRectangle(cornerRadius: 6)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(selected ? DashboardPalette.border : DashboardPalette.softBorder, lineWidth: selected ? 2 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 10) {
                    Image(systemName: "speaker.wave.1.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    Slider(
                        value: Binding(
                            get: { viewModel.musicVolume },
                            set: { viewModel.musicVolume = $0 }
                        ),
                        in: 0.05...0.75
                    )
                    .tint(DashboardPalette.forestGreen)
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))
        }
    }

    // MARK: - 7. Live Companion Page

    private var liveCompanionPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Live Companion")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Text("Pick the animated companion displayed in your notch while you study.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }

            liveCompanionCard
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: - 8. Block Distractions Page

    private var blockDistractionsPage: some View {
        let blocker = viewModel.focusBlocker
        return VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Block Distractions")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    Text("Strictly tracks your Mac, Chrome, and Safari — allowing only UPSC Exam Study and Bible / Christian Study.")
                        .font(.system(size: 13.5))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                Spacer()
                HStack(spacing: 8) {
                    Button {
                        viewModel.triggerTestConfetti()
                    } label: {
                        Label("Test Confetti", systemImage: "party.popper")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        blocker.previewBlockScreen()
                    } label: {
                        Label("Preview Block Screen", systemImage: "shield.lefthalf.filled")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Master Blocker Control Card
            VStack(alignment: .leading, spacing: 16) {
                Toggle(
                    isOn: Binding(
                        get: { blocker.isEnabled },
                        set: { blocker.isEnabled = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("Strict Always-On Focus Blocker")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                            Text(blocker.isEnabled ? "ACTIVE" : "OFF")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(blocker.isEnabled ? DashboardPalette.forestGreen : DashboardPalette.textSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    blocker.isEnabled ? DashboardPalette.softGreenBg : DashboardPalette.subtleFill,
                                    in: Capsule()
                                )
                        }
                        Text("Covers your screen smoothly whenever you open coding tools, social apps, YouTube vlogs/entertainment, or non-study websites in Chrome & Safari.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }
                .toggleStyle(.switch)

                Divider().background(DashboardPalette.border)

                // Live Monitor Row
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(blocker.lastCheckAllowed ? DashboardPalette.softGreenBg : DashboardPalette.amberBg)
                            .frame(width: 40, height: 40)
                        Image(systemName: blocker.lastCheckAllowed ? "checkmark.shield.fill" : "hand.raised.fill")
                            .font(.system(size: 17))
                            .foregroundStyle(blocker.lastCheckAllowed ? DashboardPalette.forestGreen : DashboardPalette.amberIcon)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Live Screen Monitor · \(blocker.lastCheckedApp)")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text(blocker.lastCheckedDetail)
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(blocker.blockedCountToday)")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Blocked today")
                            .font(.system(size: 11))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }

                if blocker.permissionNeedsGrant {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Chrome & Safari Permission Needed")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(DashboardPalette.amberIcon)
                            Text("Click Grant Access and allow NotchSprout to inspect Chrome & Safari tabs.")
                                .font(.system(size: 12))
                                .foregroundStyle(DashboardPalette.textSecondary)
                        }
                        Spacer()
                        Button("Grant Access") {
                            blocker.requestBrowserPermissions()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(DashboardPalette.amberIcon, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .padding(12)
                    .background(DashboardPalette.amberBg, in: RoundedRectangle(cornerRadius: 10))
                } else {
                    HStack {
                        Text("Want to verify Chrome & Safari tab access?")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                        Spacer()
                        Button("Check Browser Access") {
                            blocker.requestBrowserPermissions()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DashboardPalette.forestGreen)
                    }
                }
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            // Go Back to Study Destination Card
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Go Back to Study Destination")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Choose where NotchSprout sends you when you click Go Back to Study.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    Spacer()
                    Button {
                        blocker.testOpenDestination()
                    } label: {
                        Label("Test Destination", systemImage: "arrow.up.right.square")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(DashboardPalette.forestGreen)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(DashboardPalette.softGreenBg, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 8) {
                    ForEach(StudyDestinationMode.allCases) { mode in
                        let selected = blocker.destinationMode == mode
                        Button {
                            blocker.destinationMode = mode
                        } label: {
                            Text(mode.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(selected ? .white : DashboardPalette.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    selected ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                                    in: RoundedRectangle(cornerRadius: 9)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if blocker.destinationMode == .chromeURL {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Custom Study Website URL")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(DashboardPalette.textSecondary)
                            TextField(
                                "https://www.biblegateway.com or your UPSC study link",
                                text: Binding(
                                    get: { blocker.destinationURL },
                                    set: { blocker.destinationURL = $0 }
                                )
                            )
                            .textFieldStyle(.plain)
                            .font(.system(size: 13))
                            .padding(10)
                            .background(DashboardPalette.mainBg, in: RoundedRectangle(cornerRadius: 9))
                            .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 1))
                        }
                        .frame(maxWidth: .infinity)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Chrome Profile")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(DashboardPalette.textSecondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 5) {
                                    ForEach(blocker.browserProfileOptions) { profile in
                                        let sel = blocker.selectedBrowserProfile == profile.id
                                        Button {
                                            blocker.selectedBrowserProfile = profile.id
                                        } label: {
                                            Text(profile.displayName)
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundStyle(sel ? .black : DashboardPalette.textPrimary)
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 5)
                                                .background(sel ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .frame(maxWidth: 240)
                        }
                    }
                } else if blocker.destinationMode == .app {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Selected Study App: \(blocker.destinationAppName)")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                            Text("This app is automatically allowed and opens when you click Go Back to Study.")
                                .font(.system(size: 12))
                                .foregroundStyle(DashboardPalette.textSecondary)
                        }
                        Spacer()
                        Button("Choose App...") {
                            blocker.chooseDestinationApp()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 9))
                    }
                    .padding(12)
                    .background(DashboardPalette.mainBg, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(DashboardPalette.border, lineWidth: 1))
                }
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            // Allowed Focus Rules Card
            VStack(alignment: .leading, spacing: 14) {
                Text("Allowed Study Rules")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("UPSC Exam Study", systemImage: "book.closed.fill")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.forestGreen)
                        Text("Allowed: UPSC, IAS, Prelims, Mains, NCERT, Laxmikanth, Polity, Economy, Current Affairs, Vision IAS, Drishti, The Hindu, PIB, PYQ, and UPSC YouTube lectures.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DashboardPalette.softGreenBg.opacity(0.65), in: RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 4) {
                        Label("Bible & Christian Study", systemImage: "sparkles")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.forestGreen)
                        Text("Allowed: BibleGateway, YouVersion, BibleProject, sermons, worship, devotionals, scripture study, and Bible/Christian YouTube videos.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DashboardPalette.softGreenBg.opacity(0.65), in: RoundedRectangle(cornerRadius: 12))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Extra Allowed Study Keywords (optional, comma-separated)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    TextField(
                        "e.g., sociology optional, geography mapping, bible commentary",
                        text: Binding(
                            get: { blocker.customKeywordsText },
                            set: { blocker.customKeywordsText = $0 }
                        )
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .padding(10)
                    .background(DashboardPalette.mainBg, in: RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(DashboardPalette.border, lineWidth: 1))
                }

                Divider().background(DashboardPalette.border)

                Toggle(
                    isOn: Binding(
                        get: { viewModel.soundEnabled },
                        set: { viewModel.soundEnabled = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Focus Sound Cues")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Play gentle start, pause, and completion chimes along with full-screen confetti.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }
                .toggleStyle(.switch)
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))
        }
    }

    // MARK: - 9. Settings Page

    private var settingsPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Settings")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Text("Customize your daily study target and back up your forest data.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }
            notchCustomizationSettingsCard

            // Auto-Pause Entertainment & Shorts Focus Shield Card
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text("Auto-Pause Entertainment & Shorts Shield")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                            Text(viewModel.coach.isEntertainmentShieldEnabled ? "ACTIVE" : "OFF")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(viewModel.coach.isEntertainmentShieldEnabled ? DashboardPalette.forestGreen : DashboardPalette.textSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    viewModel.coach.isEntertainmentShieldEnabled ? DashboardPalette.softGreenBg : DashboardPalette.subtleFill,
                                    in: Capsule()
                                )
                        }
                        Text("During a live study session, catches YouTube Shorts, entertainment videos, and distracting sites or apps—pauses the video and smoothly prompts you back to your exact recent study tab or app.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    Spacer(minLength: 12)
                    Button {
                        viewModel.coach.previewEntertainmentShield()
                    } label: {
                        Label("Preview Shield", systemImage: "shield.lefthalf.filled")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }

                Toggle(
                    isOn: Binding(
                        get: { viewModel.coach.isEntertainmentShieldEnabled },
                        set: { viewModel.coach.isEntertainmentShieldEnabled = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto-Pause & Shield Non-Study Entertainment")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Study lectures, coding tools, notes, PDFs, and work tabs stay allowed. If a study video is caught by mistake, tap Allow to whitelist that channel permanently.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }
                .toggleStyle(.switch)
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            // Smart Recovery & Break Settings Card
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Smart Recovery & Break Settings")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    Text("Science-backed breaks that scale with your focus block, protect your flow, rest your eyes, and measure real screen-off recovery.")
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }

                Toggle(
                    isOn: Binding(
                        get: { viewModel.smartAdaptiveBreaksEnabled },
                        set: { viewModel.smartAdaptiveBreaksEnabled = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Adaptive Smart Break Length")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Automatically scales your break to match how long you studied (5m after 25m, 10m after 50m, 15m after 60m+, and a full long recharge every 4th session).")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }
                .toggleStyle(.switch)

                Toggle(
                    isOn: Binding(
                        get: { viewModel.eyeRestMicroBreaksEnabled },
                        set: { viewModel.eyeRestMicroBreaksEnabled = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("20-20-20 Eye Micro-Rest")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Every 20 minutes of study, shows a gentle 20-second notch reminder to look 20 feet away—without pausing your timer.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }
                .toggleStyle(.switch)

                Toggle(
                    isOn: Binding(
                        get: { viewModel.cleanBreakGuardEnabled },
                        set: { viewModel.cleanBreakGuardEnabled = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Clean Break Screen Guard")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Tracks real screen-off recovery during breaks and gently nudges you if you stay scrolling instead of resting.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }
                .toggleStyle(.switch)

                Divider().background(DashboardPalette.border)

                Toggle(
                    isOn: Binding(
                        get: { viewModel.autoStartBreak },
                        set: { viewModel.autoStartBreak = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto-Start Break After 15s Flow Grace")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Gives you 15 seconds to tap +5m Flow if you're mid-thought, then starts your earned break automatically.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }
                .toggleStyle(.switch)

                HStack(spacing: 16) {
                    Stepper(
                        "Short Break: \(viewModel.shortBreakMinutes)m",
                        value: Binding(
                            get: { viewModel.shortBreakMinutes },
                            set: { viewModel.shortBreakMinutes = $0 }
                        ),
                        in: 1...30
                    )
                    .font(.system(size: 12.5, weight: .medium))

                    Stepper(
                        "Long Break: \(viewModel.longBreakMinutes)m",
                        value: Binding(
                            get: { viewModel.longBreakMinutes },
                            set: { viewModel.longBreakMinutes = $0 }
                        ),
                        in: 5...60,
                        step: 5
                    )
                    .font(.system(size: 12.5, weight: .medium))
                }

                Divider().background(DashboardPalette.border)

                Toggle(
                    isOn: Binding(
                        get: { viewModel.autoStartNextSession },
                        set: { viewModel.autoStartNextSession = $0 }
                    )
                ) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto-Start Next Study Session")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Automatically begins your next focus session as soon as the break ends.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                }
                .toggleStyle(.switch)
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            // Retro Study Music Volume & Preview Card
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Retro Study Music")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Choose your retro soundtrack and volume. Automatically pauses during breaks.")
                            .font(.system(size: 12))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    Spacer()
                    Button {
                        viewModel.isPreviewingMusic.toggle()
                    } label: {
                        Label(
                            viewModel.isPreviewingMusic ? "Stop Preview" : "Preview Track",
                            systemImage: viewModel.isPreviewingMusic ? "stop.fill" : "music.note"
                        )
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(viewModel.isPreviewingMusic ? .white : DashboardPalette.forestGreen)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            viewModel.isPreviewingMusic ? DashboardPalette.forestGreen : DashboardPalette.softGreenBg,
                            in: RoundedRectangle(cornerRadius: 8)
                        )
                    }
                    .buttonStyle(.plain)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], spacing: 6) {
                    ForEach(AmbientSoundMode.allCases) { mode in
                        let selected = viewModel.ambientMode == mode
                        Button {
                            viewModel.ambientMode = mode
                        } label: {
                            Text(mode.rawValue)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(selected ? .white : DashboardPalette.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(
                                    selected ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                                    in: RoundedRectangle(cornerRadius: 7)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().background(DashboardPalette.border)

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 14) {
                        Toggle("Ask study mood & music before starting session", isOn: Binding(
                            get: { viewModel.askMoodBeforeSession },
                            set: { viewModel.askMoodBeforeSession = $0 }
                        ))
                        .toggleStyle(.checkbox)
                        .font(.system(size: 12))

                        Toggle("Notch retro motivation banners", isOn: Binding(
                            get: { viewModel.motivationBannersEnabled },
                            set: { viewModel.motivationBannersEnabled = $0 }
                        ))
                        .toggleStyle(.checkbox)
                        .font(.system(size: 12))

                        Spacer()

                        Button("Preview Motivation") {
                            viewModel.triggerMotivationBanner()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(DashboardPalette.forestGreen)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(DashboardPalette.softGreenBg, in: RoundedRectangle(cornerRadius: 7))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 14) {
                            Toggle("Notch retro mini-scenes (11 Christian Faith + 9 Classic)", isOn: Binding(
                                get: { viewModel.fullScreenScenesEnabled },
                                set: { viewModel.fullScreenScenesEnabled = $0 }
                            ))
                            .toggleStyle(.checkbox)
                            .font(.system(size: 12))

                            Spacer()

                            Button("Preview Notch Scene") {
                                viewModel.previewNextNotchScene()
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 7))
                        }

                        if viewModel.fullScreenScenesEnabled {
                            HStack(spacing: 6) {
                                Text("Animation Set:")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(DashboardPalette.textSecondary)

                                ForEach(NotchSceneTheme.allCases) { theme in
                                    let active = viewModel.notchSceneTheme == theme
                                    Button(theme.rawValue) {
                                        viewModel.notchSceneTheme = theme
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: Capsule())
                                }
                                Spacer()
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            Text("Notch Scripture & Proclamations:")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(DashboardPalette.textPrimary)

                            Spacer()

                            Button("Next Verse / Proclamation") {
                                viewModel.triggerBibleVerse()
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(DashboardPalette.forestGreen)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(DashboardPalette.softGreenBg, in: RoundedRectangle(cornerRadius: 7))
                        }

                        HStack(spacing: 6) {
                            ForEach(NotchFaithDisplayMode.allCases) { mode in
                                let active = viewModel.faithDisplayMode == mode
                                Button(mode.rawValue) {
                                    viewModel.faithDisplayMode = mode
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: Capsule())
                            }
                            Spacer()
                        }

                        if viewModel.faithDisplayMode != .off {
                            HStack(spacing: 8) {
                                Text("Rotation Cycle:")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(DashboardPalette.textSecondary)

                                ForEach([1, 2, 5, 10, 15], id: \.self) { mins in
                                    let active = viewModel.bibleRotationMinutes == mins
                                    Button("\(mins)m") {
                                        viewModel.bibleRotationMinutes = mins
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: Capsule())
                                }
                                Spacer()
                            }
                        }
                    }
                }
                .foregroundStyle(DashboardPalette.textPrimary)

                HStack(spacing: 10) {
                    Image(systemName: "speaker.wave.1.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    Slider(
                        value: Binding(
                            get: { viewModel.musicVolume },
                            set: { viewModel.musicVolume = $0 }
                        ),
                        in: 0.05...0.75
                    )
                    .tint(DashboardPalette.forestGreen)
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }

                // 8D / 3D Spatial Audio immersion selector
                VStack(alignment: .leading, spacing: 8) {
                    Text("Spatial Music Immersion")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    HStack(spacing: 8) {
                        ForEach(SpatialAudioMode.allCases) { mode in
                            let active = viewModel.spatialAudioMode == mode
                            Button {
                                viewModel.spatialAudioMode = mode
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mode.title)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                                    Text(mode.subtitle)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(active ? .white.opacity(0.85) : DashboardPalette.textSecondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                                    in: RoundedRectangle(cornerRadius: 7)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider()
                    .background(DashboardPalette.border)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Typing Sound")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                            Text("Choose your favorite creamy or mechanical keyboard switch")
                                .font(.system(size: 12))
                                .foregroundStyle(DashboardPalette.textSecondary)
                        }
                        Spacer()
                        Button {
                            viewModel.previewTypingSound(burst: true)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 10))
                                Text("Test")
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundStyle(DashboardPalette.forestGreen)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(DashboardPalette.subtleFill, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    // Independent Typing Volume slider with quick - / + controls
                    HStack(spacing: 8) {
                        Text("Volume")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(DashboardPalette.textSecondary)
                            .frame(width: 48, alignment: .leading)

                        Button {
                            viewModel.typingVolume = (max(0.0, viewModel.typingVolume - 0.10) * 100).rounded() / 100.0
                            viewModel.previewTypingSound(burst: false)
                        } label: {
                            Image(systemName: "minus")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                                .frame(width: 24, height: 24)
                                .background(DashboardPalette.subtleFill, in: Circle())
                        }
                        .buttonStyle(.plain)

                        Slider(
                            value: Binding(
                                get: { viewModel.typingVolume },
                                set: { viewModel.typingVolume = $0 }
                            ),
                            in: 0.0...1.0
                        )
                        .tint(DashboardPalette.forestGreen)

                        Button {
                            viewModel.typingVolume = (min(1.0, viewModel.typingVolume + 0.10) * 100).rounded() / 100.0
                            viewModel.previewTypingSound(burst: false)
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                                .frame(width: 24, height: 24)
                                .background(DashboardPalette.subtleFill, in: Circle())
                        }
                        .buttonStyle(.plain)

                        Text("\(Int((viewModel.typingVolume * 100).rounded()))%")
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(DashboardPalette.textPrimary)
                            .frame(width: 38, alignment: .trailing)
                    }

                    // Popular creamy & mechanical keyboard switch selector
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8)
                    ], spacing: 8) {
                        ForEach(TypingSoundProfile.allCases) { profile in
                            let active = viewModel.typingSoundProfile == profile
                            Button {
                                viewModel.typingSoundProfile = profile
                                viewModel.previewTypingSound(burst: false)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(profile.title)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                                        .lineLimit(1)
                                    Text(profile.subtitle)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(active ? .white.opacity(0.85) : DashboardPalette.textSecondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill,
                                    in: RoundedRectangle(cornerRadius: 7)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Daily Study Goal")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Currently \(viewModel.dailyGoalMinutes) minutes per day")
                            .font(.system(size: 12.5))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        Button("-30m") {
                            viewModel.dailyGoalMinutes = max(30, viewModel.dailyGoalMinutes - 30)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 8))

                        Button("+30m") {
                            viewModel.dailyGoalMinutes = min(720, viewModel.dailyGoalMinutes + 30)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 8))
                    }
                }

                Divider().background(DashboardPalette.border)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Backup & Export")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                        Text("Export your study log or restore from a JSON backup.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(DashboardPalette.textSecondary)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        Button("Import JSON") { importJSON() }
                            .buttonStyle(.plain)
                            .font(.system(size: 12, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 8))
                        Button("Export CSV") { exportCSV() }
                            .buttonStyle(.plain)
                            .font(.system(size: 12, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 8))
                        Button("Export JSON") { exportJSON() }
                            .buttonStyle(.plain)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            .padding(20)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))
        }
    }

    private var notchCustomizationSettingsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(DashboardPalette.forestGreen)
                        Text("Notch Size & Design")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(DashboardPalette.textPrimary)
                    }
                    Text("Customize your notch dimensions, retro bar animation, companion, and accent color live.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(DashboardPalette.textSecondary)
                }
                Spacer()
                    Button("Reset Default") {
                    viewModel.notchSizeScale = 1.0
                    viewModel.notchWidthPadding = 0.0
                    viewModel.notchBarStyle = .classic
                    viewModel.notchAccentTheme = .lime
                    viewModel.timerFontStyle = .pixel
                    viewModel.timerNumberColor = .dynamic
                    viewModel.onMoveNotchToPosition?(.topCenter)
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(DashboardPalette.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 7))
            }

            Divider().background(DashboardPalette.border)

            // 1. Notch Size Presets + Sliders
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text("Size Preset:")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    ForEach([(0.88, "Small"), (1.0, "Standard"), (1.12, "Large"), (1.22, "XL")], id: \.1) { val, label in
                        let active = abs(viewModel.notchSizeScale - val) < 0.03
                        Button {
                            viewModel.notchSizeScale = val
                        } label: {
                            Text(label)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 7))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Overall Scale")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(DashboardPalette.textSecondary)
                            Spacer()
                            Text("\(Int((viewModel.notchSizeScale * 100).rounded()))%")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                        }
                        Slider(
                            value: Binding(
                                get: { viewModel.notchSizeScale },
                                set: { viewModel.notchSizeScale = $0 }
                            ),
                            in: 0.85...1.25,
                            step: 0.02
                        )
                        .tint(DashboardPalette.forestGreen)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Extra Width")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(DashboardPalette.textSecondary)
                            Spacer()
                            let px = Int(viewModel.notchWidthPadding.rounded())
                            Text(px >= 0 ? "+\(px) px" : "\(px) px")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                        }
                        Slider(
                            value: Binding(
                                get: { viewModel.notchWidthPadding },
                                set: { viewModel.notchWidthPadding = $0 }
                            ),
                            in: -30...60,
                            step: 4
                        )
                        .tint(DashboardPalette.forestGreen)
                    }
                }
            }

            Divider().background(DashboardPalette.border)

            // 2. Retro Bar Style
            VStack(alignment: .leading, spacing: 6) {
                Text("Notch Bar Design")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 6)], alignment: .leading, spacing: 6) {
                    ForEach(NotchBarStyle.allCases.filter { $0 != .classic }) { style in
                        let active = viewModel.notchBarStyle == style
                        Button {
                            viewModel.notchBarStyle = style
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: style.symbol)
                                    .font(.system(size: 10.5, weight: .semibold))
                                Text(style.rawValue)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(active ? .black : DashboardPalette.textPrimary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 7))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: 580)
            }

            // 3. Notch Retro Accent Color
            HStack(spacing: 8) {
                Text("Notch Accent:")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                ForEach(NotchAccentTheme.allCases) { theme in
                    let active = viewModel.notchAccentTheme == theme
                    Button {
                        viewModel.notchAccentTheme = theme
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(theme.color)
                                .frame(width: 10, height: 10)
                                .overlay(Circle().stroke(Color.black.opacity(0.25), lineWidth: 0.8))
                            Text(theme.rawValue)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(active ? .black : DashboardPalette.textPrimary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(active ? DashboardPalette.textPrimary : DashboardPalette.subtleFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            // 4. Timer Number Font Style & Color
            HStack(spacing: 8) {
                Text("Timer Font:")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                ForEach(TimerFontStyle.allCases) { style in
                    let active = viewModel.timerFontStyle == style
                    Button {
                        viewModel.timerFontStyle = style
                    } label: {
                        Text(style.rawValue)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(active ? .white : DashboardPalette.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(active ? DashboardPalette.forestGreen : DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 7))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            HStack(spacing: 8) {
                Text("Timer Color:")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                ForEach(TimerNumberColor.allCases) { colorOption in
                    let active = viewModel.timerNumberColor == colorOption
                    Button {
                        viewModel.timerNumberColor = colorOption
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(colorOption.swatchColor)
                                .frame(width: 10, height: 10)
                                .overlay(Circle().stroke(Color.black.opacity(0.25), lineWidth: 0.8))
                            Text(colorOption.rawValue)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(active ? .black : DashboardPalette.textPrimary)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(active ? DashboardPalette.textPrimary : DashboardPalette.subtleFill, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            Divider().background(DashboardPalette.border)

            // 5. Screen Position / Edge Dock (Plus Free Drag Anywhere)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Notch Position (or drag the black bar anywhere on screen)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DashboardPalette.textPrimary)
                    Spacer()
                }
                HStack(spacing: 6) {
                    ForEach(NotchScreenPosition.allCases) { pos in
                        Button {
                            viewModel.onMoveNotchToPosition?(pos)
                        } label: {
                            Text(pos.rawValue)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(DashboardPalette.textPrimary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(DashboardPalette.subtleFill, in: RoundedRectangle(cornerRadius: 7))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(DashboardPalette.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
            }
        }
        .padding(20)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))
    }

    // MARK: - 10. Help Page

    private var helpPage: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Help & Tree Guide")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)
                Text("How your study sessions grow your forest.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(DashboardPalette.textSecondary)
            }

            HStack(spacing: 14) {
                treeGuideCard(.sprout, title: "Sprout", range: "Under 15m")
                treeGuideCard(.pine, title: "Pine", range: "15 – 29m")
                treeGuideCard(.oak, title: "Oak", range: "30 – 59m")
                treeGuideCard(.golden, title: "Golden Tree", range: "60m+")
            }
        }
    }

    private func treeGuideCard(_ species: TreeSpecies, title: String, range: String) -> some View {
        VStack(spacing: 10) {
            PixelTreeView(species: species, status: .completed, size: 46)
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(DashboardPalette.textPrimary)
            Text(range)
                .font(.system(size: 12))
                .foregroundStyle(DashboardPalette.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(DashboardPalette.border, lineWidth: 1))
    }

    // MARK: - Shared Controls & Session Editor Modal

    private var rangePickerBar: some View {
        HStack(spacing: 4) {
            ForEach(ForestRange.allCases) { range in
                let selected = viewModel.selectedRange == range
                Button {
                    viewModel.selectedRange = range
                } label: {
                    Text(range.rawValue)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(selected ? .white : DashboardPalette.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            selected ? DashboardPalette.forestGreen : DashboardPalette.cardBg,
                            in: RoundedRectangle(cornerRadius: 8)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(selected ? Color.clear : DashboardPalette.border, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var sessionEditorOverlay: some View {
        ZStack {
            Color.black.opacity(0.32)
                .ignoresSafeArea()
                .onTapGesture {
                    viewModel.isShowingSessionEditor = false
                }

            VStack(alignment: .leading, spacing: 14) {
                Text(viewModel.editingSessionID == nil ? "Add Custom Study Session" : "Edit Study Session")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(DashboardPalette.textPrimary)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Task / Title")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(DashboardPalette.textSecondary)
                    TextField(
                        "e.g., Polity Revision",
                        text: Binding(
                            get: { viewModel.editorTaskTitle },
                            set: { viewModel.editorTaskTitle = $0 }
                        )
                    )
                    .textFieldStyle(.plain)
                    .padding(9)
                    .background(DashboardPalette.mainBg, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1))
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tag")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(DashboardPalette.textSecondary)
                        TextField(
                            "Optional tag",
                            text: Binding(
                                get: { viewModel.editorTag },
                                set: { viewModel.editorTag = $0 }
                            )
                        )
                        .textFieldStyle(.plain)
                        .padding(9)
                        .background(DashboardPalette.mainBg, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Duration (minutes)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(DashboardPalette.textSecondary)
                        Stepper(
                            "\(viewModel.editorMinutes) min",
                            value: Binding(
                                get: { viewModel.editorMinutes },
                                set: { viewModel.editorMinutes = $0 }
                            ),
                            in: 1...600,
                            step: 5
                        )
                        .padding(6)
                        .background(DashboardPalette.mainBg, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1))
                    }
                }

                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Date & Time")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(DashboardPalette.textSecondary)
                        DatePicker(
                            "",
                            selection: Binding(
                                get: { viewModel.editorDate },
                                set: { viewModel.editorDate = $0 }
                            )
                        )
                        .labelsHidden()
                    }

                    Spacer()

                    Toggle(
                        "Completed Tree",
                        isOn: Binding(
                            get: { viewModel.editorCompleted },
                            set: { viewModel.editorCompleted = $0 }
                        )
                    )
                    .toggleStyle(.switch)
                }

                HStack {
                    Spacer()
                    Button("Cancel") {
                        viewModel.isShowingSessionEditor = false
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(DashboardPalette.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)

                    Button("Save Session") {
                        viewModel.saveSessionEditor()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(DashboardPalette.forestGreen, in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(22)
            .frame(width: 440)
            .background(DashboardPalette.cardBg, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DashboardPalette.border, lineWidth: 1.5))
            .shadow(color: .black.opacity(0.16), radius: 24, y: 10)
        }
    }

    // MARK: - Formatting & Helpers

    private func formattedHeaderDate(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "EEE, d MMM yyyy"
        if Calendar.current.isDateInToday(date) {
            return "Today · \(df.string(from: date))"
        } else if Calendar.current.isDateInYesterday(date) {
            return "Yesterday · \(df.string(from: date))"
        }
        return df.string(from: date)
    }

    private func formatSessionTimestamp(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "d MMM yyyy 'at' HH:mm"
        return df.string(from: date)
    }

    private func priorityColor(_ priority: TaskPriority) -> Color {
        switch priority {
        case .high: return Color(red: 0.86, green: 0.24, blue: 0.22)
        case .medium: return DashboardPalette.amberIcon
        case .normal: return DashboardPalette.textSecondary
        }
    }

    private func lightHeatmapColor(minutes: Int) -> Color {
        switch minutes {
        case 0: return Color.white.opacity(0.06)
        case 1...45: return Color(red: 0.20, green: 0.42, blue: 0.24)
        case 46...90: return Color(red: 0.30, green: 0.62, blue: 0.28)
        case 91...150: return Color(red: 0.42, green: 0.78, blue: 0.30)
        default: return DashboardPalette.forestGreen
        }
    }

    private func exportCSV() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "NotchSprout-StudyHistory.csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        if panel.runModal() == .OK, let url = panel.url {
            try? store.exportCSV().write(to: url, atomically: true, encoding: .utf8)
        }
    }

    private func exportJSON() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "NotchSprout-StudyHistory.json"
        panel.allowedContentTypes = [.json]
        if panel.runModal() == .OK, let url = panel.url, let data = store.exportJSONData() {
            try? data.write(to: url, options: .atomic)
        }
    }

    private func importJSON() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            _ = store.importSessions(from: url)
        }
    }
}

// MARK: - Window Controller

@MainActor
final class StudyForestWindowController {
    private var window: NSWindow?
    private let viewModel: TimerViewModel

    init(viewModel: TimerViewModel) {
        self.viewModel = viewModel
    }

    private var lastOpenedDayKey: String = ""

    func show() {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        let todayKey = df.string(from: Date())
        if lastOpenedDayKey != todayKey {
            lastOpenedDayKey = todayKey
            viewModel.selectedDashboardDate = Date()
        }
        if window == nil {
            let contentView = StudyForestView(viewModel: viewModel)
            let hosting = NSHostingController(rootView: contentView)
            let win = NSWindow(contentViewController: hosting)
            win.title = "Study Dashboard"
            win.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            win.titlebarAppearsTransparent = true
            win.titleVisibility = .hidden
            win.backgroundColor = NSColor(red: 0.045, green: 0.048, blue: 0.056, alpha: 1.0)
            win.setContentSize(NSSize(width: 1120, height: 760))
            win.center()
            win.isReleasedWhenClosed = false
            self.window = win
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
