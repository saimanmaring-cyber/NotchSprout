import AppKit
import SwiftUI

/// Design 2 — Liquid Glass Focus Stage (Adaptive Idle vs. Live Focus Mode) for the inner Main Focus tab:
/// - Adaptive Hero Stage:
///   - When Idle/Finished (Setup Mode): Clean large timer readout with -1m/+1m nudges, Start button, and recessed Focus/Break duration presets.
///   - When Running/Paused (Live Focus Mode): Presets fold away into a serene wide Live Session Card with animated companion orb, live timer, and a shimmering liquid progress bar.
/// - Compact Split Atmosphere Strip: Sound (with live dancing dots) + Notch Look side-by-side in one sleek 40pt glass dock.
/// - Middle Row: Interactive Today & 7-Day Weekly Analytics Card.
/// - Bottom Floating Glass Pill Bar: Settings, Analytics, PURE Streak + Pin, Coach, Snap, Quit.
struct NotchFocusLiquidStageView: View {
    var viewModel: TimerViewModel
    var onSnapToNotch: () -> Void

    private let limeAccent = Color(red: 0.55, green: 0.91, blue: 0.30)
    private let cyanAccent = Color(red: 0.40, green: 0.85, blue: 0.95)
    private let amberAccent = Color(red: 0.98, green: 0.66, blue: 0.22)
    private let mintAccent = Color(red: 0.44, green: 0.90, blue: 0.62)

    private var isLiveSession: Bool {
        viewModel.state == .running || viewModel.state == .paused
    }

    private var stageAccent: Color {
        if viewModel.isBreakMode { return cyanAccent }
        switch viewModel.state {
        case .running:  return limeAccent
        case .paused:   return amberAccent
        case .finished: return mintAccent
        case .idle:     return viewModel.notchAccentTheme.color
        }
    }

    private var playButtonTitle: String {
        switch viewModel.state {
        case .running:  return "Pause"
        case .paused:   return "Resume"
        case .finished: return "Restart"
        case .idle:     return "Start"
        }
    }

    private var activeTaskTitle: String {
        viewModel.studyStore.activeTask?.title ?? (viewModel.selectedTag.isEmpty ? "Deep Focus" : viewModel.selectedTag)
    }

    var body: some View {
        VStack(spacing: 7) {
            // 1. ADAPTIVE LIQUID GLASS HERO STAGE (Setup Mode <-> Live Focus Mode)
            heroLiquidStage
                .frame(height: 108)
                .padding(.horizontal, 12)
                .animation(.spring(response: 0.36, dampingFraction: 0.84), value: isLiveSession)

            // 2. COMPACT SPLIT ATMOSPHERE DOCK (Sound | Notch Look)
            compactAtmosphereBar
                .frame(height: 38)
                .padding(.horizontal, 12)

            // 3. INTERACTIVE TODAY & 7-DAY WEEKLY ANALYTICS CARD
            NotchProgressAnalyticsCard(
                store: viewModel.studyStore,
                coach: viewModel.coach,
                cardHeight: 152,
                onOpenSettings: {
                    viewModel.selectedDashboardNav = "Analytics"
                    withAnimation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14)) {
                        viewModel.activeNotchDrawer = 1
                    }
                }
            )
            .padding(.horizontal, 12)

            // 4. FLOATING GLASS FOOTER PILL BAR
            floatingFooterBar
                .padding(.horizontal, 12)
                .padding(.bottom, 6)
        }
        .padding(.top, 2)
    }

    // MARK: - Adaptive Hero Liquid Glass Stage
    private var heroLiquidStage: some View {
        ZStack {
            // Luminous Liquid Glass Backdrop
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            stageAccent.opacity(isLiveSession ? 0.11 : 0.06),
                            Color.white.opacity(0.04),
                            Color.black.opacity(0.28)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.24),
                                    stageAccent.opacity(isLiveSession ? 0.35 : 0.16),
                                    Color.white.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.85
                        )
                )

            if isLiveSession {
                liveFocusStageContent
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.97, anchor: .center)),
                        removal: .opacity.combined(with: .scale(scale: 0.97, anchor: .center))
                    ))
            } else {
                idleSetupStageContent
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.97, anchor: .center)),
                        removal: .opacity.combined(with: .scale(scale: 0.97, anchor: .center))
                    ))
            }
        }
    }

    // MARK: - Setup Mode (Idle / Finished)
    private var idleSetupStageContent: some View {
        VStack(spacing: 10) {
            // Top Row: Companion + Task | Hero Timer with -1m/+1m | Start Pill
            HStack(spacing: 10) {
                HStack(spacing: 7) {
                    ZStack {
                        Circle()
                            .fill(stageAccent.opacity(0.14))
                            .frame(width: 30, height: 30)
                        FocusCompanionView(
                            companion: viewModel.selectedCharacter,
                            state: viewModel.state,
                            progress: viewModel.progress,
                            size: 18
                        )
                    }

                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(viewModel.isBreakMode ? "BREAK SETUP" : "READY TO FOCUS")
                            .font(.system(size: 7.4, weight: .bold, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(stageAccent.opacity(0.90))
                        Text(activeTaskTitle)
                            .font(.system(size: 11.0, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: 168, alignment: .leading)

                Spacer(minLength: 4)

                // Center Hero Time Readout + Tactile -1m / +1m
                HStack(spacing: 7) {
                    Button {
                        viewModel.adjustMinutes(by: -1)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 9.0, weight: .bold))
                            .foregroundStyle(.white.opacity(0.74))
                            .frame(width: 22, height: 22)
                            .background(Color.white.opacity(0.09), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .help("-1 minute")

                    Text(viewModel.formattedTime)
                        .font(.system(size: 22.0, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.white)

                    Button {
                        viewModel.adjustMinutes(by: 1)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 9.0, weight: .bold))
                            .foregroundStyle(.white.opacity(0.74))
                            .frame(width: 22, height: 22)
                            .background(Color.white.opacity(0.09), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .help("+1 minute")
                }

                Spacer(minLength: 4)

                // Primary Start Button
                Button {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
                        viewModel.togglePlayPause()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 10.5, weight: .bold))
                        Text(playButtonTitle)
                            .font(.system(size: 11.8, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 7.5)
                    .background(viewModel.isBreakMode ? cyanAccent : limeAccent, in: Capsule())
                    .shadow(color: (viewModel.isBreakMode ? cyanAccent : limeAccent).opacity(0.38), radius: 8, y: 2)
                }
                .buttonStyle(.plain)
            }

            // Bottom Row: Sleek Liquid Glass Duration Presets + Focus/Break Toggle
            HStack(spacing: 4) {
                ForEach([5, 15, 25, 45, 60], id: \.self) { mins in
                    let isSelected = !viewModel.isBreakMode && viewModel.totalSeconds == mins * 60
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.84)) {
                            viewModel.setDuration(minutes: mins, isBreak: false)
                        }
                    } label: {
                        Text("\(mins) min")
                            .font(.system(size: 9.4, weight: isSelected ? .bold : .medium, design: .rounded))
                            .foregroundStyle(isSelected ? .black : .white.opacity(0.72))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4.5)
                            .background(
                                isSelected ? Color.white.opacity(0.95) : Color.clear,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }

                Rectangle()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 0.7, height: 14)
                    .padding(.horizontal, 2)

                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.84)) {
                        viewModel.setDuration(minutes: viewModel.shortBreakMinutes, isBreak: true)
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "cup.and.saucer.fill")
                            .font(.system(size: 8.2, weight: .semibold))
                        Text("Break")
                            .font(.system(size: 9.4, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(viewModel.isBreakMode ? .black : cyanAccent)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4.5)
                    .background(
                        viewModel.isBreakMode ? cyanAccent : cyanAccent.opacity(0.12),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(3)
            .background(Color.black.opacity(0.34), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 0.65))
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
    }

    // MARK: - Live Focus Mode (Running / Paused)
    private var liveFocusStageContent: some View {
        let isRunning = (viewModel.state == .running)
        let pct = Int((max(0.0, min(1.0, viewModel.progress)) * 100.0).rounded())

        return VStack(spacing: 11) {
            HStack(spacing: 10) {
                // Animated Companion Orb + Active Session Label
                HStack(spacing: 9) {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [stageAccent.opacity(0.28), stageAccent.opacity(0.04)],
                                    center: .center,
                                    startRadius: 2,
                                    endRadius: 20
                                )
                            )
                            .frame(width: 36, height: 36)
                            .overlay(Circle().strokeBorder(stageAccent.opacity(0.40), lineWidth: 0.8))

                        FocusCompanionView(
                            companion: viewModel.selectedCharacter,
                            state: viewModel.state,
                            progress: viewModel.progress,
                            size: 21
                        )
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4.5) {
                            Circle()
                                .fill(stageAccent)
                                .frame(width: 5.5, height: 5.5)
                                .shadow(color: stageAccent, radius: 3)
                            Text(viewModel.isBreakMode ? "BREAK IN PROGRESS" : (isRunning ? "DEEP FOCUS" : "PAUSED"))
                                .font(.system(size: 7.6, weight: .bold, design: .rounded))
                                .tracking(0.8)
                                .foregroundStyle(stageAccent)
                        }
                        Text(activeTaskTitle)
                            .font(.system(size: 11.8, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.95))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: 200, alignment: .leading)

                Spacer(minLength: 4)

                // Large Live Countdown Digits
                Text(viewModel.formattedTime)
                    .font(.system(size: 22.0, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.white)

                // Tactile Session Action Pills
                HStack(spacing: 5) {
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            viewModel.togglePlayPause()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: isRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: 9.8, weight: .bold))
                            Text(playButtonTitle)
                                .font(.system(size: 10.6, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6.5)
                        .background(isRunning ? amberAccent : limeAccent, in: Capsule())
                        .shadow(color: (isRunning ? amberAccent : limeAccent).opacity(0.32), radius: 6, y: 2)
                    }
                    .buttonStyle(.plain)

                    if viewModel.canFinishEarly {
                        Button {
                            viewModel.finishEarly()
                        } label: {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10.0, weight: .bold))
                                .foregroundStyle(limeAccent)
                                .frame(width: 26, height: 26)
                                .background(limeAccent.opacity(0.16), in: Circle())
                                .overlay(Circle().strokeBorder(limeAccent.opacity(0.42), lineWidth: 0.7))
                        }
                        .buttonStyle(.plain)
                        .help("Finish Early & Log Session")
                    }

                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                            viewModel.reset()
                        }
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 9.8, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.75))
                            .frame(width: 26, height: 26)
                            .background(Color.white.opacity(0.09), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Reset Timer")
                }
            }

            // Fluid Liquid Progress Bar with Shimmering Light Sheen + Quick -1m / +1m
            VStack(spacing: 4) {
                TimelineView(.animation(minimumInterval: isRunning ? (1.0 / 30.0) : 1.0)) { context in
                    let t = context.date.timeIntervalSinceReferenceDate
                    let shimmerPhase = CGFloat((t * 0.55).truncatingRemainder(dividingBy: 1.0))
                    let prog = max(0.02, min(1.0, viewModel.progress))

                    GeometryReader { geo in
                        let fillW = max(10, geo.size.width * prog)
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.black.opacity(0.38))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 0.6))

                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [stageAccent.opacity(0.72), stageAccent, Color.white.opacity(0.88)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: fillW)
                                .shadow(color: stageAccent.opacity(0.45), radius: 5, y: 0)
                                .overlay(
                                    Group {
                                        if isRunning {
                                            Capsule()
                                                .fill(
                                                    LinearGradient(
                                                        colors: [.clear, Color.white.opacity(0.45), .clear],
                                                        startPoint: .leading,
                                                        endPoint: .trailing
                                                    )
                                                )
                                                .frame(width: 44)
                                                .offset(x: (shimmerPhase * (fillW + 60)) - (fillW * 0.5) - 30)
                                        }
                                    }
                                    .clipShape(Capsule())
                                )
                                .animation(.spring(response: 0.35, dampingFraction: 0.86), value: prog)
                        }
                    }
                    .frame(height: 8.5)
                }

                HStack {
                    Text("\(pct)% complete")
                        .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                        .foregroundStyle(stageAccent.opacity(0.86))

                    Spacer()

                    HStack(spacing: 6) {
                        Button {
                            viewModel.adjustMinutes(by: -1)
                        } label: {
                            Text("-1m")
                                .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        .buttonStyle(.plain)

                        Text("·")
                            .foregroundStyle(.white.opacity(0.25))

                        Button {
                            viewModel.adjustMinutes(by: 1)
                        } label: {
                            Text("+1m")
                                .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
    }

    // MARK: - Compact Split Atmosphere Dock (Sound | Notch Look)
    private var compactAtmosphereBar: some View {
        HStack(spacing: 7) {
            // Left Half: Study Music
            HStack(spacing: 6) {
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                        viewModel.soundEnabled.toggle()
                    }
                } label: {
                    liveMiniEqualizer(isPlaying: viewModel.soundEnabled)
                }
                .buttonStyle(.plain)
                .help(viewModel.soundEnabled ? "Mute Study Music" : "Play Study Music")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 3.5) {
                        ForEach(AmbientSoundMode.allCases) { mode in
                            let active = viewModel.soundEnabled && viewModel.ambientMode == mode
                            Button {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                                    viewModel.ambientMode = mode
                                    if !viewModel.soundEnabled { viewModel.soundEnabled = true }
                                }
                            } label: {
                                Text(mode.rawValue)
                                    .font(.system(size: 8.4, weight: active ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(active ? .black : .white.opacity(0.68))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3.5)
                                    .background(active ? Color.white.opacity(0.94) : Color.white.opacity(0.06), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.65))

            // Right Half: Notch Look (Companions & Themes)
            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.system(size: 9.0, weight: .semibold))
                    .foregroundStyle(Color(red: 0.95, green: 0.88, blue: 0.66))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 3.5) {
                        ForEach(FocusCompanion.allCases) { char in
                            let selected = (viewModel.notchBarStyle == .classic && viewModel.selectedCharacter == char)
                            Button {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                                    viewModel.selectedCharacter = char
                                    viewModel.notchBarStyle = .classic
                                }
                            } label: {
                                HStack(spacing: 3) {
                                    FocusCompanionView(companion: char, state: .running, progress: 0.65, size: 10.5)
                                    Text(char.rawValue)
                                        .font(.system(size: 8.4, weight: selected ? .bold : .medium, design: .rounded))
                                }
                                .foregroundStyle(selected ? .black : .white.opacity(0.75))
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 3.5)
                                .background(selected ? limeAccent : Color.white.opacity(0.06), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }

                        ForEach(NotchBarStyle.allCases.filter { $0 != .classic }) { style in
                            let active = (viewModel.notchBarStyle == style)
                            Button {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                                    viewModel.notchBarStyle = style
                                }
                            } label: {
                                HStack(spacing: 3) {
                                    Image(systemName: style.symbol)
                                        .font(.system(size: 8.0, weight: .semibold))
                                    Text(style.rawValue)
                                        .font(.system(size: 8.4, weight: active ? .bold : .medium, design: .rounded))
                                }
                                .foregroundStyle(active ? .black : .white.opacity(0.74))
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 3.5)
                                .background(active ? Color(red: 0.95, green: 0.92, blue: 0.80) : Color.white.opacity(0.06), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.65))
        }
    }

    private func liveMiniEqualizer(isPlaying: Bool) -> some View {
        TimelineView(.animation(minimumInterval: isPlaying ? (1.0 / 24.0) : 1.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let speeds: [Double] = [5.0, 6.6, 5.7]
            let phases: [Double] = [0.0, 1.4, 2.5]

            HStack(alignment: .bottom, spacing: 1.8) {
                ForEach(0..<3, id: \.self) { i in
                    let wave = isPlaying ? (0.30 + 0.70 * abs(sin(t * speeds[i] + phases[i]))) : 0.24
                    Capsule()
                        .fill(isPlaying ? limeAccent : Color.white.opacity(0.32))
                        .frame(width: 2.3, height: max(3.0, CGFloat(wave) * 12.0))
                }
            }
            .frame(width: 14, height: 14, alignment: .bottom)
            .padding(4)
            .background(isPlaying ? limeAccent.opacity(0.14) : Color.white.opacity(0.07), in: Circle())
        }
    }

    // MARK: - Floating Liquid Glass Bottom Pill Bar
    private var floatingFooterBar: some View {
        HStack(spacing: 6) {
            Button {
                viewModel.selectedDashboardNav = "Settings"
                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    viewModel.activeNotchDrawer = 1
                }
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 10.2, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.76))
                    .frame(width: 22, height: 20)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .help("All Notch & Study Settings")

            Button {
                viewModel.selectedDashboardNav = "Analytics"
                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    viewModel.activeNotchDrawer = 1
                }
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.system(size: 8.2, weight: .bold))
                    Text("Analytics")
                        .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(.white.opacity(0.88))
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3.5)
                .background(Color.white.opacity(0.08), in: Capsule())
            }
            .buttonStyle(.plain)

            HStack(spacing: 3) {
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        viewModel.portal.activePage = .pure
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 8.0, weight: .bold))
                            .foregroundStyle(mintAccent)
                        Text(viewModel.portal.pure.isPrivacyMasked ? "••:••" : PureRecoveryStore.formatLiveClock(viewModel.portal.pure.secondsSinceLastRelapse))
                            .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(mintAccent)
                    }
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.portal.pure.showStreakOnNotch.toggle()
                } label: {
                    Image(systemName: viewModel.portal.pure.showStreakOnNotch ? "pin.fill" : "pin.slash")
                        .font(.system(size: 7.2, weight: .bold))
                        .foregroundStyle(viewModel.portal.pure.showStreakOnNotch ? mintAccent : .white.opacity(0.40))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 3.5)
            .background(mintAccent.opacity(0.12), in: Capsule())

            Spacer(minLength: 4)

            Button {
                viewModel.coach.isCoachEnabled.toggle()
            } label: {
                HStack(spacing: 3) {
                    Circle()
                        .fill(viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72) : Color.white.opacity(0.25))
                        .frame(width: 4.5, height: 4.5)
                    Text("Coach")
                        .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72) : .white.opacity(0.46))
                .padding(.horizontal, 7)
                .padding(.vertical, 3.5)
                .background(viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72).opacity(0.13) : Color.white.opacity(0.06), in: Capsule())
            }
            .buttonStyle(.plain)

            Spacer(minLength: 4)

            Button {
                onSnapToNotch()
            } label: {
                Text("Snap")
                    .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.54))
            }
            .buttonStyle(.plain)

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Text("Quit")
                    .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 1.0, green: 0.40, blue: 0.36).opacity(0.85))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.035), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6))
    }
}
