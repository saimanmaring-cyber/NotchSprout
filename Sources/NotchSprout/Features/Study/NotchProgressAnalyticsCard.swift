import SwiftUI

/// Compact, Apple-Health-style Daily & Weekly Progress Dashboard inside the Focus notch:
/// - Left: Today's Study Time, Daily Tasks Done & Today's Focus Purity % (with interactive hover explainer)
/// - Right: 7-Day Interactive Weekly Chart (hover any day to scrub exact Study Time, Tasks Done & Purity %)
///   plus interactive hover explainers on the "Trap" and "% Pure" badges showing real math behind the numbers.
struct NotchProgressAnalyticsCard: View {
    var store: StudyStore
    var coach: FocusAccountabilityCoach
    var cardHeight: CGFloat = 162
    var sparkRipplePulse: Double = 0.0
    let onOpenSettings: () -> Void

    private struct DayPoint: Identifiable {
        let id: Int
        let date: Date
        let shortLabel: String
        let fullDayLabel: String
        let studyMinutes: Int
        let tasksDone: Int
        let purityPercent: Int?
        let isToday: Bool
    }

    var body: some View {
        let week = buildWeeklyPoints()
        let todayMinutes = week.last?.studyMinutes ?? 0
        let todayTasksDone = week.last?.tasksDone ?? 0
        let todayTasksTotal = max(todayTasksDone, todayPendingCount() + todayTasksDone)

        let weekMinutes = week.reduce(0) { $0 + $1.studyMinutes }
        let weekTasks = week.reduce(0) { $0 + $1.tasksDone }
        let maxStudy = max(30, week.map(\.studyMinutes).max() ?? 30)
        let maxTasks = max(3, week.map(\.tasksDone).max() ?? 3)
        let hasTodayScore = coach.todayTotalTrackedSeconds > 0
        let hasWeeklyScore = coach.weeklyTotalTrackedSeconds > 0
        let weeklyScore = coach.weeklyPurityPercent
        let weeklyScoreColor: Color = hasWeeklyScore ? purityTint(for: weeklyScore) : .white.opacity(0.50)
        let todayScoreColor: Color = hasTodayScore ? purityTint(for: coach.todayPurityPercent) : .white.opacity(0.48)

        HStack(spacing: 10) {
            // LEFT COLUMN: Today's Study Hours, Tasks Done & Live Focus Score
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Text("TODAY")
                        .font(.system(size: 8.2, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.48))
                    Spacer()
                    HStack(spacing: 2.5) {
                        Image(systemName: "shield.checkered")
                            .font(.system(size: 7.5, weight: .bold))
                        Text(hasTodayScore ? "\(coach.todayPurityPercent)%" : "—")
                            .font(.system(size: 8.2, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(todayScoreColor)
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1.5)
                    .background(
                        coach.hoveredInfoMode == "todayFocus"
                            ? todayScoreColor.opacity(0.22)
                            : Color.clear,
                        in: Capsule()
                    )
                    .onHover { hovering in
                        coach.hoveredInfoMode = hovering ? "todayFocus" : (coach.hoveredInfoMode == "todayFocus" ? nil : coach.hoveredInfoMode)
                    }
                }

                // Daily Study Time metric + bar
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(formatDuration(minutes: todayMinutes))
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                        Text("studied")
                            .font(.system(size: 8.2, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    GeometryReader { geo in
                        let frac = min(1.0, Double(todayMinutes) / 120.0)
                        let barW = max(4, geo.size.width * frac)
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.08))
                            Capsule()
                                .fill(Color(red: 0.55, green: 0.91, blue: 0.30))
                                .frame(width: barW)
                                .shadow(color: Color(red: 0.55, green: 0.91, blue: 0.30).opacity(sparkRipplePulse * 0.85), radius: CGFloat(sparkRipplePulse * 7.0))
                            if sparkRipplePulse > 0.02 {
                                Capsule()
                                    .fill(Color.white.opacity(sparkRipplePulse * 0.65))
                                    .frame(width: max(8, barW * (1.0 + (1.0 - sparkRipplePulse) * 0.18)))
                                    .blur(radius: 1.2)
                            }
                        }
                    }
                    .frame(height: 3.5)
                }

                // Daily Tasks Done metric + bar
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(todayTasksDone)")
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.32))
                        Text(todayTasksTotal > 0 ? "/ \(todayTasksTotal) tasks" : "tasks done")
                            .font(.system(size: 8.2, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    GeometryReader { geo in
                        let denom = max(1, todayTasksTotal)
                        let frac = min(1.0, Double(todayTasksDone) / Double(denom))
                        let barW = todayTasksDone > 0 ? max(4, geo.size.width * frac) : 0
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.08))
                            Capsule()
                                .fill(Color(red: 1.0, green: 0.80, blue: 0.32))
                                .frame(width: barW)
                                .shadow(color: Color(red: 1.0, green: 0.80, blue: 0.32).opacity(sparkRipplePulse * 0.85), radius: CGFloat(sparkRipplePulse * 7.0))
                            if sparkRipplePulse > 0.02 {
                                Capsule()
                                    .fill(Color.white.opacity(sparkRipplePulse * 0.65))
                                    .frame(width: max(8, barW * (1.0 + (1.0 - sparkRipplePulse) * 0.18)))
                                    .blur(radius: 1.2)
                            }
                        }
                    }
                    .frame(height: 3.5)
                }
            }
            .padding(9)
            .frame(width: 136)
            .frame(maxHeight: .infinity)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))

            // RIGHT COLUMN: 7-Day Interactive Weekly Study, Tasks & Focus Purity Graph
            VStack(alignment: .leading, spacing: 5) {
                // Steady Weekly Header (hovering shows one sleek floating pill on the crosshair — zero duplication)
                HStack(spacing: 5) {
                    Text("WEEKLY")
                        .font(.system(size: 8.2, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.48))

                    // Distractions pill (clean count across ALL distracting sites & apps; hover reveals full breakdown)
                    let totalDistractions = coach.weeklyTotalDistractions
                    let hasDistractions = totalDistractions > 0
                    let distractionLabel = totalDistractions == 1 ? "1 Distraction" : "\(totalDistractions) Distractions"
                    HStack(spacing: 3) {
                        if hasDistractions {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 6.8, weight: .bold))
                        }
                        Text(distractionLabel)
                            .font(.system(size: 7.5, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(hasDistractions ? Color(red: 1.0, green: 0.74, blue: 0.34) : .white.opacity(0.55))
                    .padding(.horizontal, 5.5)
                    .padding(.vertical, 1.5)
                    .background(
                        (hasDistractions ? Color(red: 1.0, green: 0.68, blue: 0.24) : Color.white)
                            .opacity(coach.hoveredInfoMode == "distractions" ? 0.28 : (hasDistractions ? 0.14 : 0.08)),
                        in: Capsule()
                    )
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .onHover { hovering in
                        coach.hoveredInfoMode = hovering ? "distractions" : (coach.hoveredInfoMode == "distractions" ? nil : coach.hoveredInfoMode)
                    }

                    Spacer(minLength: 2)

                    // Legend + Weekly totals + Interactive Focus Score pill
                    HStack(spacing: 6) {
                        HStack(spacing: 2.5) {
                            Circle()
                                .fill(Color(red: 0.55, green: 0.91, blue: 0.30))
                                .frame(width: 5, height: 5)
                            Text(formatDuration(minutes: weekMinutes))
                                .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.82))
                        }

                        HStack(spacing: 2.5) {
                            Circle()
                                .fill(Color(red: 1.0, green: 0.80, blue: 0.32))
                                .frame(width: 5, height: 5)
                            Text("\(weekTasks)")
                                .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.82))
                        }

                        Text(hasWeeklyScore ? "\(weeklyScore)% Focus" : "— Focus")
                            .font(.system(size: 7.9, weight: .bold, design: .rounded))
                            .foregroundStyle(weeklyScoreColor)
                            .padding(.horizontal, 5.5)
                            .padding(.vertical, 1.5)
                            .background(
                                weeklyScoreColor.opacity(coach.hoveredInfoMode == "weeklyFocus" ? 0.28 : (hasWeeklyScore ? 0.14 : 0.08)),
                                in: Capsule()
                            )
                            .fixedSize(horizontal: true, vertical: false)
                            .onHover { hovering in
                                coach.hoveredInfoMode = hovering ? "weeklyFocus" : (coach.hoveredInfoMode == "weeklyFocus" ? nil : coach.hoveredInfoMode)
                            }
                    }
                }

                // Interactive Chart Area + In-Place Glass Explainer Card for Pure / Trap
                ZStack {
                    GeometryReader { geo in
                        let w = geo.size.width
                        let h = geo.size.height
                        let chartTop: CGFloat = 18
                        let chartBottom: CGFloat = max(chartTop + 12, h - 14)
                        let chartH = max(10, chartBottom - chartTop)

                        ZStack(alignment: .topLeading) {
                            Canvas { ctx, size in
                                let cw = size.width
                                let ch = size.height
                                guard cw > 40, ch > 20, !week.isEmpty else { return }

                                let colW = cw / CGFloat(week.count)
                                let barW: CGFloat = min(14, colW * 0.44)

                                // Subtle horizontal baseline & midpoint grid line
                                let midY = chartTop + chartH * 0.5
                                var midLine = Path()
                                midLine.move(to: CGPoint(x: 4, y: midY))
                                midLine.addLine(to: CGPoint(x: cw - 4, y: midY))
                                ctx.stroke(midLine, with: .color(.white.opacity(0.06)), style: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))

                                var baseLine = Path()
                                baseLine.move(to: CGPoint(x: 4, y: chartBottom))
                                baseLine.addLine(to: CGPoint(x: cw - 4, y: chartBottom))
                                ctx.stroke(baseLine, with: .color(.white.opacity(0.10)), lineWidth: 0.6)

                                // 1. Vertical Study Time Bars
                                var taskPoints: [CGPoint] = []
                                for (idx, pt) in week.enumerated() {
                                    let cx = colW * (CGFloat(idx) + 0.5)
                                    let isHoveredCol = (coach.hoveredDayIndex == idx && coach.hoveredInfoMode == nil)

                                    let frac = CGFloat(pt.studyMinutes) / CGFloat(maxStudy)
                                    let bh = pt.studyMinutes > 0 ? max(4.0, chartH * frac) : 2.5
                                    let barTopY = chartBottom - bh
                                    let barRect = CGRect(x: cx - barW * 0.5, y: barTopY, width: barW, height: bh)

                                    let barColor: Color = {
                                        if isHoveredCol {
                                            return Color(red: 0.62, green: 0.96, blue: 0.38)
                                        }
                                        if pt.isToday {
                                            return Color(red: 0.55, green: 0.91, blue: 0.30)
                                        }
                                        return pt.studyMinutes > 0
                                            ? Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.45)
                                            : Color.white.opacity(0.09)
                                    }()
                                    ctx.fill(Path(roundedRect: barRect, cornerRadius: 3), with: .color(barColor))

                                    // Compute overlaid Task-Done point
                                    let tFrac = CGFloat(pt.tasksDone) / CGFloat(maxTasks)
                                    let ty = chartBottom - max(2.0, chartH * tFrac * 0.92)
                                    taskPoints.append(CGPoint(x: cx, y: ty))

                                    // Day initial label underneath
                                    ctx.draw(
                                        Text(pt.shortLabel)
                                            .font(.system(size: 8.2, weight: (pt.isToday || isHoveredCol) ? .bold : .medium, design: .rounded))
                                            .foregroundStyle(isHoveredCol ? Color(red: 0.62, green: 0.96, blue: 0.38) : (pt.isToday ? .white : .white.opacity(0.45))),
                                        at: CGPoint(x: cx, y: ch - 5)
                                    )
                                }

                                // 2. Smooth Glowing Amber Line for Weekly Tasks Done
                                if taskPoints.count >= 2 && weekTasks > 0 {
                                    var linePath = Path()
                                    linePath.move(to: taskPoints[0])
                                    for i in 1..<taskPoints.count {
                                        let prev = taskPoints[i - 1]
                                        let curr = taskPoints[i]
                                        let midX = (prev.x + curr.x) * 0.5
                                        linePath.addCurve(
                                            to: curr,
                                            control1: CGPoint(x: midX, y: prev.y),
                                            control2: CGPoint(x: midX, y: curr.y)
                                        )
                                    }
                                    ctx.stroke(
                                        linePath,
                                        with: .color(Color(red: 1.0, green: 0.80, blue: 0.32).opacity(0.88)),
                                        style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
                                    )

                                    for (idx, p) in taskPoints.enumerated() where week[idx].tasksDone > 0 || coach.hoveredDayIndex == idx {
                                        let isHoveredCol = (coach.hoveredDayIndex == idx && coach.hoveredInfoMode == nil)
                                        let r: CGFloat = isHoveredCol ? 3.0 : 2.1
                                        ctx.fill(
                                            Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                                            with: .color(Color(red: 1.0, green: 0.84, blue: 0.38))
                                        )
                                    }
                                }
                            }

                            // Butter-smooth always-mounted gliding crosshair, glowing anchor dot, and floating pill
                            if !week.isEmpty, w > 40, h > 20 {
                                let isHovering = (coach.hoveredDayIndex != nil && coach.hoveredInfoMode == nil)
                                let activeIdx = max(0, min(week.count - 1, coach.hoveredDayIndex ?? coach.lastHoveredDayIndex))
                                let pt = week[activeIdx]
                                let colW = w / CGFloat(week.count)
                                let cx = colW * (CGFloat(activeIdx) + 0.5)
                                let frac = CGFloat(pt.studyMinutes) / CGFloat(maxStudy)
                                let bh = pt.studyMinutes > 0 ? max(4.0, chartH * frac) : 2.5
                                let barTopY = chartBottom - bh
                                let pillCenterX = max(56, min(max(56, w - 56), cx))

                                // Thin vertical dashed crosshair gliding smoothly
                                Path { p in
                                    p.move(to: CGPoint(x: 0, y: 15))
                                    p.addLine(to: CGPoint(x: 0, y: chartBottom))
                                }
                                .stroke(Color.white.opacity(0.42), style: StrokeStyle(lineWidth: 0.9, dash: [2.5, 2.5]))
                                .frame(width: 1, height: h, alignment: .topLeading)
                                .offset(x: cx, y: 0)
                                .opacity(isHovering ? 1 : 0)

                                // Crisp glowing anchor dot centered on the hovered bar top
                                ZStack {
                                    Circle()
                                        .fill(Color(red: 0.62, green: 0.96, blue: 0.38).opacity(0.30))
                                        .frame(width: 10, height: 10)
                                    Circle()
                                        .fill(Color(red: 0.62, green: 0.96, blue: 0.38))
                                        .frame(width: 4.6, height: 4.6)
                                }
                                .position(x: cx, y: barTopY)
                                .scaleEffect(isHovering ? 1.0 : 0.65)
                                .opacity(isHovering ? 1 : 0)

                                // Single snug floating pill centered directly over the crosshair
                                HStack(spacing: 4) {
                                    Text(pt.fullDayLabel)
                                        .foregroundStyle(.white.opacity(0.84))
                                    Text("·")
                                        .foregroundStyle(.white.opacity(0.30))
                                    Text(formatDuration(minutes: pt.studyMinutes))
                                        .foregroundStyle(Color(red: 0.62, green: 0.96, blue: 0.38))
                                    Text("·")
                                        .foregroundStyle(.white.opacity(0.30))
                                    Text("\(pt.tasksDone)t")
                                        .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.32))
                                    if let p = pt.purityPercent {
                                        Text("·")
                                            .foregroundStyle(.white.opacity(0.30))
                                        Text("\(p)%")
                                            .foregroundStyle(purityTint(for: p))
                                    }
                                }
                                .font(.system(size: 7.6, weight: .bold, design: .rounded))
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 2)
                                .fixedSize()
                                .background(Color(red: 0.08, green: 0.09, blue: 0.10).opacity(0.94), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.6))
                                .scaleEffect(isHovering ? 1.0 : 0.92)
                                .position(x: pillCenterX, y: 7.5)
                                .opacity(isHovering ? 1 : 0)
                            }
                        }
                        .animation(.spring(response: 0.34, dampingFraction: 0.80), value: coach.hoveredDayIndex)
                        .animation(.spring(response: 0.34, dampingFraction: 0.80), value: coach.lastHoveredDayIndex)
                        .contentShape(Rectangle())
                        .onContinuousHover { phase in
                            switch phase {
                            case .active(let loc):
                                guard w > 0, !week.isEmpty else { return }
                                let colW = w / CGFloat(week.count)
                                let idx = max(0, min(week.count - 1, Int(loc.x / colW)))
                                if coach.hoveredDayIndex != idx {
                                    ChartHapticTickEngine.shared.playTick(step: idx)
                                    withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                                        coach.lastHoveredDayIndex = idx
                                        coach.hoveredDayIndex = idx
                                    }
                                }
                            case .ended:
                                withAnimation(.easeOut(duration: 0.22)) {
                                    coach.hoveredDayIndex = nil
                                }
                            }
                        }
                        .onTapGesture {
                            onOpenSettings()
                        }
                    }
                    .opacity(coach.hoveredInfoMode == nil ? 1.0 : 0.14)

                    // In-Place Real-Data Explainer Overlay when hovering "% Pure" or "Trap"
                    if let mode = coach.hoveredInfoMode {
                        infoExplainerOverlay(mode: mode)
                            .transition(.opacity)
                            .allowsHitTesting(false)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(.easeOut(duration: 0.14), value: coach.hoveredInfoMode)
            }
            .padding(9)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))
        }
        .frame(height: cardHeight)
    }

    @ViewBuilder
    private func infoExplainerOverlay(mode: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            if mode == "distractions" {
                let items = coach.weeklyTrapBreakdown
                let totalCount = coach.weeklyTotalDistractions
                let totalSecs = coach.weeklyTotalDistractionSeconds
                let maxItemSecs = max(1, items.map(\.seconds).max() ?? 1)

                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(Color(red: 1.0, green: 0.74, blue: 0.34))
                    Text("Distractions · Last 7 Days")
                        .font(.system(size: 8.8, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer(minLength: 4)
                    if totalCount > 0 {
                        Text("\(totalCount)× · \(formatShortSecs(totalSecs)) lost")
                            .font(.system(size: 7.6, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 1.0, green: 0.76, blue: 0.36))
                    }
                }

                if items.isEmpty {
                    Text("No distractions logged this week — solid focus!")
                        .font(.system(size: 8.4, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.72))
                    Text("Watches all non-study sites and apps during a focus session and logs when you stay off-task for 15s+.")
                        .font(.system(size: 7.6, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.68))
                        .lineLimit(2)
                } else {
                    VStack(spacing: 3.5) {
                        ForEach(Array(items.prefix(3)), id: \.name) { item in
                            HStack(spacing: 6) {
                                Text(item.name)
                                    .font(.system(size: 8.0, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.92))
                                    .lineLimit(1)
                                    .frame(width: 82, alignment: .leading)

                                GeometryReader { barGeo in
                                    let frac = min(1.0, CGFloat(item.seconds) / CGFloat(maxItemSecs))
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.white.opacity(0.09))
                                        Capsule()
                                            .fill(Color(red: 1.0, green: 0.72, blue: 0.32))
                                            .frame(width: max(5, barGeo.size.width * frac))
                                    }
                                }
                                .frame(height: 4)

                                Text("\(item.count)× · \(formatShortSecs(item.seconds))")
                                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.38))
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                        }
                    }

                    Text(items.count > 3 ? "+\(items.count - 3) more sources · Tracks all distracting apps & sites" : "Tracks all non-study apps & sites whenever you drift 15s+")
                        .font(.system(size: 7.3, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.56))
                        .lineLimit(1)
                }
            } else {
                let isToday = (mode == "todayFocus")
                let breakdown = isToday ? coach.todayTrackedBreakdown : coach.weeklyTrackedBreakdown
                let totalSecs = breakdown.cleanSeconds + breakdown.driftSeconds
                let pct = isToday ? coach.todayPurityPercent : coach.weeklyPurityPercent
                let tint = totalSecs > 0 ? purityTint(for: pct) : Color(red: 0.44, green: 0.90, blue: 0.72)

                HStack(spacing: 5) {
                    Image(systemName: "shield.checkered")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(tint)
                    Text(isToday ? "Today's Focus Score" : "7-Day Focus Score")
                        .font(.system(size: 8.8, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer(minLength: 4)
                    Text(totalSecs > 0 ? "\(pct)%" : "No sessions yet")
                        .font(.system(size: 8.4, weight: .bold, design: .rounded))
                        .foregroundStyle(totalSecs > 0 ? tint : .white.opacity(0.55))
                }

                if totalSecs > 0 {
                    let cleanFrac = CGFloat(breakdown.cleanSeconds) / CGFloat(max(1, totalSecs))
                    GeometryReader { barGeo in
                        HStack(spacing: 1.5) {
                            if breakdown.cleanSeconds > 0 {
                                Capsule()
                                    .fill(Color(red: 0.44, green: 0.90, blue: 0.62))
                                    .frame(width: max(4, (barGeo.size.width - 1.5) * cleanFrac))
                            }
                            if breakdown.driftSeconds > 0 {
                                Capsule()
                                    .fill(Color(red: 1.0, green: 0.68, blue: 0.26))
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .frame(height: 5)

                    HStack(spacing: 10) {
                        HStack(spacing: 3.5) {
                            Circle().fill(Color(red: 0.44, green: 0.90, blue: 0.62)).frame(width: 5, height: 5)
                            Text("\(formatShortSecs(breakdown.cleanSeconds)) focused")
                                .font(.system(size: 7.9, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.90))
                        }
                        HStack(spacing: 3.5) {
                            Circle().fill(Color(red: 1.0, green: 0.68, blue: 0.26)).frame(width: 5, height: 5)
                            Text("\(formatShortSecs(breakdown.driftSeconds)) distracted")
                                .font(.system(size: 7.9, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.78))
                        }
                        Spacer()
                    }
                } else {
                    Text("Starts tracking automatically once you begin a focus session.")
                        .font(.system(size: 8.1, weight: .semibold, design: .rounded))
                        .foregroundStyle(tint)
                        .lineLimit(1)
                }

                Text("Share of your study time spent on study apps & sites. Tap 'Always Study' or 'Allow Channel' on lectures.")
                    .font(.system(size: 7.4, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.64))
                    .lineLimit(2)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(red: 0.06, green: 0.07, blue: 0.08).opacity(0.92), in: RoundedRectangle(cornerRadius: 8.5))
        .overlay(
            RoundedRectangle(cornerRadius: 8.5)
                .stroke(Color.white.opacity(0.16), lineWidth: 0.7)
        )
    }

    private func purityTint(for percent: Int) -> Color {
        if percent >= 85 {
            return Color(red: 0.44, green: 0.90, blue: 0.72)
        } else if percent >= 65 {
            return Color(red: 1.0, green: 0.78, blue: 0.30)
        } else {
            return Color(red: 1.0, green: 0.45, blue: 0.36)
        }
    }

    private func buildWeeklyPoints() -> [DayPoint] {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let shortDF = DateFormatter()
        shortDF.dateFormat = "EEEEE" // Single-letter weekday: M, T, W, T, F, S, S
        let fullDF = DateFormatter()
        fullDF.dateFormat = "EEE, MMM d" // e.g., Wed, Dec 9

        return (0..<7).map { offset in
            let daysAgo = 6 - offset
            let dayDate = cal.date(byAdding: .day, value: -daysAgo, to: todayStart) ?? todayStart
            let nextDay = cal.date(byAdding: .day, value: 1, to: dayDate) ?? dayDate

            let daySeconds = store.sessions
                .filter { $0.status == .completed && $0.endedAt >= dayDate && $0.endedAt < nextDay }
                .reduce(0) { $0 + $1.actualSeconds }
            let dayMins = daySeconds / 60

            let dayTasks = store.completedTasks
                .filter {
                    let d = $0.completedAt ?? $0.effectiveDueDate
                    return d >= dayDate && d < nextDay
                }
                .count

            let label = daysAgo == 0 ? "Today" : fullDF.string(from: dayDate)

            return DayPoint(
                id: offset,
                date: dayDate,
                shortLabel: shortDF.string(from: dayDate),
                fullDayLabel: label,
                studyMinutes: dayMins,
                tasksDone: dayTasks,
                purityPercent: coach.purityForDay(dayDate),
                isToday: daysAgo == 0
            )
        }
    }

    private func todayPendingCount() -> Int {
        store.pendingTasks.filter { $0.isDueToday || $0.isOverdue }.count
    }

    private func formatDuration(minutes: Int) -> String {
        if minutes < 60 {
            return "\(minutes)m"
        }
        let hrs = minutes / 60
        let mins = minutes % 60
        return mins == 0 ? "\(hrs)h" : "\(hrs)h \(mins)m"
    }

    private func formatShortSecs(_ secs: Int) -> String {
        if secs < 60 { return "\(secs)s" }
        let mins = secs / 60
        if mins < 60 { return "\(mins)m" }
        let hrs = mins / 60
        let rem = mins % 60
        return rem == 0 ? "\(hrs)h" : "\(hrs)h \(rem)m"
    }
}
