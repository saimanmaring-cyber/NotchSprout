import AppKit
import SwiftUI

enum SessionCoverTheme: String, CaseIterable, Identifiable {
    case dark = "Black Dark"
    case light = "Retro Light"

    var id: String { rawValue }
}

private final class SessionCoverWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class SessionCompleteOverlayController {
    private var windows: [NSWindow] = []
    private(set) var isVisible: Bool = false

    func show(viewModel: TimerViewModel) {
        if isVisible { return }
        isVisible = true

        let screens = NSScreen.screens.isEmpty ? [NSScreen.main].compactMap { $0 } : NSScreen.screens

        for screen in screens {
            let content = SessionCompleteCoverView(viewModel: viewModel)
            let hosting = NSHostingView(rootView: content)
            hosting.frame = CGRect(origin: .zero, size: screen.frame.size)

            let win = SessionCoverWindow(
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
            windows.append(win)

            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.30
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                win.animator().alphaValue = 1.0
            }
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    func dismiss(animated: Bool = true) {
        let windowsToClose = windows
        windows.removeAll()
        isVisible = false

        guard !windowsToClose.isEmpty else { return }

        if animated {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.24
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
}

private struct SessionCompleteCoverView: View {
    var viewModel: TimerViewModel

    private var isLight: Bool {
        viewModel.sessionCoverTheme == .light
    }

    private var isBreakActive: Bool {
        viewModel.isBreakMode && (viewModel.state == .running || viewModel.state == .paused)
    }

    private var isBreakOver: Bool {
        viewModel.isBreakMode && viewModel.state == .finished
    }

    private var titleText: String {
        if isBreakOver {
            return "BREAK COMPLETE!"
        } else if isBreakActive {
            return viewModel.isLongBreak ? "LONG BREAK TIME" : "SHORT BREAK TIME"
        } else {
            return "SESSION COMPLETE!"
        }
    }

    private var subtitleText: String {
        if isBreakOver {
            return "Refreshed and ready for your next focused study block."
        } else if isBreakActive {
            return "Step back · Rest your eyes · Drink water · Stretch"
        } else {
            return "Logged \(viewModel.lastCompletedMinutes)m to your Study Forest."
        }
    }

    // Theme-aware colors (Pure Black Dark vs. Retro Parchment Light)
    private var bgColor: Color {
        isLight
            ? Color(red: 0.961, green: 0.945, blue: 0.898)
            : Color.black
    }

    private var titleColor: Color {
        isLight
            ? Color(red: 0.165, green: 0.518, blue: 0.200)
            : Color(red: 0.62, green: 0.94, blue: 0.42)
    }

    private var subtitleColor: Color {
        isLight
            ? Color(red: 0.35, green: 0.32, blue: 0.28)
            : Color.white.opacity(0.76)
    }

    private var cardBg: Color {
        isLight
            ? Color(red: 1.0, green: 0.992, blue: 0.969)
            : Color.white.opacity(0.06)
    }

    private var cardBorder: Color {
        isLight
            ? Color(red: 0.23, green: 0.21, blue: 0.19).opacity(0.24)
            : Color.white.opacity(0.14)
    }

    private var primaryTextColor: Color {
        isLight
            ? Color(red: 0.125, green: 0.114, blue: 0.102)
            : .white
    }

    private var mutedTextColor: Color {
        isLight
            ? Color(red: 0.45, green: 0.42, blue: 0.38)
            : Color.white.opacity(0.50)
    }

    private var breakAccentColor: Color {
        isLight
            ? Color(red: 0.12, green: 0.44, blue: 0.72)
            : Color(red: 0.48, green: 0.88, blue: 0.98)
    }

    var body: some View {
        ZStack {
            bgColor
                .ignoresSafeArea()

            // Calm, subtle ambient pixel particles floating gently behind the exact clean layout
            TimelineView(.animation) { timeline in
                let elapsed = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let dotCol = isLight
                        ? Color(red: 0.165, green: 0.518, blue: 0.200)
                        : (isBreakActive ? Color(red: 0.48, green: 0.88, blue: 0.98) : Color(red: 0.62, green: 0.94, blue: 0.42))
                    for i in 0..<22 {
                        let seed = Double(i) * 1.618
                        let x = CGFloat((Double((i * 197 + 43) % 1000) / 1000.0)) * size.width
                        let driftY = (elapsed * (8.0 + Double(i % 4) * 3.0) + seed * 120.0).truncatingRemainder(dividingBy: Double(max(1, size.height)))
                        let y = size.height - CGFloat(driftY)
                        let twinkle = 0.08 + 0.22 * abs(sin(elapsed * (1.2 + Double(i % 3) * 0.5) + seed))
                        let s: CGFloat = (i % 4 == 0) ? 4.0 : 2.5
                        ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)), with: .color(dotCol.opacity(twinkle)))
                    }
                }
                .ignoresSafeArea()
            }

            VStack(spacing: 24) {
                // Soothing Retro Animated Badge (Steaming Pixel Tea Cup during break, or gentle animated pixel trophy/sparkle on completion)
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let ringPulse = 0.22 + 0.14 * sin(t * 2.2)
                    ZStack {
                        Circle()
                            .fill(
                                isLight
                                    ? Color(red: 0.88, green: 0.94, blue: 0.96)
                                    : (isBreakActive
                                        ? Color(red: 0.16, green: 0.42, blue: 0.56).opacity(0.22)
                                        : Color(red: 0.24, green: 0.62, blue: 0.24).opacity(0.20))
                            )
                            .frame(width: 108, height: 108)
                            .overlay(
                                Circle()
                                    .stroke(
                                        isLight ? cardBorder : (isBreakActive ? breakAccentColor : titleColor).opacity(ringPulse),
                                        lineWidth: 1.5
                                    )
                            )

                        // Soothing 16-bit retro steaming tea/coffee mug animation
                        Canvas { ctx, size in
                            let px: CGFloat = 4.0
                            let cx = size.width * 0.5
                            let baseY = size.height * 0.78

                            // Gently rising curling pixel steam wisps (3 independent trails)
                            let steamColor = isLight
                                ? Color(red: 0.22, green: 0.50, blue: 0.68)
                                : Color(red: 0.72, green: 0.94, blue: 1.0)
                            for wisp in -1...1 {
                                let phase = (t * 0.65 + Double(wisp + 1) * 0.33).truncatingRemainder(dividingBy: 1.0)
                                let sy = baseY - px * 8.5 - CGFloat(phase) * px * 7.5
                                let sway = CGFloat(sin(t * 2.8 + Double(wisp) * 1.7 + phase * 4.0)) * px * 1.1
                                let sx = cx - px * 1.0 + CGFloat(wisp) * px * 3.0 + sway
                                let fade = sin(phase * .pi) * 0.85
                                ctx.fill(
                                    Path(CGRect(x: sx, y: sy, width: px * 1.1, height: px * 1.6)),
                                    with: .color(steamColor.opacity(fade))
                                )
                            }

                            // Ceramic saucer
                            let cupOutline = isLight ? Color(red: 0.18, green: 0.18, blue: 0.20) : Color(red: 0.84, green: 0.92, blue: 0.96)
                            let cupFill = isLight ? Color.white : Color(red: 0.12, green: 0.16, blue: 0.20)
                            let teaCol = isBreakActive ? Color(red: 0.94, green: 0.64, blue: 0.26) : Color(red: 0.58, green: 0.92, blue: 0.38)

                            ctx.fill(Path(CGRect(x: cx - px * 6.5, y: baseY, width: px * 13, height: px * 1.4)), with: .color(cupOutline))
                            ctx.fill(Path(CGRect(x: cx - px * 4.5, y: baseY + px * 1.2, width: px * 9, height: px * 1.0)), with: .color(cupOutline.opacity(0.65)))

                            // Cup handle on right
                            ctx.fill(Path(CGRect(x: cx + px * 4.5, y: baseY - px * 5.8, width: px * 2.8, height: px * 1.1)), with: .color(cupOutline))
                            ctx.fill(Path(CGRect(x: cx + px * 6.2, y: baseY - px * 5.8, width: px * 1.1, height: px * 4.2)), with: .color(cupOutline))
                            ctx.fill(Path(CGRect(x: cx + px * 4.5, y: baseY - px * 2.6, width: px * 2.8, height: px * 1.1)), with: .color(cupOutline))

                            // Cup body
                            ctx.fill(Path(CGRect(x: cx - px * 5.2, y: baseY - px * 7.2, width: px * 10.4, height: px * 7.2)), with: .color(cupOutline))
                            ctx.fill(Path(CGRect(x: cx - px * 4.2, y: baseY - px * 6.2, width: px * 8.4, height: px * 5.2)), with: .color(cupFill))

                            // Warm glowing tea/brew surface strip inside top of mug
                            ctx.fill(Path(CGRect(x: cx - px * 4.2, y: baseY - px * 6.2, width: px * 8.4, height: px * 1.6)), with: .color(teaCol))
                            // Subtle pixel highlight on left side of mug
                            ctx.fill(Path(CGRect(x: cx - px * 3.2, y: baseY - px * 4.0, width: px * 1.0, height: px * 2.4)), with: .color(Color.white.opacity(0.45)))
                        }
                        .frame(width: 82, height: 82)
                    }
                }

                // Retro Title + Subtitle
                VStack(spacing: 8) {
                    Text(titleText)
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                        .foregroundStyle(titleColor)

                    Text(subtitleText)
                        .font(.system(size: 14.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(subtitleColor)
                        .multilineTextAlignment(.center)
                }

                // Session Stats Row
                HStack(spacing: 14) {
                    statPill(label: "LOGGED", value: "+\(viewModel.lastCompletedMinutes)m")
                    statPill(label: "TREE", value: viewModel.lastCompletedSpecies.label)
                    statPill(label: "TODAY", value: viewModel.studyStore.todayFormattedDuration)
                    statPill(label: "STREAK", value: "\(viewModel.studyStore.currentStreakDays)d")
                }

                // Fresh Bible Verse on Every Break & Session-End Screen
                if !viewModel.breakBibleVerseText.isEmpty {
                    VStack(spacing: 6) {
                        Text("\"\(viewModel.breakBibleVerseText)\"")
                            .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(primaryTextColor.opacity(0.92))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("✦ \(viewModel.breakBibleVerseRef)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(isLight ? titleColor : Color(red: 1.0, green: 0.86, blue: 0.36))
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .frame(maxWidth: 520)
                    .background(cardBg, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(cardBorder, lineWidth: 1.5)
                    )
                }

                // Live Retro Break Countdown + Segmented Pixel Progress Bar
                if isBreakActive {
                    VStack(spacing: 14) {
                        RetroGamingTimerText(
                            text: viewModel.formattedTime,
                            color: breakAccentColor,
                            pixelSize: 6.2
                        )

                        Canvas { ctx, size in
                            let segW: CGFloat = 10
                            let gap: CGFloat = 4
                            let step = segW + gap
                            let totalSegs = max(1, Int(size.width / step))
                            let filledSegs = Int((Double(totalSegs) * max(0.0, min(1.0, viewModel.progress))).rounded(.up))
                            let startX = (size.width - (CGFloat(totalSegs) * step - gap)) / 2
                            for i in 0..<totalSegs {
                                let rect = CGRect(x: startX + CGFloat(i) * step, y: 1, width: segW, height: 6)
                                let col = i < filledSegs
                                    ? breakAccentColor
                                    : (isLight ? Color.black.opacity(0.10) : Color.white.opacity(0.14))
                                ctx.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(col))
                            }
                        }
                        .frame(width: 340, height: 8)
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 20)
                    .background(cardBg, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(cardBorder, lineWidth: 1.5)
                    )
                }

                // Action Buttons
                HStack(spacing: 14) {
                    Button {
                        viewModel.startNextFocusSessionFromCover()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 14, weight: .bold))
                            Text("Start Again (\(viewModel.lastFocusDurationMinutes)m)")
                                .font(.system(size: 14.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 13)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.24, green: 0.62, blue: 0.22),
                                    Color(red: 0.17, green: 0.47, blue: 0.17)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                    }
                    .buttonStyle(.plain)

                    if !isBreakActive && !isBreakOver {
                        Button {
                            viewModel.startBreakFromCover()
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "cup.and.saucer.fill")
                                    .font(.system(size: 13))
                                Text("Take Break (\(viewModel.nextBreakMinutes)m)")
                                    .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                            }
                            .foregroundStyle(breakAccentColor)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 13)
                            .background(cardBg, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(breakAccentColor.opacity(0.45), lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        viewModel.stopAndDismissCover()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 12))
                            Text(isBreakActive ? "Skip & Stop" : "Stop")
                                .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                        }
                        .foregroundStyle(primaryTextColor.opacity(0.85))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 13)
                        .background(cardBg, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(cardBorder, lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
            .padding(40)
            .frame(maxWidth: 680)
        }
    }

    private func statPill(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(mutedTextColor)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundStyle(primaryTextColor)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(cardBorder, lineWidth: 1.5)
        )
    }
}
