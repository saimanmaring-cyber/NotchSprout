import AppKit
import SwiftUI

// MARK: - Borderless Full-Screen Shield Window

private final class FocusShieldWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - Multi-Screen Focus Shield Window Controller

@MainActor
final class FocusShieldWindowController {
    private var windows: [FocusShieldWindow] = []
    private(set) var isVisible: Bool = false

    func show(coach: FocusAccountabilityCoach) {
        if isVisible && !windows.isEmpty {
            if let primary = windows.first {
                NSApp.activate(ignoringOtherApps: true)
                primary.makeKeyAndOrderFront(nil)
            }
            return
        }

        isVisible = true
        let screens = NSScreen.screens
        let mainScreen = NSScreen.main ?? screens.first
        var created: [FocusShieldWindow] = []

        for screen in screens {
            let isPrimary = (screen == mainScreen)
            let win = FocusShieldWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            win.setFrame(screen.frame, display: true)
            win.level = .screenSaver
            win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            win.isOpaque = false
            win.backgroundColor = .clear
            win.hasShadow = false
            win.ignoresMouseEvents = false
            win.isReleasedWhenClosed = false
            win.alphaValue = 0.0

            let rootView: AnyView = isPrimary
                ? AnyView(FocusShieldOverlayView(coach: coach))
                : AnyView(FocusShieldSecondaryBackdropView())

            let hosting = NSHostingView(rootView: rootView)
            hosting.frame = NSRect(origin: .zero, size: screen.frame.size)
            hosting.autoresizingMask = [.width, .height]
            win.contentView = hosting

            win.orderFrontRegardless()
            if isPrimary {
                NSApp.activate(ignoringOtherApps: true)
                win.makeKeyAndOrderFront(nil)
            }
            created.append(win)
        }

        windows = created

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.32
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            for win in created {
                win.animator().alphaValue = 1.0
            }
        }
    }

    func hide(animated: Bool = true) {
        guard !windows.isEmpty || isVisible else { return }
        isVisible = false
        let closing = windows
        windows = []

        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.22
                ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
                for win in closing {
                    win.animator().alphaValue = 0.0
                }
            } completionHandler: {
                Task { @MainActor in
                    for win in closing {
                        win.orderOut(nil)
                        win.contentView = nil
                    }
                }
            }
        } else {
            for win in closing {
                win.orderOut(nil)
                win.contentView = nil
            }
        }
    }
}

// MARK: - Secondary Monitor Backdrop

private struct FocusShieldSecondaryBackdropView: View {
    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.04, blue: 0.06).opacity(0.92)
            RadialGradient(
                colors: [
                    Color(red: 0.14, green: 0.42, blue: 0.34).opacity(0.18),
                    Color.clear
                ],
                center: .center,
                startRadius: 20,
                endRadius: 520
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Animated Full-Screen Focus Shield View

struct FocusShieldOverlayView: View {
    var coach: FocusAccountabilityCoach

    private let emerald = Color(red: 0.45, green: 0.92, blue: 0.56)
    private let cyanAccent = Color(red: 0.32, green: 0.84, blue: 0.96)
    private let warmAmber = Color(red: 1.0, green: 0.74, blue: 0.28)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            let elapsed = max(0.0, now - coach.shieldAppearedAt)
            // Smooth spring-like entrance curve (0 -> 1 over 0.45s with gentle overshoot)
            let enterT = min(1.0, elapsed / 0.45)
            let easedEnter = 1.0 - pow(1.0 - enterT, 3.0)
            let overshoot = enterT < 1.0 ? sin(enterT * .pi) * 0.018 : 0.0
            let cardScale = 0.93 + 0.07 * easedEnter + overshoot
            let cardOffsetY = (1.0 - easedEnter) * 22.0
            let cardOpacity = min(1.0, elapsed / 0.28)
            let pulse = 0.5 + 0.5 * sin(elapsed * 2.4)

            ZStack {
                // Deep obsidian frosted backdrop
                Color(red: 0.025, green: 0.032, blue: 0.048).opacity(0.90)
                    .ignoresSafeArea()

                // 60fps Animated Shield Aura, Concentric Ripples & Rising Focus Motes
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.48)

                    // Soft breathing radial aura
                    let auraRadius = min(size.width, size.height) * (0.42 + 0.03 * pulse)
                    let auraRect = CGRect(
                        x: center.x - auraRadius,
                        y: center.y - auraRadius,
                        width: auraRadius * 2,
                        height: auraRadius * 2
                    )
                    ctx.fill(
                        Path(ellipseIn: auraRect),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color(red: 0.16, green: 0.56, blue: 0.46).opacity(0.22 + 0.06 * pulse),
                                Color(red: 0.10, green: 0.34, blue: 0.48).opacity(0.10),
                                Color.clear
                            ]),
                            center: center,
                            startRadius: 10,
                            endRadius: auraRadius
                        )
                    )

                    // 3 expanding sonar shield rings
                    let maxRingRadius = min(size.width, size.height) * 0.46
                    for i in 0..<3 {
                        let phase = ((elapsed * 0.28) + Double(i) / 3.0).truncatingRemainder(dividingBy: 1.0)
                        let r = 80.0 + phase * (maxRingRadius - 80.0)
                        let alpha = (1.0 - phase) * (1.0 - phase) * 0.22
                        let ringRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                        ctx.stroke(
                            Path(ellipseIn: ringRect),
                            with: .color(emerald.opacity(alpha)),
                            lineWidth: 1.4
                        )
                    }

                    // 26 calm upward-drifting focus light motes
                    for idx in 0..<26 {
                        let seed = Double(idx) * 1.61803398875
                        let baseX = (sin(seed * 12.7) * 0.5 + 0.5) * size.width
                        let speed = 14.0 + Double(idx % 5) * 6.0
                        let yTravel = (elapsed * speed + Double(idx) * 67.0).truncatingRemainder(dividingBy: Double(size.height + 60.0))
                        let y = Double(size.height + 30.0) - yTravel
                        let swayX = baseX + sin(elapsed * 0.9 + seed * 5.0) * 18.0
                        let radius = 1.6 + Double(idx % 3) * 0.9
                        let edgeFade = min(1.0, min(y / 140.0, (Double(size.height) - y) / 140.0))
                        let moteAlpha = max(0.0, edgeFade) * (0.16 + 0.14 * (0.5 + 0.5 * sin(elapsed * 2.0 + seed)))
                        let color = idx % 3 == 0 ? cyanAccent : emerald
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: swayX - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                            with: .color(color.opacity(moteAlpha))
                        )
                    }
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)

                // Center Focus Shield Card
                VStack(spacing: 20) {
                    // Top Status Pill
                    HStack(spacing: 7) {
                        Image(systemName: coach.shieldMediaWasPaused ? "pause.circle.fill" : "shield.lefthalf.filled")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(coach.shieldMediaWasPaused ? warmAmber : emerald)

                        Text(coach.shieldMediaWasPaused ? "VIDEO PAUSED · FOCUS SHIELD" : "FOCUS SHIELD ACTIVE")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(1.1)
                            .foregroundStyle(coach.shieldMediaWasPaused ? warmAmber : emerald)

                        if coach.isShieldPreviewMode {
                            Text("PREVIEW")
                                .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(cyanAccent, in: Capsule())
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        (coach.shieldMediaWasPaused ? warmAmber : emerald).opacity(0.14),
                        in: Capsule()
                    )
                    .overlay(
                        Capsule()
                            .stroke((coach.shieldMediaWasPaused ? warmAmber : emerald).opacity(0.35), lineWidth: 1)
                    )

                    // Animated Glowing Shield Emblem
                    ZStack {
                        Circle()
                            .fill(emerald.opacity(0.10 + 0.06 * pulse))
                            .frame(width: 96, height: 96)
                            .scaleEffect(0.96 + 0.06 * pulse)

                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [emerald.opacity(0.65), cyanAccent.opacity(0.45), emerald.opacity(0.20)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.8
                            )
                            .frame(width: 78, height: 78)

                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.10, green: 0.24, blue: 0.22),
                                        Color(red: 0.06, green: 0.13, blue: 0.16)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 68, height: 68)

                        Image(systemName: coach.shieldMediaWasPaused ? "play.slash.fill" : "hand.raised.fill")
                            .font(.system(size: 27, weight: .semibold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.white, emerald],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: emerald.opacity(0.45), radius: 10)
                    }

                    // Main Headline & Subtitle
                    VStack(spacing: 8) {
                        Text(headlineText)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)

                        Text(subtitleText)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.68))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    // Caught Distraction + Purity Pill
                    HStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(warmAmber)
                                .frame(width: 7, height: 7)
                                .shadow(color: warmAmber.opacity(0.8), radius: 4)
                            Text(coach.shieldTargetTitle.isEmpty ? "Entertainment" : coach.shieldTargetTitle)
                                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.92))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.07), in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.11), lineWidth: 1))

                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(emerald)
                            Text("\(coach.currentSessionPurity)% Focus")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(emerald)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(emerald.opacity(0.12), in: Capsule())
                        .overlay(Capsule().stroke(emerald.opacity(0.28), lineWidth: 1))
                    }

                    // Recent Study Destination Preview Row
                    HStack(spacing: 9) {
                        Image(systemName: "arrow.uturn.backward.circle.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(cyanAccent)
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text("YOUR RECENT STUDY WORKSPACE")
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .tracking(0.8)
                                .foregroundStyle(.white.opacity(0.46))
                            Text(coach.shieldReturnDestinationLabel)
                                .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.94))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .stroke(cyanAccent.opacity(0.24), lineWidth: 1)
                    )

                    // Primary Action: Back to Recent Study App / Tab
                    Button {
                        if coach.isShieldPreviewMode {
                            coach.hideEntertainmentShield(animated: true)
                        } else {
                            coach.returnToStudyApp()
                        }
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 14, weight: .bold))
                            Text(coach.isShieldPreviewMode ? "Close Preview" : "Back to \(coach.shieldReturnButtonTitle)")
                                .font(.system(size: 15.5, weight: .bold, design: .rounded))
                                .lineLimit(1)
                        }
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 20)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.56, green: 0.96, blue: 0.42),
                                    Color(red: 0.34, green: 0.88, blue: 0.62)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .shadow(color: emerald.opacity(0.32 + 0.14 * pulse), radius: 16, y: 6)
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.defaultAction)

                    // Secondary Escape Hatches
                    HStack(spacing: 12) {
                        if !coach.isShieldPreviewMode {
                            Button {
                                coach.markCurrentAsStudyForSession()
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "checkmark.circle")
                                        .font(.system(size: 11.5, weight: .semibold))
                                    Text(allowStudyLabel)
                                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                        .lineLimit(1)
                                }
                                .foregroundStyle(.white.opacity(0.84))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.white.opacity(0.08), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                            }
                            .buttonStyle(.plain)

                            Button {
                                coach.snoozeShield(minutes: 2)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "clock")
                                        .font(.system(size: 11.5, weight: .semibold))
                                    Text("Snooze 2m")
                                        .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                }
                                .foregroundStyle(.white.opacity(0.62))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.white.opacity(0.05), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.09), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .keyboardShortcut(.cancelAction)
                        } else {
                            HStack(spacing: 8) {
                                Text("Press Return, Esc, or click above to close this preview.")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.52))
                                Button("") {
                                    coach.hideEntertainmentShield(animated: true)
                                }
                                .buttonStyle(.plain)
                                .keyboardShortcut(.cancelAction)
                                .frame(width: 0, height: 0)
                                .opacity(0)
                            }
                        }
                    }
                }
                .padding(.horizontal, 30)
                .padding(.vertical, 28)
                .frame(width: 490)
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.08, green: 0.10, blue: 0.13).opacity(0.95),
                                    Color(red: 0.05, green: 0.06, blue: 0.09).opacity(0.97)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.18),
                                    emerald.opacity(0.24),
                                    Color.white.opacity(0.06)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.2
                        )
                )
                .shadow(color: .black.opacity(0.65), radius: 42, y: 18)
                .scaleEffect(cardScale)
                .offset(y: cardOffsetY)
                .opacity(cardOpacity)
            }
        }
    }

    private var headlineText: String {
        if coach.shieldCategory == "YouTube Shorts" {
            return "Shorts Paused — Back to Focus"
        }
        if coach.shieldMediaWasPaused {
            return "Video Paused — Stay Locked In"
        }
        return "Time to Jump Back to Study"
    }

    private var subtitleText: String {
        if coach.shieldMediaWasPaused {
            return "Your focus timer is safely paused and the video was stopped so you don't lose your flow. One click takes you right back."
        }
        return "Your focus session is still active. Jump straight back to your work tab and keep your streak clean."
    }

    private var allowStudyLabel: String {
        if !coach.currentChannelName.isEmpty {
            let trimmed = coach.currentChannelName.count > 18
                ? String(coach.currentChannelName.prefix(17)) + "…"
                : coach.currentChannelName
            return "Allow \(trimmed)"
        }
        return "This is Study · Allow"
    }
}
