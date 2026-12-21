import AppKit
import SwiftUI

/// Design 4 — Smart Compact Hub (Keep Everything 1-Tap, Zero Clutter, Maximum Analytics Breathing Room)
/// for the inner Main Focus tab:
/// - Unified Top Action Card: Combines active task, live timer/nudges, bold Start/Pause/Reset/Finish,
///   and duration presets + Break inside one cohesive dark-glass card with a live bottom progress line.
/// - Merged Switchable Atmosphere Bar: Single-row capsule that smoothly flips horizontally between
///   full-width Study Music (with live equalizer dots) and full-width Notch Look themes.
/// - Extra-Breathable Analytics Card: Tall 184pt Today & 7-Day interactive chart using the saved space.
/// - Refined 3-Group Footer: Tools on the left, Coach shield in the center, Snap/Quit on the right.
struct NotchFocusCompactHubView: View {
    var viewModel: TimerViewModel
    var onSnapToNotch: () -> Void

    private let limeAccent = Color(red: 0.55, green: 0.91, blue: 0.30)
    private let cyanAccent = Color(red: 0.40, green: 0.85, blue: 0.95)
    private let amberAccent = Color(red: 0.98, green: 0.66, blue: 0.22)
    private let mintAccent = Color(red: 0.44, green: 0.90, blue: 0.62)

    private var isRunning: Bool { viewModel.state == .running }

    private var cardAccent: Color {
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
            // 1. UNIFIED TOP ACTION CARD (Controls + Presets in one cohesive glass card)
            unifiedActionCard
                .frame(height: 82)
                .padding(.horizontal, 12)

            // 2. MERGED SWITCHABLE ATMOSPHERE BAR (Sound <-> Look with smooth horizontal slide)
            mergedAtmosphereBar
                .frame(height: 36)
                .padding(.horizontal, 12)

            // 3. EXTRA-BREATHABLE TODAY & 7-DAY WEEKLY ANALYTICS CARD (184pt!)
            NotchProgressAnalyticsCard(
                store: viewModel.studyStore,
                coach: viewModel.coach,
                cardHeight: 184,
                onOpenSettings: {
                    viewModel.selectedDashboardNav = "Analytics"
                    withAnimation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14)) {
                        viewModel.activeNotchDrawer = 1
                    }
                }
            )
            .padding(.horizontal, 12)

            // 4. REFINED 3-GROUP FOOTER
            refinedFooterBar
                .padding(.horizontal, 12)
                .padding(.bottom, 6)
        }
        .padding(.top, 2)
    }

    // MARK: - Unified Top Action Card
    private var unifiedActionCard: some View {
        let prog = max(0.0, min(1.0, viewModel.progress))

        return ZStack(alignment: .bottom) {
            VStack(spacing: 8) {
                // Row 1: Companion + Active Task | -1m Start/Pause Reset Finish +1m
                HStack(spacing: 6) {
                    HStack(spacing: 5.5) {
                        FocusCompanionView(
                            companion: viewModel.selectedCharacter,
                            state: viewModel.state,
                            progress: viewModel.progress,
                            size: 16
                        )
                        Text(activeTaskTitle)
                            .font(.system(size: 10.6, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: 168, alignment: .leading)

                    Spacer(minLength: 4)

                    // Tactile Timer Controls Cluster
                    HStack(spacing: 5) {
                        Button {
                            viewModel.adjustMinutes(by: -1)
                        } label: {
                            Text("-1m")
                                .font(.system(size: 9.2, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.76))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4.5)
                                .background(Color.white.opacity(0.09), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                                viewModel.togglePlayPause()
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                                    .font(.system(size: 10.2, weight: .bold))
                                Text(playButtonTitle)
                                    .font(.system(size: 11.4, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(.black)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 5.5)
                            .background(isRunning ? amberAccent : limeAccent, in: Capsule())
                            .shadow(color: (isRunning ? amberAccent : limeAccent).opacity(0.32), radius: 6, y: 2)
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                                viewModel.reset()
                            }
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10.0, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.78))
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
                                    .font(.system(size: 9.8, weight: .bold))
                                    .foregroundStyle(limeAccent)
                                    .frame(width: 24, height: 24)
                                    .background(limeAccent.opacity(0.16), in: Circle())
                                    .overlay(Circle().strokeBorder(limeAccent.opacity(0.42), lineWidth: 0.7))
                            }
                            .buttonStyle(.plain)
                            .help("Finish Early & Log Session")
                        }

                        Button {
                            viewModel.adjustMinutes(by: 1)
                        } label: {
                            Text("+1m")
                                .font(.system(size: 9.2, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.76))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4.5)
                                .background(Color.white.opacity(0.09), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Row 2: Crisp Full-Width Presets + Break Strip
                HStack(spacing: 4) {
                    ForEach([5, 15, 25, 45, 60], id: \.self) { mins in
                        let isSelected = !viewModel.isBreakMode && viewModel.totalSeconds == mins * 60
                        Button {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                                viewModel.setDuration(minutes: mins, isBreak: false)
                            }
                        } label: {
                            Text("\(mins)m")
                                .font(.system(size: 9.4, weight: isSelected ? .bold : .medium, design: .monospaced))
                                .foregroundStyle(isSelected ? .black : .white.opacity(0.76))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 3.8)
                                .background(
                                    isSelected ? Color.white.opacity(0.95) : Color.white.opacity(0.06),
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                            viewModel.setDuration(minutes: viewModel.shortBreakMinutes, isBreak: true)
                        }
                    } label: {
                        HStack(spacing: 3.5) {
                            Image(systemName: "cup.and.saucer.fill")
                                .font(.system(size: 8.0, weight: .semibold))
                            Text("Break")
                                .font(.system(size: 9.4, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(viewModel.isBreakMode ? .black : cyanAccent)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 3.8)
                        .background(
                            viewModel.isBreakMode ? cyanAccent : cyanAccent.opacity(0.11),
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            // Whisper-thin live progress line hugging the bottom of the card while running/paused
            if viewModel.state == .running || viewModel.state == .paused {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white.opacity(0.06))
                        Rectangle()
                            .fill(cardAccent)
                            .frame(width: max(6, geo.size.width * prog))
                            .shadow(color: cardAccent.opacity(0.65), radius: 3)
                            .animation(.spring(response: 0.35, dampingFraction: 0.86), value: prog)
                    }
                }
                .frame(height: 2.5)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.068), Color.white.opacity(0.032)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [cardAccent.opacity(0.24), Color.white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
    }

    // MARK: - Merged Switchable Atmosphere Bar (Sound <-> Look)
    private var mergedAtmosphereBar: some View {
        let isSoundTab = (viewModel.focusHubAtmosphereTab == 0)

        return HStack(spacing: 8) {
            // Compact 1-tap Segmented Switch (Sound | Look)
            HStack(spacing: 2) {
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                        viewModel.focusHubAtmosphereTab = 0
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "music.note")
                            .font(.system(size: 8.2, weight: .bold))
                        Text("Sound")
                            .font(.system(size: 8.6, weight: isSoundTab ? .bold : .medium, design: .rounded))
                    }
                    .foregroundStyle(isSoundTab ? .black : .white.opacity(0.62))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(isSoundTab ? Color.white.opacity(0.94) : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                        viewModel.focusHubAtmosphereTab = 1
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 8.2, weight: .bold))
                        Text("Look")
                            .font(.system(size: 8.6, weight: !isSoundTab ? .bold : .medium, design: .rounded))
                    }
                    .foregroundStyle(!isSoundTab ? .black : .white.opacity(0.62))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(!isSoundTab ? Color.white.opacity(0.94) : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(2.5)
            .background(Color.black.opacity(0.32), in: Capsule())

            // Full-Width Sliding Content Area (Sound Strip OR Notch Look Strip)
            ZStack {
                if isSoundTab {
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
                            HStack(spacing: 4) {
                                ForEach(AmbientSoundMode.allCases) { mode in
                                    let active = viewModel.soundEnabled && viewModel.ambientMode == mode
                                    Button {
                                        withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                                            viewModel.ambientMode = mode
                                            if !viewModel.soundEnabled { viewModel.soundEnabled = true }
                                        }
                                    } label: {
                                        Text(mode.rawValue)
                                            .font(.system(size: 8.6, weight: active ? .bold : .medium, design: .rounded))
                                            .foregroundStyle(active ? .black : .white.opacity(0.74))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3.5)
                                            .background(
                                                active ? limeAccent : Color.white.opacity(0.07),
                                                in: Capsule()
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
                    }
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                } else {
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
                                        FocusCompanionView(companion: char, state: .running, progress: 0.65, size: 11)
                                        Text(char.rawValue)
                                            .font(.system(size: 8.6, weight: selected ? .bold : .medium, design: .rounded))
                                    }
                                    .foregroundStyle(selected ? .black : .white.opacity(0.78))
                                    .padding(.horizontal, 7.5)
                                    .padding(.vertical, 3.5)
                                    .background(selected ? limeAccent : Color.white.opacity(0.07), in: Capsule())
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
                                            .font(.system(size: 8.6, weight: active ? .bold : .medium, design: .rounded))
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
                    .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))
                }
            }
            .clipped()
            .animation(.spring(response: 0.30, dampingFraction: 0.85), value: isSoundTab)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.045), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 0.65))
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
                        .frame(width: 2.2, height: max(3.0, CGFloat(wave) * 11.5))
                }
            }
            .frame(width: 14, height: 13, alignment: .bottom)
            .padding(4)
            .background(isPlaying ? limeAccent.opacity(0.14) : Color.white.opacity(0.07), in: Circle())
        }
    }

    // MARK: - Refined 3-Group Footer
    private var refinedFooterBar: some View {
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
                        .foregroundStyle(.white.opacity(0.76))
                        .frame(width: 22, height: 21)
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
                    .padding(.vertical, 3.8)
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
                .padding(.vertical, 3.8)
                .background(mintAccent.opacity(0.12), in: Capsule())
            }

            Spacer(minLength: 4)

            // Center Group: Coach Guard
            HStack(spacing: 4.5) {
                Button {
                    viewModel.coach.isCoachEnabled.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "shield.checkered")
                            .font(.system(size: 8.0, weight: .bold))
                        Text("Coach")
                            .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72) : .white.opacity(0.45))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.8)
                    .background(
                        viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72).opacity(0.14) : Color.white.opacity(0.06),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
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
