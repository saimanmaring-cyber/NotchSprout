import SwiftUI

/// Page 5 of the Swipeable Notch Portal (right next to Tasks):
/// PURE — Personal Urge & Recovery Tracking System inside NotchSprout's dark notch theme.
struct NotchPurePortalView: View {
    var store: PureRecoveryStore
    var portal: NotchPortalStore
    var animations: NotchAnimationDirector? = nil
    let onOpenFullAnalytics: () -> Void

    private struct PureDayPoint: Identifiable {
        let id: Int
        let shortLabel: String
        let fullLabel: String
        let resisted: Int
        let relapses: Int
        let urges: Int
        let urgeSeconds: Int
        let isToday: Bool
    }

    var body: some View {
        VStack(spacing: 7) {
            headerRow
                .opacity(store.pureTabRevealed ? 1 : 0)
                .offset(y: store.pureTabRevealed ? 0 : -6)
                .animation(.spring(response: 0.42, dampingFraction: 0.82), value: store.pureTabRevealed)

            ZStack {
                if store.notchSubMode == 2 {
                    Group {
                        if store.isPrivacyMasked {
                            VStack(spacing: 6) {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 20))
                                    .foregroundStyle(.white.opacity(0.5))
                                Text("Discreet Privacy Mode On · Tap Eye to Reveal")
                                    .font(.system(size: 9.4, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.66))
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
                        } else {
                            PureManualLogWizardView(store: store, portal: portal)
                        }
                    }
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.96, anchor: .top)).combined(with: .offset(y: 6)),
                        removal: .opacity.combined(with: .scale(scale: 0.98))
                    ))
                } else if store.notchSubMode == 3 {
                    NotchPureInNotchAnalyticsView(store: store, portal: portal)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.97, anchor: .top)),
                            removal: .opacity
                        ))
                } else {
                    overviewAndChartView
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.97, anchor: .top)),
                            removal: .opacity.combined(with: .scale(scale: 0.98))
                        ))
                }
            }
            .animation(.spring(response: 0.34, dampingFraction: 0.82), value: store.notchSubMode)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .frame(height: 344, alignment: .top)
        .onAppear {
            store.pureTabRevealed = false
            withAnimation(.spring(response: 0.46, dampingFraction: 0.80)) {
                store.pureTabRevealed = true
            }
        }
        .onDisappear {
            store.pureTabRevealed = false
        }
    }

    // MARK: - Top Header Bar

    private var headerRow: some View {
        let res = store.lifetimeResistance
        return HStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                Text("PURE")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            if !store.isPrivacyMasked {
                Text("\(res.percent)% Resisted")
                    .font(.system(size: 8.5, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(red: 0.44, green: 0.90, blue: 0.62).opacity(store.hoveredFormulaTip ? 0.25 : 0.14), in: Capsule())
                    .onHover { store.hoveredFormulaTip = $0 }
            }

            Spacer()

            if store.notchSubMode != 0 {
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        store.notchSubMode = 0
                    }
                } label: {
                    Text("Back")
                        .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            // Always-on collapsed notch streak pin toggle
            Button {
                store.showStreakOnNotch.toggle()
            } label: {
                Image(systemName: store.showStreakOnNotch ? "pin.fill" : "pin.slash")
                    .font(.system(size: 8.8, weight: .semibold))
                    .foregroundStyle(store.showStreakOnNotch ? Color(red: 0.44, green: 0.90, blue: 0.62) : .white.opacity(0.45))
                    .frame(width: 22, height: 20)
                    .background(store.showStreakOnNotch ? Color(red: 0.44, green: 0.90, blue: 0.62).opacity(0.15) : Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .help(store.showStreakOnNotch ? "Hide Streak from Collapsed Notch" : "Always Show Streak on Collapsed Notch")

            // Discreet privacy mask toggle
            Button {
                store.isPrivacyMasked.toggle()
            } label: {
                Image(systemName: store.isPrivacyMasked ? "eye.slash.fill" : "eye.fill")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(store.isPrivacyMasked ? Color(red: 1.0, green: 0.78, blue: 0.30) : .white.opacity(0.55))
                    .frame(width: 22, height: 20)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .help(store.isPrivacyMasked ? "Show PURE Stats" : "Hide / Mask PURE Stats")

            // Open Full Complete PURE Analytics Drawer right inside the notch (zero separate popup window!)
            Button {
                onOpenFullAnalytics()
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.system(size: 8.5, weight: .bold))
                    Text("Analytics")
                        .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(Color.white.opacity(0.11), in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Sub-mode 0: Live Counter + Quick Actions + Interactive 7-Day Graph

    private var overviewAndChartView: some View {
        let week = build7DayPoints()
        let maxCount = max(2, week.map { max($0.resisted, max($0.relapses, $0.urges)) }.max() ?? 2)
        let maxUrgeSec = max(900, week.map(\.urgeSeconds).max() ?? 900)
        let totalUrgeSec = week.reduce(0) { $0 + $1.urgeSeconds }
        let triggerSlices = buildTriggerPieSlices()

        return VStack(spacing: 7) {
            // Cinematic Realistic Burning Matchstick Streak Card
            PureMatchstickStreakCard(store: store, animations: animations)
                .opacity(store.pureTabRevealed ? 1 : 0)
                .offset(y: store.pureTabRevealed ? 0 : 10)
                .scaleEffect(store.pureTabRevealed ? 1.0 : 0.97)
                .animation(.spring(response: 0.44, dampingFraction: 0.80).delay(0.04), value: store.pureTabRevealed)

            // Master 1-Tap + Log Action Button with Liquid Glass hover lift & glow
            Button {
                ChartHapticTickEngine.shared.playTick(step: 2)
                withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
                    store.openMasterLogWizard()
                }
            } label: {
                let hovered = store.pureLogButtonHovered
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 11.2, weight: .bold))
                        .scaleEffect(hovered ? 1.12 : 1.0)
                    Text("Log Urge, Relapse or Reflection")
                        .font(.system(size: 10.3, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7.5)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 9.5)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.44, green: 0.92, blue: 0.64), Color(red: 0.44, green: 0.84, blue: 1.0)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                        RoundedRectangle(cornerRadius: 9.5)
                            .fill(
                                LinearGradient(
                                    colors: [.white.opacity(hovered ? 0.38 : 0.22), .clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9.5)
                        .stroke(.white.opacity(hovered ? 0.55 : 0.28), lineWidth: 0.8)
                )
                .shadow(color: Color(red: 0.44, green: 0.90, blue: 0.72).opacity(hovered ? 0.42 : 0.14), radius: hovered ? 10 : 4, y: hovered ? 3 : 1)
                .scaleEffect(hovered ? 1.016 : 1.0)
                .animation(.spring(response: 0.26, dampingFraction: 0.72), value: hovered)
            }
            .buttonStyle(.plain)
            .onHover { store.pureLogButtonHovered = $0 }
            .opacity(store.pureTabRevealed ? 1 : 0)
            .offset(y: store.pureTabRevealed ? 0 : 12)
            .animation(.spring(response: 0.46, dampingFraction: 0.80).delay(0.08), value: store.pureTabRevealed)

            // 2-Column Analytics Row: LEFT = Interactive Top Triggers Pie/Donut Chart (unique data!) | RIGHT = 7-Day Bar + Smooth Curve
            HStack(spacing: 8) {
                // LEFT COLUMN: Interactive Top Triggers Donut/Pie Chart (non-duplicate data!)
                triggerDonutPieCard(slices: triggerSlices)
                    .frame(width: 128)
                    .frame(maxHeight: .infinity)

                // RIGHT COLUMN: 7-Day Resistance & Urges Bar + Harmonized Amber Curve
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 5) {
                        Text("7-DAY TREND")
                            .font(.system(size: 7.8, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.48))
                        Spacer()
                        HStack(spacing: 6) {
                            HStack(spacing: 2.5) {
                                Circle().fill(Color(red: 0.44, green: 0.90, blue: 0.62)).frame(width: 4.5, height: 4.5)
                                Text("Resisted")
                                    .font(.system(size: 7.4, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.60))
                            }
                            HStack(spacing: 2.5) {
                                Circle().fill(Color(red: 1.0, green: 0.42, blue: 0.40)).frame(width: 4.5, height: 4.5)
                                Text("Relapse")
                                    .font(.system(size: 7.4, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.60))
                            }
                            HStack(spacing: 2.5) {
                                Circle().fill(Color(red: 1.0, green: 0.80, blue: 0.32)).frame(width: 4.5, height: 4.5)
                                Text("Urge")
                                    .font(.system(size: 7.4, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.60))
                            }
                        }
                    }

                    ZStack {
                        GeometryReader { geo in
                            let w = geo.size.width
                            let h = geo.size.height
                            let topPad: CGFloat = 18
                            let bottomY: CGFloat = max(topPad + 12, h - 14)
                            let chartH = max(12, bottomY - topPad)

                            ZStack(alignment: .topLeading) {
                                Canvas { ctx, size in
                                    let cw = size.width
                                    let ch = size.height
                                    guard cw > 40, ch > 20, !week.isEmpty else { return }

                                    let colW = cw / CGFloat(week.count)
                                    let barW = min(13, colW * 0.42)

                                    // Subtle horizontal midpoint grid line + baseline (matches Focus chart)
                                    let midY = topPad + chartH * 0.5
                                    var midLine = Path()
                                    midLine.move(to: CGPoint(x: 4, y: midY))
                                    midLine.addLine(to: CGPoint(x: cw - 4, y: midY))
                                    ctx.stroke(midLine, with: .color(.white.opacity(0.06)), style: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))

                                    var base = Path()
                                    base.move(to: CGPoint(x: 4, y: bottomY))
                                    base.addLine(to: CGPoint(x: cw - 4, y: bottomY))
                                    ctx.stroke(base, with: .color(.white.opacity(0.10)), lineWidth: 0.6)

                                    var urgePoints: [CGPoint] = []
                                    for (idx, pt) in week.enumerated() {
                                        let cx = colW * (CGFloat(idx) + 0.5)
                                        let isHovered = (store.hoveredDayIndex == idx && !store.hoveredFormulaTip && !store.isPrivacyMasked)

                                        let resH = pt.resisted > 0 ? max(5, chartH * CGFloat(pt.resisted) / CGFloat(maxCount)) : 0
                                        let urgH = pt.urges > 0 ? max(5, chartH * CGFloat(pt.urges) / CGFloat(maxCount)) : 0
                                        let relH = pt.relapses > 0 ? max(5, chartH * CGFloat(pt.relapses) / CGFloat(maxCount)) : 0

                                        // Draw visible bars for Resisted (emerald), Urge (amber), and Relapse (coral) centered on cx!
                                        var activeBars: [(CGFloat, Color)] = []
                                        if resH > 0 { activeBars.append((resH, Color(red: 0.44, green: 0.90, blue: 0.62).opacity(isHovered ? 1.0 : 0.84))) }
                                        if urgH > 0 { activeBars.append((urgH, Color(red: 1.0, green: 0.80, blue: 0.32).opacity(isHovered ? 1.0 : 0.86))) }
                                        if relH > 0 { activeBars.append((relH, Color(red: 1.0, green: 0.42, blue: 0.40).opacity(isHovered ? 1.0 : 0.88))) }

                                        if activeBars.isEmpty {
                                            let emptyRect = CGRect(x: cx - barW * 0.5, y: bottomY - 2.5, width: barW, height: 2.5)
                                            ctx.fill(Path(roundedRect: emptyRect, cornerRadius: 1.5), with: .color(Color.white.opacity(0.08)))
                                        } else {
                                            let gap: CGFloat = 1.6
                                            let singleW = activeBars.count == 1 ? barW : min(9.5, (colW * 0.72) / CGFloat(activeBars.count))
                                            let totalW = CGFloat(activeBars.count) * singleW + CGFloat(activeBars.count - 1) * gap
                                            var xCursor = cx - totalW * 0.5
                                            for (bh, color) in activeBars {
                                                let rect = CGRect(x: xCursor, y: bottomY - bh, width: singleW, height: bh)
                                                ctx.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(color))
                                                xCursor += singleW + gap
                                            }
                                        }

                                        // Harmonized smooth amber Urge Duration curve point (balanced scale with bars!)
                                        let uFrac = CGFloat(pt.urgeSeconds) / CGFloat(maxUrgeSec)
                                        let uy = bottomY - max(2.0, chartH * min(0.92, uFrac * 0.92))
                                        urgePoints.append(CGPoint(x: cx, y: uy))

                                        ctx.draw(
                                            Text(pt.shortLabel)
                                                .font(.system(size: 8.0, weight: (pt.isToday || isHovered) ? .bold : .medium, design: .rounded))
                                                .foregroundStyle(isHovered ? Color(red: 0.44, green: 0.90, blue: 0.62) : (pt.isToday ? .white : .white.opacity(0.45))),
                                            at: CGPoint(x: cx, y: ch - 5)
                                        )
                                    }

                                    // Smooth Glowing Amber Curve for Daily Urge Duration
                                    if urgePoints.count >= 2 {
                                        var linePath = Path()
                                        linePath.move(to: urgePoints[0])
                                        for i in 1..<urgePoints.count {
                                            let prev = urgePoints[i - 1]
                                            let curr = urgePoints[i]
                                            let midX = (prev.x + curr.x) * 0.5
                                            linePath.addCurve(
                                                to: curr,
                                                control1: CGPoint(x: midX, y: prev.y),
                                                control2: CGPoint(x: midX, y: curr.y)
                                            )
                                        }
                                        ctx.stroke(
                                            linePath,
                                            with: .color(Color(red: 1.0, green: 0.80, blue: 0.32).opacity(totalUrgeSec > 0 ? 0.88 : 0.28)),
                                            style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
                                        )

                                        for (idx, p) in urgePoints.enumerated() where week[idx].urgeSeconds > 0 || store.hoveredDayIndex == idx {
                                            let isHovered = (store.hoveredDayIndex == idx && !store.hoveredFormulaTip && !store.isPrivacyMasked)
                                            let r: CGFloat = isHovered ? 2.9 : 2.0
                                            ctx.fill(
                                                Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                                                with: .color(Color(red: 1.0, green: 0.84, blue: 0.38))
                                            )
                                        }
                                    }
                                }

                                // Butter-smooth always-mounted gliding crosshair, glowing anchor dot, and centered pill
                                if !week.isEmpty, w > 40, h > 20 {
                                    let isHovering = (store.hoveredDayIndex != nil && !store.hoveredFormulaTip && !store.isPrivacyMasked)
                                    let activeIdx = max(0, min(week.count - 1, store.hoveredDayIndex ?? store.lastHoveredDayIndex))
                                    let pt = week[activeIdx]
                                    let colW = w / CGFloat(week.count)
                                    let cx = colW * (CGFloat(activeIdx) + 0.5)
                                    let resH = pt.resisted > 0 ? max(5, chartH * CGFloat(pt.resisted) / CGFloat(maxCount)) : 2.5
                                    let relH = pt.relapses > 0 ? max(5, chartH * CGFloat(pt.relapses) / CGFloat(maxCount)) : 2.5
                                    let urgH = pt.urges > 0 ? max(5, chartH * CGFloat(pt.urges) / CGFloat(maxCount)) : 2.5
                                    let uFrac = CGFloat(pt.urgeSeconds) / CGFloat(maxUrgeSec)
                                    let uy = bottomY - max(2.0, chartH * min(0.92, uFrac * 0.92))
                                    let topY = min(min(min(bottomY - resH, bottomY - relH), bottomY - urgH), uy)
                                    let pillCenterX = max(68, min(max(68, w - 68), cx))

                                    Path { p in
                                        p.move(to: CGPoint(x: 0, y: 15))
                                        p.addLine(to: CGPoint(x: 0, y: bottomY))
                                    }
                                    .stroke(Color.white.opacity(0.45), style: StrokeStyle(lineWidth: 0.9, dash: [2.5, 2.5]))
                                    .frame(width: 1, height: h, alignment: .topLeading)
                                    .offset(x: cx, y: 0)
                                    .opacity(isHovering ? 1 : 0)

                                    ZStack {
                                        Circle()
                                            .fill(Color(red: 0.44, green: 0.90, blue: 0.62).opacity(0.30))
                                            .frame(width: 10, height: 10)
                                        Circle()
                                            .fill(Color(red: 0.44, green: 0.90, blue: 0.62))
                                            .frame(width: 4.6, height: 4.6)
                                    }
                                    .position(x: cx, y: topY)
                                    .scaleEffect(isHovering ? 1.0 : 0.65)
                                    .opacity(isHovering ? 1 : 0)

                                    HStack(spacing: 3.5) {
                                        Text(pt.fullLabel)
                                            .foregroundStyle(.white.opacity(0.84))
                                        Text("·")
                                            .foregroundStyle(.white.opacity(0.30))
                                        Text("\(pt.urges)u")
                                            .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.30))
                                        Text("·")
                                            .foregroundStyle(.white.opacity(0.30))
                                        Text("\(pt.resisted)✓")
                                            .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                                        Text("·")
                                            .foregroundStyle(.white.opacity(0.30))
                                        Text("\(pt.relapses)×")
                                            .foregroundStyle(Color(red: 1.0, green: 0.42, blue: 0.40))
                                        Text("·")
                                            .foregroundStyle(.white.opacity(0.30))
                                        Text(PureRecoveryStore.formatCompactDuration(pt.urgeSeconds))
                                            .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.32))
                                    }
                                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .fixedSize()
                                    .background(Color(red: 0.08, green: 0.09, blue: 0.10).opacity(0.94), in: Capsule())
                                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.6))
                                    .scaleEffect(isHovering ? 1.0 : 0.92)
                                    .position(x: pillCenterX, y: 7.5)
                                    .opacity(isHovering ? 1 : 0)
                                }
                            }
                            .animation(.spring(response: 0.34, dampingFraction: 0.80), value: store.hoveredDayIndex)
                            .animation(.spring(response: 0.34, dampingFraction: 0.80), value: store.lastHoveredDayIndex)
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let loc):
                                    guard w > 0, !week.isEmpty else { return }
                                    let idx = max(0, min(week.count - 1, Int(loc.x / (w / CGFloat(week.count)))))
                                    if store.hoveredDayIndex != idx {
                                        ChartHapticTickEngine.shared.playTick(step: idx)
                                        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                                            store.lastHoveredDayIndex = idx
                                            store.hoveredDayIndex = idx
                                        }
                                    }
                                case .ended:
                                    withAnimation(.easeOut(duration: 0.22)) {
                                        store.hoveredDayIndex = nil
                                    }
                                }
                            }
                        }
                        .opacity(store.hoveredFormulaTip || store.isPrivacyMasked ? 0.14 : 1.0)

                        if store.isPrivacyMasked {
                            VStack(spacing: 3) {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(.white.opacity(0.5))
                                Text("Discreet Mode On")
                                    .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                        } else if store.hoveredFormulaTip {
                            let res = store.lifetimeResistance
                            VStack(alignment: .leading, spacing: 3) {
                                Text("How Resistance % Works")
                                    .font(.system(size: 9.0, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("\(res.resisted) resisted out of \(res.resisted + res.relapses) total (\(res.percent)%)")
                                    .font(.system(size: 8.4, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                                Text("Your lifetime progress is never erased on a relapse.")
                                    .font(.system(size: 7.6, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.68))
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .background(Color.black.opacity(0.76), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(8.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))
            }
            .frame(height: 108)
            .opacity(store.pureTabRevealed ? 1 : 0)
            .offset(y: store.pureTabRevealed ? 0 : 14)
            .scaleEffect(store.pureTabRevealed ? 1.0 : 0.98)
            .animation(.spring(response: 0.48, dampingFraction: 0.80).delay(0.12), value: store.pureTabRevealed)

            // Compact Live Verified Quote & PubMed Research Insight Bar (auto-rotates every 5 min)
            verifiedWisdomStrip
                .opacity(store.pureTabRevealed ? 1 : 0)
                .offset(y: store.pureTabRevealed ? 0 : 14)
                .animation(.spring(response: 0.50, dampingFraction: 0.82).delay(0.16), value: store.pureTabRevealed)
        }
    }

    private var verifiedWisdomStrip: some View {
        let item = store.wisdom.currentItem
        let accent = Color(red: 1.0, green: 0.80, blue: 0.32)

        return HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 3) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 7.5, weight: .bold))
                    Text("DAILY WISDOM")
                        .font(.system(size: 7.4, weight: .bold, design: .rounded))
                }
                .foregroundStyle(accent)
                .padding(.horizontal, 5.5)
                .padding(.vertical, 1.5)
                .background(accent.opacity(0.14), in: Capsule())

                Text(store.isPrivacyMasked ? "Daily wisdom hidden in Discreet Mode." : item.text)
                    .font(.system(size: 8.6, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.88))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 3) {
                HStack(spacing: 4) {
                    Button {
                        ChartHapticTickEngine.shared.playTick(step: 1)
                        withAnimation(.easeOut(duration: 0.18)) {
                            store.wisdom.goBack()
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(.white.opacity(0.80))
                            .frame(width: 20, height: 18)
                            .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                    .help("Previous Verified Quote / Research")

                    Button {
                        ChartHapticTickEngine.shared.playTick(step: 2)
                        withAnimation(.easeOut(duration: 0.18)) {
                            store.wisdom.goForward()
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(.white.opacity(0.80))
                            .frame(width: 20, height: 18)
                            .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                    .help("Next Verified Quote / Research")
                }

                Text("\(store.wisdom.displayIndex)/\(max(1, store.wisdom.items.count)) · 5m")
                    .font(.system(size: 7.2, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.42))
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6.5)
        .frame(height: 54)
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.08), lineWidth: 0.8))
    }

    // MARK: - Interactive Top Triggers Donut / Pie Chart (Distinct Data from 7-Day Bar Chart)

    private struct TriggerPieSlice: Identifiable {
        let id: Int
        let name: String
        let count: Int
        let percent: Int
        let startFrac: Double
        let endFrac: Double
        let color: Color
    }

    private func buildTriggerPieSlices() -> [TriggerPieSlice] {
        let palette: [Color] = [
            Color(red: 1.0, green: 0.78, blue: 0.30),  // Amber
            Color(red: 1.0, green: 0.45, blue: 0.42),  // Coral
            Color(red: 0.68, green: 0.52, blue: 1.0),  // Violet
            Color(red: 0.40, green: 0.84, blue: 1.0),  // Sky
            Color(red: 0.44, green: 0.90, blue: 0.62)  // Emerald
        ]
        let raw = store.triggerBreakdown()
        guard !raw.isEmpty else { return [] }
        let top = Array(raw.prefix(5))
        let total = max(1, top.reduce(0) { $0 + $1.total })
        var cursor: Double = 0
        return top.enumerated().map { idx, item in
            let frac = Double(item.total) / Double(total)
            let start = cursor
            cursor += frac
            let pct = Int((frac * 100.0).rounded())
            return TriggerPieSlice(
                id: idx,
                name: item.trigger,
                count: item.total,
                percent: pct,
                startFrac: start,
                endFrac: cursor,
                color: palette[idx % palette.count]
            )
        }
    }

    private func triggerDonutPieCard(slices: [TriggerPieSlice]) -> some View {
        let hoveredSlice: TriggerPieSlice? = {
            guard let idx = store.hoveredPieSliceIndex, idx >= 0, idx < slices.count else { return nil }
            return slices[idx]
        }()
        let activeSlice = hoveredSlice ?? slices.first

        return VStack(spacing: 4) {
            HStack {
                Text("TOP TRIGGERS")
                    .font(.system(size: 7.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
                Spacer()
            }

            ZStack {
                if store.isPrivacyMasked {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 10)
                        .frame(width: 68, height: 68)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.4))
                } else if slices.isEmpty {
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 10)
                        .frame(width: 68, height: 68)
                    Text("No data")
                        .font(.system(size: 8.0, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.42))
                } else {
                    ZStack {
                        ForEach(slices) { slice in
                            let isHovered = (store.hoveredPieSliceIndex == slice.id)
                            Circle()
                                .trim(from: CGFloat(slice.startFrac) + 0.008, to: max(CGFloat(slice.startFrac) + 0.015, CGFloat(slice.endFrac) - 0.008))
                                .stroke(
                                    slice.color.opacity(store.hoveredPieSliceIndex == nil || isHovered ? 0.95 : 0.35),
                                    style: StrokeStyle(lineWidth: isHovered ? 12.5 : 9.5, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                                .scaleEffect(isHovered ? 1.06 : 1.0)
                                .shadow(color: isHovered ? slice.color.opacity(0.45) : .clear, radius: 4)
                        }

                        if let focus = activeSlice {
                            VStack(spacing: 0.5) {
                                Text("\(focus.percent)%")
                                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(focus.color)
                                Text(focus.name)
                                    .font(.system(size: 6.8, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.82))
                                    .lineLimit(1)
                                    .frame(maxWidth: 44)
                            }
                        }
                    }
                    .frame(width: 72, height: 72)
                    .animation(.spring(response: 0.34, dampingFraction: 0.78), value: store.hoveredPieSliceIndex)
                    .contentShape(Circle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let loc):
                            let dx = loc.x - 36
                            let dy = loc.y - 36
                            let dist = hypot(dx, dy)
                            guard dist >= 10 && dist <= 40 else { return }
                            var angle = atan2(dy, dx) + (.pi / 2.0)
                            if angle < 0 { angle += 2.0 * .pi }
                            let frac = angle / (2.0 * .pi)
                            if let match = slices.first(where: { frac >= $0.startFrac && frac <= $0.endFrac }) {
                                if store.hoveredPieSliceIndex != match.id {
                                    ChartHapticTickEngine.shared.playTick(step: match.id)
                                    withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                                        store.hoveredPieSliceIndex = match.id
                                    }
                                }
                            }
                        case .ended:
                            withAnimation(.easeOut(duration: 0.22)) {
                                store.hoveredPieSliceIndex = nil
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let focus = activeSlice, !store.isPrivacyMasked {
                HStack(spacing: 3) {
                    Circle().fill(focus.color).frame(width: 5, height: 5)
                    Text("\(focus.name) (\(focus.count)x)")
                        .font(.system(size: 7.4, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.76))
                        .lineLimit(1)
                }
            }
        }
        .padding(8.5)
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))
    }

    private func build7DayPoints() -> [PureDayPoint] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let shortDF = DateFormatter()
        shortDF.dateFormat = "EEEEE"
        let fullDF = DateFormatter()
        fullDF.dateFormat = "EEE, MMM d"

        return (0..<7).map { offset in
            let daysAgo = 6 - offset
            let start = cal.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            let end = cal.date(byAdding: .day, value: 1, to: start) ?? start
            let dayEvents = store.events(from: start, to: end)
            let res = dayEvents.filter { $0.type == .resistedUrge }.count
            let rel = dayEvents.filter { $0.type == .relapse }.count
            let urg = dayEvents.filter { $0.type == .urge }.count
            let dur = dayEvents.reduce(0) { $0 + $1.durationSeconds }
            return PureDayPoint(
                id: offset,
                shortLabel: shortDF.string(from: start),
                fullLabel: daysAgo == 0 ? "Today" : fullDF.string(from: start),
                resisted: res,
                relapses: rel,
                urges: urg,
                urgeSeconds: dur,
                isToday: daysAgo == 0
            )
        }
    }
}
