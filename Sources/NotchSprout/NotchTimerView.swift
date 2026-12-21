import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct RetroGamingTimerText: View {
    let text: String
    let color: Color
    var pixelSize: CGFloat = 2.5

    private static let glyphs: [Character: [String]] = [
        "0": [
            "01110",
            "10001",
            "10011",
            "10101",
            "11001",
            "10001",
            "01110"
        ],
        "1": [
            "00100",
            "01100",
            "00100",
            "00100",
            "00100",
            "00100",
            "01110"
        ],
        "2": [
            "01110",
            "10001",
            "00001",
            "00110",
            "01000",
            "10000",
            "11111"
        ],
        "3": [
            "11110",
            "00001",
            "00001",
            "01110",
            "00001",
            "00001",
            "11110"
        ],
        "4": [
            "00010",
            "00110",
            "01010",
            "10010",
            "11111",
            "00010",
            "00010"
        ],
        "5": [
            "11111",
            "10000",
            "11110",
            "00001",
            "00001",
            "10001",
            "01110"
        ],
        "6": [
            "01110",
            "10000",
            "11110",
            "10001",
            "10001",
            "10001",
            "01110"
        ],
        "7": [
            "11111",
            "00001",
            "00010",
            "00100",
            "01000",
            "01000",
            "01000"
        ],
        "8": [
            "01110",
            "10001",
            "10001",
            "01110",
            "10001",
            "10001",
            "01110"
        ],
        "9": [
            "01110",
            "10001",
            "10001",
            "01111",
            "00001",
            "00010",
            "01100"
        ],
        ":": [
            "00",
            "00",
            "11",
            "00",
            "11",
            "00",
            "00"
        ]
    ]

    private var totalPixelCols: Int {
        let chars = Array(text)
        var cols = 0
        for (idx, ch) in chars.enumerated() {
            let w = (ch == ":") ? 2 : 5
            cols += w
            if idx < chars.count - 1 {
                cols += 1
            }
        }
        return max(1, cols)
    }

    var body: some View {
        let gap: CGFloat = max(0.35, pixelSize * 0.14)
        let step = pixelSize + gap
        let totalW = CGFloat(totalPixelCols) * step - gap
        let totalH = 7.0 * step - gap

        Canvas { ctx, _ in
            var colOffset = 0
            for ch in text {
                let bitmap = Self.glyphs[ch] ?? Self.glyphs["0"]!
                let cols = bitmap[0].count
                for (r, rowStr) in bitmap.enumerated() {
                    for (c, bit) in rowStr.enumerated() where bit == "1" {
                        let rect = CGRect(
                            x: CGFloat(colOffset + c) * step,
                            y: CGFloat(r) * step,
                            width: pixelSize,
                            height: pixelSize
                        )
                        ctx.fill(Path(roundedRect: rect, cornerRadius: pixelSize * 0.15), with: .color(color))
                    }
                }
                colOffset += cols + 1
            }
        }
        .frame(width: totalW, height: totalH)
        .shadow(color: color.opacity(0.45), radius: pixelSize * 1.4, x: 0, y: 0)
    }
}

struct NotchTimerView: View {
    var viewModel: TimerViewModel
    var onOpenForest: () -> Void
    var onSnapToNotch: () -> Void

    private var screenMetrics: (notchWidth: CGFloat, compactWidth: CGFloat, compactHeight: CGFloat) {
        let screen = NSScreen.main ?? NSScreen.screens.first
        guard let screen else {
            return (
                0,
                NotchWindowController.fallbackCompactWidth * CGFloat(viewModel.notchSizeScale) + CGFloat(viewModel.notchWidthPadding),
                NotchWindowController.compactHeight * CGFloat(viewModel.notchSizeScale)
            )
        }
        return (
            NotchWindowController.notchWidth(for: screen),
            NotchWindowController.compactPillWidth(for: screen, scale: viewModel.notchSizeScale, extraPadding: viewModel.notchWidthPadding),
            NotchWindowController.compactPillHeight(for: screen, scale: viewModel.notchSizeScale)
        )
    }

    private var drawerMetrics: (width: CGFloat, height: CGFloat) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else {
            return (940, 660)
        }
        return NotchWindowController.drawerSize(for: screen)
    }

    private var hasCollapsedDropdown: Bool {
        !viewModel.isExpanded
            && viewModel.activeNotchDrawer == 0
            && !viewModel.isShowingMoodPicker
            && (viewModel.coach.alertState.isShowingBanner
                || viewModel.isShowingFlowGrace
                || viewModel.isBreakWarmReturnActive
                || viewModel.isShowingEyeRestMicroBreak
                || viewModel.motivationPhase != .hidden
                || viewModel.shouldShowBibleVerseTray)
    }

    private var isShowingQuickScreenshotTray: Bool {
        !viewModel.isExpanded
            && viewModel.activeNotchDrawer == 0
            && !viewModel.isShowingMoodPicker
            && !viewModel.coach.alertState.isShowingBanner
            && viewModel.portal.activeQuickNotchScreenshot != nil
    }

    private var activeWidth: CGFloat {
        if viewModel.activeNotchDrawer != 0 {
            return drawerMetrics.width
        }
        let showCornerStreak = viewModel.portal.pure.showStreakOnNotch && !viewModel.portal.pure.isPrivacyMasked
        let extraForStrip: CGFloat = {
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
        let compactW = min(NotchWindowController.expandedWidth, max(minRequiredW, screenMetrics.compactWidth + extraForStrip))
        if viewModel.isExpanded {
            return max(NotchWindowController.expandedWidth, compactW)
        }
        if viewModel.coach.alertState.isShowingBanner {
            return max(448, compactW)
        }
        if isShowingQuickScreenshotTray {
            return max(348, compactW)
        }
        if viewModel.isShowingFlowGrace || viewModel.isBreakWarmReturnActive {
            return max(416, compactW)
        }
        if viewModel.isShowingEyeRestMicroBreak {
            return max(372, compactW)
        }
        if viewModel.isLiquidDodging {
            return compactW
        }
        if viewModel.shouldShowBibleVerseTray {
            return max(380, compactW)
        }
        return compactW
    }

    private var expandedOverlayExtraHeight: CGFloat {
        var extra: CGFloat = 0
        if viewModel.coach.alertState.isShowingBanner { extra += 56 }
        if viewModel.isShowingFlowGrace || viewModel.isBreakWarmReturnActive {
            extra += 46
        } else if viewModel.isShowingEyeRestMicroBreak {
            extra += 40
        }
        return extra
    }

    private var activeHeight: CGFloat {
        if viewModel.activeNotchDrawer != 0 {
            return drawerMetrics.height
        }
        if viewModel.isShowingMoodPicker {
            return screenMetrics.compactHeight + 258
        }
        if viewModel.isExpanded {
            return NotchWindowController.expandedHeight + expandedOverlayExtraHeight
        }
        if viewModel.coach.alertState.isShowingBanner {
            return screenMetrics.compactHeight + 56
        }
        if isShowingQuickScreenshotTray {
            return screenMetrics.compactHeight + 46
        }
        if viewModel.isShowingFlowGrace || viewModel.isBreakWarmReturnActive {
            return screenMetrics.compactHeight + 46
        }
        if viewModel.isShowingEyeRestMicroBreak {
            return screenMetrics.compactHeight + 40
        }
        if viewModel.isLiquidDodging {
            return screenMetrics.compactHeight
        }
        if viewModel.motivationPhase != .hidden {
            return screenMetrics.compactHeight + 38
        }
        if viewModel.shouldShowBibleVerseTray {
            return screenMetrics.compactHeight + 62
        }
        return screenMetrics.compactHeight
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                ZStack {
                    if let scene = viewModel.activeNotchScene, !viewModel.isExpanded, !viewModel.isShowingMoodPicker {
                        // Slide default notch bar out and play the retro scene cleanly INSIDE the compact notch bar
                        NotchRetroDioramaView(
                            scene: scene,
                            startedAt: viewModel.notchSceneStartedAt,
                            duration: viewModel.notchSceneDuration
                        )
                        .id(scene.id + String(viewModel.notchSceneStartedAt))
                        .frame(width: NotchWindowController.sceneStageWidth, height: NotchWindowController.sceneStageHeight)
                        .scaleEffect(min((activeWidth - 12) / NotchWindowController.sceneStageWidth, (screenMetrics.compactHeight - 2) / NotchWindowController.sceneStageHeight))
                        .frame(width: activeWidth, height: screenMetrics.compactHeight)
                        .clipped()
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .move(edge: .bottom).combined(with: .opacity)
                        ))
                    } else {
                        compactHeader
                            .transition(.asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity),
                                removal: .move(edge: .bottom).combined(with: .opacity)
                            ))
                    }
                }
                .frame(height: screenMetrics.compactHeight)
                .clipped()

                if viewModel.activeNotchDrawer != 0 {
                    notchFullDashboardDrawer
                        .transition(
                            .asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.96, anchor: .top)),
                                removal: .opacity.combined(with: .scale(scale: 0.96, anchor: .top))
                            )
                        )
                } else if viewModel.isShowingMoodPicker {
                    InlineNotchMoodPickerView(viewModel: viewModel)
                        .frame(width: max(NotchWindowController.expandedWidth, screenMetrics.compactWidth))
                } else if viewModel.isExpanded {
                    VStack(spacing: 4) {
                        if viewModel.coach.alertState.isShowingBanner {
                            NotchCoachBannerView(
                                coach: viewModel.coach,
                                activeTaskTitle: viewModel.studyStore.activeTask?.title
                            )
                            .frame(height: 54)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        if viewModel.isShowingFlowGrace {
                            NotchFlowGraceTrayView(viewModel: viewModel)
                                .frame(height: 44)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        } else if viewModel.isBreakWarmReturnActive {
                            NotchWarmReturnTrayView(viewModel: viewModel)
                                .frame(height: 44)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        } else if viewModel.isShowingEyeRestMicroBreak {
                            NotchEyeRestTrayView(viewModel: viewModel)
                                .frame(height: 38)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        NotchPortalTabBar(portal: viewModel.portal)

                        ZStack {
                            switch viewModel.portal.activePage {
                            case .focus:
                                NotchFocusHardwareDeckView(viewModel: viewModel, onSnapToNotch: onSnapToNotch)
                                    .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .move(edge: .trailing).combined(with: .opacity)))
                            case .clipboard:
                                NotchClipboardPortalView(portal: viewModel.portal)
                                    .transition(.opacity)
                            case .notes:
                                NotchQuickNotesPortalView(store: viewModel.portal.quickNotes)
                                    .transition(.opacity)
                            case .tasks:
                                tasksPortalPage
                                    .transition(.opacity)
                            case .pure:
                                NotchPurePortalView(
                                    store: viewModel.portal.pure,
                                    portal: viewModel.portal,
                                    animations: viewModel.animations,
                                    onOpenFullAnalytics: {
                                        withAnimation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14)) {
                                            viewModel.activeNotchDrawer = 2
                                        }
                                    }
                                )
                                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
                            }
                        }
                        .animation(.spring(response: 0.30, dampingFraction: 0.85), value: viewModel.portal.activePage)
                    }
                    .frame(width: max(NotchWindowController.expandedWidth, screenMetrics.compactWidth))
                } else if viewModel.coach.alertState.isShowingBanner {
                    NotchCoachBannerView(
                        coach: viewModel.coach,
                        activeTaskTitle: viewModel.studyStore.activeTask?.title
                    )
                    .frame(height: 56)
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.94, anchor: .top)),
                            removal: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.86, anchor: .top))
                        )
                    )
                } else if let quickShot = viewModel.portal.activeQuickNotchScreenshot, !viewModel.isExpanded && viewModel.activeNotchDrawer == 0 {
                    notchQuickScreenshotTray(item: quickShot)
                        .frame(height: 46)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.94, anchor: .top)),
                                removal: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.90, anchor: .top))
                            )
                        )
                } else if viewModel.isShowingFlowGrace {
                    NotchFlowGraceTrayView(viewModel: viewModel)
                        .frame(height: 46)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.95, anchor: .top)),
                                removal: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.90, anchor: .top))
                            )
                        )
                } else if viewModel.isBreakWarmReturnActive {
                    NotchWarmReturnTrayView(viewModel: viewModel)
                        .frame(height: 46)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.95, anchor: .top)),
                                removal: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.90, anchor: .top))
                            )
                        )
                } else if viewModel.isShowingEyeRestMicroBreak {
                    NotchEyeRestTrayView(viewModel: viewModel)
                        .frame(height: 40)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.95, anchor: .top)),
                                removal: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.90, anchor: .top))
                            )
                        )
                } else if !viewModel.isLiquidDodging && viewModel.motivationPhase != .hidden {
                    NotchMotivationBannerView(viewModel: viewModel)
                        .frame(height: 38)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.94, anchor: .top)),
                                removal: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.86, anchor: .top))
                            )
                        )
                } else if !viewModel.isLiquidDodging && viewModel.shouldShowBibleVerseTray && !viewModel.isExpanded && viewModel.activeNotchDrawer == 0 {
                    notchBibleVerseTray
                        .frame(height: 62)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.94, anchor: .top)),
                                removal: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.86, anchor: .top))
                            )
                        )
                }
            }
            .frame(width: activeWidth, height: activeHeight, alignment: .top)
            .padding(.horizontal, isDockedAtTop ? (viewModel.activeNotchDrawer != 0 ? 20 : (viewModel.isExpanded ? 16 : 11)) : 0)
            .background(notchBackgroundLayer)
            .overlay(alignment: .bottom) {
                if viewModel.isLiquidDodging && hasCollapsedDropdown {
                    liquidWaterMeniscusRim
                        .transition(.opacity)
                }
            }
            .overlay {
                BioluminescentFirefliesOverlay(director: viewModel.animations)
                    .allowsHitTesting(false)
            }
            .clipShape(
                LiquidNotchShape(
                    topEarRadius: isDockedAtTop ? (viewModel.activeNotchDrawer != 0 ? 20 : (viewModel.isExpanded ? 16 : 11)) : 0,
                    bottomRadius: viewModel.activeNotchDrawer != 0 ? 28 : (viewModel.isExpanded ? 26 : 16),
                    floatingTopRadius: isDockedAtTop ? 0 : 16
                )
            )
            .overlay(
                LiquidNotchShape(
                    topEarRadius: isDockedAtTop ? (viewModel.activeNotchDrawer != 0 ? 20 : (viewModel.isExpanded ? 16 : 11)) : 0,
                    bottomRadius: viewModel.activeNotchDrawer != 0 ? 28 : (viewModel.isExpanded ? 26 : 16),
                    floatingTopRadius: isDockedAtTop ? 0 : 16
                )
                .stroke(notchRimStrokeColor, lineWidth: notchRimStrokeWidth)
                .padding(.top, -1)
                .clipped()
            )
            .onDrop(
                of: [UTType.fileURL, UTType.image, UTType.png, UTType.jpeg, UTType.tiff, UTType.utf8PlainText],
                isTargeted: Binding(
                    get: { viewModel.portal.isDropTargeted },
                    set: { targeted in
                        viewModel.portal.isDropTargeted = targeted
                        if targeted {
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                viewModel.portal.activePage = .clipboard
                                viewModel.setHovering(true)
                            }
                        }
                    }
                )
            ) { providers in
                viewModel.portal.handleDrop(providers: providers)
            }
            .shadow(
                color: viewModel.portal.isScreenshotLandingGlow
                    ? Color(red: 0.50, green: 0.90, blue: 1.0).opacity(0.55)
                    : (viewModel.coach.alertState.isWarmAmberGlow
                        ? Color(red: 1.0, green: 0.66, blue: 0.18).opacity(viewModel.isLiquidDodging ? 0.28 : 0.45)
                        : .black.opacity(viewModel.isExpanded ? 0.48 : 0.0)),
                radius: viewModel.portal.isScreenshotLandingGlow ? 18 : (viewModel.coach.alertState.isWarmAmberGlow ? (viewModel.isLiquidDodging ? 10 : 16) : 14),
                y: viewModel.isLiquidDodging ? 3 : 6
            )

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .fontDesign(.monospaced)
        .animation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14), value: viewModel.activeNotchDrawer)
        .animation(.spring(response: 0.28, dampingFraction: 0.84), value: viewModel.isExpanded)
        .animation(
            viewModel.isLiquidDodging
                ? .spring(response: 0.30, dampingFraction: 0.80, blendDuration: 0.10)
                : .spring(response: 0.44, dampingFraction: 0.78, blendDuration: 0.14),
            value: viewModel.isLiquidDodging
        )
        .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.88), value: viewModel.liquidDodgeCursorX)
        .animation(.spring(response: 0.36, dampingFraction: 0.84), value: viewModel.activeNotchScene)
        .animation(.spring(response: 0.34, dampingFraction: 0.86), value: viewModel.shouldShowBibleVerseTray)
        .animation(.spring(response: 0.30, dampingFraction: 0.86), value: viewModel.motivationPhase)
        .animation(.spring(response: 0.30, dampingFraction: 0.85), value: viewModel.coach.alertState)
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: viewModel.isShowingFlowGrace)
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: viewModel.isBreakWarmReturnActive)
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: viewModel.isShowingEyeRestMicroBreak)
        .animation(.spring(response: 0.30, dampingFraction: 0.85), value: viewModel.portal.quickNotchScreenshotID)
        .animation(.easeOut(duration: 0.32), value: viewModel.portal.isScreenshotLandingGlow)
    }

    /// Sleek 20-second Quick-Copy Strip right beneath the collapsed top notch:
    /// Draggable thumbnail, live 20s countdown ring, 1-tap Copy pill, and subtle dismiss button.
    private func notchQuickScreenshotTray(item: ShelfItem) -> some View {
        let isCopied = (viewModel.portal.justCopiedID == item.id)
        let secsLeft = viewModel.portal.quickNotchRemainingSeconds
        let frac = viewModel.portal.quickNotchRemainingFraction
        let cyanAccent = Color(red: 0.44, green: 0.92, blue: 0.98)
        let limeAccent = Color(red: 0.56, green: 0.92, blue: 0.34)
        let amberAccent = Color(red: 1.0, green: 0.76, blue: 0.28)
        let ringColor: Color = isCopied ? limeAccent : (secsLeft <= 5 ? amberAccent : cyanAccent)

        return VStack(spacing: 0) {
            Rectangle()
                .fill(Color.white.opacity(0.09))
                .frame(height: 0.65)
                .padding(.horizontal, 14)

            HStack(spacing: 9) {
                // Draggable miniature screenshot thumbnail
                Group {
                    if case .image(let url, _, _) = item.kind, let nsImg = NSImage(contentsOf: url) {
                        Image(nsImage: nsImg)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 38, height: 26)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(ringColor.opacity(0.45), lineWidth: 0.8)
                            )
                    } else {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 38, height: 26)
                            .overlay(
                                Image(systemName: "photo")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.55))
                            )
                    }
                }
                .onDrag {
                    if case .image(let url, _, _) = item.kind {
                        return NSItemProvider(contentsOf: url) ?? NSItemProvider(object: url as NSURL)
                    }
                    return NSItemProvider()
                }
                .help("Drag screenshot directly into any app")

                VStack(alignment: .leading, spacing: 1.5) {
                    Text("Screenshot")
                        .font(.system(size: 10.2, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.94))
                        .lineLimit(1)
                    Text("Saved 24h in Shelf")
                        .font(.system(size: 8.2, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.46))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                // Live 20-second circular countdown pill
                HStack(spacing: 4) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 1.6)
                        Circle()
                            .trim(from: 0, to: frac)
                            .stroke(ringColor, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 10, height: 10)

                    Text("\(secsLeft)s")
                        .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(secsLeft <= 5 ? amberAccent : .white.opacity(0.82))
                }
                .padding(.horizontal, 6.5)
                .padding(.vertical, 3.5)
                .background(Color.white.opacity(0.07), in: Capsule())

                // 1-tap Copy button
                Button {
                    viewModel.portal.copyItemToClipboard(item)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc.fill")
                            .font(.system(size: 8.8, weight: .bold))
                        Text(isCopied ? "Copied!" : "Copy")
                            .font(.system(size: 9.4, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(isCopied ? .black : .white.opacity(0.96))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        isCopied ? limeAccent : cyanAccent.opacity(0.22),
                        in: Capsule()
                    )
                    .overlay(
                        Capsule().strokeBorder(
                            isCopied ? limeAccent.opacity(0.8) : cyanAccent.opacity(0.45),
                            lineWidth: 0.75
                        )
                    )
                }
                .buttonStyle(.plain)

                // Subtle dismiss from top notch (stays 24h in Shelf tab)
                Button {
                    viewModel.portal.dismissQuickNotchScreenshot()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.2, weight: .bold))
                        .foregroundStyle(.white.opacity(0.46))
                        .frame(width: 20, height: 20)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Hide from top notch (kept 24h in Shelf)")
            }
            .padding(.horizontal, 13)
            .frame(maxHeight: .infinity)
        }
    }

    /// Subtle translucent liquid-water meniscus shimmer along the bottom rim of the notch
    /// when a dropdown banner has fluidly parted to unblock browser/app tabs.
    /// Tracks the cursor's horizontal position smoothly like surface tension parting around a finger.
    private var liquidWaterMeniscusRim: some View {
        let accent: Color = {
            if viewModel.coach.alertState.isWarmAmberGlow {
                return Color(red: 1.0, green: 0.72, blue: 0.28)
            }
            if viewModel.coach.alertState.isShowingBanner {
                return Color(red: 0.56, green: 0.86, blue: 1.0)
            }
            return Color(red: 0.68, green: 0.92, blue: 1.0)
        }()
        let xCenter = UnitPoint(x: max(0.12, min(0.88, viewModel.liquidDodgeCursorX)), y: 1.0)

        return ZStack(alignment: .bottom) {
            Rectangle()
                .fill(
                    RadialGradient(
                        colors: [
                            accent.opacity(0.42),
                            accent.opacity(0.14),
                            .clear
                        ],
                        center: xCenter,
                        startRadius: 2,
                        endRadius: 72
                    )
                )
                .frame(height: 11)

            Capsule()
                .fill(
                    LinearGradient(
                        colors: [.clear, accent.opacity(0.85), .white.opacity(0.75), accent.opacity(0.85), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 68, height: 2.0)
                .offset(x: (CGFloat(viewModel.liquidDodgeCursorX) - 0.5) * max(40, activeWidth - 96))
                .blur(radius: 0.6)
                .padding(.bottom, 1)
        }
        .allowsHitTesting(false)
    }

    private var notchRimStrokeColor: Color {
        if viewModel.portal.isScreenshotLandingGlow {
            return Color(red: 0.58, green: 0.93, blue: 1.0).opacity(0.92)
        }
        if viewModel.coach.alertState.isWarmAmberGlow {
            return Color(red: 1.0, green: 0.68, blue: 0.22).opacity(0.88)
        }
        return Color.white.opacity(viewModel.isExpanded ? 0.09 : 0.05)
    }

    private var notchRimStrokeWidth: CGFloat {
        if viewModel.portal.isScreenshotLandingGlow { return 2.0 }
        if viewModel.coach.alertState.isWarmAmberGlow { return 1.8 }
        if viewModel.coach.alertState.isShowingBanner { return 1.3 }
        return 0.75
    }

    @ViewBuilder
    private var notchBackgroundLayer: some View {
        ZStack {
            Color.black
            if viewModel.notchBarStyle == .sunrise && !viewModel.isExpanded && viewModel.activeNotchScene == nil {
                SunriseHorizonNotchView(
                    progress: viewModel.progress,
                    isRunning: viewModel.state == .running
                )
            } else if viewModel.notchBarStyle == .ocean && viewModel.activeNotchScene == nil {
                OceanWaterNotchView(
                    progress: viewModel.progress,
                    totalSeconds: viewModel.totalSeconds,
                    remainingSeconds: viewModel.remainingSeconds,
                    targetEndDate: viewModel.activeTargetEndDate,
                    state: viewModel.state,
                    isExpanded: viewModel.isExpanded
                )
            }
            LivingNotchWorldOverlay(
                environment: viewModel.livingWorld,
                isExpanded: viewModel.isExpanded,
                progress: viewModel.progress,
                isTimerActive: viewModel.state == .running || viewModel.state == .paused
            )
        }
        .onAppear {
            viewModel.livingWorld.visiblePillWidth = activeWidth
            viewModel.livingWorld.visiblePillHeight = activeHeight
        }
        .onChange(of: activeWidth) { _, newW in
            viewModel.livingWorld.visiblePillWidth = newW
        }
        .onChange(of: activeHeight) { _, newH in
            viewModel.livingWorld.visiblePillHeight = newH
        }
    }

    private var tasksPortalPage: some View {
        NotchTasksPortalView(viewModel: viewModel)
    }

    private var notchFullDashboardDrawer: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button {
                    withAnimation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14)) {
                        viewModel.activeNotchDrawer = 0
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("Back to Notch")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4.5)
                    .background(Color.white.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 4) {
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) {
                            viewModel.activeNotchDrawer = 1
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chart.bar.doc.horizontal.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text("Study")
                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(viewModel.activeNotchDrawer == 1 ? .black : .white.opacity(0.76))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4.5)
                        .background(viewModel.activeNotchDrawer == 1 ? Color(red: 0.55, green: 0.91, blue: 0.30) : Color.white.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.easeOut(duration: 0.18)) {
                            viewModel.activeNotchDrawer = 2
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text("PURE")
                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(viewModel.activeNotchDrawer == 2 ? .black : .white.opacity(0.76))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4.5)
                        .background(viewModel.activeNotchDrawer == 2 ? Color(red: 0.44, green: 0.90, blue: 0.62) : Color.white.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14)) {
                        viewModel.activeNotchDrawer = 0
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .buttonStyle(.plain)
                .help("Close Dashboard Drawer")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.04))

            Divider().overlay(Color.white.opacity(0.08))

            Group {
                if viewModel.activeNotchDrawer == 1 {
                    StudyForestView(viewModel: viewModel)
                } else {
                    NotchPureInNotchAnalyticsView(
                        store: viewModel.portal.pure,
                        portal: viewModel.portal,
                        onOpenLogWizard: {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                                viewModel.activeNotchDrawer = 0
                                viewModel.portal.activePage = .pure
                                viewModel.portal.pure.openMasterLogWizard()
                            }
                        }
                    )
                    .padding(12)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .frame(width: drawerMetrics.width, height: max(420, drawerMetrics.height - screenMetrics.compactHeight))
    }

    private var notchBibleVerseTray: some View {
        let typed = String(viewModel.bibleVerseFullText.prefix(viewModel.bibleVerseTypedCount))
        let isAff = viewModel.bibleVerseIsAffirmation
        let badgeColor = isAff
            ? Color(red: 1.0, green: 0.56, blue: 0.36)
            : Color(red: 1.0, green: 0.86, blue: 0.36)

        let isFinished = viewModel.bibleVerseTypedCount >= viewModel.bibleVerseFullText.count

        return VStack(spacing: 4) {
            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(height: 0.7)
                .padding(.horizontal, 14)

            HStack(spacing: 0) {
                let baseText = Text(isAff ? typed : "\"\(typed)\(isFinished ? "\"" : "")")
                    .font(.system(size: 9.2, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color(red: 0.96, green: 0.94, blue: 0.86))
                if !isFinished && viewModel.bibleVerseCursorOn {
                    baseText
                    + Text("|")
                        .font(.system(size: 9.8, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(red: 1.0, green: 0.30, blue: 0.26))
                } else {
                    baseText
                }
            }
            .multilineTextAlignment(.center)
            .lineLimit(3)
            .minimumScaleFactor(0.74)
            .padding(.horizontal, 16)

            Text(isAff ? "✦ PROCLAMATION · \(viewModel.bibleVerseReference)" : "✦ \(viewModel.bibleVerseReference)")
                .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                .foregroundStyle(badgeColor)
        }
        .padding(.bottom, 5)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var isDockedAtTop: Bool {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return true }
        guard UserDefaults.standard.object(forKey: "NotchSprout.CustomTopY") != nil else { return true }
        let savedTopY = CGFloat(UserDefaults.standard.double(forKey: "NotchSprout.CustomTopY"))
        return (screen.frame.maxY - savedTopY) < 12
    }

    private var compactHeader: some View {
        let notchW = screenMetrics.notchWidth
        let activeLabel = viewModel.studyStore.activeTask?.title ?? (viewModel.selectedTag.isEmpty ? nil : viewModel.selectedTag)

        return ZStack(alignment: .bottom) {
            HStack(spacing: 6) {
                Button {
                    viewModel.togglePlayPause()
                } label: {
                    Image(systemName: viewModel.state == .running ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(ringColor)
                }
                .buttonStyle(.plain)
                .help("Start / Pause")

                timerDigitsView

                if notchW > 0 && isDockedAtTop && !viewModel.isExpanded {
                    Spacer(minLength: notchW + 6)
                } else if !viewModel.notchBarStyle.isWideDiorama {
                    Spacer(minLength: 4)
                }

                let showCornerStreak = viewModel.portal.pure.showStreakOnNotch && !viewModel.portal.pure.isPrivacyMasked

                if viewModel.notchBarStyle == .sunrise || viewModel.notchBarStyle == .ocean {
                    // Full-notch Sunrise Horizon / Ocean Water fills the background; keep right side open!
                    Spacer(minLength: 4)
                } else if viewModel.notchBarStyle == .classic {
                    HStack(spacing: 5) {
                        if let activeLabel {
                            Text(activeLabel)
                                .font(.system(size: 10.0, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.75))
                                .lineLimit(1)
                                .frame(maxWidth: showCornerStreak ? 52 : 76, alignment: .trailing)
                        }
                        FocusCompanionView(
                            companion: viewModel.selectedCharacter,
                            state: viewModel.state,
                            progress: viewModel.progress,
                            size: 21
                        )
                    }
                } else if viewModel.notchBarStyle.isWideDiorama {
                    RetroNotchStripView(
                        style: viewModel.notchBarStyle,
                        state: viewModel.state,
                        progress: viewModel.progress
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    let stripScale = CGFloat(min(1.05, max(0.76, viewModel.notchSizeScale * (showCornerStreak ? 0.84 : 0.92))))
                    let baseStripW: CGFloat = (viewModel.notchBarStyle == .quest) ? 124 : 106
                    RetroNotchStripView(
                        style: viewModel.notchBarStyle,
                        state: viewModel.state,
                        progress: viewModel.progress
                    )
                    .scaleEffect(stripScale)
                    .frame(width: baseStripW * stripScale, height: 28 * stripScale)
                }

                // Small always-visible PURE streak badge tucked cleanly in the right corner (never clashes with animations!)
                if showCornerStreak {
                    HStack(spacing: 2.5) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 7.5, weight: .bold))
                            .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                        Text(PureRecoveryStore.formatNotchMiniStreak(viewModel.portal.pure.secondsSinceLastRelapse))
                            .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color(red: 0.44, green: 0.90, blue: 0.62).opacity(0.13), in: Capsule())
                    .overlay(Capsule().stroke(Color(red: 0.44, green: 0.90, blue: 0.62).opacity(0.24), lineWidth: 0.5))
                    .fixedSize()
                }
            }
            .padding(.leading, 10)
            .padding(.trailing, viewModel.notchBarStyle.isWideDiorama ? 8 : 10)
            .frame(maxHeight: .infinity)

            if !viewModel.isExpanded && !isShowingQuickScreenshotTray && viewModel.motivationPhase == .hidden && !viewModel.shouldShowBibleVerseTray && viewModel.activeNotchScene == nil && viewModel.notchBarStyle != .ocean && (viewModel.state == .running || viewModel.state == .paused) {
                Canvas { ctx, size in
                    let segW: CGFloat = 6
                    let gap: CGFloat = 2.5
                    let step = segW + gap
                    let totalSegs = max(1, Int((size.width - 36) / step))
                    let filledSegs = Int((Double(totalSegs) * max(0.0, min(1.0, viewModel.progress))).rounded(.up))
                    let startX = (size.width - (CGFloat(totalSegs) * step - gap)) / 2
                    for i in 0..<totalSegs {
                        let rect = CGRect(x: startX + CGFloat(i) * step, y: 0.5, width: segW, height: 3.0)
                        let fillColor = i < filledSegs ? progressLineColor : Color.white.opacity(0.12)
                        ctx.fill(Path(roundedRect: rect, cornerRadius: 0.5), with: .color(fillColor))
                    }
                }
                .frame(height: 4)
                .shadow(color: progressLineColor.opacity(0.55), radius: 3, x: 0, y: 0)
            }
        }
        .clipped()
        .animation(.easeInOut(duration: 0.36), value: viewModel.activeNotchScene)
    }

    private var progressLineColor: Color {
        let p = max(0.0, min(1.0, viewModel.progress))
        if p < 0.60 {
            return viewModel.notchAccentTheme.color
        } else if p < 0.85 {
            return Color(red: 1.0, green: 0.84, blue: 0.24)
        } else {
            return Color(red: 1.0, green: 0.30, blue: 0.28)
        }
    }

    private var ringColor: Color {
        switch viewModel.state {
        case .finished: return viewModel.notchAccentTheme.color
        case .running: return Color(red: 0.98, green: 0.62, blue: 0.16)
        case .paused: return Color(red: 1.0, green: 0.80, blue: 0.24)
        case .idle: return viewModel.notchAccentTheme.color.opacity(0.85)
        }
    }

    private var statusDotColor: Color {
        switch viewModel.state {
        case .running: return viewModel.notchAccentTheme.color
        case .paused: return .orange
        case .finished: return Color(red: 1.0, green: 0.85, blue: 0.32)
        case .idle: return .white.opacity(0.35)
        }
    }

    @ViewBuilder
    private var timerDigitsView: some View {
        let scale = CGFloat(viewModel.notchSizeScale)
        if viewModel.isFinalCountdownSplitFlap {
            SplitFlapTextView(
                text: viewModel.formattedTime,
                slotID: "compactTimer",
                director: viewModel.animations,
                shouldFlipOnChange: true,
                font: .system(size: 15.5 * scale, weight: .bold, design: .monospaced),
                color: timeColor
            )
        } else {
            switch viewModel.timerFontStyle {
            case .pixel:
                RetroGamingTimerText(
                    text: viewModel.formattedTime,
                    color: timeColor,
                    pixelSize: 2.2 * scale
                )
            case .mono:
                Text(viewModel.formattedTime)
                    .font(.system(size: 15.5 * scale, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(timeColor)
            case .rounded:
                Text(viewModel.formattedTime)
                    .font(.system(size: 15.5 * scale, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(timeColor)
            case .classic:
                Text(viewModel.formattedTime)
                    .font(.system(size: 15.5 * scale, weight: .bold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(timeColor)
            }
        }
    }

    private var timeColor: Color {
        if let fixed = viewModel.timerNumberColor.fixedColor {
            return fixed
        }
        switch viewModel.state {
        case .finished:
            return viewModel.notchAccentTheme.color
        case .idle:
            return .white
        case .running, .paused:
            let p = max(0.0, min(1.0, viewModel.progress))
            if p < 0.50 {
                return .white
            } else if p < 0.82 {
                let t = (p - 0.50) / 0.32
                return lerpColor(from: (1.0, 1.0, 1.0), to: (1.0, 0.86, 0.24), t: t)
            } else {
                let t = (p - 0.82) / 0.18
                return lerpColor(from: (1.0, 0.86, 0.24), to: (1.0, 0.28, 0.26), t: t)
            }
        }
    }

    private func lerpColor(from a: (Double, Double, Double), to b: (Double, Double, Double), t: Double) -> Color {
        let c = max(0.0, min(1.0, t))
        return Color(red: a.0 + (b.0 - a.0) * c, green: a.1 + (b.1 - a.1) * c, blue: a.2 + (b.2 - a.2) * c)
    }

    private var expandedControls: some View {
        VStack(spacing: 6) {
            // Primary controls + Presets compact
            HStack(spacing: 6) {
                Button {
                    viewModel.adjustMinutes(by: -1)
                } label: {
                    Text("-1m")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.1), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.togglePlayPause()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: viewModel.state == .running ? "pause.fill" : "play.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text(playButtonTitle)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(Color(red: 0.55, green: 0.91, blue: 0.30), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.reset()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(6)
                        .background(Color.white.opacity(0.1), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Reset Timer")

                if viewModel.canFinishEarly {
                    Button {
                        viewModel.finishEarly()
                    } label: {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                            .padding(3)
                            .background(Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.16), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Finish Early & Log Session")
                }

                Button {
                    viewModel.adjustMinutes(by: 1)
                } label: {
                    Text("+1m")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.1), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            // Presets + Break
            HStack(spacing: 5) {
                ForEach([5, 15, 25, 45, 60], id: \.self) { mins in
                    let isSelected = !viewModel.isBreakMode && viewModel.totalSeconds == mins * 60
                    Button {
                        viewModel.setDuration(minutes: mins, isBreak: false)
                    } label: {
                        Text("\(mins)m")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(isSelected ? .black : .white.opacity(0.85))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                isSelected ? Color.white : Color.white.opacity(0.1),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    viewModel.setDuration(minutes: viewModel.shortBreakMinutes, isBreak: true)
                } label: {
                    Text("Break")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(viewModel.isBreakMode ? .black : Color(red: 0.40, green: 0.85, blue: 0.95))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            viewModel.isBreakMode ? Color(red: 0.40, green: 0.85, blue: 0.95) : Color.white.opacity(0.08),
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }

            // Unified single-line Notch Theme selector (Jar, Candle, Bloom, Drift + all Retro/Christian themes — zero extra Classic pill!)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(FocusCompanion.allCases) { char in
                        let selected = (viewModel.notchBarStyle == .classic && viewModel.selectedCharacter == char)
                        Button {
                            withAnimation(.easeOut(duration: 0.18)) {
                                viewModel.selectedCharacter = char
                                viewModel.notchBarStyle = .classic
                            }
                        } label: {
                            HStack(spacing: 3.5) {
                                FocusCompanionView(companion: char, state: .running, progress: 0.65, size: 12)
                                Text(char.rawValue)
                                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(selected ? .black : .white.opacity(0.82))
                            .padding(.horizontal, 7.5)
                            .padding(.vertical, 2.5)
                            .background(
                                selected ? Color(red: 0.55, green: 0.91, blue: 0.30) : Color.white.opacity(0.08),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach(NotchBarStyle.allCases.filter { $0 != .classic }) { style in
                        let active = (viewModel.notchBarStyle == style)
                        Button {
                            withAnimation(.easeOut(duration: 0.18)) {
                                viewModel.notchBarStyle = style
                            }
                        } label: {
                            HStack(spacing: 3.5) {
                                Image(systemName: style.symbol)
                                    .font(.system(size: 8.5, weight: .semibold))
                                Text(style.rawValue)
                                    .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                            }
                            .foregroundStyle(active ? .black : .white.opacity(0.78))
                            .padding(.horizontal, 7.5)
                            .padding(.vertical, 2.5)
                            .background(
                                active ? Color(red: 0.95, green: 0.92, blue: 0.80) : Color.white.opacity(0.08),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            .padding(.horizontal, 14)


            // Dedicated Retro Study Music row (uncluttered)
            HStack(spacing: 4) {
                Button {
                    viewModel.soundEnabled.toggle()
                } label: {
                    Image(systemName: viewModel.soundEnabled ? "music.note" : "speaker.slash.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(viewModel.soundEnabled ? Color(red: 0.55, green: 0.91, blue: 0.30) : .white.opacity(0.45))
                }
                .buttonStyle(.plain)

                if viewModel.soundEnabled {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(AmbientSoundMode.allCases) { mode in
                                let active = viewModel.ambientMode == mode
                                Button {
                                    viewModel.ambientMode = mode
                                } label: {
                                    Text(mode.rawValue)
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(active ? .black : .white.opacity(0.72))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2.5)
                                        .background(
                                            active ? Color.white.opacity(0.92) : Color.white.opacity(0.09),
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .frame(height: 18)
                    .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
                } else {
                    Text("Study Music Muted")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.45))
                }
            }
            .padding(.horizontal, 12)

            // Daily & Weekly Progress Graph + Chart Card (tapping opens FULL Complete Study Analytics inside the Notch Drawer!)
            NotchProgressAnalyticsCard(
                store: viewModel.studyStore,
                coach: viewModel.coach,
                onOpenSettings: {
                    viewModel.selectedDashboardNav = "Analytics"
                    withAnimation(.spring(response: 0.44, dampingFraction: 0.80, blendDuration: 0.14)) {
                        viewModel.activeNotchDrawer = 1
                    }
                }
            )
            .padding(.horizontal, 12)

            // Compact Footer: Settings (all Notch Settings!), Full Analytics, Live PURE Streak + Pin, Coach, Snap & Quit
            HStack(spacing: 5) {
                Button {
                    viewModel.selectedDashboardNav = "Settings"
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        viewModel.activeNotchDrawer = 1
                    }
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.76))
                        .frame(width: 22, height: 20)
                        .background(Color.white.opacity(0.09), in: Circle())
                }
                .buttonStyle(.plain)
                .help("All Notch & Study Settings inside Notch")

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
                            .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 3.2)
                    .background(Color.white.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)
                .help("Open Full Study Analytics & Settings inside Notch")

                // Live PURE Current Streak pill right on the main Focus tab + 1-tap pin to collapsed notch
                HStack(spacing: 3) {
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                            viewModel.portal.activePage = .pure
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 8.2, weight: .bold))
                                .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                            Text(viewModel.portal.pure.isPrivacyMasked ? "••:••" : PureRecoveryStore.formatLiveClock(viewModel.portal.pure.secondsSinceLastRelapse))
                                .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                        }
                    }
                    .buttonStyle(.plain)
                    .help("Current PURE Streak · Tap to open PURE")

                    Button {
                        viewModel.portal.pure.showStreakOnNotch.toggle()
                    } label: {
                        Image(systemName: viewModel.portal.pure.showStreakOnNotch ? "pin.fill" : "pin.slash")
                            .font(.system(size: 7.2, weight: .bold))
                            .foregroundStyle(viewModel.portal.pure.showStreakOnNotch ? Color(red: 0.44, green: 0.90, blue: 0.62) : .white.opacity(0.40))
                    }
                    .buttonStyle(.plain)
                    .help(viewModel.portal.pure.showStreakOnNotch ? "Pinned to collapsed notch (tap to hide)" : "Pin streak to collapsed notch")
                }
                .padding(.horizontal, 6.5)
                .padding(.vertical, 3.2)
                .background(Color(red: 0.44, green: 0.90, blue: 0.62).opacity(0.13), in: Capsule())

                Button {
                    viewModel.coach.isCoachEnabled.toggle()
                } label: {
                    HStack(spacing: 2.5) {
                        Image(systemName: "shield.checkered")
                            .font(.system(size: 8.0, weight: .bold))
                        Text("Coach")
                            .font(.system(size: 8.4, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72) : .white.opacity(0.45))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3.2)
                    .background(
                        viewModel.coach.isCoachEnabled ? Color(red: 0.44, green: 0.90, blue: 0.72).opacity(0.14) : Color.white.opacity(0.07),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
                .help("Toggle Distraction Accountability Coach")

                Spacer(minLength: 2)

                Button {
                    onSnapToNotch()
                } label: {
                    Text("Snap")
                        .font(.system(size: 9.0, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .buttonStyle(.plain)

                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Text("Quit")
                        .font(.system(size: 9.0, weight: .medium, design: .rounded))
                        .foregroundStyle(.red.opacity(0.80))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var activeTaskBar: some View {
        let pending = viewModel.studyStore.pendingTasks
        VStack(spacing: 6) {
            if viewModel.isAddingInlineTask {
                HStack(spacing: 6) {
                    TextField(
                        "Type study task & press Enter...",
                        text: Binding(
                            get: { viewModel.newTaskTitle },
                            set: { viewModel.newTaskTitle = $0 }
                        )
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 11))
                    .foregroundStyle(.white)
                    .onSubmit {
                        viewModel.addTaskFromInput()
                    }

                    Button {
                        viewModel.addTaskFromInput()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                    }
                    .buttonStyle(.plain)

                    Button {
                        viewModel.isAddingInlineTask = false
                        viewModel.newTaskTitle = ""
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal, 14)
            } else {
                HStack(spacing: 8) {
                    if let active = viewModel.studyStore.activeTask {
                        if viewModel.isRenamingInlineTask {
                            TextField(
                                "Rename task...",
                                text: Binding(
                                    get: { viewModel.renameTaskText },
                                    set: { viewModel.renameTaskText = $0 }
                                )
                            )
                            .textFieldStyle(.plain)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .onSubmit {
                                viewModel.studyStore.renameTask(id: active.id, newTitle: viewModel.renameTaskText)
                                viewModel.isRenamingInlineTask = false
                            }

                            Button {
                                viewModel.studyStore.renameTask(id: active.id, newTitle: viewModel.renameTaskText)
                                viewModel.isRenamingInlineTask = false
                            } label: {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                            }
                            .buttonStyle(.plain)

                            Button {
                                viewModel.isRenamingInlineTask = false
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            .buttonStyle(.plain)
                        } else {
                            Button {
                                viewModel.studyStore.toggleTaskCompletion(id: active.id)
                            } label: {
                                Image(systemName: "circle")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                                    .frame(width: 26, height: 26)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help("Mark task complete")

                            Text(active.title)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)

                            Spacer()

                            Button {
                                viewModel.studyStore.cycleTaskPriority(id: active.id)
                            } label: {
                                Text(active.effectivePriority.label)
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(active.effectivePriority == .high ? .red : (active.effectivePriority == .medium ? .orange : .white.opacity(0.55)))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.white.opacity(0.08), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .help("Cycle priority")

                            Text("\(active.completedSessions)/\(active.targetSessions)")
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.55))

                            Button {
                                viewModel.renameTaskText = active.title
                                viewModel.isRenamingInlineTask = true
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            .buttonStyle(.plain)
                            .help("Rename task")

                            Button {
                                viewModel.studyStore.deleteTask(id: active.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.red.opacity(0.75))
                            }
                            .buttonStyle(.plain)
                            .help("Delete task")

                            if pending.count > 1 {
                                Button {
                                    if let currentID = viewModel.studyStore.activeTask?.id,
                                       let idx = pending.firstIndex(where: { $0.id == currentID }) {
                                        let next = pending[(idx + 1) % pending.count]
                                        viewModel.studyStore.selectTask(id: next.id)
                                        if !next.tag.isEmpty {
                                            viewModel.selectedTag = next.tag
                                        }
                                    } else if let first = pending.first {
                                        viewModel.studyStore.selectTask(id: first.id)
                                    }
                                } label: {
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(.white.opacity(0.70))
                                        .frame(width: 18, height: 18)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .help("Switch to next task")
                            }
                        }
                    } else {
                        Button {
                            viewModel.isAddingInlineTask = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "checklist")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.45))
                                Text("Add study task...")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.5))
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        viewModel.isAddingInlineTask = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                    }
                    .buttonStyle(.plain)
                    .help("Add study task right here")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal, 14)
            }
        }
    }

    @ViewBuilder
    private var customTagsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(viewModel.studyStore.customTags, id: \.self) { tag in
                    let selected = viewModel.selectedTag == tag
                    HStack(spacing: 4) {
                        Button {
                            viewModel.selectedTag = selected ? "" : tag
                        } label: {
                            Text(tag)
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(selected ? .black : .white.opacity(0.75))
                        }
                        .buttonStyle(.plain)

                        if selected {
                            Button {
                                viewModel.deleteTag(tag)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(.black.opacity(0.7))
                            }
                            .buttonStyle(.plain)
                            .help("Delete tag")
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        selected ? Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.9) : Color.white.opacity(0.08),
                        in: Capsule()
                    )
                    .contextMenu {
                        Button("Rename Tag") {
                            viewModel.startRenamingTag(tag)
                        }
                        Button("Delete Tag", role: .destructive) {
                            viewModel.deleteTag(tag)
                        }
                    }
                }

                if viewModel.isAddingInlineTag {
                    HStack(spacing: 4) {
                        TextField(
                            viewModel.renamingTagOriginal != nil ? "Rename..." : "Tag...",
                            text: Binding(
                                get: { viewModel.newTagTitle },
                                set: { viewModel.newTagTitle = $0 }
                            )
                        )
                        .textFieldStyle(.plain)
                        .font(.system(size: 10))
                        .foregroundStyle(.white)
                        .frame(width: 68)
                        .onSubmit {
                            viewModel.addTagFromInput()
                        }

                        Button {
                            viewModel.addTagFromInput()
                        } label: {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.isAddingInlineTag = false
                            viewModel.renamingTagOriginal = nil
                            viewModel.newTagTitle = ""
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.12), in: Capsule())
                } else {
                    Button {
                        viewModel.renamingTagOriginal = nil
                        viewModel.newTagTitle = ""
                        viewModel.isAddingInlineTag = true
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "plus")
                            Text("Tag")
                        }
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.65))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.07), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 24)
        .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
    }

    private var inlineFilteredTaskList: some View {
        let store = viewModel.studyStore
        let cal = Calendar.current
        let filteredTasks: [StudyTask] = {
            let base: [StudyTask]
            switch viewModel.notchTaskFilter {
            case "Daily", "Today":
                let activeToday = store.pendingTasks.filter { $0.isDueToday || $0.isOverdue }
                let doneToday = store.completedTasks.filter { cal.isDateInToday($0.completedAt ?? $0.effectiveDueDate) }
                base = activeToday + doneToday
            case "Done":
                base = store.completedTasks
            case "All":
                base = store.pendingTasks + store.completedTasks
            default:
                base = store.pendingTasks
            }
            if !viewModel.selectedTag.isEmpty {
                return base.filter { $0.tag == viewModel.selectedTag }
            }
            return base
        }()

        return VStack(alignment: .leading, spacing: 6) {
            // Header + Daily / Active / Done / All Filter Pills
            HStack(spacing: 5) {
                Text("TASKS")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55))

                ForEach(["Daily", "Active", "Done", "All"], id: \.self) { filter in
                    let isSelected = viewModel.notchTaskFilter == filter || (filter == "Daily" && viewModel.notchTaskFilter == "Today")
                    Button {
                        viewModel.notchTaskFilter = filter
                    } label: {
                        Text(filter)
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundStyle(isSelected ? .black : .white.opacity(0.75))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(
                                isSelected ? Color(red: 0.55, green: 0.91, blue: 0.30) : Color.white.opacity(0.09),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }

                if !viewModel.selectedTag.isEmpty {
                    Button {
                        viewModel.selectedTag = ""
                    } label: {
                        Text("#\(viewModel.selectedTag) ×")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                    }
                    .buttonStyle(.plain)
                    .help("Clear tag filter")
                }

                Spacer()

                Text("\(filteredTasks.count)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
            }

            // Scrollable Task Rows
            if filteredTasks.isEmpty {
                HStack {
                    Spacer()
                    Text(viewModel.notchTaskFilter == "Done" ? "No completed tasks yet" : "No tasks in this filter — add one above")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.45))
                    Spacer()
                }
                .frame(height: 76)
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(filteredTasks) { task in
                            let isActive = store.activeTaskID == task.id && !task.isCompleted
                            HStack(spacing: 7) {
                                Button {
                                    store.toggleTaskCompletion(id: task.id)
                                } label: {
                                    Image(systemName: task.isCompleted ? "checkmark.square.fill" : "square")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(task.isCompleted ? Color(red: 0.55, green: 0.91, blue: 0.30) : .white.opacity(0.55))
                                        .frame(width: 26, height: 26)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    if !task.isCompleted {
                                        store.selectTask(id: task.id)
                                        if !task.tag.isEmpty {
                                            viewModel.selectedTag = task.tag
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Text(task.title)
                                            .font(.system(size: 10.5, weight: isActive ? .bold : .medium, design: .monospaced))
                                            .strikethrough(task.isCompleted)
                                            .foregroundStyle(task.isCompleted ? .white.opacity(0.42) : (isActive ? Color(red: 0.55, green: 0.91, blue: 0.30) : .white.opacity(0.9)))
                                            .lineLimit(1)

                                        Text(task.shortDateLabel)
                                            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(task.isOverdue ? Color(red: 1.0, green: 0.72, blue: 0.32) : .white.opacity(0.55))
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 1)
                                            .background(Color.white.opacity(0.07), in: Capsule())

                                        if !task.tag.isEmpty {
                                            Text(task.tag)
                                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(.white.opacity(0.65))
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(Color.white.opacity(0.08), in: Capsule())
                                        }
                                        Spacer(minLength: 2)
                                        Text("\(task.completedSessions)/\(task.targetSessions)")
                                            .font(.system(size: 9, design: .monospaced))
                                            .foregroundStyle(.white.opacity(0.48))
                                    }
                                }
                                .buttonStyle(.plain)

                                Button {
                                    store.deleteTask(id: task.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(.white.opacity(0.32))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                isActive ? Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.14) : Color.white.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 6)
                            )
                        }
                    }
                }
                .frame(height: 186)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var playButtonTitle: String {
        switch viewModel.state {
        case .running: return "Pause"
        case .paused: return "Resume"
        case .finished: return "Restart"
        case .idle: return "Start"
        }
    }
}

/// Apple MacBook-style liquid concave notch silhouette:
/// Smooth outward-flaring concave fillets on top-left & top-right that merge organically
/// into the top bezel (zero sharp rectangle corners), with silky rounded bottom corners.
struct LiquidNotchShape: Shape {
    var topEarRadius: CGFloat
    var bottomRadius: CGFloat
    var floatingTopRadius: CGFloat = 0

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topEarRadius, bottomRadius) }
        set {
            topEarRadius = newValue.first
            bottomRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let ear = min(topEarRadius, min(w * 0.22, h * 0.48))

        // Floating / undocked pill fallback
        if ear <= 0.5 {
            let tr = min(floatingTopRadius, min(w * 0.5, h * 0.5))
            let br = min(bottomRadius, min(w * 0.5, h * 0.5))
            return UnevenRoundedRectangle(
                topLeadingRadius: tr,
                bottomLeadingRadius: br,
                bottomTrailingRadius: br,
                topTrailingRadius: tr
            ).path(in: rect)
        }

        let br = min(bottomRadius, min((w - ear * 2) * 0.5, max(0, h - ear)))
        // Exact true circular-arc cubic Bezier constant (4/3 * tan(pi/8) ≈ 0.55228475)
        // Produces the exact smooth NotchNook / MacBook Pro hardware concave ear and full-round bottom corners
        let c: CGFloat = 0.55228475

        var p = Path()
        // Start at outer tip of top-left concave ear (flush with top bezel)
        p.move(to: CGPoint(x: 0, y: 0))

        // Top-left exact concave quarter-arc flaring smoothly from top bezel into left wall
        p.addCurve(
            to: CGPoint(x: ear, y: ear),
            control1: CGPoint(x: ear * c, y: 0),
            control2: CGPoint(x: ear, y: ear * (1.0 - c))
        )

        // Left vertical edge
        p.addLine(to: CGPoint(x: ear, y: h - br))

        // Bottom-left true full-round MacBook Pro / NotchNook corner
        p.addCurve(
            to: CGPoint(x: ear + br, y: h),
            control1: CGPoint(x: ear, y: h - br * (1.0 - c)),
            control2: CGPoint(x: ear + br * (1.0 - c), y: h)
        )

        // Bottom horizontal edge
        p.addLine(to: CGPoint(x: w - ear - br, y: h))

        // Bottom-right true full-round MacBook Pro / NotchNook corner
        p.addCurve(
            to: CGPoint(x: w - ear, y: h - br),
            control1: CGPoint(x: w - ear - br * (1.0 - c), y: h),
            control2: CGPoint(x: w - ear, y: h - br * (1.0 - c))
        )

        // Right vertical edge
        p.addLine(to: CGPoint(x: w - ear, y: ear))

        // Top-right exact concave quarter-arc flaring smoothly outward into top bezel
        p.addCurve(
            to: CGPoint(x: w, y: 0),
            control1: CGPoint(x: w - ear, y: ear * (1.0 - c)),
            control2: CGPoint(x: w - ear * c, y: 0)
        )

        // Close along top screen bezel
        p.closeSubpath()
        return p
    }
}
