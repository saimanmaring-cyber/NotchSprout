import AppKit
import SwiftUI

/// Real anodized hardware keycap press feedback (zero @State — uses SwiftUI's native configuration.isPressed).
/// Compresses instantaneously on pointer-down and snaps back with a crisp, critically-damped spring on release.
struct HardwareKeycapButtonStyle: ButtonStyle {
    var pressScale: CGFloat = 0.965
    var pressDepth: CGFloat = 0.8

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressScale : 1.0)
            .offset(y: configuration.isPressed ? pressDepth : 0.0)
            .brightness(configuration.isPressed ? -0.04 : 0.0)
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: 0.055)
                    : .spring(response: 0.16, dampingFraction: 0.84),
                value: configuration.isPressed
            )
    }
}

/// Native AppKit 2-finger trackpad scroll / swipe wheel listener for the Curved Embossed Clock Dial.
/// Streams 1:1 continuous sub-minute movement into the curved drum, fires crisp 1-minute mechanical
/// detents on crossing, applies soft rubber-band resistance at the 1 min / 240 min stops, and settles
/// magnetically back to center when fingers lift.
struct HardwareDialScrollOverlay: NSViewRepresentable {
    var currentMinutes: Int
    var onContinuousOffset: (Double) -> Void
    var onStep: (Int) -> Void
    var onScrollEnded: () -> Void

    func makeNSView(context: Context) -> DialScrollNSView {
        let view = DialScrollNSView()
        view.currentMinutes = currentMinutes
        view.onContinuousOffset = onContinuousOffset
        view.onStep = onStep
        view.onScrollEnded = onScrollEnded
        return view
    }

    func updateNSView(_ nsView: DialScrollNSView, context: Context) {
        nsView.currentMinutes = currentMinutes
        nsView.onContinuousOffset = onContinuousOffset
        nsView.onStep = onStep
        nsView.onScrollEnded = onScrollEnded
    }

    final class DialScrollNSView: NSView {
        var currentMinutes: Int = 25
        var onContinuousOffset: ((Double) -> Void)?
        var onStep: ((Int) -> Void)?
        var onScrollEnded: (() -> Void)?

        private var accumulatedDelta: CGFloat = 0
        private var rubberOvershoot: CGFloat = 0
        private let pointsPerMinute: CGFloat = 13.0
        private var scrollMonitor: Any?
        private var settleTimer: Timer?

        override var isOpaque: Bool { false }

        override func hitTest(_ point: NSPoint) -> NSView? {
            // Pass all clicks straight through to buttons while our scoped local monitor handles 2-finger scroll.
            return nil
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            teardownMonitor()
            guard window != nil else { return }
            scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, let win = self.window, event.window === win else { return event }
                let locInView = self.convert(event.locationInWindow, from: nil)
                guard self.bounds.contains(locInView) else { return event }

                // Immediate magnetic settle when the trackpad gesture or momentum ends
                if event.phase == .ended || event.phase == .cancelled || event.momentumPhase == .ended {
                    self.handleScrollSettled()
                    return nil
                }

                let dx = event.hasPreciseScrollingDeltas ? event.scrollingDeltaX : event.deltaX * 10
                let dy = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY : event.deltaY * 10
                let dominant: CGFloat = abs(dx) >= abs(dy) ? -dx : dy
                guard abs(dominant) > 0.08 else { return nil }

                self.scheduleSettleTimer()

                // Soft rubber-band resistance at 1 min and 240 min boundaries
                let pushingLowerBound = (self.currentMinutes <= 1 && (self.accumulatedDelta + dominant) < 0)
                let pushingUpperBound = (self.currentMinutes >= 240 && (self.accumulatedDelta + dominant) > 0)

                if pushingLowerBound || pushingUpperBound {
                    self.accumulatedDelta = 0
                    self.rubberOvershoot += dominant
                    let dim: CGFloat = 26.0
                    let sign: CGFloat = self.rubberOvershoot >= 0 ? 1.0 : -1.0
                    let mag = abs(self.rubberOvershoot)
                    let damped = (mag * dim * 0.55) / (dim + 0.55 * mag)
                    let visualOffset = Double(sign * (damped / self.pointsPerMinute))
                    self.onContinuousOffset?(visualOffset)
                    return nil
                }

                // Normal weighted scroll inside bounds
                self.rubberOvershoot = 0
                self.accumulatedDelta += dominant
                var steps = 0
                while self.accumulatedDelta >= self.pointsPerMinute {
                    self.accumulatedDelta -= self.pointsPerMinute
                    steps += 1
                }
                while self.accumulatedDelta <= -self.pointsPerMinute {
                    self.accumulatedDelta += self.pointsPerMinute
                    steps -= 1
                }

                if steps != 0 {
                    let clampedSteps = max(-5, min(5, steps))
                    let projected = max(1, min(240, self.currentMinutes + clampedSteps))
                    let applied = projected - self.currentMinutes
                    if applied != 0 {
                        self.currentMinutes = projected
                        self.onStep?(applied)
                    } else {
                        self.accumulatedDelta = 0
                    }
                }

                let subMinuteOffset = Double(self.accumulatedDelta / self.pointsPerMinute)
                self.onContinuousOffset?(max(-0.95, min(0.95, subMinuteOffset)))

                // Consume scroll so it never triggers notch tab switching
                return nil
            }
        }

        private func scheduleSettleTimer() {
            settleTimer?.invalidate()
            settleTimer = Timer.scheduledTimer(withTimeInterval: 0.11, repeats: false) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.handleScrollSettled()
                }
            }
        }

        private func handleScrollSettled() {
            settleTimer?.invalidate()
            settleTimer = nil
            accumulatedDelta = 0
            rubberOvershoot = 0
            onScrollEnded?()
        }

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            if newWindow == nil {
                teardownMonitor()
            }
            super.viewWillMove(toWindow: newWindow)
        }

        isolated deinit {
            settleTimer?.invalidate()
            if let monitor = scrollMonitor {
                NSEvent.removeMonitor(monitor)
            }
        }

        private func teardownMonitor() {
            settleTimer?.invalidate()
            settleTimer = nil
            if let monitor = scrollMonitor {
                NSEvent.removeMonitor(monitor)
                scrollMonitor = nil
            }
        }
    }
}

/// Design 3 (Pro Edition) — Sculpted Anodized Hardware Desk
/// 1. Weighted curved 2.5D embossed drum dial with 1:1 sub-minute glide, soft rubber-band boundaries, and magnetic detent settle.
/// 2. Rolling odometer timer digits that roll up when adding time and down when subtracting or counting down.
/// 3. Anodized physical keycap press feedback across every button and pill.
/// 4. Guided 5-step ritual (Tag -> Task -> Music -> Theme -> Time) with a traveling selector switch and directional slide.
/// 5. Coordinated "Lock-In" launch morph with studio rim bloom when tapping Begin Focus.
/// 6. Realistic turntable motor spin-up & flywheel coast-down + quiet peripheral beat glow while studying.
struct NotchFocusHardwareDeckView: View {
    var viewModel: TimerViewModel
    var onSnapToNotch: () -> Void

    @Namespace private var deckAnimNS

    // Refined Pro Anodized Palette
    private let accentOrangeTop = Color(red: 1.00, green: 0.49, blue: 0.22)
    private let accentOrangeBot = Color(red: 0.92, green: 0.34, blue: 0.09)
    private let accentOrange    = Color(red: 1.00, green: 0.43, blue: 0.16)
    private let accentLime      = Color(red: 0.56, green: 0.92, blue: 0.36)
    private let accentCyan      = Color(red: 0.38, green: 0.86, blue: 0.96)
    private let accentAmber     = Color(red: 1.00, green: 0.76, blue: 0.26)
    private let accentMint      = Color(red: 0.44, green: 0.90, blue: 0.62)

    private let chassisTop      = Color(red: 0.098, green: 0.102, blue: 0.114)
    private let chassisBottom   = Color(red: 0.062, green: 0.065, blue: 0.074)
    private let raisedPillTop   = Color(red: 0.135, green: 0.140, blue: 0.155)
    private let raisedPillBot   = Color(red: 0.088, green: 0.092, blue: 0.104)

    private var isOceanTheme: Bool { viewModel.notchBarStyle == .ocean }

    private var recessedDark: Color {
        isOceanTheme
            ? Color(red: 0.02, green: 0.09, blue: 0.16).opacity(0.32)
            : Color(red: 0.032, green: 0.035, blue: 0.041)
    }

    private var isRunning: Bool { viewModel.state == .running }
    private var isSessionActive: Bool { viewModel.state == .running || viewModel.state == .paused }
    private var isMusicAnimating: Bool { viewModel.isStudyMusicActivelyPlaying }

    private var activeAccent: Color {
        viewModel.isBreakMode ? accentCyan : accentOrange
    }

    private var ledColor: Color {
        if viewModel.isBreakMode { return accentCyan }
        switch viewModel.state {
        case .running:  return accentOrange
        case .paused:   return accentAmber
        case .finished: return accentLime
        case .idle:     return Color.white.opacity(0.45)
        }
    }

    private var activeTaskTitle: String {
        viewModel.studyStore.activeTask?.title ?? (viewModel.selectedTag.isEmpty ? "Deep Focus" : viewModel.selectedTag)
    }

    private var currentMinutes: Int {
        max(1, Int((Double(viewModel.remainingSeconds) / 60.0).rounded()))
    }

    private var armedMusicLabel: String {
        (!viewModel.soundEnabled || viewModel.ambientMode == .off) ? "Silent" : viewModel.ambientMode.rawValue
    }

    var body: some View {
        VStack(spacing: 7) {
            // 1. TOP SCULPTED PRO HARDWARE DESK
            //    Resting Pro Desk -> Guided 5-Step Setup Wizard -> Live Precision Run Mode
            GeometryReader { deskGeo in
                Group {
                    if isSessionActive {
                        livePrecisionRunDeck
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.975)),
                                removal: .opacity.combined(with: .scale(scale: 0.985))
                            ))
                    } else if viewModel.isHardwareSetupWizardOpen {
                        guidedMultiStepWizardDeck
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.982)),
                                removal: .opacity.combined(with: .scale(scale: 0.982))
                            ))
                    } else {
                        restingProHardwareDesk
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.985)),
                                removal: .opacity.combined(with: .scale(scale: 0.985))
                            ))
                    }
                }
                .frame(width: deskGeo.size.width, height: deskGeo.size.height)
                .onContinuousHover(coordinateSpace: .local) { phase in
                    switch phase {
                    case .active(let loc):
                        let normX = max(0.0, min(1.0, loc.x / max(1.0, deskGeo.size.width)))
                        viewModel.hardwareDeskPointerX = normX
                        if !viewModel.isHardwareDeskHovered {
                            viewModel.isHardwareDeskHovered = true
                        }
                    case .ended:
                        viewModel.isHardwareDeskHovered = false
                    }
                }
            }
            .frame(height: 152)
            .padding(.horizontal, 12)
            .animation(.spring(response: 0.42, dampingFraction: 0.84), value: isSessionActive)
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: viewModel.isHardwareSetupWizardOpen)

            // 2. MIDDLE PANEL — Interactive Smart Break Studio during breaks, or Study Analytics Card during focus
            Group {
                if isSessionActive && viewModel.isBreakMode && !viewModel.isShowingStatsDuringBreak {
                    SmartBreakInteractiveStudioView(viewModel: viewModel, isOceanTheme: isOceanTheme)
                        .frame(height: 152)
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                } else {
                    ZStack(alignment: .topTrailing) {
                        NotchProgressAnalyticsCard(
                            store: viewModel.studyStore,
                            coach: viewModel.coach,
                            cardHeight: 152,
                            sparkRipplePulse: viewModel.animations.sparkLandingPulse,
                            onOpenSettings: {
                                viewModel.selectedDashboardNav = "Analytics"
                                withAnimation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14)) {
                                    viewModel.activeNotchDrawer = 1
                                }
                            }
                        )

                        if isSessionActive && viewModel.isBreakMode {
                            Button {
                                ChartHapticTickEngine.shared.playTick(step: 1)
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                    viewModel.isShowingStatsDuringBreak = false
                                }
                            } label: {
                                HStack(spacing: 3.5) {
                                    Image(systemName: viewModel.activeBreakMode.symbol)
                                        .font(.system(size: 8.0, weight: .bold))
                                    Text("Break Guide")
                                        .font(.system(size: 8.4, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(.black.opacity(0.92))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(viewModel.activeBreakMode.accentColor, in: Capsule())
                                .shadow(color: viewModel.activeBreakMode.accentColor.opacity(0.4), radius: 4)
                            }
                            .buttonStyle(HardwareKeycapButtonStyle())
                            .padding(.top, 8)
                            .padding(.trailing, 8)
                        }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.985)))
                }
            }
            .padding(.horizontal, 12)
            .animation(.spring(response: 0.30, dampingFraction: 0.86), value: viewModel.isBreakMode)
            .animation(.spring(response: 0.28, dampingFraction: 0.86), value: viewModel.isShowingStatsDuringBreak)

            // 3. BOTTOM HAIRLINE HARDWARE STATUS BAR
            hardwareStatusBar
                .padding(.horizontal, 12)
                .padding(.bottom, 6)
        }
        .padding(.top, 2)
    }

    // MARK: - MODE 1: RESTING PRO HARDWARE DESK (Clean, Sculpted, Weighted Curved Drum Dial)
    private var restingProHardwareDesk: some View {
        VStack(spacing: 8) {
            // Top Row: Clean Focus Context (Left — Zero Music Clutter) + Sculpted "Start Session" Button (Right)
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    FocusCompanionView(
                        companion: viewModel.selectedCharacter,
                        state: .idle,
                        progress: 0.65,
                        size: 13
                    )

                    if !viewModel.selectedTag.isEmpty {
                        Text("#\(viewModel.selectedTag)")
                            .font(.system(size: 9.0, weight: .semibold, design: .rounded))
                            .foregroundStyle(accentLime.opacity(0.92))
                            .lineLimit(1)
                    }

                    if let task = viewModel.studyStore.activeTask {
                        if !viewModel.selectedTag.isEmpty {
                            Text("·")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white.opacity(0.26))
                        }
                        Text(task.title)
                            .font(.system(size: 10.4, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.90))
                            .lineLimit(1)
                    } else if viewModel.selectedTag.isEmpty {
                        Text("Deep Focus")
                            .font(.system(size: 10.4, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.84))
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(recessedDark.opacity(0.85), in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.black.opacity(0.55), Color.white.opacity(0.11)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.75
                        )
                )

                Spacer(minLength: 4)

                // Tactile Embossed "Start Session" — opens the 5-step guided setup (never starts immediately!)
                Button {
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.85)) {
                        viewModel.openHardwareSetupWizard()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 8.5, weight: .bold))
                        Text("Start Session")
                            .font(.system(size: 10.2, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(Color.black.opacity(0.92))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 6.5)
                    .background(
                        LinearGradient(
                            colors: [accentOrangeTop, accentOrangeBot],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        in: Capsule()
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.42), Color.black.opacity(0.18)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 0.85
                            )
                    )
                    .shadow(color: accentOrange.opacity(0.34), radius: 7, y: 2)
                }
                .buttonStyle(HardwareKeycapButtonStyle())
            }

            // Interactive Curved Embossed Dial Zone (Rolling Odometer Readout + Weighted 2.5D Drum Dial)
            VStack(spacing: 7) {
                // Center Embossed Glass Time Capsule with subtle machined - / + buttons & Focus/Break pill
                HStack(spacing: 10) {
                    // Subtle Focus / Break toggle on left (uses smart adaptive break length)
                    Button {
                        let breakMins = viewModel.recommendedBreakMinutesForCurrentSession
                        let targetMins = viewModel.isBreakMode ? viewModel.lastFocusDurationMinutes : breakMins
                        viewModel.hardwareDialDirection = targetMins >= currentMinutes ? 1 : -1
                        ChartHapticTickEngine.shared.playTick(step: targetMins)
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                            if viewModel.isBreakMode {
                                viewModel.setDuration(minutes: viewModel.lastFocusDurationMinutes, isBreak: false)
                            } else {
                                viewModel.setDuration(minutes: breakMins, isBreak: true)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(activeAccent)
                                .frame(width: 5, height: 5)
                                .shadow(color: activeAccent.opacity(0.75), radius: 3)
                            Text(viewModel.isBreakMode ? "Break" : "Focus")
                                .font(.system(size: 9.2, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.76))
                        }
                        .padding(.horizontal, 8.5)
                        .padding(.vertical, 4.5)
                        .background(raisedPillSurface, in: Capsule())
                        .overlay(embossedCapsuleStroke)
                        .animation(.easeInOut(duration: 0.38), value: viewModel.isBreakMode)
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())

                    Spacer(minLength: 4)

                    // Tactile - / Rolling Embossed Time Readout / +
                    HStack(spacing: 7) {
                        machinedCircleStepButton(symbol: "minus") {
                            adjustDialMinutes(by: -1)
                        }

                        embossedTimeCapsule(fontSize: 22.0, horizontalPad: 16, verticalPad: 4)

                        machinedCircleStepButton(symbol: "plus") {
                            adjustDialMinutes(by: 1)
                        }
                    }

                    Spacer(minLength: 4)

                    // Quiet minutes indicator matching symmetry on right
                    Text("\(currentMinutes) min")
                        .font(.system(size: 9.2, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.46))
                        .contentTransition(.numericText(countsDown: viewModel.hardwareDialDirection < 0))
                        .animation(.spring(response: 0.22, dampingFraction: 0.88), value: currentMinutes)
                        .frame(minWidth: 46, alignment: .trailing)
                }

                // Signature Weighted Curved Embossed Drum Dial
                curvedEmbossedClockDial(height: 44)
            }
            .overlay(
                HardwareDialScrollOverlay(
                    currentMinutes: currentMinutes,
                    onContinuousOffset: { offset in
                        viewModel.hardwareDialVisualOffset = offset
                    },
                    onStep: { stepDelta in
                        adjustDialMinutes(by: stepDelta)
                    },
                    onScrollEnded: {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
                            viewModel.hardwareDialVisualOffset = 0.0
                        }
                    }
                )
            )
            .onHover { hovering in
                viewModel.isHoveringTimerDial = hovering
                viewModel.portal.isHoveringHorizontalScrollRow = hovering
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(proChassisBackground)
        .overlay(proChassisBorder(glowColor: Color.white.opacity(0.16)))
    }

    // MARK: - MODE 2: GUIDED 5-STEP PRE-SESSION RITUAL (Tag -> Task -> Music -> Theme -> Time)
    private var guidedMultiStepWizardDeck: some View {
        let step = viewModel.hardwareDeckStep
        let isLastStep = (step == 4)
        let movingForward = (viewModel.hardwareDeckStepDirection >= 0)

        return VStack(spacing: 8) {
            // Top Stepper Bar: 5 Tactile Step Pills with Traveling Selector Switch + Close (×)
            HStack(spacing: 4) {
                wizardStepPill(index: 0, title: "Tag", isFilled: !viewModel.selectedTag.isEmpty)
                wizardStepPill(index: 1, title: "Task", isFilled: viewModel.studyStore.activeTask != nil)
                wizardStepPill(index: 2, title: "Music", isFilled: viewModel.soundEnabled && viewModel.ambientMode != .off)
                wizardStepPill(index: 3, title: "Theme", isFilled: true)
                wizardStepPill(index: 4, title: "Time", isFilled: true)

                Spacer(minLength: 4)

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        viewModel.cancelHardwareSetupWizard()
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.62))
                        .frame(width: 22, height: 22)
                        .background(raisedPillSurface, in: Circle())
                        .overlay(embossedCircleStroke)
                }
                .buttonStyle(HardwareKeycapButtonStyle())
                .help("Cancel Setup")
            }

            // Active Step Content Stage — Directional Horizontal Slide
            ZStack {
                Group {
                    switch step {
                    case 0:
                        wizardStep0TagStage
                    case 1:
                        wizardStep1TaskStage
                    case 2:
                        wizardStep2MusicStage
                    case 3:
                        wizardStep3ThemeStage
                    default:
                        wizardStep4TimeStage
                    }
                }
                .id(step)
                .transition(.asymmetric(
                    insertion: .move(edge: movingForward ? .trailing : .leading)
                        .combined(with: .opacity)
                        .combined(with: .scale(scale: 0.985)),
                    removal: .move(edge: movingForward ? .leading : .trailing)
                        .combined(with: .opacity)
                        .combined(with: .scale(scale: 0.985))
                ))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .animation(.spring(response: 0.28, dampingFraction: 0.86), value: step)

            // Bottom Wizard Navigation Rail
            HStack(spacing: 8) {
                Button {
                    ChartHapticTickEngine.shared.playTick(step: max(0, step - 1))
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        if step == 0 {
                            viewModel.cancelHardwareSetupWizard()
                        } else {
                            viewModel.setHardwareDeckStep(step - 1)
                        }
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        if step > 0 {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 8.0, weight: .bold))
                        }
                        Text(step == 0 ? "Cancel" : "Back")
                            .font(.system(size: 9.4, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(raisedPillSurface, in: Capsule())
                    .overlay(embossedCapsuleStroke)
                }
                .buttonStyle(HardwareKeycapButtonStyle())

                Spacer(minLength: 4)

                // Clean inline Tag · Task · Music summary
                wizardCleanSummaryRow

                Spacer(minLength: 4)

                if isLastStep {
                    // Final Launch Button — Coordinated Lock-In Launch + Smooth Music Swell!
                    Button {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
                            viewModel.startDirectFromHardwareDeck()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 8.5, weight: .bold))
                            Text("Begin Focus")
                                .font(.system(size: 10.0, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(Color.black.opacity(0.92))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 5.5)
                        .background(
                            LinearGradient(
                                colors: [accentOrangeTop, accentOrangeBot],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            in: Capsule()
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.42), Color.black.opacity(0.18)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 0.85
                                )
                        )
                        .shadow(color: accentOrange.opacity(0.36), radius: 7, y: 2)
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                } else {
                    Button {
                        ChartHapticTickEngine.shared.playTick(step: step + 1)
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                            viewModel.setHardwareDeckStep(step + 1)
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text("Next")
                                .font(.system(size: 9.6, weight: .bold, design: .rounded))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8.0, weight: .bold))
                        }
                        .foregroundStyle(.black.opacity(0.90))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.92), in: Capsule())
                        .overlay(
                            Capsule().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.7)
                        )
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(proChassisBackground)
        .overlay(proChassisBorder(glowColor: accentOrange.opacity(0.28)))
    }

    private var wizardCleanSummaryRow: some View {
        HStack(spacing: 5) {
            Text(viewModel.selectedTag.isEmpty ? "No Tag" : "#\(viewModel.selectedTag)")
                .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                .foregroundStyle(viewModel.selectedTag.isEmpty ? .white.opacity(0.36) : accentLime.opacity(0.92))
                .lineLimit(1)

            Text("·")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.24))

            Text(viewModel.studyStore.activeTask?.title ?? "Free Focus")
                .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.80))
                .lineLimit(1)

            Text("·")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.24))

            Text(armedMusicLabel)
                .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                .foregroundStyle((!viewModel.soundEnabled || viewModel.ambientMode == .off) ? .white.opacity(0.38) : accentAmber.opacity(0.92))
                .lineLimit(1)
        }
    }

    private func wizardStepPill(index: Int, title: String, isFilled: Bool) -> some View {
        let active = (viewModel.hardwareDeckStep == index)
        let passed = (viewModel.hardwareDeckStep > index)
        return Button {
            ChartHapticTickEngine.shared.playTick(step: index)
            withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                viewModel.setHardwareDeckStep(index)
            }
        } label: {
            HStack(spacing: 4) {
                Circle()
                    .fill(active ? accentOrange : (passed && isFilled ? accentLime.opacity(0.80) : Color.white.opacity(0.20)))
                    .frame(width: 4.5, height: 4.5)
                    .shadow(color: active ? accentOrange.opacity(0.85) : .clear, radius: 3)
                Text(title)
                    .font(.system(size: 9.0, weight: active ? .bold : .medium, design: .rounded))
                    .foregroundStyle(active ? .white : .white.opacity(passed ? 0.68 : 0.48))
            }
            .padding(.horizontal, 8.5)
            .padding(.vertical, 4.5)
            .background {
                ZStack {
                    Capsule()
                        .fill(recessedDark.opacity(0.85))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.07), lineWidth: 0.75))

                    if active {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.16), Color.white.opacity(0.08)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                Capsule().strokeBorder(accentOrange.opacity(0.52), lineWidth: 0.8)
                            )
                            .matchedGeometryEffect(id: "wizardStepHighlight", in: deckAnimNS)
                    }
                }
            }
        }
        .buttonStyle(HardwareKeycapButtonStyle(pressScale: 0.97, pressDepth: 0.5))
    }

    // MARK: Wizard Step 1 — Tag
    private var wizardStep0TagStage: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Step 1 · Choose a Focus Tag")
                    .font(.system(size: 10.2, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.82))
                Spacer()
                if !viewModel.selectedTag.isEmpty {
                    Text("#\(viewModel.selectedTag)")
                        .font(.system(size: 9.2, weight: .bold, design: .rounded))
                        .foregroundStyle(accentLime)
                }
            }

            if viewModel.isAddingHardwareTag {
                HStack(spacing: 6) {
                    TextField("Type new tag name...", text: Binding(
                        get: { viewModel.hardwareNewTagText },
                        set: { viewModel.hardwareNewTagText = $0 }
                    ))
                    .textFieldStyle(.plain)
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .onSubmit { viewModel.addHardwareDeskTag() }

                    Button { viewModel.addHardwareDeskTag() } label: {
                        Text("Add")
                            .font(.system(size: 9.2, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(accentLime, in: Capsule())
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())

                    Button {
                        viewModel.isAddingHardwareTag = false
                        viewModel.hardwareNewTagText = ""
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(recessedDark, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(accentLime.opacity(0.40), lineWidth: 0.8))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5.5) {
                        let noTag = viewModel.selectedTag.isEmpty
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 0)
                            viewModel.selectedTag = ""
                        } label: {
                            Text("No Tag")
                                .font(.system(size: 9.6, weight: noTag ? .bold : .medium, design: .rounded))
                                .foregroundStyle(noTag ? .black : .white.opacity(0.72))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(
                                    noTag ? AnyShapeStyle(Color.white.opacity(0.92)) : AnyShapeStyle(raisedPillSurface),
                                    in: RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                        .strokeBorder(noTag ? Color.white.opacity(0.4) : Color.white.opacity(0.10), lineWidth: 0.75)
                                )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())

                        ForEach(viewModel.studyStore.customTags, id: \.self) { tag in
                            let selected = viewModel.selectedTag == tag
                            Button {
                                ChartHapticTickEngine.shared.playTick(step: 1)
                                viewModel.selectedTag = tag
                            } label: {
                                Text("#\(tag)")
                                    .font(.system(size: 9.6, weight: selected ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(selected ? .black : .white.opacity(0.84))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7)
                                    .background(
                                        selected ? AnyShapeStyle(accentLime) : AnyShapeStyle(raisedPillSurface),
                                        in: RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                            .strokeBorder(selected ? Color.white.opacity(0.38) : Color.white.opacity(0.10), lineWidth: 0.75)
                                    )
                            }
                            .buttonStyle(HardwareKeycapButtonStyle())
                        }

                        Button {
                            viewModel.isAddingHardwareTag = true
                            viewModel.hardwareNewTagText = ""
                        } label: {
                            HStack(spacing: 3.5) {
                                Image(systemName: "plus")
                                    .font(.system(size: 8.5, weight: .bold))
                                Text("New Tag")
                                    .font(.system(size: 9.4, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(.white.opacity(0.68))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(recessedDark, in: RoundedRectangle(cornerRadius: 8.5, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.12), style: StrokeStyle(lineWidth: 0.75, dash: [3, 2]))
                            )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                    }
                    .padding(.vertical, 1)
                }
                .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    // MARK: Wizard Step 2 — Task
    private var wizardStep1TaskStage: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Step 2 · Pick a Study Task")
                    .font(.system(size: 10.2, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.82))
                Spacer()
                Text(viewModel.studyStore.activeTask?.title ?? "Free Focus")
                    .font(.system(size: 9.2, weight: .bold, design: .rounded))
                    .foregroundStyle(accentOrange)
                    .lineLimit(1)
            }

            if viewModel.isAddingHardwareTask {
                HStack(spacing: 6) {
                    TextField("What will you work on?", text: Binding(
                        get: { viewModel.hardwareNewTaskText },
                        set: { viewModel.hardwareNewTaskText = $0 }
                    ))
                    .textFieldStyle(.plain)
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .onSubmit { viewModel.addHardwareDeskTask() }

                    Button { viewModel.addHardwareDeskTask() } label: {
                        Text("Add")
                            .font(.system(size: 9.2, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(accentOrange, in: Capsule())
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())

                    Button {
                        viewModel.isAddingHardwareTask = false
                        viewModel.hardwareNewTaskText = ""
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(recessedDark, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(accentOrange.opacity(0.42), lineWidth: 0.8))
            } else {
                let pending = viewModel.studyStore.pendingTasks
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5.5) {
                        let isFree = (viewModel.studyStore.activeTask == nil)
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 0)
                            viewModel.studyStore.selectTask(id: nil)
                        } label: {
                            Text("Free Focus")
                                .font(.system(size: 9.6, weight: isFree ? .bold : .medium, design: .rounded))
                                .foregroundStyle(isFree ? .black : .white.opacity(0.76))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(
                                    isFree ? AnyShapeStyle(Color.white.opacity(0.92)) : AnyShapeStyle(raisedPillSurface),
                                    in: RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                        .strokeBorder(isFree ? Color.white.opacity(0.4) : Color.white.opacity(0.10), lineWidth: 0.75)
                                )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())

                        ForEach(pending.prefix(12)) { task in
                            let selected = (viewModel.studyStore.activeTaskID == task.id)
                            Button {
                                ChartHapticTickEngine.shared.playTick(step: 2)
                                viewModel.studyStore.selectTask(id: task.id)
                                if !task.tag.isEmpty && viewModel.selectedTag.isEmpty {
                                    viewModel.selectedTag = task.tag
                                }
                            } label: {
                                Text(task.title)
                                    .font(.system(size: 9.6, weight: selected ? .bold : .medium, design: .rounded))
                                    .lineLimit(1)
                                    .foregroundStyle(selected ? .black : .white.opacity(0.84))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7)
                                    .background(
                                        selected
                                            ? AnyShapeStyle(LinearGradient(colors: [accentOrangeTop, accentOrangeBot], startPoint: .top, endPoint: .bottom))
                                            : AnyShapeStyle(raisedPillSurface),
                                        in: RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                            .strokeBorder(selected ? Color.white.opacity(0.38) : Color.white.opacity(0.10), lineWidth: 0.75)
                                    )
                            }
                            .buttonStyle(HardwareKeycapButtonStyle())
                        }

                        Button {
                            viewModel.isAddingHardwareTask = true
                            viewModel.hardwareNewTaskText = ""
                        } label: {
                            HStack(spacing: 3.5) {
                                Image(systemName: "plus")
                                    .font(.system(size: 8.5, weight: .bold))
                                Text("Add Task")
                                    .font(.system(size: 9.4, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(.white.opacity(0.68))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(recessedDark, in: RoundedRectangle(cornerRadius: 8.5, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.12), style: StrokeStyle(lineWidth: 0.75, dash: [3, 2]))
                            )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                    }
                    .padding(.vertical, 1)
                }
                .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    // MARK: Wizard Step 3 — Music (All Tracks in One Single Compact Horizontal Row)
    private var wizardStep2MusicStage: some View {
        let isMutedOrOff = !viewModel.soundEnabled || viewModel.ambientMode == .off
        return VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Step 3 · Choose Study Music")
                    .font(.system(size: 10.2, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.82))
                Spacer()
                Text(armedMusicLabel)
                    .font(.system(size: 9.2, weight: .bold, design: .rounded))
                    .foregroundStyle(isMutedOrOff ? .white.opacity(0.48) : accentAmber)
                    .lineLimit(1)
            }

            HStack(spacing: 7) {
                Button {
                    if viewModel.isPreviewingMusic {
                        viewModel.stopStudyMusicPreview()
                    } else if !isMutedOrOff {
                        viewModel.previewStudyMusicTrack(viewModel.ambientMode)
                    }
                } label: {
                    let previewPulse = CGFloat(viewModel.liveBeatPulse)
                    let previewLevel = CGFloat(viewModel.liveAudioLevel)
                    ZStack {
                        if viewModel.isPreviewingMusic {
                            Circle()
                                .stroke(accentOrange.opacity(Double(max(0.08, 0.36 - previewPulse * 0.14))), lineWidth: 0.85)
                                .frame(width: 24, height: 24)
                                .scaleEffect(1.10 + previewLevel * 0.34 + previewPulse * 0.24)
                                .animation(.interpolatingSpring(stiffness: 240, damping: 20), value: previewPulse)

                            Circle()
                                .stroke(accentAmber.opacity(Double(max(0.12, 0.48 - previewLevel * 0.12))), lineWidth: 0.75)
                                .frame(width: 24, height: 24)
                                .scaleEffect(1.04 + previewLevel * 0.18 + previewPulse * 0.12)
                                .animation(.interpolatingSpring(stiffness: 280, damping: 22), value: previewLevel)
                        }

                        Circle()
                            .fill(recessedDark)
                            .frame(width: 24, height: 24)
                            .overlay(Circle().strokeBorder(viewModel.isPreviewingMusic ? accentOrange : (isMutedOrOff ? Color.white.opacity(0.14) : accentOrange.opacity(0.45)), lineWidth: 0.9))
                            .shadow(color: viewModel.isPreviewingMusic ? accentOrange.opacity(Double(0.25 + previewPulse * 0.35)) : .clear, radius: 5)
                        Image(systemName: viewModel.isPreviewingMusic ? "speaker.wave.2.fill" : (isMutedOrOff ? "speaker.slash" : "play.fill"))
                            .font(.system(size: 7.8, weight: .bold))
                            .foregroundStyle(viewModel.isPreviewingMusic ? accentOrange : .white.opacity(0.55))
                    }
                }
                .buttonStyle(HardwareKeycapButtonStyle())
                .help(viewModel.isPreviewingMusic ? "Stop Preview" : "Preview Selected Track")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4.5) {
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 0)
                            viewModel.previewStudyMusicTrack(.off)
                        } label: {
                            HStack(spacing: 3.5) {
                                Image(systemName: "speaker.slash.fill")
                                    .font(.system(size: 8.0, weight: .bold))
                                Text("Silent")
                                    .font(.system(size: 9.2, weight: isMutedOrOff ? .bold : .medium, design: .rounded))
                            }
                            .foregroundStyle(isMutedOrOff ? .black : .white.opacity(0.68))
                            .padding(.horizontal, 9.5)
                            .padding(.vertical, 6)
                            .background(
                                isMutedOrOff ? AnyShapeStyle(Color.white.opacity(0.94)) : AnyShapeStyle(raisedPillSurface),
                                in: RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                    .strokeBorder(isMutedOrOff ? Color.white.opacity(0.4) : Color.white.opacity(0.10), lineWidth: 0.7)
                            )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())

                        ForEach(StudyMood.allCases) { mood in
                            HStack(spacing: 3) {
                                Image(systemName: mood.symbol)
                                    .font(.system(size: 7.5, weight: .semibold))
                                Text(mood.rawValue)
                                    .font(.system(size: 7.8, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(accentAmber.opacity(0.75))
                            .padding(.leading, 5)
                            .padding(.trailing, 2)

                            ForEach(mood.tracks) { track in
                                let armed = !isMutedOrOff && viewModel.ambientMode == track
                                Button {
                                    ChartHapticTickEngine.shared.playTick(step: 2)
                                    viewModel.previewStudyMusicTrack(track)
                                } label: {
                                    Text(track.rawValue)
                                        .font(.system(size: 9.2, weight: armed ? .bold : .medium, design: .rounded))
                                        .foregroundStyle(armed ? .black : .white.opacity(0.78))
                                        .padding(.horizontal, 9.5)
                                        .padding(.vertical, 6)
                                        .background(
                                            armed ? AnyShapeStyle(Color.white.opacity(0.94)) : AnyShapeStyle(recessedDark),
                                            in: RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                                .strokeBorder(armed ? Color.white.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 0.7)
                                        )
                                }
                                .buttonStyle(HardwareKeycapButtonStyle())
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }
                .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    // MARK: Wizard Step 4 — Notch Theme & Companion
    private var wizardStep3ThemeStage: some View {
        VStack(spacing: 6) {
            // Row 1: Companions
            HStack(spacing: 5) {
                ForEach(FocusCompanion.allCases) { char in
                    let selected = (viewModel.notchBarStyle == .classic && viewModel.selectedCharacter == char)
                    Button {
                        ChartHapticTickEngine.shared.playTick(step: 2)
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.84)) {
                            viewModel.selectedCharacter = char
                            viewModel.notchBarStyle = .classic
                        }
                    } label: {
                        HStack(spacing: 4) {
                            FocusCompanionView(companion: char, state: .idle, progress: 0.65, size: 12)
                            Text(char.rawValue)
                                .font(.system(size: 9.0, weight: selected ? .bold : .medium, design: .rounded))
                        }
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(selected ? .black : .white.opacity(0.78))
                        .padding(.vertical, 5.5)
                        .background(
                            selected ? AnyShapeStyle(accentLime) : AnyShapeStyle(raisedPillSurface),
                            in: RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                        )
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                }
            }

            // Row 2: Notch Bar Themes
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4.5) {
                    ForEach(NotchBarStyle.allCases.filter { $0 != .classic }) { style in
                        let active = (viewModel.notchBarStyle == style)
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 3)
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.84)) {
                                viewModel.notchBarStyle = style
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: style.symbol)
                                    .font(.system(size: 8.2, weight: .semibold))
                                Text(style.rawValue)
                                    .font(.system(size: 9.0, weight: active ? .bold : .medium, design: .rounded))
                            }
                            .foregroundStyle(active ? .black : .white.opacity(0.76))
                            .padding(.horizontal, 9.5)
                            .padding(.vertical, 5.5)
                            .background(
                                active ? AnyShapeStyle(Color(red: 0.96, green: 0.93, blue: 0.82)) : AnyShapeStyle(recessedDark),
                                in: RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                    .strokeBorder(active ? Color.white.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 0.7)
                            )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                    }
                }
            }
            .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    // MARK: Wizard Step 5 — Focus Time (Weighted Curved Embossed Dial + Quick Presets)
    private var wizardStep4TimeStage: some View {
        VStack(spacing: 6) {
            // Top Row: Compact Rolling Embossed Time Readout + Presets
            HStack(spacing: 6) {
                embossedTimeCapsule(fontSize: 16.5, horizontalPad: 11, verticalPad: 3)

                HStack(spacing: 3.5) {
                    ForEach([15, 25, 45, 60], id: \.self) { mins in
                        let isSelected = !viewModel.isBreakMode && viewModel.totalSeconds == mins * 60
                        Button {
                            viewModel.hardwareDialDirection = mins >= currentMinutes ? 1 : -1
                            ChartHapticTickEngine.shared.playTick(step: mins)
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                                viewModel.setDuration(minutes: mins, isBreak: false)
                            }
                        } label: {
                            Text("\(mins)m")
                                .font(.system(size: 8.8, weight: isSelected ? .bold : .medium, design: .rounded))
                                .foregroundStyle(isSelected ? .black : .white.opacity(0.66))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4.5)
                                .background(
                                    isSelected ? AnyShapeStyle(Color.white.opacity(0.92)) : AnyShapeStyle(raisedPillSurface),
                                    in: RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                                )
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                    }

                    Button {
                        let breakMins = viewModel.recommendedBreakMinutesForCurrentSession
                        viewModel.hardwareDialDirection = breakMins >= currentMinutes ? 1 : -1
                        ChartHapticTickEngine.shared.playTick(step: breakMins)
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                            viewModel.setDuration(minutes: breakMins, isBreak: true)
                        }
                    } label: {
                        Text("Break")
                            .font(.system(size: 8.8, weight: .bold, design: .rounded))
                            .foregroundStyle(viewModel.isBreakMode ? .black : accentCyan)
                            .padding(.horizontal, 8.5)
                            .padding(.vertical, 4.5)
                            .background(
                                viewModel.isBreakMode ? accentCyan : accentCyan.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                            )
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                }
            }

            // Weighted Curved Embossed Drum Dial
            curvedEmbossedClockDial(height: 36)
        }
        .overlay(
            HardwareDialScrollOverlay(
                currentMinutes: currentMinutes,
                onContinuousOffset: { offset in
                    viewModel.hardwareDialVisualOffset = offset
                },
                onStep: { stepDelta in
                    adjustDialMinutes(by: stepDelta)
                },
                onScrollEnded: {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
                        viewModel.hardwareDialVisualOffset = 0.0
                    }
                }
            )
        )
        .onHover { hovering in
            viewModel.isHoveringTimerDial = hovering
            viewModel.portal.isHoveringHorizontalScrollRow = hovering
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    // MARK: - SIGNATURE WEIGHTED CURVED EMBOSSED 2.5D DRUM DIAL (Sub-Minute Glide + Soft Rubber-Band)
    private func curvedEmbossedClockDial(height: CGFloat) -> some View {
        let mins = currentMinutes
        let subOffset = viewModel.hardwareDialVisualOffset
        let accent = activeAccent
        let isHovering = viewModel.isHoveringTimerDial

        return ZStack {
            // 1. Machined recessed curved drum well (translucent marine glass in Ocean theme)
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(
                    LinearGradient(
                        stops: isOceanTheme ? [
                            .init(color: Color(red: 0.02, green: 0.08, blue: 0.15).opacity(0.38), location: 0.0),
                            .init(color: Color(red: 0.04, green: 0.14, blue: 0.24).opacity(0.28), location: 0.24),
                            .init(color: Color(red: 0.10, green: 0.24, blue: 0.34).opacity(0.24), location: 0.50),
                            .init(color: Color(red: 0.04, green: 0.14, blue: 0.24).opacity(0.28), location: 0.76),
                            .init(color: Color(red: 0.02, green: 0.08, blue: 0.15).opacity(0.38), location: 1.0)
                        ] : [
                            .init(color: Color(red: 0.022, green: 0.024, blue: 0.028), location: 0.0),
                            .init(color: Color(red: 0.056, green: 0.060, blue: 0.070), location: 0.24),
                            .init(color: Color(red: 0.082, green: 0.088, blue: 0.100), location: 0.50),
                            .init(color: Color(red: 0.056, green: 0.060, blue: 0.070), location: 0.76),
                            .init(color: Color(red: 0.022, green: 0.024, blue: 0.028), location: 1.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            // 2. Subtle curved vertical convex sheen (soft top overhang shadow -> satin crown -> lower bevel)
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color.black.opacity(isOceanTheme ? 0.22 : 0.62), location: 0.0),
                            .init(color: Color.white.opacity(isOceanTheme ? 0.09 : 0.055), location: 0.32),
                            .init(color: Color.clear, location: 0.68),
                            .init(color: Color.black.opacity(isOceanTheme ? 0.16 : 0.42), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // 3. Curved perspective-foreshortened Vernier ticks & numbers gliding continuously with subOffset
            Canvas { ctx, size in
                let centerX = size.width * 0.5
                let maxOffset = 14
                let maxAngle = Double.pi * 0.45
                let drumRadius = size.width * 0.485
                let baseBottom = size.height - 4.0

                // Subtle curved track baseline arc
                var arcPath = Path()
                let arcSteps = 44
                for i in 0...arcSteps {
                    let frac = (Double(i) / Double(arcSteps)) * 2.0 - 1.0
                    let theta = frac * maxAngle
                    let x = centerX + CGFloat(sin(theta)) * drumRadius
                    let curveDrop = CGFloat(1.0 - cos(theta)) * (size.height * 0.22)
                    let y = baseBottom - 1.5 + curveDrop * 0.35
                    if i == 0 {
                        arcPath.move(to: CGPoint(x: x, y: y))
                    } else {
                        arcPath.addLine(to: CGPoint(x: x, y: y))
                    }
                }
                ctx.stroke(arcPath, with: .color(Color.white.opacity(0.06)), lineWidth: 0.7)

                for offset in (-maxOffset - 2)...(maxOffset + 2) {
                    let tickMinute = mins + offset
                    guard tickMinute >= 1 && tickMinute <= 240 else { continue }

                    // Continuous sub-minute position along the curved cylinder
                    let visualPos = Double(offset) - subOffset
                    guard abs(visualPos) <= Double(maxOffset) + 0.35 else { continue }

                    let norm = visualPos / Double(maxOffset)
                    let theta = norm * maxAngle
                    let cosT = max(0.0, cos(theta))
                    let x = centerX + CGFloat(sin(theta)) * drumRadius
                    let arcDrop = CGFloat(1.0 - cosT) * (size.height * 0.24)

                    // Smooth highlight as a tick glides directly under the center jewel
                    let centerProximity = max(0.0, 1.0 - abs(visualPos) * 1.25)
                    let isCenterLocked = (centerProximity > 0.55)
                    let isMajor = (tickMinute % 5 == 0)

                    let fade = max(0.05, pow(cosT, 1.55))
                    let standardH: CGFloat = isMajor ? (size.height * 0.32) : (size.height * 0.17)
                    let centerBoostH = (size.height * 0.46 - standardH) * CGFloat(centerProximity)
                    let tickH = (standardH + centerBoostH) * CGFloat(0.72 + 0.28 * cosT)
                    let standardW: CGFloat = isMajor ? 1.25 : 0.80
                    let tickW: CGFloat = standardW + (2.15 - standardW) * CGFloat(centerProximity)

                    let yBottom = baseBottom + arcDrop * 0.30
                    let yTop = yBottom - tickH

                    if isCenterLocked || isMajor {
                        let shadowRect = CGRect(x: x - tickW * 0.5 + 0.6, y: yTop + 0.6, width: tickW, height: tickH)
                        ctx.fill(Path(roundedRect: shadowRect, cornerRadius: tickW * 0.5), with: .color(Color.black.opacity(0.55 * fade)))
                    }

                    let tickColor: Color = isCenterLocked
                        ? accent
                        : (isMajor ? Color.white.opacity(0.74 * fade) : Color.white.opacity(0.28 * fade))
                    let rect = CGRect(x: x - tickW * 0.5, y: yTop, width: tickW, height: tickH)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: tickW * 0.5), with: .color(tickColor))

                    // Major numbers gliding along the curved arc (fade smoothly right under the center jewel)
                    if isMajor && abs(visualPos) <= 12.2 && abs(visualPos) > 0.65 {
                        let centerClearFade = min(1.0, (abs(visualPos) - 0.65) / 0.85)
                        let fontSize: CGFloat = 7.4 + CGFloat(cosT) * 1.4
                        let label = Text("\(tickMinute)")
                            .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.52 * fade * centerClearFade))
                        ctx.draw(label, at: CGPoint(x: x, y: 9.0 + arcDrop * 0.65), anchor: .center)
                    }
                }

            }
            .allowsHitTesting(false)

            // 4. Deep vignette edges to complete the curved cylinder illusion
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color.black.opacity(isOceanTheme ? 0.28 : 0.72), location: 0.0),
                            .init(color: Color.clear, location: 0.16),
                            .init(color: Color.clear, location: 0.84),
                            .init(color: Color.black.opacity(isOceanTheme ? 0.28 : 0.72), location: 1.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .allowsHitTesting(false)

            // 5. Sculpted SwiftUI center jewel pointer + 5-min milestone detent halo + smooth Focus/Break sweep
            let milestone = viewModel.hardwareMilestonePulse
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(accent.opacity(milestone * 0.52))
                        .frame(width: 18, height: 18)
                        .blur(radius: 5)
                        .scaleEffect(0.75 + milestone * 0.65)

                    Path { p in
                        p.move(to: CGPoint(x: 4.0, y: 6.4))
                        p.addLine(to: CGPoint(x: 0.4, y: 0.5))
                        p.addLine(to: CGPoint(x: 7.6, y: 0.5))
                        p.closeSubpath()
                    }
                    .fill(accent)
                    .frame(width: 8, height: 7)
                    .scaleEffect(1.0 + milestone * 0.22)
                    .shadow(color: Color.black.opacity(0.65), radius: 1.0, y: 1.0)
                    .shadow(color: accent.opacity(0.35 + milestone * 0.65), radius: CGFloat(2.0 + milestone * 5.0))
                }
                .padding(.top, 1)
                Spacer(minLength: 0)
            }
            .animation(.easeInOut(duration: 0.38), value: viewModel.isBreakMode)
            .allowsHitTesting(false)

            // 6. Recessed embossed rim border (dark upper inner bevel + bright lower catch-light)
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.75),
                            (isHovering || milestone > 0.05)
                                ? accent.opacity(max(isHovering ? 0.42 : 0.14, 0.14 + milestone * 0.48))
                                : Color.white.opacity(0.14)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.95
                )
                .animation(.easeInOut(duration: 0.38), value: viewModel.isBreakMode)
                .allowsHitTesting(false)
        }
        .frame(height: height)
    }

    private func embossedTimeCapsule(fontSize: CGFloat, horizontalPad: CGFloat, verticalPad: CGFloat) -> some View {
        let milestone = viewModel.hardwareMilestonePulse
        let borderAccentOpacity = max(viewModel.isHoveringTimerDial ? 0.45 : 0.0, milestone * 0.58)
        return Group {
            if viewModel.isFinalCountdownSplitFlap {
                SplitFlapTextView(
                    text: viewModel.formattedTime,
                    slotID: "hardwareDeckTimer",
                    director: viewModel.animations,
                    shouldFlipOnChange: true,
                    font: .system(size: fontSize, weight: .bold, design: .rounded),
                    color: viewModel.isBreakMode ? accentCyan : .white
                )
            } else {
                Text(viewModel.formattedTime)
                    .font(.system(size: fontSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(viewModel.isBreakMode ? accentCyan : .white)
                    .contentTransition(.numericText(countsDown: isSessionActive ? true : (viewModel.hardwareDialDirection < 0)))
                    .animation(.spring(response: 0.24, dampingFraction: 0.88), value: viewModel.remainingSeconds)
            }
        }
            .shadow(color: activeAccent.opacity(max(viewModel.isHoveringTimerDial ? 0.32 : 0.0, milestone * 0.48)), radius: CGFloat(6.0 + milestone * 3.0))
            .padding(.horizontal, horizontalPad)
            .padding(.vertical, verticalPad)
            .background(
                LinearGradient(
                    colors: isOceanTheme
                        ? [Color(red: 0.02, green: 0.09, blue: 0.16).opacity(0.40), Color(red: 0.04, green: 0.14, blue: 0.22).opacity(0.28)]
                        : [Color(red: 0.022, green: 0.024, blue: 0.029), Color(red: 0.044, green: 0.048, blue: 0.056)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: isOceanTheme ? [
                                Color(red: 0.72, green: 0.96, blue: 1.0).opacity(0.24),
                                borderAccentOpacity > 0.02 ? activeAccent.opacity(borderAccentOpacity) : Color.white.opacity(0.12)
                            ] : [
                                Color.black.opacity(0.75),
                                borderAccentOpacity > 0.02 ? activeAccent.opacity(borderAccentOpacity) : Color.white.opacity(0.15)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.9
                    )
            )
            .scaleEffect(1.0 + milestone * 0.016)
            .animation(.easeInOut(duration: 0.38), value: viewModel.isBreakMode)
    }

    private func machinedCircleStepButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 8.8, weight: .bold))
                .foregroundStyle(.white.opacity(0.68))
                .frame(width: 24, height: 24)
                .background(raisedPillSurface, in: Circle())
                .overlay(embossedCircleStroke)
                .shadow(color: Color.black.opacity(0.35), radius: 2, y: 1)
        }
        .buttonStyle(HardwareKeycapButtonStyle())
    }

    private func adjustDialMinutes(by delta: Int) {
        viewModel.hardwareDialDirection = delta >= 0 ? 1 : -1
        viewModel.adjustMinutes(by: delta)
        ChartHapticTickEngine.shared.playTick(step: currentMinutes)
        if currentMinutes % 5 == 0 {
            viewModel.triggerHardwareMilestonePulse()
        }
    }

    // MARK: - MODE 3: LIVE PRECISION RUN MODE (Lock-In Bloom + Turntable Inertia + Quiet Rim Beat Glow)
    private var livePrecisionRunDeck: some View {
        let prog = max(0.0, min(1.0, viewModel.progress))
        let beatGlow = isMusicAnimating ? Double(viewModel.liveBeatPulse) : 0.0
        let launchBloom = viewModel.hardwareLaunchPulse

        return VStack(spacing: 8) {
            // Row 1: Status LED + Task | Sculpted Rolling Countdown (2-finger adjustable) | Controls
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        if viewModel.state == .paused {
                            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
                                let breath = 0.5 + 0.5 * sin(context.date.timeIntervalSinceReferenceDate * 2.2)
                                Circle()
                                    .fill(ledColor)
                                    .frame(width: 6, height: 6)
                                    .opacity(0.42 + breath * 0.58)
                                    .shadow(color: ledColor.opacity(0.35 + breath * 0.60), radius: CGFloat(2.0 + breath * 5.0))
                            }
                        } else {
                            Circle()
                                .fill(ledColor)
                                .frame(width: 6, height: 6)
                                .shadow(color: ledColor.opacity(0.75 + beatGlow * 0.25 + launchBloom * 0.25), radius: isRunning ? CGFloat(4.0 + beatGlow * 4.0 + launchBloom * 6.0) : 1)
                        }
                        Text(viewModel.isBreakMode ? viewModel.activeBreakMode.fullTitle : (isRunning ? "Focusing" : "Paused"))
                            .font(.system(size: 8.4, weight: .bold, design: .rounded))
                            .foregroundStyle(viewModel.isBreakMode ? viewModel.activeBreakMode.accentColor.opacity(0.92) : .white.opacity(0.56))
                    }

                    HStack(spacing: 5) {
                        FocusCompanionView(
                            companion: viewModel.selectedCharacter,
                            state: viewModel.state,
                            progress: viewModel.progress,
                            size: 14
                        )
                        Text(activeTaskTitle)
                            .font(.system(size: 10.8, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.94))
                            .lineLimit(1)
                    }

                    if !viewModel.selectedTag.isEmpty {
                        Text("#\(viewModel.selectedTag)")
                            .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                            .foregroundStyle(accentLime.opacity(0.88))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: 148, alignment: .leading)

                Spacer(minLength: 2)

                // Center: Sculpted Embossed Rolling Countdown (2-finger swipe adjusts remaining minutes smoothly)
                embossedTimeCapsule(fontSize: 22.0, horizontalPad: 14, verticalPad: 5)
                    .overlay(
                        HardwareDialScrollOverlay(
                            currentMinutes: currentMinutes,
                            onContinuousOffset: { _ in },
                            onStep: { stepDelta in
                                adjustDialMinutes(by: stepDelta)
                            },
                            onScrollEnded: {}
                        )
                    )
                    .onHover { hovering in
                        viewModel.isHoveringTimerDial = hovering
                        viewModel.portal.isHoveringHorizontalScrollRow = hovering
                    }

                Spacer(minLength: 2)

                // Right: Sculpted PAUSE/RESUME + FINISH + STOP
                HStack(spacing: 5) {
                    Button {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.80)) {
                            viewModel.startDirectFromHardwareDeck()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: isRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: 9.0, weight: .bold))
                            Text(isRunning ? "Pause" : "Resume")
                                .font(.system(size: 9.6, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.black.opacity(0.92))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(
                            LinearGradient(
                                colors: isRunning
                                    ? [accentAmber, Color(red: 0.90, green: 0.62, blue: 0.14)]
                                    : [accentOrangeTop, accentOrangeBot],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            in: Capsule()
                        )
                        .overlay(
                            Capsule().strokeBorder(Color.white.opacity(0.32), lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())

                    if viewModel.canFinishEarly {
                        Button {
                            viewModel.finishEarly()
                        } label: {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(accentLime)
                                .frame(width: 26, height: 26)
                                .background(accentLime.opacity(0.14), in: Circle())
                                .overlay(Circle().strokeBorder(accentLime.opacity(0.40), lineWidth: 0.75))
                        }
                        .buttonStyle(HardwareKeycapButtonStyle())
                        .help("Finish Early & Log Session")
                    }

                    Button {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                            viewModel.reset()
                        }
                    } label: {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 8.2, weight: .bold))
                            .foregroundStyle(.white.opacity(0.68))
                            .frame(width: 26, height: 26)
                            .background(raisedPillSurface, in: Circle())
                            .overlay(embossedCircleStroke)
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                    .help("Stop Session")
                }
            }

            // Row 2: Sculpted Recessed Progress Calibration Track (etched sea-glass channel in Ocean theme)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isOceanTheme ? Color.white.opacity(0.065) : recessedDark)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: isOceanTheme
                                            ? [Color(red: 0.72, green: 0.96, blue: 1.0).opacity(0.22), Color.white.opacity(0.09)]
                                            : [Color.black.opacity(0.70), Color.white.opacity(0.12)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 0.75
                                )
                        )

                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: isOceanTheme
                                    ? [ledColor.opacity(0.18), ledColor.opacity(0.36)]
                                    : [ledColor.opacity(0.16), ledColor.opacity(0.30)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * prog))
                        .animation(.spring(response: 0.35, dampingFraction: 0.86), value: prog)

                    Canvas { ctx, size in
                        let tickCount = 48
                        let step = size.width / CGFloat(tickCount)
                        let activeX = size.width * prog
                        for i in 1..<tickCount {
                            let x = CGFloat(i) * step
                            let isMajor = (i % 6 == 0)
                            let h: CGFloat = isMajor ? 7.0 : 3.8
                            let passed = x <= activeX
                            let col = passed
                                ? ledColor.opacity(isMajor ? 0.92 : 0.52)
                                : Color.white.opacity(isOceanTheme ? (isMajor ? 0.28 : 0.13) : (isMajor ? 0.18 : 0.08))
                            ctx.fill(Path(CGRect(x: x - 0.35, y: size.height - h - 2.0, width: 0.7, height: h)), with: .color(col))
                        }
                    }
                    .allowsHitTesting(false)

                    if viewModel.state == .paused {
                        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
                            let breath = 0.5 + 0.5 * sin(context.date.timeIntervalSinceReferenceDate * 2.2)
                            RoundedRectangle(cornerRadius: 1, style: .continuous)
                                .fill(ledColor)
                                .frame(width: 2.2, height: 14)
                                .opacity(0.42 + breath * 0.45)
                                .shadow(color: ledColor.opacity(0.28 + breath * 0.50), radius: CGFloat(1.5 + breath * 2.5))
                                .offset(x: max(4, min(geo.size.width - 6, geo.size.width * prog - 1)))
                        }
                    } else {
                        RoundedRectangle(cornerRadius: 1, style: .continuous)
                            .fill(ledColor)
                            .frame(width: 2.2, height: 14)
                            .shadow(color: ledColor.opacity(0.85), radius: 3)
                            .offset(x: max(4, min(geo.size.width - 6, geo.size.width * prog - 1)))
                            .animation(.spring(response: 0.35, dampingFraction: 0.86), value: prog)
                    }
                }
            }
            .frame(height: 18)

            // Row 3: Smart Recovery Break Strip (during Break) OR Real Beat-Synchronized Audio Deck (during Focus)
            if viewModel.isBreakMode {
                SmartBreakRecoveryStripView(viewModel: viewModel, isOceanTheme: isOceanTheme)
            } else {
                HStack(spacing: 8) {
                    Button {
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.84)) {
                            if viewModel.ambientMode == .off {
                                viewModel.ambientMode = viewModel.selectedStudyMood.tracks.first ?? .lofi8Bit
                                viewModel.soundEnabled = true
                            } else {
                                viewModel.soundEnabled.toggle()
                            }
                        }
                    } label: {
                        inertiaVinylDisc(
                            angleDegrees: viewModel.hardwareVinylAngle,
                            isSpinning: viewModel.hardwareVinylSpeed > 1.0,
                            isAnimating: isMusicAnimating,
                            beatPulse: viewModel.liveBeatPulse
                        )
                    }
                    .buttonStyle(HardwareKeycapButtonStyle())
                    .help(viewModel.soundEnabled ? "Mute Study Music" : "Unmute Study Music")

                    studioGlassSpectrumWindow(isAnimating: isMusicAnimating, bands: viewModel.liveAudioBands, peaks: viewModel.liveAudioPeakDots, beatPulse: viewModel.liveBeatPulse)
                        .frame(width: 56, height: 22)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(isMusicAnimating ? viewModel.ambientMode.rawValue : "Audio Muted")
                            .font(.system(size: 9.0, weight: .semibold, design: .rounded))
                            .foregroundStyle(isMusicAnimating ? .white.opacity(0.92) : .white.opacity(0.46))
                            .lineLimit(1)
                        Text(isMusicAnimating ? "Playing" : (viewModel.state == .paused ? "Paused" : "Tap disc to play"))
                            .font(.system(size: 7.4, weight: .medium, design: .rounded))
                            .foregroundStyle(isMusicAnimating ? accentOrange.opacity(0.85) : .white.opacity(0.36))
                    }
                    .frame(maxWidth: 96, alignment: .leading)

                    let isSilent = !viewModel.soundEnabled || viewModel.ambientMode == .off
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            Button {
                                ChartHapticTickEngine.shared.playTick(step: 0)
                                viewModel.armStudyMusicTrack(.off)
                            } label: {
                                HStack(spacing: 3) {
                                    Image(systemName: "speaker.slash.fill")
                                        .font(.system(size: 7.4, weight: .bold))
                                    Text("Silent")
                                        .font(.system(size: 8.4, weight: isSilent ? .bold : .medium, design: .rounded))
                                }
                                .foregroundStyle(isSilent ? .black : .white.opacity(0.64))
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 4)
                                .background(
                                    isSilent ? AnyShapeStyle(Color.white.opacity(0.92)) : AnyShapeStyle(raisedPillSurface),
                                    in: Capsule()
                                )
                            }
                            .buttonStyle(HardwareKeycapButtonStyle())

                            ForEach(StudyMood.allCases) { mood in
                                HStack(spacing: 2.5) {
                                    Image(systemName: mood.symbol)
                                        .font(.system(size: 7.0, weight: .semibold))
                                    Text(mood.rawValue)
                                        .font(.system(size: 7.2, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(accentAmber.opacity(0.72))
                                .padding(.leading, 4)
                                .padding(.trailing, 1)

                                ForEach(mood.tracks) { track in
                                    let active = viewModel.soundEnabled && viewModel.ambientMode == track
                                    Button {
                                        ChartHapticTickEngine.shared.playTick(step: 2)
                                        viewModel.armStudyMusicTrack(track)
                                    } label: {
                                        Text(track.rawValue)
                                            .font(.system(size: 8.4, weight: active ? .bold : .medium, design: .rounded))
                                            .foregroundStyle(active ? .black : .white.opacity(0.68))
                                            .padding(.horizontal, 7.5)
                                            .padding(.vertical, 4)
                                            .background(
                                                active ? AnyShapeStyle(Color.white.opacity(0.92)) : AnyShapeStyle(raisedPillSurface),
                                                in: Capsule()
                                            )
                                    }
                                    .buttonStyle(HardwareKeycapButtonStyle())
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(recessedDark.opacity(0.88), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.black.opacity(0.65), Color.white.opacity(0.10)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.7
                        )
                )
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            ZStack(alignment: .top) {
                proChassisBackground

                // Quiet peripheral studio rim sheen synced to launch lock-in bloom & live beat pulse
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                ledColor.opacity(min(0.24, launchBloom * 0.18 + beatGlow * 0.085)),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .allowsHitTesting(false)
            }
        )
        .overlay(proChassisBorder(glowColor: ledColor.opacity(min(0.95, 0.28 + beatGlow * 0.28 + launchBloom * 0.58))))
    }

    // MARK: - Micro-Grooved Turntable Platter & Recessed Studio Glass 7-Band Spectrum Window
    private func inertiaVinylDisc(angleDegrees: Double, isSpinning: Bool, isAnimating: Bool, beatPulse: Float) -> some View {
        let pulse = isAnimating ? CGFloat(beatPulse) : 0

        return ZStack {
            // Machined dark platter housing with kick-reactive rim glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 0.075, green: 0.078, blue: 0.090), Color(red: 0.022, green: 0.024, blue: 0.029)],
                        center: .center,
                        startRadius: 2,
                        endRadius: 13
                    )
                )
                .frame(width: 26, height: 26)
                .overlay(
                    Circle().strokeBorder(
                        isAnimating
                            ? accentOrange.opacity(0.45 + Double(pulse) * 0.52)
                            : (isSpinning ? accentOrange.opacity(0.28) : Color.white.opacity(0.14)),
                        lineWidth: 0.95 + pulse * 0.55
                    )
                )
                .scaleEffect(1.0 + pulse * 0.065)
                .shadow(color: isAnimating ? accentOrange.opacity(Double(pulse) * 0.52) : .clear, radius: 5.5)

            // Concentric vinyl micro-grooves & rotating specular sheen
            Canvas { ctx, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                for r in [CGFloat(10.8), CGFloat(8.8), CGFloat(6.8)] {
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.stroke(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.07)), lineWidth: 0.55)
                }

                // Rotating dual-opposite vinyl light sheen arcs
                let baseRad = angleDegrees * .pi / 180.0
                for offset in [0.0, Double.pi] {
                    var sheen = Path()
                    sheen.addArc(
                        center: center,
                        radius: 8.8,
                        startAngle: .radians(baseRad + offset),
                        endAngle: .radians(baseRad + offset + 0.72),
                        clockwise: false
                    )
                    ctx.stroke(
                        sheen,
                        with: .color(isAnimating ? accentOrange.opacity(0.62) : (isSpinning ? accentOrange.opacity(0.32) : Color.white.opacity(0.18))),
                        style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                    )
                }
            }
            .frame(width: 26, height: 26)
            .allowsHitTesting(false)

            // Kick-reactive warm center record label + brushed metal spindle
            Circle()
                .fill(
                    RadialGradient(
                        colors: isAnimating
                            ? [accentAmber, accentOrangeBot]
                            : [Color.white.opacity(0.26), Color.white.opacity(0.10)],
                        center: .center,
                        startRadius: 0.5,
                        endRadius: 4.5
                    )
                )
                .frame(width: 7.5 + pulse * 1.4, height: 7.5 + pulse * 1.4)
                .shadow(color: isAnimating ? accentOrange.opacity(Double(0.35 + pulse * 0.55)) : .clear, radius: 3)

            Circle()
                .fill(Color.black.opacity(0.75))
                .frame(width: 2.0, height: 2.0)
                .overlay(Circle().strokeBorder(Color.white.opacity(0.38), lineWidth: 0.4))
        }
    }

    /// Recessed Studio Glass 7-Band Spectrum Window rendered in a single zero-overhead Canvas.
    /// Driven by 60 FPS mass-spring-damper + elastic neighbor coupling + real-gravity peak-hold gems.
    private func studioGlassSpectrumWindow(isAnimating: Bool, bands: [Float], peaks: [Float], beatPulse: Float) -> some View {
        let pulse = isAnimating ? Double(beatPulse) : 0.0
        return ZStack {
            // Recessed dark studio glass housing
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.018, green: 0.020, blue: 0.025), Color(red: 0.036, green: 0.040, blue: 0.048)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Single-pass Canvas for 7 sculpted LED bars, subtle dark-glass floor reflection, and gravity peak gems
            Canvas { ctx, size in
                let count = 7
                let padX: CGFloat = 5.0
                let baselineY: CGFloat = size.height - 4.5
                let maxBarH: CGFloat = baselineY - 3.2
                let spacing: CGFloat = 2.2
                let barW = (size.width - padX * 2 - spacing * CGFloat(count - 1)) / CGFloat(count)

                // Subtle studio baseline hairline
                let baseLine = CGRect(x: padX - 1.5, y: baselineY, width: size.width - (padX - 1.5) * 2, height: 0.55)
                ctx.fill(Path(baseLine), with: .color(Color.white.opacity(0.08)))

                for i in 0..<count {
                    let x = padX + CGFloat(i) * (barW + spacing)
                    let raw = (i < bands.count) ? CGFloat(max(0, min(1, bands[i]))) : 0.0
                    let peakRaw = (i < peaks.count) ? CGFloat(max(0, min(1, peaks[i]))) : 0.0

                    // Subtle minimum resting LED height so the meter always looks alive & machined
                    let barH = isAnimating ? max(1.8, raw * maxBarH) : max(1.6, raw * maxBarH)
                    let barRect = CGRect(x: x, y: baselineY - barH, width: barW, height: barH)
                    let barPath = Path(roundedRect: barRect, cornerRadius: 1.3)

                    if isAnimating || raw > 0.02 {
                        let topTone: Color = i < 2 ? accentOrangeTop : (i < 5 ? accentAmber : accentLime)
                        let grad = Gradient(colors: [topTone, accentOrange, accentOrangeBot.opacity(0.88)])
                        ctx.fill(
                            barPath,
                            with: .linearGradient(
                                grad,
                                startPoint: CGPoint(x: x, y: baselineY - maxBarH),
                                endPoint: CGPoint(x: x, y: baselineY)
                            )
                        )

                        // Subtle 22% mirrored dark-glass floor reflection below baseline
                        let reflH = min(3.4, barH * 0.28)
                        let reflRect = CGRect(x: x, y: baselineY + 0.7, width: barW, height: reflH)
                        ctx.fill(
                            Path(roundedRect: reflRect, cornerRadius: 0.8),
                            with: .linearGradient(
                                Gradient(colors: [accentOrange.opacity(0.24), Color.clear]),
                                startPoint: CGPoint(x: x, y: baselineY + 0.7),
                                endPoint: CGPoint(x: x, y: baselineY + 0.7 + reflH)
                            )
                        )
                    } else {
                        ctx.fill(barPath, with: .color(Color.white.opacity(0.15)))
                    }

                    // Real-gravity floating peak-hold gem
                    if peakRaw > 0.035 {
                        let peakH = max(barH + 1.4, peakRaw * maxBarH + 1.4)
                        let peakY = max(1.6, baselineY - peakH)
                        let gemRect = CGRect(x: x, y: peakY, width: barW, height: 1.55)
                        let gemOpacity = isAnimating ? 0.94 : Double(min(0.8, peakRaw * 2.5))
                        ctx.fill(
                            Path(roundedRect: gemRect, cornerRadius: 0.75),
                            with: .color(Color.white.opacity(gemOpacity))
                        )
                    }
                }
            }
            .allowsHitTesting(false)

            // Subtle upper glass glare + recessed bezel rim
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.75),
                            isAnimating ? accentOrange.opacity(0.16 + pulse * 0.28) : Color.white.opacity(0.10)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.75
                )
                .allowsHitTesting(false)
        }
    }

    // MARK: - Shared Pro Tactile Materials
    private var proChassisBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(
                LinearGradient(
                    colors: isOceanTheme
                        ? [Color(red: 0.03, green: 0.11, blue: 0.19).opacity(0.32), Color(red: 0.015, green: 0.07, blue: 0.13).opacity(0.24)]
                        : [chassisTop, chassisBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .shadow(color: Color.black.opacity(isOceanTheme ? 0.14 : 0.42), radius: isOceanTheme ? 4 : 8, y: isOceanTheme ? 1 : 3)
    }

    private func proChassisBorder(glowColor: Color) -> some View {
        let px = CGFloat(viewModel.hardwareDeskPointerX)
        let sheenOpacity = viewModel.isHardwareDeskHovered ? 0.42 : 0.0
        let topEdgeColor = isOceanTheme ? Color(red: 0.72, green: 0.96, blue: 1.0).opacity(0.22) : glowColor
        let botEdgeColor = isOceanTheme ? Color.white.opacity(0.08) : Color.white.opacity(0.05)
        return ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [topEdgeColor, botEdgeColor],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.9
                )

            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: max(0.0, px - 0.22)),
                            .init(color: Color.white.opacity(sheenOpacity), location: px),
                            .init(color: .clear, location: min(1.0, px + 0.22))
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: 1.05
                )
                .mask(
                    LinearGradient(
                        colors: [.white, .clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                )
                .animation(.easeOut(duration: 0.22), value: viewModel.isHardwareDeskHovered)
        }
        .allowsHitTesting(false)
    }

    private var raisedPillSurface: LinearGradient {
        isOceanTheme
            ? LinearGradient(colors: [Color.white.opacity(0.12), Color.white.opacity(0.06)], startPoint: .top, endPoint: .bottom)
            : LinearGradient(colors: [raisedPillTop, raisedPillBot], startPoint: .top, endPoint: .bottom)
    }

    private var embossedCapsuleStroke: some View {
        Capsule()
            .strokeBorder(
                LinearGradient(
                    colors: [Color.white.opacity(0.18), Color.black.opacity(0.35)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 0.75
            )
    }

    private var embossedCircleStroke: some View {
        Circle()
            .strokeBorder(
                LinearGradient(
                    colors: [Color.white.opacity(0.18), Color.black.opacity(0.35)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 0.75
            )
    }

    // MARK: - Hairline Hardware Status Bar
    private var hardwareStatusBar: some View {
        HStack(spacing: 6) {
            Button {
                viewModel.selectedDashboardNav = "Settings"
                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    viewModel.activeNotchDrawer = 1
                }
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 10.0, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))
                    .frame(width: 22, height: 20)
                    .background(raisedPillSurface, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 5.5, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6))
            }
            .buttonStyle(HardwareKeycapButtonStyle())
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
                    Text("Stats")
                        .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(.white.opacity(0.84))
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3.5)
                .background(raisedPillSurface, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 5.5, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6))
            }
            .buttonStyle(HardwareKeycapButtonStyle())

            // PURE Streak Readout + Pin
            HStack(spacing: 3.5) {
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        viewModel.portal.activePage = .pure
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 8.0, weight: .bold))
                            .foregroundStyle(accentMint)
                        Text(viewModel.portal.pure.isPrivacyMasked ? "••:••" : PureRecoveryStore.formatLiveClock(viewModel.portal.pure.secondsSinceLastRelapse))
                            .font(.system(size: 8.6, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(accentMint)
                    }
                }
                .buttonStyle(HardwareKeycapButtonStyle())

                Button {
                    viewModel.portal.pure.showStreakOnNotch.toggle()
                } label: {
                    Image(systemName: viewModel.portal.pure.showStreakOnNotch ? "pin.fill" : "pin.slash")
                        .font(.system(size: 7.2, weight: .bold))
                        .foregroundStyle(viewModel.portal.pure.showStreakOnNotch ? accentMint : .white.opacity(0.38))
                }
                .buttonStyle(HardwareKeycapButtonStyle())
            }
            .padding(.horizontal, 7.5)
            .padding(.vertical, 3.5)
            .background(accentMint.opacity(0.10), in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 5.5, style: .continuous).strokeBorder(accentMint.opacity(0.24), lineWidth: 0.6))

            Spacer(minLength: 4)

            // Micro-LED Shield & Coach Switches
            Button {
                viewModel.coach.isEntertainmentShieldEnabled.toggle()
            } label: {
                HStack(spacing: 4) {
                    Circle()
                        .fill(viewModel.coach.isEntertainmentShieldEnabled ? Color(red: 0.45, green: 0.92, blue: 0.56) : Color.white.opacity(0.22))
                        .frame(width: 5, height: 5)
                        .shadow(color: viewModel.coach.isEntertainmentShieldEnabled ? Color(red: 0.45, green: 0.92, blue: 0.56).opacity(0.75) : .clear, radius: 3)
                    Text("Shield")
                        .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(viewModel.coach.isEntertainmentShieldEnabled ? .white.opacity(0.90) : .white.opacity(0.42))
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3.5)
                .background(raisedPillSurface, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 5.5, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6))
            }
            .buttonStyle(HardwareKeycapButtonStyle())
            .help("Auto-Pause Shorts & Entertainment Focus Shield")

            Button {
                viewModel.coach.isCoachEnabled.toggle()
            } label: {
                HStack(spacing: 4) {
                    Circle()
                        .fill(viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72) : Color.white.opacity(0.22))
                        .frame(width: 5, height: 5)
                        .shadow(color: viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72).opacity(0.75) : .clear, radius: 3)
                    Text("Coach")
                        .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(viewModel.coach.isCoachEnabled ? .white.opacity(0.90) : .white.opacity(0.42))
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3.5)
                .background(raisedPillSurface, in: RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 5.5, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6))
            }
            .buttonStyle(HardwareKeycapButtonStyle())

            Spacer(minLength: 4)

            Button {
                onSnapToNotch()
            } label: {
                Text("Snap")
                    .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.50))
            }
            .buttonStyle(HardwareKeycapButtonStyle())

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Text("Quit")
                    .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                    .foregroundStyle(accentOrange.opacity(0.88))
            }
            .buttonStyle(HardwareKeycapButtonStyle())
        }
    }
}
