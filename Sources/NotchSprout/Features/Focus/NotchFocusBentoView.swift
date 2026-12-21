import AppKit
import SwiftUI

/// Design 1 — Apple Alcove Bento (Two-Column Split Cockpit) for the inner Main Focus tab:
/// - Left Bento Tile: Hero Focus Dial with animated breathing glow ring, active task, Start/Pause/Reset/Finish, -1m/+1m nudges, and tactile duration presets.
/// - Right Bento Tile: Live Atmosphere & Sound with animated dancing equalizer bars, Study Music strip, and Notch Look theme switcher.
/// - Middle Row: Interactive Today & 7-Day Weekly Analytics Card.
/// - Bottom Dock: Grouped glass utility strip (Settings, Analytics, PURE Streak + Pin, Coach, Snap, Quit).
struct NotchFocusBentoView: View {
    var viewModel: TimerViewModel
    var onSnapToNotch: () -> Void

    private let limeAccent = Color(red: 0.55, green: 0.91, blue: 0.30)
    private let cyanAccent = Color(red: 0.40, green: 0.85, blue: 0.95)
    private let amberAccent = Color(red: 0.98, green: 0.66, blue: 0.22)
    private let mintAccent = Color(red: 0.44, green: 0.90, blue: 0.62)

    private var playButtonTitle: String {
        switch viewModel.state {
        case .running:  return "Pause"
        case .paused:   return "Resume"
        case .finished: return "Restart"
        case .idle:     return "Start"
        }
    }

    private var statusBadgeText: String {
        if viewModel.isBreakMode { return "BREAK" }
        switch viewModel.state {
        case .running:  return "FOCUS"
        case .paused:   return "PAUSED"
        case .finished: return "DONE"
        case .idle:     return "READY"
        }
    }

    private var dialAccentColor: Color {
        if viewModel.isBreakMode { return cyanAccent }
        switch viewModel.state {
        case .running:  return limeAccent
        case .paused:   return amberAccent
        case .finished: return mintAccent
        case .idle:     return viewModel.notchAccentTheme.color
        }
    }

    private var activeLookName: String {
        if viewModel.notchBarStyle == .classic {
            return viewModel.selectedCharacter.rawValue
        }
        return viewModel.notchBarStyle.rawValue
    }

    var body: some View {
        VStack(spacing: 7) {
            // TOP BENTO ROW: Left Hero Focus Dial + Right Live Atmosphere & Sound
            HStack(spacing: 8) {
                heroFocusTile
                atmosphereAndLookTile
            }
            .frame(height: 152)
            .padding(.horizontal, 12)

            // MIDDLE ROW: Today & 7-Day Interactive Progress Analytics Card
            NotchProgressAnalyticsCard(
                store: viewModel.studyStore,
                coach: viewModel.coach,
                cardHeight: 150,
                onOpenSettings: {
                    viewModel.selectedDashboardNav = "Analytics"
                    withAnimation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14)) {
                        viewModel.activeNotchDrawer = 1
                    }
                }
            )
            .padding(.horizontal, 12)

            // BOTTOM DOCK: Clean grouped Apple-style glass utility bar
            groupedFooterDock
                .padding(.horizontal, 12)
                .padding(.bottom, 6)
        }
        .padding(.top, 2)
    }

    // MARK: - Left Bento Tile: Hero Focus Dial + Controls + Presets
    private var heroFocusTile: some View {
        let isRunning = (viewModel.state == .running)
        let activeTaskTitle = viewModel.studyStore.activeTask?.title ?? (viewModel.selectedTag.isEmpty ? "Deep Focus" : viewModel.selectedTag)

        return VStack(spacing: 8) {
            HStack(spacing: 11) {
                // Live Breathing Circular Progress Ring
                TimelineView(.animation(minimumInterval: isRunning ? (1.0 / 30.0) : 0.6)) { context in
                    let t = context.date.timeIntervalSinceReferenceDate
                    let breathe = isRunning ? (0.5 + 0.5 * sin(t * 2.4)) : 0.0
                    let prog = max(0.0, min(1.0, viewModel.progress))
                    let displayArc = (viewModel.state == .idle && prog <= 0.001) ? 1.0 : max(0.02, prog)
                    let tipAngle = Angle.degrees(-90.0 + displayArc * 360.0)
                    let radius: CGFloat = 31

                    ZStack {
                        // Subtle breathing ambient halo while running
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        dialAccentColor.opacity(isRunning ? (0.14 + 0.10 * breathe) : 0.07),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 6,
                                    endRadius: 38
                                )
                            )
                            .frame(width: 74, height: 74)

                        // Recessed track ring
                        Circle()
                            .stroke(Color.white.opacity(0.09), lineWidth: 4.2)
                            .frame(width: radius * 2, height: radius * 2)

                        // Active luminous progress arc
                        Circle()
                            .trim(from: 0, to: displayArc)
                            .stroke(
                                AngularGradient(
                                    gradient: Gradient(colors: [
                                        dialAccentColor.opacity(0.55),
                                        dialAccentColor,
                                        Color.white.opacity(0.92)
                                    ]),
                                    center: .center,
                                    startAngle: .degrees(0),
                                    endAngle: .degrees(360)
                                ),
                                style: StrokeStyle(lineWidth: 4.2, lineCap: .round)
                            )
                            .frame(width: radius * 2, height: radius * 2)
                            .rotationEffect(.degrees(-90))
                            .shadow(color: dialAccentColor.opacity(isRunning ? 0.55 : 0.20), radius: isRunning ? 6 : 2)
                            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: displayArc)

                        // Glowing head dot on active progress tip
                        if viewModel.state != .idle {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 4.5, height: 4.5)
                                .shadow(color: dialAccentColor, radius: 4)
                                .offset(
                                    x: cos(tipAngle.radians) * radius,
                                    y: sin(tipAngle.radians) * radius
                                )
                        }

                        // Center live time + status label
                        VStack(spacing: 1) {
                            Text(viewModel.formattedTime)
                                .font(.system(size: 13.0, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                            Text(statusBadgeText)
                                .font(.system(size: 6.8, weight: .bold, design: .rounded))
                                .tracking(0.8)
                                .foregroundStyle(dialAccentColor.opacity(0.92))
                        }
                    }
                    .frame(width: 70, height: 70)
                }

                // Right column inside Hero Tile: Active Task + Play/Pause + Nudges
                VStack(alignment: .leading, spacing: 7) {
                    // Active Task Pill
                    HStack(spacing: 5) {
                        FocusCompanionView(
                            companion: viewModel.selectedCharacter,
                            state: viewModel.state,
                            progress: viewModel.progress,
                            size: 14
                        )
                        Text(activeTaskTitle)
                            .font(.system(size: 10.2, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.90))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.06), in: Capsule())

                    // Hero Primary Action Row (Start/Pause + Reset + Finish Early)
                    HStack(spacing: 5) {
                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                viewModel.togglePlayPause()
                            }
                        } label: {
                            HStack(spacing: 4.5) {
                                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                                    .font(.system(size: 10.0, weight: .bold))
                                Text(playButtonTitle)
                                    .font(.system(size: 11.2, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(.black)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 6)
                            .background(
                                isRunning ? amberAccent : limeAccent,
                                in: Capsule()
                            )
                            .shadow(color: (isRunning ? amberAccent : limeAccent).opacity(0.32), radius: 6, y: 2)
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                                viewModel.reset()
                            }
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10.0, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.76))
                                .frame(width: 24, height: 24)
                                .background(Color.white.opacity(0.09), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .help("Reset Timer")

                        if viewModel.canFinishEarly {
                            Button {
                                viewModel.finishEarly()
                            } label: {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10.0, weight: .bold))
                                    .foregroundStyle(limeAccent)
                                    .frame(width: 24, height: 24)
                                    .background(limeAccent.opacity(0.16), in: Circle())
                                    .overlay(Circle().strokeBorder(limeAccent.opacity(0.40), lineWidth: 0.7))
                            }
                            .buttonStyle(.plain)
                            .help("Finish Early & Log Session")
                        }
                    }

                    // Tactile -1m / +1m micro-adjustments
                    HStack(spacing: 5) {
                        Button {
                            viewModel.adjustMinutes(by: -1)
                        } label: {
                            Text("-1m")
                                .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.68))
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.07), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.adjustMinutes(by: 1)
                        } label: {
                            Text("+1m")
                                .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.68))
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.07), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Recessed Tactile Duration Presets + Break Strip
            HStack(spacing: 3) {
                ForEach([5, 15, 25, 45, 60], id: \.self) { mins in
                    let isSelected = !viewModel.isBreakMode && viewModel.totalSeconds == mins * 60
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.84)) {
                            viewModel.setDuration(minutes: mins, isBreak: false)
                        }
                    } label: {
                        Text("\(mins)m")
                            .font(.system(size: 9.2, weight: isSelected ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(isSelected ? .black : .white.opacity(0.72))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .background(
                                isSelected ? Color.white.opacity(0.95) : Color.clear,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.84)) {
                        viewModel.setDuration(minutes: viewModel.shortBreakMinutes, isBreak: true)
                    }
                } label: {
                    Text("Break")
                        .font(.system(size: 9.2, weight: .bold, design: .rounded))
                        .foregroundStyle(viewModel.isBreakMode ? .black : cyanAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            viewModel.isBreakMode ? cyanAccent : cyanAccent.opacity(0.11),
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(3)
            .background(Color.black.opacity(0.35), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.07), lineWidth: 0.6))
        }
        .padding(11)
        .frame(width: 266)
        .frame(maxHeight: .infinity)
        .background(bentoCardBackground(accent: dialAccentColor))
    }

    // MARK: - Right Bento Tile: Live Study Music Equalizer + Notch Look
    private var atmosphereAndLookTile: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Section 1: Live Study Music with Animated Equalizer Bars
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    liveEqualizerBars(isPlaying: viewModel.soundEnabled)

                    VStack(alignment: .leading, spacing: 0.5) {
                        Text("SOUND")
                            .font(.system(size: 7.4, weight: .bold, design: .rounded))
                            .tracking(0.7)
                            .foregroundStyle(.white.opacity(0.42))
                        Text(viewModel.soundEnabled ? viewModel.ambientMode.rawValue : "Muted")
                            .font(.system(size: 10.2, weight: .semibold, design: .rounded))
                            .foregroundStyle(viewModel.soundEnabled ? .white.opacity(0.92) : .white.opacity(0.45))
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.84)) {
                            viewModel.soundEnabled.toggle()
                        }
                    } label: {
                        Image(systemName: viewModel.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .font(.system(size: 9.4, weight: .semibold))
                            .foregroundStyle(viewModel.soundEnabled ? .black : .white.opacity(0.55))
                            .frame(width: 24, height: 20)
                            .background(
                                viewModel.soundEnabled ? limeAccent : Color.white.opacity(0.09),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                    .help(viewModel.soundEnabled ? "Mute Study Music" : "Play Study Music")
                }

                // Ambient Sound Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(AmbientSoundMode.allCases) { mode in
                            let active = viewModel.soundEnabled && viewModel.ambientMode == mode
                            Button {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                                    viewModel.ambientMode = mode
                                    if !viewModel.soundEnabled {
                                        viewModel.soundEnabled = true
                                    }
                                }
                            } label: {
                                Text(mode.rawValue)
                                    .font(.system(size: 8.6, weight: active ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(active ? .black : .white.opacity(0.70))
                                    .padding(.horizontal, 7.5)
                                    .padding(.vertical, 3.5)
                                    .background(
                                        active ? Color.white.opacity(0.94) : Color.white.opacity(0.07),
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(height: 22)
                .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            }

            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 0.65)

            // Section 2: Notch Look (Companions + Retro/Theme Styles)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(Color(red: 0.95, green: 0.88, blue: 0.66))
                    Text("NOTCH LOOK")
                        .font(.system(size: 7.4, weight: .bold, design: .rounded))
                        .tracking(0.7)
                        .foregroundStyle(.white.opacity(0.42))
                    Spacer()
                    Text(activeLookName)
                        .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.78))
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.07), in: Capsule())
                        .lineLimit(1)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4.5) {
                        ForEach(FocusCompanion.allCases) { char in
                            let selected = (viewModel.notchBarStyle == .classic && viewModel.selectedCharacter == char)
                            Button {
                                withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                                    viewModel.selectedCharacter = char
                                    viewModel.notchBarStyle = .classic
                                }
                            } label: {
                                HStack(spacing: 3.5) {
                                    FocusCompanionView(companion: char, state: .running, progress: 0.65, size: 11.5)
                                    Text(char.rawValue)
                                        .font(.system(size: 8.8, weight: selected ? .bold : .medium, design: .rounded))
                                }
                                .foregroundStyle(selected ? .black : .white.opacity(0.78))
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3.5)
                                .background(
                                    selected ? limeAccent : Color.white.opacity(0.07),
                                    in: Capsule()
                                )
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
                                HStack(spacing: 3.5) {
                                    Image(systemName: style.symbol)
                                        .font(.system(size: 8.2, weight: .semibold))
                                    Text(style.rawValue)
                                        .font(.system(size: 8.8, weight: active ? .bold : .medium, design: .rounded))
                                }
                                .foregroundStyle(active ? .black : .white.opacity(0.76))
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3.5)
                                .background(
                                    active ? Color(red: 0.95, green: 0.92, blue: 0.80) : Color.white.opacity(0.07),
                                    in: Capsule()
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(height: 23)
                .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(bentoCardBackground(accent: viewModel.soundEnabled ? limeAccent : Color.white))
    }

    /// Animated 4-bar Alcove-style audio equalizer that dances smoothly when study music is playing
    /// and settles into calm low dots when muted.
    private func liveEqualizerBars(isPlaying: Bool) -> some View {
        TimelineView(.animation(minimumInterval: isPlaying ? (1.0 / 24.0) : 1.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let speeds: [Double] = [4.8, 6.2, 5.4, 7.1]
            let phases: [Double] = [0.0, 1.3, 2.6, 0.7]

            HStack(alignment: .bottom, spacing: 2.2) {
                ForEach(0..<4, id: \.self) { i in
                    let wave = isPlaying ? (0.28 + 0.72 * abs(sin(t * speeds[i] + phases[i]))) : 0.22
                    Capsule()
                        .fill(isPlaying ? limeAccent : Color.white.opacity(0.28))
                        .frame(width: 2.6, height: max(3.5, CGFloat(wave) * 15.0))
                }
            }
            .frame(width: 18, height: 16, alignment: .bottom)
            .padding(4)
            .background(
                (isPlaying ? limeAccent.opacity(0.14) : Color.white.opacity(0.06)),
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
        }
    }

    /// Translucent dark Apple-glass Bento card with a whisper-thin luminous top rim.
    private func bentoCardBackground(accent: Color) -> some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.065),
                        Color.white.opacity(0.032)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                accent.opacity(0.24),
                                Color.white.opacity(0.09),
                                Color.white.opacity(0.04)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
    }

    // MARK: - Bottom Grouped Utility Dock
    private var groupedFooterDock: some View {
        HStack(spacing: 6) {
            // Left Group: Settings, Analytics, PURE Streak + Pin
            HStack(spacing: 4.5) {
                Button {
                    viewModel.selectedDashboardNav = "Settings"
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        viewModel.activeNotchDrawer = 1
                    }
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 10.2, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.78))
                        .frame(width: 23, height: 22)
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
                    HStack(spacing: 3.5) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 8.2, weight: .bold))
                        Text("Analytics")
                            .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.88))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.08), in: Capsule())
                }
                .buttonStyle(.plain)
                .help("Open Full Study Analytics")

                // Live PURE Streak + Pin
                HStack(spacing: 3.5) {
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                            viewModel.portal.activePage = .pure
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 8.2, weight: .bold))
                                .foregroundStyle(mintAccent)
                            Text(viewModel.portal.pure.isPrivacyMasked ? "••:••" : PureRecoveryStore.formatLiveClock(viewModel.portal.pure.secondsSinceLastRelapse))
                                .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(mintAccent)
                        }
                    }
                    .buttonStyle(.plain)
                    .help("Current PURE Streak · Tap to open PURE")

                    Button {
                        viewModel.portal.pure.showStreakOnNotch.toggle()
                    } label: {
                        Image(systemName: viewModel.portal.pure.showStreakOnNotch ? "pin.fill" : "pin.slash")
                            .font(.system(size: 7.2, weight: .bold))
                            .foregroundStyle(viewModel.portal.pure.showStreakOnNotch ? mintAccent : .white.opacity(0.40))
                    }
                    .buttonStyle(.plain)
                    .help(viewModel.portal.pure.showStreakOnNotch ? "Pinned to collapsed notch (tap to hide)" : "Pin streak to collapsed notch")
                }
                .padding(.horizontal, 7.5)
                .padding(.vertical, 4)
                .background(mintAccent.opacity(0.12), in: Capsule())
                .overlay(Capsule().strokeBorder(mintAccent.opacity(0.22), lineWidth: 0.6))
            }

            Spacer(minLength: 4)

            // Center Group: Coach Shield with Live Status Dot
            HStack(spacing: 4.5) {
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                        viewModel.coach.isCoachEnabled.toggle()
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Circle()
                            .fill(viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72) : Color.white.opacity(0.25))
                            .frame(width: 4.5, height: 4.5)
                        Text("Coach")
                            .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72) : .white.opacity(0.48))
                    .padding(.horizontal, 7.5)
                    .padding(.vertical, 4)
                    .background(
                        viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72).opacity(0.13) : Color.white.opacity(0.06),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
                .help("Toggle Distraction Accountability Coach")
            }

            Spacer(minLength: 4)

            // Right Group: Snap & Quit
            HStack(spacing: 6) {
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
        }
    }
}
