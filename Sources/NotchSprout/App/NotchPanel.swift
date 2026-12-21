import AppKit
import SwiftUI

final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 3)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = true
        isMovableByWindowBackground = true
        ignoresMouseEvents = true
    }
}

final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}

@MainActor
final class NotchWindowController {
    let panel: NotchPanel
    private let viewModel: TimerViewModel
    nonisolated(unsafe) private var screenObserver: NSObjectProtocol?
    nonisolated(unsafe) private var moveObserver: NSObjectProtocol?
    private var hoverPollTimer: Timer?
    private var isProgrammaticMove: Bool = false

    private let customXKey = "NotchSprout.CustomOriginX"
    private let customTopYKey = "NotchSprout.CustomTopY"
    private var pendingDrawerShrinkWorkItem: DispatchWorkItem?
    private var wasDrawerOpen: Bool = false
    private var liquidDodgeReleaseWorkItem: DispatchWorkItem?
    private var notchOpenDwellStart: Date?

    static let compactHeight: CGFloat = 38
    static let expandedHeight: CGFloat = 424
    static let compactExtraWidth: CGFloat = 196
    static let fallbackCompactWidth: CGFloat = 312
    static let expandedWidth: CGFloat = 540
    static let sceneStageWidth: CGFloat = 680
    static let sceneStageHeight: CGFloat = 172

    init(viewModel: TimerViewModel, onOpenForest: @escaping () -> Void) {
        self.viewModel = viewModel
        self.panel = NotchPanel(contentRect: NSRect(x: 0, y: 0, width: Self.sceneStageWidth, height: Self.expandedHeight))

        let rootView = NotchTimerView(
            viewModel: viewModel,
            onOpenForest: onOpenForest,
            onSnapToNotch: { [weak self] in
                self?.snapToNotch()
            }
        )
        let hosting = FirstMouseHostingView(rootView: rootView)
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = NSColor.clear.cgColor
        panel.contentView = hosting

        viewModel.onMoveNotchToPosition = { [weak self] pos in
            self?.moveToPosition(pos)
        }

        viewModel.livingWorld.panelFrameProvider = { [weak self] in
            self?.panel.frame ?? .zero
        }
        viewModel.portal.isExpandedProvider = { [weak self] in
            self?.viewModel.isExpanded ?? false
        }

        updateStaticFrame()
        startHoverPolling()
        observeInlineInputFocus()
        observeNotchSizing()

        moveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !self.isProgrammaticMove else { return }
                let frame = self.panel.frame
                UserDefaults.standard.set(Double(frame.midX), forKey: self.customXKey)
                UserDefaults.standard.set(Double(frame.maxY), forKey: self.customTopYKey)
            }
        }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateStaticFrame()
            }
        }
    }

    deinit {
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        if let moveObserver { NotificationCenter.default.removeObserver(moveObserver) }
    }

    func show() {
        updateStaticFrame()
        panel.orderFrontRegardless()
    }

    func hide() {
        panel.orderOut(nil)
    }

    var isVisible: Bool {
        panel.isVisible
    }

    func snapToNotch() {
        UserDefaults.standard.removeObject(forKey: customXKey)
        UserDefaults.standard.removeObject(forKey: customTopYKey)
        updateStaticFrame()
    }

    func moveToPosition(_ position: NotchScreenPosition) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let screenFrame = screen.frame
        let visible = screen.visibleFrame
        let compactW = Self.compactPillWidth(for: screen, scale: viewModel.notchSizeScale, extraPadding: viewModel.notchWidthPadding)
        let compactH = Self.compactPillHeight(for: screen, scale: viewModel.notchSizeScale)
        let margin: CGFloat = 12

        let targetMidX: CGFloat
        let targetTopY: CGFloat

        switch position {
        case .topCenter:
            snapToNotch()
            return
        case .topLeft:
            targetMidX = screenFrame.minX + compactW / 2 + margin
            targetTopY = screenFrame.maxY
        case .topRight:
            targetMidX = screenFrame.maxX - compactW / 2 - margin
            targetTopY = screenFrame.maxY
        case .bottomCenter:
            targetMidX = screenFrame.midX
            targetTopY = visible.minY + compactH + margin
        case .bottomLeft:
            targetMidX = screenFrame.minX + compactW / 2 + margin
            targetTopY = visible.minY + compactH + margin
        case .bottomRight:
            targetMidX = screenFrame.maxX - compactW / 2 - margin
            targetTopY = visible.minY + compactH + margin
        }

        UserDefaults.standard.set(Double(targetMidX), forKey: customXKey)
        UserDefaults.standard.set(Double(targetTopY), forKey: customTopYKey)
        updateStaticFrame()
    }

    private func startHoverPolling() {
        let timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.evaluateMouseHover()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        hoverPollTimer = timer
    }

    private func evaluateMouseHover() {
        guard panel.isVisible else { return }
        if viewModel.coach.isShieldVisible || viewModel.focusBlocker.isBlockingOverlayVisible {
            if !panel.ignoresMouseEvents { panel.ignoresMouseEvents = true }
            if viewModel.isHovered { viewModel.setHovering(false) }
            return
        }
        let mouse = NSEvent.mouseLocation
        let frame = panel.frame
        let screen = NSScreen.main ?? NSScreen.screens.first
        let compactH = screen.map { Self.compactPillHeight(for: $0, scale: viewModel.notchSizeScale) } ?? Self.compactHeight
        let showCornerStreak = viewModel.portal.pure.showStreakOnNotch && !viewModel.portal.pure.isPrivacyMasked
        let extraW: CGFloat = {
            var w: CGFloat = 0
            if viewModel.notchBarStyle.isWideDiorama { w += 58 }
            else if viewModel.notchBarStyle == .quest { w += 34 }
            else if viewModel.notchBarStyle == .hearts || viewModel.notchBarStyle == .cups { w += 24 }
            if showCornerStreak { w += 38 }
            return w
        }()
        let minRequiredW: CGFloat = (viewModel.notchBarStyle == .hearts || viewModel.notchBarStyle == .cups || viewModel.notchBarStyle == .quest)
            ? (showCornerStreak ? 304 : 262)
            : (showCornerStreak ? 268 : 240)
        let compactW = screen.map {
            min(Self.expandedWidth, max(minRequiredW, Self.compactPillWidth(for: $0, scale: viewModel.notchSizeScale, extraPadding: viewModel.notchWidthPadding) + extraW))
        } ?? max(minRequiredW, Self.fallbackCompactWidth)

        let compactHeaderRect = NSRect(
            x: frame.midX - (compactW / 2),
            y: frame.maxY - compactH,
            width: compactW,
            height: compactH
        )

        // While mouse is held down (e.g. dragging a screenshot or file up to the notch),
        // wake up drop reception & pop open the Drop Shelf ONLY when the drag enters the top notch bar itself
        // (so dragging Chrome/browser tabs horizontally right beneath the notch never accidentally opens Drop Shelf).
        if NSEvent.pressedMouseButtons != 0 {
            let dragRect = viewModel.isLiquidDodging
                ? compactHeaderRect.insetBy(dx: -12, dy: 0)
                : currentVisibleHitRect().insetBy(dx: -14, dy: -6)
            if dragRect.contains(mouse) && panel.ignoresMouseEvents {
                liquidDodgeReleaseWorkItem?.cancel()
                liquidDodgeReleaseWorkItem = nil
                viewModel.isLiquidDodging = false
                panel.ignoresMouseEvents = false
                if !viewModel.isExpanded {
                    viewModel.portal.activePage = .clipboard
                    viewModel.setHovering(true)
                }
            }
            return
        }

        let isTypingInPureAnalytics = viewModel.isExpanded
            && viewModel.portal.activePage == .pure
            && viewModel.portal.pure.notchSubMode == 3
            && (panel.firstResponder is NSTextView)
        if viewModel.activeNotchDrawer != 0 || viewModel.isAddingInlineTask || viewModel.isRenamingInlineTask || viewModel.isAddingInlineTag || viewModel.isShowingMoodPicker || (viewModel.isExpanded && viewModel.portal.activePage == .notes && viewModel.portal.quickNotes.isCreatingFolder) || isTypingInPureAnalytics || (viewModel.isExpanded && viewModel.portal.activePage == .pure && (viewModel.portal.pure.notchSubMode == 2 || viewModel.portal.pure.editingEventID != nil || viewModel.portal.pure.editingSpiritualID != nil || viewModel.portal.pure.isExportingPanelOpen)) {
            if viewModel.isLiquidDodging {
                liquidDodgeReleaseWorkItem?.cancel()
                liquidDodgeReleaseWorkItem = nil
                viewModel.isLiquidDodging = false
            }
            panel.ignoresMouseEvents = false
            return
        }

        // Case A: Notch is already expanded — never dodge; keep exact expanded hit area interactive.
        if viewModel.isExpanded {
            if viewModel.isLiquidDodging {
                liquidDodgeReleaseWorkItem?.cancel()
                liquidDodgeReleaseWorkItem = nil
                viewModel.isLiquidDodging = false
            }
            notchOpenDwellStart = nil
            let hitRect = currentVisibleHitRect()
            let isInside = hitRect.contains(mouse)
            if panel.ignoresMouseEvents != !isInside {
                panel.ignoresMouseEvents = !isInside
            }
            if isInside != viewModel.isHovered {
                viewModel.setHovering(isInside)
            }
            return
        }

        // Case B0: Collapsed notch with an interactive action banner/tray (Distracted/Away Coach Banner,
        // Quick Screenshot Copy Tray, Flow Grace, Warm Return, or Eye Micro-Rest).
        // NEVER liquid-dodges away when you move your cursor to click its buttons (Return, Keep, Trim, etc.);
        // stays rock-solid & directly clickable while hover-to-open stays strictly on the top notch bar.
        let interactiveTraySize: (width: CGFloat, height: CGFloat)? = {
            if viewModel.coach.alertState.isShowingBanner {
                return (max(448, compactW), 56)
            }
            if viewModel.portal.activeQuickNotchScreenshot != nil {
                return (max(348, compactW), 46)
            }
            if viewModel.isShowingFlowGrace || viewModel.isBreakWarmReturnActive {
                return (max(416, compactW), 46)
            }
            if viewModel.isShowingEyeRestMicroBreak {
                return (max(372, compactW), 40)
            }
            return nil
        }()

        if let traySize = interactiveTraySize {
            if viewModel.isLiquidDodging {
                liquidDodgeReleaseWorkItem?.cancel()
                liquidDodgeReleaseWorkItem = nil
                viewModel.isLiquidDodging = false
            }
            notchOpenDwellStart = nil

            // Generous interactive zone with slight upward overlap so approaching Break Now / +5m Flow / Return
            // buttons never accidentally triggers hover-expand or collapses the action tray.
            let interactiveTrayRect = NSRect(
                x: frame.midX - (traySize.width / 2) - 12,
                y: frame.maxY - compactH - traySize.height - 8,
                width: traySize.width + 24,
                height: traySize.height + 14
            )

            if interactiveTrayRect.contains(mouse) {
                if panel.ignoresMouseEvents {
                    panel.ignoresMouseEvents = false
                }
                if viewModel.isHovered {
                    viewModel.setHovering(false)
                }
                return
            }

            let safeHeaderRect = NSRect(
                x: compactHeaderRect.minX,
                y: compactHeaderRect.minY + 6,
                width: compactHeaderRect.width,
                height: max(12, compactHeaderRect.height - 6)
            )
            if safeHeaderRect.contains(mouse) {
                if panel.ignoresMouseEvents {
                    panel.ignoresMouseEvents = false
                }
                if !viewModel.isHovered {
                    viewModel.setHovering(true)
                }
                return
            }

            if !panel.ignoresMouseEvents {
                panel.ignoresMouseEvents = true
            }
            if viewModel.isHovered {
                viewModel.setHovering(false)
            }
            return
        }

        // Case B: Notch is collapsed AND a passive dropdown tray is active (Bible verse or Motivation).
        // Separate the two user intentions cleanly:
        //   1. Cursor in the App Tab Bar Zone (below menu bar) -> Liquid-water dodge: smoothly melt banner up into the notch
        //      and become 100% click-through so Chrome/app tabs are completely unblocked!
        //   2. Cursor in the Top Notch Bar (menu bar strip) -> Open the full Notch cleanly.
        let hasCollapsedDropdown = viewModel.shouldShowBibleVerseTray
            || viewModel.motivationPhase != .hidden

        if hasCollapsedDropdown {
            let dropdownW: CGFloat = {
                if viewModel.shouldShowBibleVerseTray { return max(380, compactW) }
                return compactW
            }()
            let dropdownH: CGFloat = {
                if viewModel.shouldShowBibleVerseTray { return 62 }
                return 38
            }()
            // Sense cursor slightly before it reaches the dropped banner so it parts smoothly like liquid water
            let dodgeZoneRect = NSRect(
                x: frame.midX - (dropdownW / 2) - 26,
                y: frame.maxY - compactH - dropdownH - 18,
                width: dropdownW + 52,
                height: dropdownH + 18
            )
            // When actively dodging tabs, keep a tiny 4pt safety lip at the bottom of the menu bar
            // so clicking the top edge of a Chrome tab never accidentally triggers hover-to-open.
            let openHeaderRect = viewModel.isLiquidDodging
                ? NSRect(x: compactHeaderRect.minX, y: compactHeaderRect.minY + 4, width: compactHeaderRect.width, height: max(12, compactHeaderRect.height - 4))
                : compactHeaderRect

            if dodgeZoneRect.contains(mouse) {
                liquidDodgeReleaseWorkItem?.cancel()
                liquidDodgeReleaseWorkItem = nil
                notchOpenDwellStart = nil

                let normX = max(0.0, min(1.0, Double((mouse.x - dodgeZoneRect.minX) / max(1, dodgeZoneRect.width))))
                if abs(viewModel.liquidDodgeCursorX - normX) > 0.015 {
                    viewModel.liquidDodgeCursorX = normX
                }
                if !viewModel.isLiquidDodging {
                    viewModel.liquidDodgePulseID += 1
                    viewModel.isLiquidDodging = true
                }
                if !panel.ignoresMouseEvents {
                    panel.ignoresMouseEvents = true
                }
                if viewModel.isHovered {
                    viewModel.setHovering(false)
                }
                return
            }

            if openHeaderRect.contains(mouse) {
                liquidDodgeReleaseWorkItem?.cancel()
                liquidDodgeReleaseWorkItem = nil

                if viewModel.isLiquidDodging {
                    // Brief intentional dwell (110ms) when moving upward from Chrome tabs into the notch bar
                    // prevents accidental opens from fast cursor grazes while still feeling instant on purpose.
                    if notchOpenDwellStart == nil {
                        notchOpenDwellStart = Date()
                    }
                    if let start = notchOpenDwellStart, Date().timeIntervalSince(start) >= 0.11 {
                        notchOpenDwellStart = nil
                        viewModel.isLiquidDodging = false
                        panel.ignoresMouseEvents = false
                        viewModel.setHovering(true)
                    } else if !panel.ignoresMouseEvents {
                        panel.ignoresMouseEvents = true
                    }
                } else {
                    notchOpenDwellStart = nil
                    if panel.ignoresMouseEvents {
                        panel.ignoresMouseEvents = false
                    }
                    if !viewModel.isHovered {
                        viewModel.setHovering(true)
                    }
                }
                return
            }

            // Cursor is outside both the tab-bar dodge zone and the top notch bar
            notchOpenDwellStart = nil
            if !panel.ignoresMouseEvents {
                panel.ignoresMouseEvents = true
            }
            if viewModel.isHovered {
                viewModel.setHovering(false)
            }
            if viewModel.isLiquidDodging && liquidDodgeReleaseWorkItem == nil {
                // Gentle settle delay so switching between multiple tabs doesn't bounce the banner back down prematurely
                let work = DispatchWorkItem { [weak self] in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        self.liquidDodgeReleaseWorkItem = nil
                        if !self.viewModel.isExpanded {
                            self.viewModel.isLiquidDodging = false
                        }
                    }
                }
                liquidDodgeReleaseWorkItem = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.42, execute: work)
            }
            return
        }

        // Case C: Collapsed notch with no dropdown tray — standard crisp hover-to-open.
        notchOpenDwellStart = nil
        if viewModel.isLiquidDodging {
            liquidDodgeReleaseWorkItem?.cancel()
            liquidDodgeReleaseWorkItem = nil
            viewModel.isLiquidDodging = false
        }
        let isInside = compactHeaderRect.contains(mouse)
        if panel.ignoresMouseEvents != !isInside {
            panel.ignoresMouseEvents = !isInside
        }
        if isInside != viewModel.isHovered {
            viewModel.setHovering(isInside)
        }
    }

    private func observeInlineInputFocus() {
        withObservationTracking {
            _ = viewModel.isAddingInlineTask
            _ = viewModel.isRenamingInlineTask
            _ = viewModel.isAddingInlineTag
            _ = viewModel.isShowingMoodPicker
            _ = viewModel.isExpanded
            _ = viewModel.portal.activePage
            _ = viewModel.portal.quickNotes.isCreatingFolder
            _ = viewModel.portal.pure.notchSubMode
            _ = viewModel.portal.pure.analyticsTab
            _ = viewModel.portal.pure.editingEventID
            _ = viewModel.portal.pure.editingSpiritualID
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let needsKeyboard =
                    self.viewModel.isAddingInlineTask ||
                    self.viewModel.isRenamingInlineTask ||
                    self.viewModel.isAddingInlineTag ||
                    self.viewModel.isShowingMoodPicker ||
                    (self.viewModel.isExpanded && (
                        self.viewModel.portal.activePage == .notes ||
                        self.viewModel.portal.activePage == .tasks ||
                        (self.viewModel.portal.activePage == .pure && (
                            self.viewModel.portal.pure.notchSubMode == 2 ||
                            (self.viewModel.portal.pure.notchSubMode == 3 && (self.viewModel.portal.pure.analyticsTab == 3 || self.viewModel.portal.pure.analyticsTab == 4)) ||
                            self.viewModel.portal.pure.editingEventID != nil ||
                            self.viewModel.portal.pure.editingSpiritualID != nil
                        ))
                    ))
                if needsKeyboard {
                    self.panel.ignoresMouseEvents = false
                    NSApp.activate(ignoringOtherApps: true)
                    self.panel.makeKeyAndOrderFront(nil)
                }
                self.observeInlineInputFocus()
            }
        }
    }

    private func observeNotchSizing() {
        withObservationTracking {
            _ = viewModel.notchSizeScale
            _ = viewModel.notchWidthPadding
            _ = viewModel.activeNotchDrawer
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let isOpen = (self.viewModel.activeNotchDrawer != 0)
                if isOpen {
                    self.pendingDrawerShrinkWorkItem?.cancel()
                    self.pendingDrawerShrinkWorkItem = nil
                    self.wasDrawerOpen = true
                    self.updateStaticFrame(forceDrawerSize: true)
                    self.panel.ignoresMouseEvents = false
                    NSApp.activate(ignoringOtherApps: true)
                    self.panel.makeKeyAndOrderFront(nil)
                } else if self.wasDrawerOpen {
                    // Keep transparent NSPanel expanded while SwiftUI liquid-springs the drawer back up into the notch
                    self.wasDrawerOpen = false
                    self.pendingDrawerShrinkWorkItem?.cancel()
                    let work = DispatchWorkItem { [weak self] in
                        Task { @MainActor [weak self] in
                            guard let self, self.viewModel.activeNotchDrawer == 0 else { return }
                            self.updateStaticFrame(forceDrawerSize: false)
                        }
                    }
                    self.pendingDrawerShrinkWorkItem = work
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.48, execute: work)
                } else {
                    self.updateStaticFrame(forceDrawerSize: false)
                }
                self.observeNotchSizing()
            }
        }
    }

    private func currentVisibleHitRect() -> NSRect {
        let frame = panel.frame
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return frame }
        let showCornerStreak = viewModel.portal.pure.showStreakOnNotch && !viewModel.portal.pure.isPrivacyMasked
        let extraW: CGFloat = {
            var w: CGFloat = 0
            if viewModel.notchBarStyle.isWideDiorama { w += 58 }
            else if viewModel.notchBarStyle == .quest { w += 34 }
            else if viewModel.notchBarStyle == .hearts || viewModel.notchBarStyle == .cups { w += 24 }
            if showCornerStreak { w += 38 }
            return w
        }()
        let minRequiredW: CGFloat = (viewModel.notchBarStyle == .hearts || viewModel.notchBarStyle == .cups || viewModel.notchBarStyle == .quest)
            ? (showCornerStreak ? 304 : 262)
            : (showCornerStreak ? 268 : 240)
        let compactW = min(Self.expandedWidth, max(minRequiredW, Self.compactPillWidth(for: screen, scale: viewModel.notchSizeScale, extraPadding: viewModel.notchWidthPadding) + extraW))
        let compactH = Self.compactPillHeight(for: screen, scale: viewModel.notchSizeScale)

        if viewModel.activeNotchDrawer != 0 {
            return frame
        } else if viewModel.isExpanded {
            let expandedW = max(Self.expandedWidth, compactW) + 32
            let extraTrayH: CGFloat = (viewModel.coach.alertState.isShowingBanner ? 56 : 0)
                + ((viewModel.isShowingFlowGrace || viewModel.isBreakWarmReturnActive) ? 46 : (viewModel.isShowingEyeRestMicroBreak ? 40 : 0))
            let expandedH = Self.expandedHeight + extraTrayH
            return NSRect(
                x: frame.midX - (expandedW / 2),
                y: frame.maxY - expandedH,
                width: expandedW,
                height: expandedH
            )
        } else if viewModel.coach.alertState.isShowingBanner {
            let bannerW = max(448, compactW)
            let bannerH = compactH + 56
            return NSRect(
                x: frame.midX - (bannerW / 2),
                y: frame.maxY - bannerH,
                width: bannerW,
                height: bannerH
            )
        } else if viewModel.portal.activeQuickNotchScreenshot != nil {
            let trayW = max(348, compactW)
            let trayH = compactH + 46
            return NSRect(
                x: frame.midX - (trayW / 2),
                y: frame.maxY - trayH,
                width: trayW,
                height: trayH
            )
        } else if viewModel.isShowingFlowGrace || viewModel.isBreakWarmReturnActive {
            let trayW = max(416, compactW)
            let trayH = compactH + 46
            return NSRect(
                x: frame.midX - (trayW / 2),
                y: frame.maxY - trayH,
                width: trayW,
                height: trayH
            )
        } else if viewModel.isShowingEyeRestMicroBreak {
            let trayW = max(372, compactW)
            let trayH = compactH + 40
            return NSRect(
                x: frame.midX - (trayW / 2),
                y: frame.maxY - trayH,
                width: trayW,
                height: trayH
            )
        } else if viewModel.isLiquidDodging {
            return NSRect(
                x: frame.midX - (compactW / 2),
                y: frame.maxY - compactH,
                width: compactW,
                height: compactH
            )
        } else {
            return NSRect(
                x: frame.midX - (compactW / 2),
                y: frame.maxY - compactH,
                width: compactW,
                height: compactH
            )
        }
    }

    static func notchWidth(for screen: NSScreen) -> CGFloat {
        guard screen.safeAreaInsets.top > 0,
              let leftRect = screen.auxiliaryTopLeftArea,
              let rightRect = screen.auxiliaryTopRightArea else {
            return 0
        }
        let gap = rightRect.minX - leftRect.maxX
        return max(0, gap)
    }

    static func compactPillHeight(for screen: NSScreen, scale: Double = 1.0) -> CGFloat {
        let base: CGFloat = screen.safeAreaInsets.top > 0 ? max(38, screen.safeAreaInsets.top + 2) : Self.compactHeight
        return max(30, min(58, base * CGFloat(scale)))
    }

    static func compactPillWidth(for screen: NSScreen, scale: Double = 1.0, extraPadding: Double = 0.0) -> CGFloat {
        let notchW = notchWidth(for: screen)
        let scaledExtra = Self.compactExtraWidth * CGFloat(scale) + CGFloat(extraPadding)
        if notchW > 0 {
            return max(notchW + 136, min(Self.expandedWidth, notchW + scaledExtra))
        }
        return max(240, min(Self.expandedWidth, Self.fallbackCompactWidth * CGFloat(scale) + CGFloat(extraPadding)))
    }

    static func drawerSize(for screen: NSScreen) -> (width: CGFloat, height: CGFloat) {
        let w = min(980, max(720, screen.visibleFrame.width - 36))
        let h = min(700, max(540, screen.visibleFrame.height - 24))
        return (w, h)
    }

    func updateStaticFrame(forceDrawerSize: Bool? = nil) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let screenFrame = screen.frame

        let compactW = Self.compactPillWidth(for: screen, scale: viewModel.notchSizeScale, extraPadding: viewModel.notchWidthPadding)
        let compactH = Self.compactPillHeight(for: screen, scale: viewModel.notchSizeScale)
        let isDrawerOpen = forceDrawerSize ?? (viewModel.activeNotchDrawer != 0)
        let drawer = Self.drawerSize(for: screen)
        let staticW = isDrawerOpen ? drawer.width : max(Self.sceneStageWidth, max(Self.expandedWidth, compactW))
        let staticH = isDrawerOpen ? drawer.height : (Self.expandedHeight + 110)

        let midX: CGFloat
        let topY: CGFloat
        if isDrawerOpen {
            midX = screenFrame.midX
            topY = screenFrame.maxY
        } else if UserDefaults.standard.object(forKey: customXKey) != nil,
                  UserDefaults.standard.object(forKey: customTopYKey) != nil {
            let savedMidX = CGFloat(UserDefaults.standard.double(forKey: customXKey))
            let savedTopY = CGFloat(UserDefaults.standard.double(forKey: customTopYKey))
            // Allow docking all the way to left, right, top, and bottom edges of the screen!
            midX = min(max(screenFrame.minX + compactW / 2, savedMidX), screenFrame.maxX - compactW / 2)
            let clampedTopY = min(max(screenFrame.minY + compactH + 6, savedTopY), screenFrame.maxY)
            topY = (screenFrame.maxY - clampedTopY) < 12 ? screenFrame.maxY : clampedTopY
        } else {
            midX = screenFrame.midX
            topY = screenFrame.maxY
        }

        let rect = NSRect(
            x: midX - (staticW / 2),
            y: topY - staticH,
            width: staticW,
            height: staticH
        )
        isProgrammaticMove = true
        panel.setFrame(rect, display: true)
        isProgrammaticMove = false
    }
}
