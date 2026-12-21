import SwiftUI

/// Science-backed recovery break modes tailored to focus intensity and session length.
enum SmartBreakMode: String, CaseIterable, Identifiable {
    case memoryLockIn = "Memory"
    case bodyEyeReset = "Move & Eyes"
    case deepRecharge = "Deep Rest"

    var id: String { rawValue }

    var fullTitle: String {
        switch self {
        case .memoryLockIn: return "Memory Lock-In"
        case .bodyEyeReset: return "Move & Eye Reset"
        case .deepRecharge: return "Deep Recharge"
        }
    }

    var symbol: String {
        switch self {
        case .memoryLockIn: return "brain.head.profile"
        case .bodyEyeReset: return "figure.walk"
        case .deepRecharge: return "moon.stars.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .memoryLockIn: return Color(red: 0.42, green: 0.88, blue: 0.98)
        case .bodyEyeReset: return Color(red: 0.44, green: 0.92, blue: 0.68)
        case .deepRecharge: return Color(red: 0.64, green: 0.72, blue: 1.00)
        }
    }

    var shortGuidance: String {
        switch self {
        case .memoryLockIn:
            return "Close your eyes or gaze far away — skip the phone so your brain locks in what you just studied."
        case .bodyEyeReset:
            return "Stand up, drink water, roll your shoulders, and look 20 ft out a window."
        case .deepRecharge:
            return "Lean back, drop your shoulders, and follow the slow sigh to clear mental fog."
        }
    }

    var rotatingCues: [String] {
        switch self {
        case .memoryLockIn:
            return [
                "Hands off the phone — quiet rest replays new memories",
                "Soften your gaze on a distant wall or close your eyes",
                "Let your mind wander freely without new input"
            ]
        case .bodyEyeReset:
            return [
                "Stand up and take a sip of water",
                "Look 20 ft out a window to relax your eye muscles",
                "Roll your shoulders back and unclench your jaw",
                "Walk around the room for a minute — skip the phone"
            ]
        case .deepRecharge:
            return [
                "Lean back and let your forehead & jaw soften",
                "Double-inhale gently through your nose, long slow exhale",
                "Zero screens — deep rest restores clarity without grogginess"
            ]
        }
    }

    /// Adaptive science-backed break duration based on completed focus minutes and session cycle.
    /// Scales roughly ~22% of completed study time (e.g. 25m -> 5m, 45m -> 10m, 60m -> 15m),
    /// with a full Long Recharge Break every 4th completed session.
    static func recommendedMinutes(
        forFocusMinutes focusMins: Int,
        completedInCycle: Int,
        sessionsBeforeLongBreak: Int,
        longBreakMinutes: Int
    ) -> Int {
        if completedInCycle > 0 && completedInCycle % max(1, sessionsBeforeLongBreak) == 0 {
            return max(12, longBreakMinutes)
        }
        switch focusMins {
        case ..<20:
            return 4
        case 20..<32:
            return 5
        case 32..<42:
            return 8
        case 42..<55:
            return 10
        case 55..<75:
            return 15
        default:
            return max(15, longBreakMinutes)
        }
    }

    /// Picks the most restorative break mode for the earned break length.
    static func recommendedMode(forBreakMinutes breakMins: Int, isLongCycleBreak: Bool) -> SmartBreakMode {
        if isLongCycleBreak || breakMins >= 13 {
            return .deepRecharge
        } else if breakMins >= 7 {
            return .bodyEyeReset
        } else {
            return .memoryLockIn
        }
    }
}

/// 60 FPS Physiological Sigh / Parasympathetic Breathing Orb (zero @State).
/// Uses a natural 9.0-second cycle:
/// - 0.0s...2.4s: Primary inhale (smooth expansion)
/// - 2.4s...3.4s: Gentle top-up inhale (subtle second bloom)
/// - 3.4s...9.0s: Long slow exhale (gradual, calming release)
struct PhysiologicalSighOrbView: View {
    let accentColor: Color
    let isActive: Bool
    var size: CGFloat = 24

    static func phaseInfo(at date: Date) -> (expansion: Double, label: String) {
        let cycle = 9.0
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle)
        if t < 2.4 {
            let u = t / 2.4
            let eased = 0.5 - 0.5 * cos(u * .pi)
            return (0.28 + eased * 0.52, "Inhale")
        } else if t < 3.4 {
            let u = (t - 2.4) / 1.0
            let eased = 0.5 - 0.5 * cos(u * .pi)
            return (0.80 + eased * 0.20, "Top-up")
        } else {
            let u = (t - 3.4) / 5.6
            let eased = 0.5 - 0.5 * cos(u * .pi)
            return (1.00 - eased * 0.72, "Long exhale")
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isActive)) { timeline in
            let info: (expansion: Double, label: String) = isActive
                ? Self.phaseInfo(at: timeline.date)
                : (expansion: 0.45, label: "Paused")
            let exp = CGFloat(info.expansion)

            Canvas { ctx, sz in
                let center = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                let maxR = min(sz.width, sz.height) * 0.46

                // Outer translucent aura halo
                let outerR = maxR * (0.58 + exp * 0.42)
                let outerRect = CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)
                ctx.fill(
                    Path(ellipseIn: outerRect),
                    with: .radialGradient(
                        Gradient(colors: [accentColor.opacity(0.38), accentColor.opacity(0.04)]),
                        center: center,
                        startRadius: 1,
                        endRadius: outerR
                    )
                )

                // Crisp breathing ring
                let ringR = maxR * (0.46 + exp * 0.44)
                let ringRect = CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)
                ctx.stroke(
                    Path(ellipseIn: ringRect),
                    with: .color(accentColor.opacity(0.55 + Double(exp) * 0.35)),
                    lineWidth: 1.15
                )

                // Luminous core pearl
                let coreR = maxR * (0.22 + exp * 0.24)
                let coreRect = CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)
                ctx.fill(
                    Path(ellipseIn: coreRect),
                    with: .radialGradient(
                        Gradient(colors: [Color.white.opacity(0.95), accentColor.opacity(0.85)]),
                        center: center,
                        startRadius: 0.5,
                        endRadius: coreR
                    )
                )
            }
            .frame(width: size, height: size)
        }
        .allowsHitTesting(false)
    }
}

/// Sleek 20-second non-blocking 20-20-20 Eye Micro-Rest ribbon tucked cleanly beneath the collapsed notch.
struct NotchEyeRestTrayView: View {
    var viewModel: TimerViewModel

    var body: some View {
        let secs = max(0, viewModel.eyeRestSecondsRemaining)
        let frac = max(0.0, min(1.0, Double(secs) / 20.0))
        let cyan = Color(red: 0.46, green: 0.92, blue: 0.98)

        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.white.opacity(0.09))
                .frame(height: 0.6)
                .padding(.horizontal, 14)

            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.16), lineWidth: 1.8)
                    Circle()
                        .trim(from: 0, to: frac)
                        .stroke(cyan, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.95), value: secs)
                    Image(systemName: "eye")
                        .font(.system(size: 7.5, weight: .bold))
                        .foregroundStyle(cyan)
                }
                .frame(width: 18, height: 18)

                VStack(alignment: .leading, spacing: 1) {
                    Text("20-20-20 Eye Reset · Look 20 ft away")
                        .font(.system(size: 9.6, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.94))
                        .lineLimit(1)
                    Text("Relaxes screen strain without pausing your focus")
                        .font(.system(size: 7.8, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.50))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Text("\(secs)s")
                    .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(cyan)
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 3)
                    .background(cyan.opacity(0.14), in: Capsule())

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                        viewModel.dismissEyeRestMicroBreak()
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 7.8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.48))
                        .frame(width: 18, height: 18)
                        .background(Color.white.opacity(0.07), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 13)
            .frame(maxHeight: .infinity)
        }
    }
}

/// Sleek 15-second Session Complete + Flow Protection tray tucked beneath the collapsed notch.
/// Lets you either ride your flow (+5m) or start your earned smart break in one tap.
struct NotchFlowGraceTrayView: View {
    var viewModel: TimerViewModel

    var body: some View {
        let mode = viewModel.recommendedBreakModeForPending
        let mins = viewModel.pendingEarnedBreakMinutes
        let graceSecs = max(0, viewModel.flowGraceSecondsRemaining)
        let accent = mode.accentColor
        let lime = Color(red: 0.56, green: 0.92, blue: 0.36)

        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.white.opacity(0.09))
                .frame(height: 0.6)
                .padding(.horizontal, 14)

            HStack(spacing: 8) {
                Image(systemName: mode.symbol)
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 24, height: 24)
                    .background(accent.opacity(0.15), in: Circle())

                VStack(alignment: .leading, spacing: 1) {
                    Text("\(viewModel.lastCompletedMinutes)m Done · \(mins)m \(mode.fullTitle)")
                        .font(.system(size: 9.8, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.95))
                        .lineLimit(1)
                    Text(viewModel.autoStartBreak ? "Starting break in \(graceSecs)s · or keep your flow" : "Earned \(mins)m recovery break")
                        .font(.system(size: 7.8, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.54))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                        viewModel.extendFlowFromGrace(extraMinutes: 5)
                    }
                } label: {
                    Text("+5m Flow")
                        .font(.system(size: 8.8, weight: .bold, design: .rounded))
                        .foregroundStyle(lime)
                        .padding(.horizontal, 8.5)
                        .padding(.vertical, 4.5)
                        .background(lime.opacity(0.15), in: Capsule())
                        .overlay(Capsule().strokeBorder(lime.opacity(0.36), lineWidth: 0.7))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                        viewModel.startPendingSmartBreakNow()
                    }
                } label: {
                    Text("Break Now")
                        .font(.system(size: 8.8, weight: .bold, design: .rounded))
                        .foregroundStyle(.black.opacity(0.92))
                        .padding(.horizontal, 9.5)
                        .padding(.vertical, 4.5)
                        .background(accent, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 13)
            .frame(maxHeight: .infinity)
        }
    }
}

/// Warm Return Transition ribbon shown during the final 15 seconds of a break (or when break finishes).
struct NotchWarmReturnTrayView: View {
    var viewModel: TimerViewModel

    var body: some View {
        let amber = Color(red: 1.00, green: 0.76, blue: 0.28)
        let taskTitle = viewModel.studyStore.activeTask?.title ?? (viewModel.selectedTag.isEmpty ? "Next Focus Block" : "#\(viewModel.selectedTag)")
        let isFinished = (viewModel.state == .finished && viewModel.isBreakMode)
        let qualityPct = viewModel.currentBreakTrueRestPercent

        VStack(spacing: 0) {
            Rectangle()
                .fill(amber.opacity(0.24))
                .frame(height: 0.65)
                .padding(.horizontal, 14)

            HStack(spacing: 8) {
                Image(systemName: isFinished ? "sparkles" : "sunrise.fill")
                    .font(.system(size: 11.0, weight: .bold))
                    .foregroundStyle(amber)
                    .frame(width: 24, height: 24)
                    .background(amber.opacity(0.16), in: Circle())

                VStack(alignment: .leading, spacing: 1) {
                    Text(isFinished ? "Break Complete · Ready for \(taskTitle)?" : "Warm Return · \(taskTitle) in \(viewModel.remainingSeconds)s")
                        .font(.system(size: 9.6, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.95))
                        .lineLimit(1)
                    Text(qualityPct >= 50 ? "Great recharge · \(qualityPct)% screen-free rest" : "Take one deep breath and ease back in")
                        .font(.system(size: 7.8, weight: .medium, design: .rounded))
                        .foregroundStyle(qualityPct >= 50 ? Color(red: 0.44, green: 0.92, blue: 0.68) : .white.opacity(0.54))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        viewModel.addExtraBreakMinutes(2)
                    }
                } label: {
                    Text("+2m")
                        .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.78))
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 4.5)
                        .background(Color.white.opacity(0.09), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                        viewModel.startNextFocusSessionFromCover()
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 7.5, weight: .bold))
                        Text("Focus Now")
                            .font(.system(size: 8.8, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.black.opacity(0.92))
                    .padding(.horizontal, 9.5)
                    .padding(.vertical, 4.5)
                    .background(amber, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 13)
            .frame(maxHeight: .infinity)
        }
    }
}

/// Interactive Smart Break Recovery Bar inside the expanded Focus Deck (replaces the old static "Break Silence" bar).
/// Features: live 60fps Physiological Sigh orb, screen-off True Rest / Phone-Trap Guard indicator,
/// 1-tap Break Mode switcher (Memory / Move & Eyes / Deep Rest), and Warm Return quick actions.
struct SmartBreakRecoveryStripView: View {
    var viewModel: TimerViewModel
    let isOceanTheme: Bool

    var body: some View {
        let mode = viewModel.activeBreakMode
        let isWarmReturn = viewModel.isBreakWarmReturnActive
        let accent = isWarmReturn ? Color(red: 1.00, green: 0.76, blue: 0.28) : mode.accentColor
        let mint = Color(red: 0.44, green: 0.92, blue: 0.68)
        let amber = Color(red: 1.00, green: 0.74, blue: 0.30)

        HStack(spacing: 8) {
            // Left: Live 60fps 6-Petal Breathing Lotus synced to active Deep Rest pattern & warm sunrise return
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: viewModel.state != .running)) { timeline in
                let elapsed = max(0.0, timeline.date.timeIntervalSince(viewModel.deepRestElapsedAnchor))
                let snap = DeepRestBreathSnapshot.evaluate(
                    elapsed: elapsed,
                    pattern: viewModel.deepRestPattern,
                    pace: viewModel.deepRestPace,
                    isWarmReturn: isWarmReturn
                )
                BreathingLotusView(
                    snapshot: snap,
                    isActive: viewModel.state == .running,
                    size: 26
                )
            }

            // Center-Left: Live Smart Status (True Rest / Phone-Trap Guard / Breathing Phase / Warm Return)
            TimelineView(.animation(minimumInterval: 0.5, paused: viewModel.state != .running)) { timeline in
                let elapsed = max(0.0, timeline.date.timeIntervalSince(viewModel.deepRestElapsedAnchor))
                let snap = DeepRestBreathSnapshot.evaluate(
                    elapsed: elapsed,
                    pattern: viewModel.deepRestPattern,
                    pace: viewModel.deepRestPace,
                    isWarmReturn: isWarmReturn
                )
                let cueIndex = Int(timeline.date.timeIntervalSinceReferenceDate / 14.0) % max(1, mode.rotatingCues.count)
                let activeCue = (mode == .deepRecharge) ? snap.bodyScanCue : mode.rotatingCues[cueIndex]

                VStack(alignment: .leading, spacing: 1.5) {
                    HStack(spacing: 4.5) {
                        if isWarmReturn {
                            Text("Warm Return · \(viewModel.remainingSeconds)s")
                                .font(.system(size: 9.0, weight: .bold, design: .rounded))
                                .foregroundStyle(amber)
                        } else if viewModel.isRestingAwayFromScreen {
                            Circle().fill(mint).frame(width: 5, height: 5)
                            Text("True Rest · Away from screen")
                                .font(.system(size: 8.8, weight: .bold, design: .rounded))
                                .foregroundStyle(mint)
                        } else if viewModel.shouldShowCleanBreakNudge {
                            Image(systemName: "hand.raised.fill")
                                .font(.system(size: 7.8, weight: .bold))
                                .foregroundStyle(amber)
                            Text("Skip screen & phone")
                                .font(.system(size: 8.8, weight: .bold, design: .rounded))
                                .foregroundStyle(amber)
                        } else {
                            Text(mode.fullTitle)
                                .font(.system(size: 9.0, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.94))
                            if mode != .bodyEyeReset && viewModel.state == .running {
                                Text("· \(snap.phaseLabel)")
                                    .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                                    .foregroundStyle(accent)
                            }
                        }
                    }

                    Text(isWarmReturn
                         ? "Next: \(viewModel.studyStore.activeTask?.title ?? "Deep Focus")"
                         : activeCue)
                        .font(.system(size: 7.5, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.56))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            // Right: Mode Switcher Pills OR Warm Return Quick Actions
            if isWarmReturn {
                HStack(spacing: 4) {
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                            viewModel.addExtraBreakMinutes(2)
                        }
                    } label: {
                        Text("+2m")
                            .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.76))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.10), in: Capsule())
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())

                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                            viewModel.startNextFocusSessionFromCover()
                        }
                    } label: {
                        Text("Focus Now")
                            .font(.system(size: 8.2, weight: .bold, design: .rounded))
                            .foregroundStyle(.black.opacity(0.92))
                            .padding(.horizontal, 8.5)
                            .padding(.vertical, 4)
                            .background(amber, in: Capsule())
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                }
            } else {
                HStack(spacing: 3.5) {
                    ForEach(SmartBreakMode.allCases) { item in
                        let selected = (viewModel.activeBreakMode == item)
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 1)
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                viewModel.activeBreakMode = item
                                viewModel.isShowingStatsDuringBreak = false
                            }
                        } label: {
                            HStack(spacing: 2.5) {
                                Image(systemName: item.symbol)
                                    .font(.system(size: 7.2, weight: .bold))
                                Text(item.rawValue)
                                    .font(.system(size: 7.8, weight: selected ? .bold : .medium, design: .rounded))
                            }
                            .foregroundStyle(selected ? .black.opacity(0.92) : .white.opacity(0.68))
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 4)
                            .background(
                                selected
                                    ? AnyShapeStyle(item.accentColor)
                                    : AnyShapeStyle(Color.white.opacity(isOceanTheme ? 0.10 : 0.08)),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                    }
                }
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            isOceanTheme
                ? Color(red: 0.02, green: 0.09, blue: 0.16).opacity(0.32)
                : Color(red: 0.032, green: 0.035, blue: 0.041).opacity(0.88),
            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: isWarmReturn
                            ? [amber.opacity(0.45), amber.opacity(0.14)]
                            : (isOceanTheme
                                ? [Color(red: 0.72, green: 0.96, blue: 1.0).opacity(0.20), Color.white.opacity(0.08)]
                                : [Color.black.opacity(0.65), Color.white.opacity(0.10)]),
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.75
                )
        )
    }
}

/// Full 152pt Interactive Break Studio shown in the middle panel during active breaks.
/// Gives Memory, Move & Eyes, and Deep Rest distinct, visible, interactive tools instead of just a text label.
struct SmartBreakInteractiveStudioView: View {
    var viewModel: TimerViewModel
    let isOceanTheme: Bool

    private let mint = Color(red: 0.44, green: 0.92, blue: 0.68)
    private let amber = Color(red: 1.00, green: 0.76, blue: 0.28)

    private var studioBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(
                LinearGradient(
                    colors: isOceanTheme
                        ? [Color(red: 0.03, green: 0.11, blue: 0.19).opacity(0.34), Color(red: 0.015, green: 0.07, blue: 0.13).opacity(0.26)]
                        : [Color(red: 0.086, green: 0.090, blue: 0.102), Color(red: 0.056, green: 0.059, blue: 0.068)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .shadow(color: Color.black.opacity(isOceanTheme ? 0.14 : 0.36), radius: isOceanTheme ? 4 : 7, y: 2)
    }

    private var studioCardWell: Color {
        isOceanTheme
            ? Color(red: 0.02, green: 0.09, blue: 0.16).opacity(0.32)
            : Color(red: 0.032, green: 0.035, blue: 0.042).opacity(0.92)
    }

    private var formattedTrueRestTime: String {
        let secs = max(0, viewModel.breakTrueRestSeconds)
        return String(format: "%d:%02d", secs / 60, secs % 60)
    }

    var body: some View {
        let mode = viewModel.activeBreakMode
        let accent = mode.accentColor

        VStack(spacing: 8) {
            // Studio Header: Mode Title + Screen-Free Rest Status + Stats Peek Toggle
            HStack(spacing: 7) {
                HStack(spacing: 5) {
                    Image(systemName: mode.symbol)
                        .font(.system(size: 10.0, weight: .bold))
                        .foregroundStyle(accent)
                    Text(mode.fullTitle)
                        .font(.system(size: 10.6, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.95))
                }

                // Live True Rest / Screen-Free Badge
                HStack(spacing: 4) {
                    Circle()
                        .fill(viewModel.isRestingAwayFromScreen ? mint : (viewModel.shouldShowCleanBreakNudge ? amber : accent.opacity(0.75)))
                        .frame(width: 5, height: 5)
                    Text(viewModel.isRestingAwayFromScreen
                         ? "Screen-Free \(formattedTrueRestTime)"
                         : (viewModel.shouldShowCleanBreakNudge ? "Step back from screen" : "True Rest \(viewModel.currentBreakTrueRestPercent)%"))
                        .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(viewModel.isRestingAwayFromScreen ? mint : (viewModel.shouldShowCleanBreakNudge ? amber : .white.opacity(0.64)))
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(studioCardWell, in: Capsule())

                Spacer(minLength: 4)

                // Subtle Stats peek button so you never lose access to your charts during a break
                Button {
                    ChartHapticTickEngine.shared.playTick(step: 1)
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        viewModel.isShowingStatsDuringBreak = true
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 7.8, weight: .bold))
                        Text("Stats")
                            .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.66))
                    .padding(.horizontal, 7.5)
                    .padding(.vertical, 3.5)
                    .background(Color.white.opacity(isOceanTheme ? 0.10 : 0.08), in: Capsule())
                }
                .buttonStyle(HardwareKeycapButtonStyle())
            }

            // Distinct Interactive Stage per Break Mode
            Group {
                switch mode {
                case .memoryLockIn:
                    memoryLockInStage(accent: accent)
                case .bodyEyeReset:
                    moveAndEyesStage(accent: accent)
                case .deepRecharge:
                    deepRestStage(accent: accent)
                }
            }
            .id(mode.id)
            .transition(.opacity.combined(with: .scale(scale: 0.985)))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(studioBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: isOceanTheme
                            ? [Color(red: 0.72, green: 0.96, blue: 1.0).opacity(0.24), accent.opacity(0.18)]
                            : [accent.opacity(0.34), Color.white.opacity(0.06)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.9
                )
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: viewModel.activeBreakMode)
    }

    // MARK: 1. Memory Lock-In Stage (Quiet Rest Ring + 3 Tappable Recall/No-Phone Steps)
    private func memoryLockInStage(accent: Color) -> some View {
        let taskName = viewModel.studyStore.activeTask?.title ?? (viewModel.selectedTag.isEmpty ? "what you just studied" : "#\(viewModel.selectedTag)")
        let pct = viewModel.currentBreakTrueRestPercent
        let ringFrac = max(0.06, Double(pct) / 100.0)
        let items: [(id: String, title: String)] = [
            ("mem_phone", "Put phone face-down — zero scrolling"),
            ("mem_replay", "Close eyes & let \(taskName) settle"),
            ("mem_nofeeds", "Skip new tabs until the bell rings")
        ]
        let doneCount = items.filter { viewModel.breakCompletedChecklistIDs.contains($0.id) }.count

        return HStack(spacing: 10) {
            // Left: Live Screen-Free True Rest Ring
            VStack(spacing: 5) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: ringFrac)
                        .stroke(
                            viewModel.isRestingAwayFromScreen ? mint : accent,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.5), value: pct)

                    VStack(spacing: 0.5) {
                        Text("\(pct)%")
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text("Quiet")
                            .font(.system(size: 7.4, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
                .frame(width: 60, height: 60)

                Text(viewModel.isRestingAwayFromScreen ? "Hands off · Locking in" : "Hands off for 15s")
                    .font(.system(size: 7.8, weight: .semibold, design: .rounded))
                    .foregroundStyle(viewModel.isRestingAwayFromScreen ? mint : .white.opacity(0.54))
                    .lineLimit(1)
            }
            .frame(width: 118)
            .padding(.vertical, 8)
            .padding(.horizontal, 8)
            .background(studioCardWell, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            // Right: 3 Interactive Memory Lock-In Steps
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("QUIET REPLAY CHECKLIST")
                        .font(.system(size: 7.6, weight: .bold, design: .rounded))
                        .foregroundStyle(accent.opacity(0.90))
                    Spacer()
                    Text("\(doneCount)/\(items.count)")
                        .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                        .foregroundStyle(doneCount == items.count ? mint : .white.opacity(0.56))
                }

                ForEach(items, id: \.id) { item in
                    breakChecklistRow(id: item.id, title: item.title, accent: accent)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    // MARK: 2. Move & Eye Reset Stage (Interactive 20s Eye Timer + 4 Tappable Body Reset Steps)
    private func moveAndEyesStage(accent: Color) -> some View {
        let secs = viewModel.breakEyeTimerRemaining
        let isEyeRunning = secs > 0
        let eyeFrac = isEyeRunning ? Double(secs) / 20.0 : 1.0
        let items: [(id: String, title: String)] = [
            ("move_stand", "Stand up & stretch arms overhead"),
            ("move_water", "Drink a full glass of water"),
            ("move_shoulders", "Roll shoulders back & relax jaw"),
            ("move_walk", "Walk around the room for 1 min")
        ]
        let doneCount = items.filter { viewModel.breakCompletedChecklistIDs.contains($0.id) }.count

        return HStack(spacing: 10) {
            // Left: Interactive 1-Tap 20-Second Eye Reset Timer
            VStack(spacing: 5) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 4.5)
                    Circle()
                        .trim(from: 0, to: eyeFrac)
                        .stroke(accent, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.95), value: secs)

                    if isEyeRunning {
                        Text("\(secs)s")
                            .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(accent)
                    } else {
                        Image(systemName: "eye.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(accent)
                    }
                }
                .frame(width: 48, height: 48)

                Button {
                    viewModel.startBreakEyeResetTimer()
                } label: {
                    Text(isEyeRunning ? "Stop Timer" : "Start 20s Eyes")
                        .font(.system(size: 8.2, weight: .bold, design: .rounded))
                        .foregroundStyle(isEyeRunning ? .white.opacity(0.88) : .black.opacity(0.92))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(isEyeRunning ? Color.white.opacity(0.14) : accent, in: Capsule())
                }
                .buttonStyle(HardwareKeycapButtonStyle())

                Text(isEyeRunning ? "Look 20 ft away" : "20-20-20 Eye Relief")
                    .font(.system(size: 7.4, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.54))
                    .lineLimit(1)
            }
            .frame(width: 118)
            .padding(.vertical, 6)
            .padding(.horizontal, 6)
            .background(studioCardWell, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            // Right: 4 Interactive Movement Checklist Steps
            VStack(alignment: .leading, spacing: 3.5) {
                HStack {
                    Text("BODY RESET STEPS")
                        .font(.system(size: 7.6, weight: .bold, design: .rounded))
                        .foregroundStyle(accent.opacity(0.90))
                    Spacer()
                    Text("\(doneCount)/\(items.count)")
                        .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                        .foregroundStyle(doneCount == items.count ? mint : .white.opacity(0.56))
                }

                ForEach(items, id: \.id) { item in
                    breakChecklistRow(id: item.id, title: item.title, accent: accent, compact: true)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    // MARK: 3. Deep Rest Sanctuary Stage (6-Petal Breathing Lotus + 4 Patterns + Pace + Eyes-Closed Audio + Dim Veil)
    private func deepRestStage(accent: Color) -> some View {
        let isRunning = (viewModel.state == .running)
        let isWarmReturn = viewModel.isBreakWarmReturnActive
        let activeTint = isWarmReturn ? amber : accent
        let controlsOpacity: Double = (viewModel.isHoveringDeepRestStudio || viewModel.deepRestAudioGuideEnabled || viewModel.isDeepRestSanctuaryActive) ? 1.0 : 0.46

        return TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isRunning)) { timeline in
            let elapsed = max(0.0, timeline.date.timeIntervalSince(viewModel.deepRestElapsedAnchor))
            let snap = DeepRestBreathSnapshot.evaluate(
                elapsed: elapsed,
                pattern: viewModel.deepRestPattern,
                pace: viewModel.deepRestPace,
                isWarmReturn: isWarmReturn
            )

            HStack(spacing: 11) {
                // Left: 6-Petal Translucent Breathing Lotus inside a soft twilight glass chamber
                ZStack {
                    BreathingLotusView(
                        snapshot: snap,
                        isActive: isRunning,
                        size: 78
                    )
                }
                .frame(width: 94, height: 96)
                .background(
                    RadialGradient(
                        colors: [
                            activeTint.opacity(0.10 + snap.expansion * 0.08),
                            studioCardWell
                        ],
                        center: .center,
                        startRadius: 4,
                        endRadius: 54
                    ),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(activeTint.opacity(0.16 + snap.expansion * 0.14), lineWidth: 0.75)
                )

                // Right: 2-Second-Glance Calm Guide + Progressive Body-Scan Cue + Quiet Hover Rail
                VStack(alignment: .leading, spacing: 5.5) {
                    HStack(spacing: 5) {
                        Text((isWarmReturn ? "WARM SUNRISE" : snap.subModeBadge).uppercased())
                            .font(.system(size: 7.4, weight: .bold, design: .rounded))
                            .foregroundStyle(activeTint.opacity(0.95))
                        Spacer(minLength: 4)
                        Text("Breath #\(snap.breathNumber)")
                            .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.54))
                    }

                    Text(isRunning ? snap.phaseInstruction : "Break Paused")
                        .font(.system(size: 12.0, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.96))
                        .lineLimit(1)

                    // Smooth phase progress hairline
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.09))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [activeTint.opacity(0.75), activeTint],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(6, geo.size.width * (isRunning ? snap.phaseProgress : 0.35)))
                        }
                    }
                    .frame(height: 4)

                    // Progressive Body-Scan Micro-Cue (rotates smoothly every 2 breaths)
                    Text(snap.bodyScanCue)
                        .font(.system(size: 7.9, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.60))
                        .lineLimit(1)
                        .animation(.easeInOut(duration: 0.45), value: snap.bodyScanCue)

                    // Quiet Bottom Control Rail (dims gently when idle, brightens instantly on hover)
                    HStack(spacing: 4) {
                        // 1-Tap Pattern Switcher (Auto -> Box -> Wave -> 4-7-8)
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 1)
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                                viewModel.cycleDeepRestPattern()
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "wind")
                                    .font(.system(size: 7.0, weight: .bold))
                                Text(viewModel.deepRestPattern.rawValue)
                                    .font(.system(size: 7.6, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(.white.opacity(0.88))
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 3.5)
                            .background(Color.white.opacity(0.10), in: Capsule())
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                        .help("Switch Breathing Pattern (Auto / Box / Wave / 4-7-8)")

                        // 1-Tap Lung Comfort Pace (Gentle / Normal / Deep)
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 1)
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                                viewModel.cycleDeepRestPace()
                            }
                        } label: {
                            Text(viewModel.deepRestPace.rawValue)
                                .font(.system(size: 7.6, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.76))
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 3.5)
                                .background(Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                        .help("Adjust Breathing Pace (Gentle / Normal / Deep)")

                        // 1-Tap Eyes-Closed Audio & Haptic Guide
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 2)
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                                viewModel.toggleDeepRestAudioGuide()
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: viewModel.deepRestAudioGuideEnabled ? "speaker.wave.2.fill" : "speaker.slash")
                                    .font(.system(size: 7.0, weight: .bold))
                                Text("Audio")
                                    .font(.system(size: 7.6, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(viewModel.deepRestAudioGuideEnabled ? .black.opacity(0.92) : .white.opacity(0.72))
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 3.5)
                            .background(
                                viewModel.deepRestAudioGuideEnabled ? activeTint : Color.white.opacity(0.08),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                        .help("Eyes-Closed Audio Breath Guide")

                        // 1-Tap Optional Full-Screen Dim Sanctuary Veil
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 2)
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                viewModel.toggleDeepRestSanctuary()
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: viewModel.isDeepRestSanctuaryActive ? "sparkles" : "moon.haze.fill")
                                    .font(.system(size: 7.0, weight: .bold))
                                Text("Dim")
                                    .font(.system(size: 7.6, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(viewModel.isDeepRestSanctuaryActive ? .black.opacity(0.92) : .white.opacity(0.74))
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 3.5)
                            .background(
                                viewModel.isDeepRestSanctuaryActive ? activeTint : Color.white.opacity(0.08),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                        .help("Softly dim your screen into Sanctuary Mode (Esc or click to exit)")

                        Spacer(minLength: 2)

                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 2)
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                viewModel.addExtraBreakMinutes(2)
                            }
                        } label: {
                            Text("+2m")
                                .font(.system(size: 7.6, weight: .bold, design: .rounded))
                                .foregroundStyle(activeTint)
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 3.5)
                                .background(activeTint.opacity(0.15), in: Capsule())
                                .overlay(Capsule().strokeBorder(activeTint.opacity(0.32), lineWidth: 0.65))
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                    }
                    .opacity(controlsOpacity)
                    .animation(.easeInOut(duration: 0.22), value: controlsOpacity)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onHover { hovering in
                viewModel.isHoveringDeepRestStudio = hovering
            }
        }
    }

    private func breakChecklistRow(id: String, title: String, accent: Color, compact: Bool = false) -> some View {
        let checked = viewModel.breakCompletedChecklistIDs.contains(id)
        return Button {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                viewModel.toggleBreakChecklistItem(id)
            }
        } label: {
            HStack(spacing: 6.5) {
                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: compact ? 10.5 : 11.5, weight: .semibold))
                    .foregroundStyle(checked ? mint : accent.opacity(0.75))
                Text(title)
                    .font(.system(size: compact ? 8.6 : 9.1, weight: checked ? .medium : .semibold, design: .rounded))
                    .strikethrough(checked)
                    .foregroundStyle(checked ? .white.opacity(0.42) : .white.opacity(0.90))
                    .lineLimit(1)
                Spacer(minLength: 2)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, compact ? 3.5 : 5.5)
            .background(
                checked ? mint.opacity(0.10) : studioCardWell,
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(checked ? mint.opacity(0.28) : Color.white.opacity(0.07), lineWidth: 0.65)
            )
        }
        .buttonStyle(HardwareKeycapButtonStyle(pressScale: 0.985, pressDepth: 0.4))
    }
}
