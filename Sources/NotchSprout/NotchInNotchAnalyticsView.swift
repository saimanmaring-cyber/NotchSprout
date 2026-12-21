import SwiftUI

// MARK: - 1. In-Notch Study Tracker Analytics (Zero Separate Popup Window!)

struct NotchStudyAnalyticsView: View {
    var viewModel: TimerViewModel

    private var store: StudyStore { viewModel.studyStore }
    private var coach: FocusAccountabilityCoach { viewModel.coach }
    private var activeRange: StudyAnalyticsRange {
        StudyAnalyticsRange(rawValue: viewModel.studyAnalyticsRange) ?? .allTime
    }
    private var activeTag: String { viewModel.selectedAnalyticsTag }

    private let tabs: [(Int, String, String)] = [
        (0, "Overview", "chart.bar.fill"),
        (1, "Tags", "tag.fill"),
        (2, "Months & Time", "calendar"),
        (3, "Sessions", "clock.arrow.circlepath"),
        (4, "Focus Score", "shield.checkered")
    ]

    var body: some View {
        let allTags = StudyTagReportEngine.allTagNames(store: store)

        VStack(spacing: 6) {
            // Top bar: Back + Organized Segmented Tabs
            HStack(spacing: 5) {
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        viewModel.isShowingStudyAnalyticsInNotch = false
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 8.5, weight: .bold))
                        Text("Back")
                            .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.86))
                    .padding(.horizontal, 7.5)
                    .padding(.vertical, 3.5)
                    .background(Color.white.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(tabs, id: \.0) { idx, title, icon in
                            let active = viewModel.studyAnalyticsTab == idx
                            Button {
                                withAnimation(.easeOut(duration: 0.16)) {
                                    viewModel.studyAnalyticsTab = idx
                                }
                            } label: {
                                HStack(spacing: 3.5) {
                                    Image(systemName: icon)
                                        .font(.system(size: 8.0, weight: .semibold))
                                    Text(title)
                                        .font(.system(size: 8.4, weight: .semibold, design: .rounded))
                                }
                                .foregroundStyle(active ? .black : .white.opacity(0.76))
                                .padding(.horizontal, 7.5)
                                .padding(.vertical, 3.5)
                                .background(
                                    active ? Color(red: 0.55, green: 0.91, blue: 0.30) : Color.white.opacity(0.08),
                                    in: Capsule()
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
            }

            // Global Tag-Wise Filter Strip + Time Range Pills
            if viewModel.studyAnalyticsTab != 4 {
                HStack(spacing: 5) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 3.5) {
                            tagFilterPill(title: "All Tags", tagValue: "")
                            ForEach(allTags, id: \.self) { tagName in
                                tagFilterPill(title: tagName, tagValue: tagName)
                            }
                        }
                    }
                    .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }

                    HStack(spacing: 2) {
                        ForEach(StudyAnalyticsRange.allCases) { r in
                            let isSelected = activeRange == r
                            Button {
                                viewModel.studyAnalyticsRange = r.rawValue
                            } label: {
                                Text(r.shortLabel)
                                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? .black : .white.opacity(0.65))
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 2.5)
                                    .background(
                                        isSelected ? Color(red: 0.44, green: 0.86, blue: 0.96) : Color.white.opacity(0.07),
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // Organized Scrollable Body
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    switch viewModel.studyAnalyticsTab {
                    case 0: studyOverviewSection
                    case 1: tagsBreakdownSection
                    case 2: monthsAndTimeOfDaySection
                    case 3: recentSessionsSection
                    default: purityAndTrapsSection
                    }
                }
                .padding(.bottom, 6)
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .frame(height: 318, alignment: .top)
    }

    private func tagFilterPill(title: String, tagValue: String) -> some View {
        let selected = activeTag == tagValue
        return Button {
            withAnimation(.easeOut(duration: 0.14)) {
                viewModel.selectedAnalyticsTag = tagValue
            }
        } label: {
            Text(title)
                .font(.system(size: 7.6, weight: .semibold, design: .rounded))
                .foregroundStyle(selected ? .black : .white.opacity(0.75))
                .padding(.horizontal, 6.5)
                .padding(.vertical, 2.5)
                .background(
                    selected ? Color(red: 1.0, green: 0.80, blue: 0.32) : Color.white.opacity(0.08),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: Tab 0 — Tag-Aware Study Overview & Report Export

    private var studyOverviewSection: some View {
        let filtered = StudyTagReportEngine.completedSessions(store: store, tag: activeTag, range: activeRange)
        let totalMins = filtered.reduce(0) { $0 + $1.actualMinutes }
        let activeDays = StudyTagReportEngine.distinctActiveDays(in: filtered)
        let avgPerDay = activeDays > 0 ? Int((Double(totalMins) / Double(activeDays)).rounded()) : 0
        let tasks = StudyTagReportEngine.filteredTasks(store: store, tag: activeTag)
        let doneTasks = tasks.filter(\.isCompleted).count
        let todayFilteredMins = StudyTagReportEngine.completedSessions(store: store, tag: activeTag, range: .today).reduce(0) { $0 + $1.actualMinutes }
        let slots = StudyTagReportEngine.timeOfDayBreakdown(sessions: filtered)
        let peakSlot = slots.max(by: { $0.minutes < $1.minutes })
        let scopeTitle = activeTag.isEmpty ? "ALL TAGS" : activeTag.uppercased()

        return VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                statTile(
                    title: "\(activeRange.shortLabel.uppercased()) HOURS",
                    value: formatMinutes(totalMins),
                    sub: "\(filtered.count) sessions",
                    tint: Color(red: 0.55, green: 0.91, blue: 0.30)
                )
                statTile(
                    title: "ACTIVE DAYS",
                    value: "\(activeDays)d",
                    sub: activeDays > 0 ? "Avg \(formatMinutes(avgPerDay))/day" : "No sessions yet",
                    tint: Color(red: 1.0, green: 0.80, blue: 0.32)
                )
                statTile(
                    title: "TASKS (\(scopeTitle))",
                    value: "\(doneTasks)/\(tasks.count)",
                    sub: (peakSlot?.minutes ?? 0) > 0 ? "Peak: \(peakSlot!.slot.rawValue)" : "Peak: —",
                    tint: Color(red: 0.44, green: 0.86, blue: 0.96)
                )
            }

            // Focus Score & PURE Streak Summary Row
            HStack(spacing: 6) {
                let hasWeek = coach.weeklyTotalTrackedSeconds > 0
                let hasToday = coach.todayTotalTrackedSeconds > 0
                let pColor = hasWeek ? purityColor(for: coach.weeklyPurityPercent) : .white.opacity(0.55)
                VStack(alignment: .leading, spacing: 2) {
                    Text("WEEKLY FOCUS SCORE")
                        .font(.system(size: 7.4, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.45))
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(hasWeek ? "\(coach.weeklyPurityPercent)%" : "—")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(pColor)
                        Text(hasToday ? "Today: \(coach.todayPurityPercent)%" : "Today: —")
                            .font(.system(size: 8.5, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.62))
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 2) {
                    Text("PURE STREAK")
                        .font(.system(size: 7.4, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.45))
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(viewModel.portal.pure.isPrivacyMasked ? "••:••:••" : PureRecoveryStore.formatLiveClock(viewModel.portal.pure.secondsSinceLastRelapse))
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
            }

            // Daily Study Goal Progress
            let goalMin = max(15, viewModel.dailyGoalMinutes)
            let ratio = min(1.0, Double(todayFilteredMins) / Double(goalMin))
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(activeTag.isEmpty ? "DAILY STUDY GOAL" : "TODAY IN \(activeTag.uppercased())")
                        .font(.system(size: 7.6, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.48))
                    Spacer()
                    Text("\(formatMinutes(todayFilteredMins)) / \(formatMinutes(goalMin)) (\(Int(ratio * 100))%)")
                        .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.09))
                        Capsule()
                            .fill(Color(red: 0.55, green: 0.91, blue: 0.30))
                            .frame(width: max(4, geo.size.width * ratio))
                    }
                }
                .frame(height: 5)
            }
            .padding(8)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            // Tag-Wise Study Report Export Bar
            reportExportCard
        }
    }

    // MARK: Tab 1 — Deep Tag-Wise Analytics (Hours, Days, Time of Day & Tasks by Tag)

    private var tagsBreakdownSection: some View {
        let metrics = StudyTagReportEngine.tagMetrics(store: store, range: activeRange)
        let displayedMetrics = activeTag.isEmpty ? metrics : metrics.filter { $0.tag == activeTag }
        let maxMin = max(1, metrics.map(\.rangeMinutes).max() ?? 1)
        let taskSummaries = StudyTagReportEngine.taskSummaries(store: store, tag: activeTag)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("TAG-WISE HOURS, DAYS & PEAK TIME (\(activeRange.fullLabel.uppercased()))")
                    .font(.system(size: 7.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
                Spacer()
                if !activeTag.isEmpty {
                    Button("Show All Tags") {
                        viewModel.selectedAnalyticsTag = ""
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 7.6, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 0.44, green: 0.86, blue: 0.96))
                }
            }

            if displayedMetrics.isEmpty {
                Text("Create tags in the Tasks tab or log a study session to track hours by subject.")
                    .font(.system(size: 9.0, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
            } else {
                ForEach(displayedMetrics) { m in
                    Button {
                        withAnimation(.easeOut(duration: 0.14)) {
                            viewModel.selectedAnalyticsTag = (activeTag == m.tag) ? "" : m.tag
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(m.tag)
                                    .font(.system(size: 9.4, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.95))
                                if let peak = m.peakSlot {
                                    HStack(spacing: 2.5) {
                                        Image(systemName: peak.sfSymbol)
                                            .font(.system(size: 7.0))
                                        Text(peak.rawValue)
                                            .font(.system(size: 7.2, weight: .semibold, design: .rounded))
                                    }
                                    .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.34))
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 1.5)
                                    .background(Color(red: 1.0, green: 0.78, blue: 0.30).opacity(0.14), in: Capsule())
                                }
                                Spacer()
                                Text(formatMinutes(m.rangeMinutes))
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.08))
                                    Capsule()
                                        .fill(Color(red: 0.55, green: 0.91, blue: 0.30))
                                        .frame(width: m.rangeMinutes > 0 ? max(5, geo.size.width * CGFloat(m.rangeMinutes) / CGFloat(maxMin)) : 2)
                                }
                            }
                            .frame(height: 4)

                            HStack(spacing: 8) {
                                Text("Today \(formatMinutes(m.todayMinutes))")
                                Text("·")
                                Text("Month \(formatMinutes(m.monthMinutes))")
                                Text("·")
                                Text("\(m.activeDays)d active")
                                Spacer()
                                Text("\(m.tasksDone)/\(m.tasksTotal) tasks")
                            }
                            .font(.system(size: 7.5, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.58))
                        }
                        .padding(8)
                        .background(
                            activeTag == m.tag
                                ? Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.10)
                                : Color.white.opacity(0.045),
                            in: RoundedRectangle(cornerRadius: 9)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9)
                                .stroke(activeTag == m.tag ? Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.42) : .clear, lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Tasks Breakdown under the Selected Tag (or All Tags)
            VStack(alignment: .leading, spacing: 5) {
                Text(activeTag.isEmpty ? "TASKS ACROSS ALL TAGS" : "TASKS IN \(activeTag.uppercased())")
                    .font(.system(size: 7.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))

                if taskSummaries.isEmpty {
                    Text("No tasks under this tag yet.")
                        .font(.system(size: 8.6, design: .rounded))
                        .foregroundStyle(.white.opacity(0.52))
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
                } else {
                    ForEach(taskSummaries.prefix(12)) { t in
                        HStack(spacing: 6) {
                            Image(systemName: t.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 8.5, weight: .semibold))
                                .foregroundStyle(t.isCompleted ? Color(red: 0.55, green: 0.91, blue: 0.30) : .white.opacity(0.38))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(t.title)
                                    .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(t.isCompleted ? 0.65 : 0.92))
                                    .lineLimit(1)
                                Text("\(t.tag) · \(t.completedSessions)/\(t.targetSessions) sessions")
                                    .font(.system(size: 7.3, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.48))
                            }
                            Spacer()
                            Text(formatMinutes(t.focusedMinutes))
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(red: 0.44, green: 0.86, blue: 0.96))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }

    // MARK: Tab 2 — All Months, Daily Month Chart & Time-of-Day Breakdown

    private var monthsAndTimeOfDaySection: some View {
        let filtered = StudyTagReportEngine.completedSessions(store: store, tag: activeTag, range: activeRange)
        let slotRows = StudyTagReportEngine.timeOfDayBreakdown(sessions: filtered)
        let dailyBuckets = StudyTagReportEngine.currentMonthDailyActivity(store: store, tag: activeTag)
        let maxDayMins = max(1, dailyBuckets.map(\.minutes).max() ?? 1)
        let monthTotalMins = dailyBuckets.reduce(0) { $0 + $1.minutes }
        let monthActiveDays = dailyBuckets.filter { $0.minutes > 0 }.count
        let months = StudyTagReportEngine.monthlyHistory(store: store, tag: activeTag)
        let maxMonthMins = max(1, months.map(\.minutes).max() ?? 1)
        let scopeName = activeTag.isEmpty ? "ALL TAGS" : activeTag.uppercased()

        return VStack(alignment: .leading, spacing: 8) {
            // 1. Time of Day Breakdown
            VStack(alignment: .leading, spacing: 5) {
                Text("TIME OF DAY · \(scopeName) (\(activeRange.shortLabel.uppercased()))")
                    .font(.system(size: 7.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))

                ForEach(slotRows, id: \.slot.id) { row in
                    HStack(spacing: 6) {
                        Image(systemName: row.slot.sfSymbol)
                            .font(.system(size: 8.5))
                            .foregroundStyle(Color(red: 1.0, green: 0.80, blue: 0.34))
                            .frame(width: 12)
                        Text(row.slot.rawValue)
                            .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.88))
                            .frame(width: 58, alignment: .leading)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.08))
                                Capsule()
                                    .fill(Color(red: 1.0, green: 0.78, blue: 0.30))
                                    .frame(width: row.minutes > 0 ? max(4, geo.size.width * CGFloat(row.percent) / 100.0) : 0)
                            }
                        }
                        .frame(height: 4.5)
                        Text("\(formatMinutes(row.minutes)) (\(row.percent)%)")
                            .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.75))
                            .frame(width: 68, alignment: .trailing)
                    }
                }
            }
            .padding(8.5)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            // 2. Current Month Day-by-Day Bar Chart (Day 1..31)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("THIS MONTH DAILY · \(scopeName)")
                        .font(.system(size: 7.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.48))
                    Spacer()
                    Text("\(formatMinutes(monthTotalMins)) · \(monthActiveDays) active days")
                        .font(.system(size: 7.8, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                }

                HStack(alignment: .bottom, spacing: 2) {
                    ForEach(dailyBuckets) { b in
                        let barH = b.minutes > 0 ? max(4.0, 34.0 * CGFloat(b.minutes) / CGFloat(maxDayMins)) : 2.0
                        VStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(b.minutes > 0 ? Color(red: 0.55, green: 0.91, blue: 0.30) : Color.white.opacity(0.09))
                                .frame(height: barH)
                            if b.dayNumber == 1 || b.dayNumber % 5 == 0 {
                                Text("\(b.dayNumber)")
                                    .font(.system(size: 6.2, weight: .medium, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.42))
                            } else {
                                Text(" ")
                                    .font(.system(size: 6.2))
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 46, alignment: .bottom)
            }
            .padding(8.5)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            // 3. All-Months History
            VStack(alignment: .leading, spacing: 5) {
                Text("ALL MONTHS HISTORY · \(scopeName)")
                    .font(.system(size: 7.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))

                if months.isEmpty {
                    Text("No monthly study data recorded yet for this tag.")
                        .font(.system(size: 8.6, design: .rounded))
                        .foregroundStyle(.white.opacity(0.52))
                } else {
                    ForEach(months) { m in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(m.label)
                                    .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.9))
                                Spacer()
                                Text("\(formatMinutes(m.minutes)) · \(m.activeDays)d · \(m.sessions) sess")
                                    .font(.system(size: 7.8, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.68))
                            }
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.08))
                                    Capsule()
                                        .fill(Color(red: 0.44, green: 0.86, blue: 0.96))
                                        .frame(width: max(4, geo.size.width * CGFloat(m.minutes) / CGFloat(maxMonthMins)))
                                }
                            }
                            .frame(height: 3.5)
                        }
                    }
                }
            }
            .padding(8.5)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            reportExportCard
        }
    }

    // MARK: Tab 3 — Tag-Filtered Study Sessions

    private var recentSessionsSection: some View {
        let filtered = Array(StudyTagReportEngine.allSessions(store: store, tag: activeTag, range: activeRange).prefix(50))
        let scopeName = activeTag.isEmpty ? "ALL TAGS" : activeTag.uppercased()

        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("STUDY SESSIONS · \(scopeName) (\(filtered.count))")
                    .font(.system(size: 7.6, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
                Spacer()
                Text(activeRange.fullLabel)
                    .font(.system(size: 7.4, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.46))
            }

            if filtered.isEmpty {
                Text("No focus sessions logged for this tag and time range yet.")
                    .font(.system(size: 9.0, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
            } else {
                ForEach(filtered) { session in
                    let slot = StudyTimeOfDaySlot.from(date: session.startedAt)
                    HStack(spacing: 7) {
                        Circle()
                            .fill(session.status == .completed ? Color(red: 0.55, green: 0.91, blue: 0.30) : Color.orange)
                            .frame(width: 6, height: 6)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(session.taskTitle ?? (session.tag.isEmpty ? "Focus Session" : session.tag))
                                .font(.system(size: 9.0, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.9))
                                .lineLimit(1)
                            Text("\(session.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(slot.rawValue)")
                                .font(.system(size: 7.5, design: .rounded))
                                .foregroundStyle(.white.opacity(0.48))
                        }
                        Spacer()
                        if !session.tag.isEmpty {
                            Text(session.tag)
                                .font(.system(size: 7.4, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.5)
                                .background(Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.14), in: Capsule())
                        }
                        Text(formatMinutes(session.actualMinutes))
                            .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.86))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5.5)
                    .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }

    // MARK: Tab 4 — Focus Score & Top Distractions

    private var purityAndTrapsSection: some View {
        let todayBD = coach.todayTrackedBreakdown
        let weekBD = coach.weeklyTrackedBreakdown
        let hasToday = coach.todayTotalTrackedSeconds > 0
        let hasWeek = coach.weeklyTotalTrackedSeconds > 0
        let traps = coach.weeklyTrapBreakdown

        return VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("FOCUS SCORE SUMMARY")
                    .font(.system(size: 7.6, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
                Text("Share of your active study time spent on study apps and sites.")
                    .font(.system(size: 8.6, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.84))
                HStack(spacing: 12) {
                    Text("Today: \(PureRecoveryStore.formatCompactDuration(todayBD.cleanSeconds)) focused · \(PureRecoveryStore.formatCompactDuration(todayBD.driftSeconds)) distracted")
                        .font(.system(size: 8.2, design: .rounded))
                        .foregroundStyle(.white.opacity(0.68))
                    Spacer()
                    Text(hasToday ? "\(coach.todayPurityPercent)%" : "—")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(hasToday ? purityColor(for: coach.todayPurityPercent) : .white.opacity(0.50))
                }
                HStack(spacing: 12) {
                    Text("7-Day: \(PureRecoveryStore.formatCompactDuration(weekBD.cleanSeconds)) focused · \(PureRecoveryStore.formatCompactDuration(weekBD.driftSeconds)) distracted")
                        .font(.system(size: 8.2, design: .rounded))
                        .foregroundStyle(.white.opacity(0.68))
                    Spacer()
                    Text(hasWeek ? "\(coach.weeklyPurityPercent)%" : "—")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(hasWeek ? purityColor(for: coach.weeklyPurityPercent) : .white.opacity(0.50))
                }
            }
            .padding(9)
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 5) {
                Text("TOP DISTRACTIONS (LAST 7 DAYS)")
                    .font(.system(size: 7.6, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))

                if traps.isEmpty {
                    Text("No distractions logged in the last 7 days — solid focus!")
                        .font(.system(size: 9.0, design: .rounded))
                        .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                } else {
                    ForEach(traps.prefix(6), id: \.name) { item in
                        HStack {
                            Text(item.name)
                                .font(.system(size: 9.2, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.9))
                            Spacer()
                            Text("\(item.count)× · \(PureRecoveryStore.formatCompactDuration(item.seconds))")
                                .font(.system(size: 8.6, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.32))
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .padding(9)
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
        }
    }

    // MARK: Shared Report Export Bar & Helpers

    private var reportExportCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("TAG-WISE STUDY REPORT")
                        .font(.system(size: 7.4, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.50))
                    Text(activeTag.isEmpty ? "All Tags · \(activeRange.fullLabel)" : "\(activeTag) · \(activeRange.fullLabel)")
                        .font(.system(size: 8.2, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.78))
                }
                Spacer()
                Button {
                    StudyTagReportEngine.exportTagWisePDF(
                        store: store,
                        selectedTag: activeTag,
                        range: activeRange,
                        onPin: { viewModel.portal.pure.isExportingPanelOpen = $0 },
                        onStatus: { viewModel.studyReportStatusMessage = $0 }
                    )
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "doc.richtext.fill")
                            .font(.system(size: 8.0))
                        Text("PDF Report")
                            .font(.system(size: 8.2, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 4.5)
                    .background(Color(red: 0.55, green: 0.91, blue: 0.30), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    StudyTagReportEngine.exportTagWiseCSV(
                        store: store,
                        selectedTag: activeTag,
                        range: activeRange,
                        onPin: { viewModel.portal.pure.isExportingPanelOpen = $0 },
                        onStatus: { viewModel.studyReportStatusMessage = $0 }
                    )
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "tablecells.fill")
                            .font(.system(size: 8.0))
                        Text("CSV")
                            .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4.5)
                    .background(Color.white.opacity(0.11), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if !viewModel.studyReportStatusMessage.isEmpty {
                Text(viewModel.studyReportStatusMessage)
                    .font(.system(size: 7.6, weight: .medium, design: .rounded))
                    .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
            }
        }
        .padding(8)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
    }

    private func statTile(title: String, value: String, sub: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 7.0, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.44))
                .lineLimit(1)
            Text(value)
                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
            Text(sub)
                .font(.system(size: 7.5, design: .rounded))
                .foregroundStyle(.white.opacity(0.54))
                .lineLimit(1)
        }
        .padding(7.5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
    }

    private func purityColor(for percent: Int) -> Color {
        if percent >= 85 { return Color(red: 0.44, green: 0.90, blue: 0.62) }
        if percent >= 65 { return Color(red: 1.0, green: 0.78, blue: 0.30) }
        return Color(red: 1.0, green: 0.45, blue: 0.40)
    }

    private func formatMinutes(_ mins: Int) -> String {
        StudyTagReportEngine.formatDuration(mins)
    }
}

// MARK: - 2. In-Notch PURE Full Analytics (Zero Separate Popup Window!)

struct NotchPureInNotchAnalyticsView: View {
    var store: PureRecoveryStore
    var portal: NotchPortalStore
    var onOpenLogWizard: (() -> Void)? = nil

    private let tabs: [(Int, String, String)] = [
        (0, "Overview", "chart.bar.fill"),
        (1, "Patterns", "waveform.path.ecg"),
        (2, "Compare", "arrow.left.arrow.right"),
        (3, "Log", "calendar"),
        (4, "Spiritual", "book.fill"),
        (5, "Data", "lock.shield.fill")
    ]

    var body: some View {
        VStack(spacing: 6) {
            // Compact organized tab strip inside the notch
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(tabs, id: \.0) { idx, title, icon in
                        let active = store.analyticsTab == idx
                        Button {
                            withAnimation(.easeOut(duration: 0.16)) {
                                store.analyticsTab = idx
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: icon)
                                    .font(.system(size: 8.0, weight: .semibold))
                                Text(title)
                                    .font(.system(size: 8.4, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(active ? .black : .white.opacity(0.75))
                            .padding(.horizontal, 7.5)
                            .padding(.vertical, 3.2)
                            .background(
                                active ? Color(red: 0.44, green: 0.90, blue: 0.62) : Color.white.opacity(0.08),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .onHover { portal.isHoveringHorizontalScrollRow = $0 }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 7) {
                    if store.isPrivacyMasked && store.analyticsTab != 5 {
                        VStack(spacing: 5) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(.white.opacity(0.5))
                            Text("Discreet Privacy Mode On · Tap Eye to Reveal Analytics")
                                .font(.system(size: 9.2, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.62))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 38)
                        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
                    } else {
                        switch store.analyticsTab {
                        case 0: pureOverviewTab
                        case 1: purePatternsTab
                        case 2: pureCompareTab
                        case 3: pureCalendarAndLogTab
                        case 4: pureSpiritualTab
                        default: pureDataAndPrivacyTab
                        }
                    }
                }
                .padding(.bottom, 6)
            }
        }
    }

    // MARK: PURE Tab 0 — Overview, All 5 Live Counters, Buckets & Milestones

    private var pureOverviewTab: some View {
        let lifetime = store.summarize(events: store.events, label: "Lifetime")
        let buckets = store.urgeDurationBuckets(in: store.events)
        let streakDays = store.secondsSinceLastRelapse / 86400

        return VStack(alignment: .leading, spacing: 7) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 5) {
                miniCard("SINCE RELAPSE", PureRecoveryStore.formatLiveClock(store.secondsSinceLastRelapse), Color(red: 0.44, green: 0.90, blue: 0.62))
                miniCard("RECOVERY START", PureRecoveryStore.formatCompactDuration(store.secondsSinceRecoveryStart), .white)
                miniCard("LONGEST STREAK", PureRecoveryStore.formatCompactDuration(store.longestStreakSeconds), Color(red: 1.0, green: 0.80, blue: 0.32))
                miniCard("RESISTANCE %", "\(lifetime.resistancePercent)%", Color(red: 0.44, green: 0.90, blue: 0.62), sub: "\(lifetime.resistedCount)✓ / \(lifetime.relapseCount)×")
                miniCard("AVG URGE", PureRecoveryStore.formatCompactDuration(lifetime.avgUrgeSeconds), Color(red: 0.56, green: 0.84, blue: 1.0), sub: "Total: \(PureRecoveryStore.formatCompactDuration(lifetime.totalUrgeSeconds))")
                miniCard("SINCE LAST URGE", store.secondsSinceLastUrge.map { PureRecoveryStore.formatCompactDuration($0) } ?? "None", .white.opacity(0.85))
            }

            // Duration Distribution Buckets
            VStack(alignment: .leading, spacing: 4) {
                Text("URGE DURATION BUCKETS")
                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                HStack(spacing: 4) {
                    ForEach(buckets, id: \.label) { b in
                        VStack(spacing: 1) {
                            Text("\(b.count)")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                            Text(b.label)
                                .font(.system(size: 7.2, design: .rounded))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4.5)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 6))
                    }
                }
            }
            .padding(7.5)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            // Milestones (1d .. 365d)
            VStack(alignment: .leading, spacing: 4) {
                Text("STREAK MILESTONES")
                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(PureRecoveryStore.milestonesDays, id: \.self) { d in
                            let reached = streakDays >= d
                            Text("\(d)d")
                                .font(.system(size: 8.2, weight: .bold, design: .rounded))
                                .foregroundStyle(reached ? .black : .white.opacity(0.55))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    reached ? Color(red: 0.44, green: 0.90, blue: 0.62) : Color.white.opacity(0.07),
                                    in: Capsule()
                                )
                        }
                    }
                }
                .onHover { portal.isHoveringHorizontalScrollRow = $0 }
            }
            .padding(7.5)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
        }
    }

    // MARK: PURE Tab 1 — Triggers, Emotions, Environments & Coping

    private var purePatternsTab: some View {
        let triggers = store.triggerBreakdown()
        let hotspots = store.triggerEnvironmentCombinations()
        let timeSlots = store.timeOfDayBreakdown()

        return VStack(alignment: .leading, spacing: 7) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TOP TRIGGERS (RESISTED vs RELAPSE)")
                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                if triggers.isEmpty {
                    Text("Log urges or relapses to discover your trigger patterns.")
                        .font(.system(size: 8.5, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                } else {
                    ForEach(triggers.prefix(5), id: \.trigger) { t in
                        HStack {
                            Text(t.trigger)
                                .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.9))
                                .lineLimit(1)
                            Spacer()
                            Text("\(t.total)x")
                                .font(.system(size: 8.2, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.6))
                            Text("\(t.resisted)✓")
                                .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                            Text("\(t.relapses)×")
                                .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(red: 1.0, green: 0.42, blue: 0.40))
                        }
                    }
                }
            }
            .padding(8)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 4) {
                Text("TRIGGER + PLACE HOTSPOTS")
                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                if hotspots.isEmpty {
                    Text("Log urges or relapses with a place to reveal your riskiest combinations.")
                        .font(.system(size: 8.5, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                } else {
                    ForEach(hotspots.prefix(5), id: \.combo) { row in
                        HStack {
                            Text(row.combo)
                                .font(.system(size: 8.6, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.88))
                                .lineLimit(1)
                            Spacer()
                            Text("\(row.count) events · \(row.relapses) relapses")
                                .font(.system(size: 8.0, design: .rounded))
                                .foregroundStyle(row.relapses > 0 ? Color(red: 1.0, green: 0.56, blue: 0.44) : Color(red: 1.0, green: 0.78, blue: 0.30))
                        }
                    }
                }
            }
            .padding(8)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 4) {
                Text("PEAK RISK HOURS")
                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                ForEach(timeSlots, id: \.label) { slot in
                    HStack(spacing: 6) {
                        Text(slot.label)
                            .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.90))
                            .frame(width: 62, alignment: .leading)
                        Text(slot.range)
                            .font(.system(size: 7.6, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.45))
                        Spacer()
                        Text("\(slot.urges)u")
                            .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.30))
                        Text("\(slot.resisted)✓")
                            .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                        Text("\(slot.relapses)×")
                            .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 1.0, green: 0.42, blue: 0.40))
                    }
                }
            }
            .padding(8)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
        }
    }

    // MARK: PURE Tab 2 — Period Comparison

    private var pureCompareTab: some View {
        let pair = store.comparisonSummaries(for: store.selectedComparison)
        return VStack(alignment: .leading, spacing: 7) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(PureComparisonPreset.allCases) { preset in
                        let active = store.selectedComparison == preset
                        Button {
                            store.selectedComparison = preset
                        } label: {
                            Text(preset.rawValue)
                                .font(.system(size: 8.0, weight: .semibold, design: .rounded))
                                .foregroundStyle(active ? .black : .white.opacity(0.75))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(active ? Color(red: 1.0, green: 0.80, blue: 0.32) : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .onHover { portal.isHoveringHorizontalScrollRow = $0 }

            HStack(spacing: 6) {
                compareSummaryCard(pair.0, accent: Color(red: 0.44, green: 0.90, blue: 0.62))
                compareSummaryCard(pair.1, accent: Color(red: 0.56, green: 0.84, blue: 1.0))
            }
        }
    }

    private func compareSummaryCard(_ s: PurePeriodSummary, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(s.label.uppercased())
                .font(.system(size: 7.8, weight: .bold, design: .rounded))
                .foregroundStyle(accent)
            compareRow("Urges", "\(s.urgeCount)")
            compareRow("Resisted", "\(s.resistedCount)")
            compareRow("Relapses", "\(s.relapseCount)")
            compareRow("Resistance", "\(s.resistancePercent)%")
            compareRow("Avg Urge", PureRecoveryStore.formatCompactDuration(s.avgUrgeSeconds))
            compareRow("Top Trigger", s.topTrigger)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
    }

    private func compareRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .font(.system(size: 8.0, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
            Spacer()
            Text(v)
                .font(.system(size: 8.3, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
        }
    }

    // MARK: PURE Tab 3 — Calendar, Search & Chronological Event Log

    private var pureCalendarAndLogTab: some View {
        let filtered = store.filteredEvents()
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.48))
                TextField("Search triggers, notes, emotions...", text: Binding(
                    get: { store.searchQuery },
                    set: { store.searchQuery = $0 }
                ))
                .textFieldStyle(.plain)
                .font(.system(size: 9.2, design: .rounded))
                .foregroundStyle(.white)

                Button {
                    if let onOpenLogWizard {
                        onOpenLogWizard()
                    } else {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                            store.openMasterLogWizard()
                        }
                    }
                } label: {
                    Text("+ Log")
                        .font(.system(size: 8.2, weight: .bold, design: .rounded))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color(red: 0.44, green: 0.90, blue: 0.62), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))

            // Quick Type Filter Pills + Total Count
            HStack(spacing: 4) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        Button {
                            withAnimation(.easeOut(duration: 0.15)) {
                                store.filterEventType = nil
                            }
                        } label: {
                            let active = (store.filterEventType == nil)
                            Text("All")
                                .font(.system(size: 7.4, weight: .bold, design: .rounded))
                                .foregroundStyle(active ? .black : .white.opacity(0.74))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(active ? Color.white : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        ForEach(PureEventType.allCases) { kind in
                            let active = (store.filterEventType == kind)
                            Button {
                                withAnimation(.easeOut(duration: 0.15)) {
                                    store.filterEventType = active ? nil : kind
                                }
                            } label: {
                                Text(kind.rawValue)
                                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                                    .foregroundStyle(active ? .black : .white.opacity(0.74))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2.5)
                                    .background(active ? colorForEventType(kind) : Color.white.opacity(0.08), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .onHover { portal.isHoveringHorizontalScrollRow = $0 }

                Text("\(filtered.count)")
                    .font(.system(size: 7.4, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.50))
                    .padding(.horizontal, 5.5)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.06), in: Capsule())
            }

            if filtered.isEmpty {
                Text("No matching events recorded yet.")
                    .font(.system(size: 8.8, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(10)
            } else {
                ForEach(filtered) { e in
                    let displayTitle = e.behaviourCategory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? e.type.rawValue : e.behaviourCategory
                    let isEditing = (store.editingEventID == e.id)
                    let isExpanded = (store.expandedEventID == e.id)
                    let summaryLine = [e.triggers.joined(separator: ", "), e.environment, e.notes.replacingOccurrences(of: "\n", with: " ")].filter { !$0.isEmpty }.joined(separator: " · ")

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(colorForEventType(e.type))
                                .frame(width: 6, height: 6)
                            VStack(alignment: .leading, spacing: 1.5) {
                                HStack(spacing: 4) {
                                    Text(displayTitle)
                                        .font(.system(size: 8.8, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.94))
                                        .lineLimit(1)
                                    if displayTitle != e.type.rawValue {
                                        Text(e.type.rawValue)
                                            .font(.system(size: 7.0, weight: .bold, design: .rounded))
                                            .foregroundStyle(colorForEventType(e.type))
                                            .padding(.horizontal, 4.5)
                                            .padding(.vertical, 1)
                                            .background(colorForEventType(e.type).opacity(0.15), in: Capsule())
                                    }
                                    Text("· \(e.startTime.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.system(size: 7.5, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.48))
                                }
                                if !isExpanded && !summaryLine.isEmpty {
                                    Text(summaryLine)
                                        .font(.system(size: 7.6, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.65))
                                        .lineLimit(1)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                guard !isEditing else { return }
                                withAnimation(.easeOut(duration: 0.16)) {
                                    store.expandedEventID = isExpanded ? nil : e.id
                                }
                            }
                            Spacer()
                            if !isEditing {
                                Button {
                                    withAnimation(.easeOut(duration: 0.16)) {
                                        store.expandedEventID = isExpanded ? nil : e.id
                                    }
                                } label: {
                                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 8.2, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.55))
                                        .frame(width: 18, height: 20)
                                }
                                .buttonStyle(.plain)
                                .help(isExpanded ? "Collapse details" : "Read full entry")
                            }
                            Button {
                                withAnimation(.easeOut(duration: 0.16)) {
                                    if isEditing { store.cancelEditingEvent() } else { store.beginEditingEvent(e) }
                                }
                            } label: {
                                Image(systemName: isEditing ? "xmark.circle.fill" : "pencil")
                                    .font(.system(size: 9.0, weight: .semibold))
                                    .foregroundStyle(isEditing ? Color(red: 1.0, green: 0.78, blue: 0.30) : .white.opacity(0.65))
                                    .frame(width: 20, height: 20)
                                    .background(Color.white.opacity(0.08), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .help("Edit or rename log")

                            if store.confirmDeleteEventID == e.id {
                                Button {
                                    withAnimation(.easeOut(duration: 0.16)) {
                                        store.deleteEvent(id: e.id)
                                    }
                                } label: {
                                    Text("Delete?")
                                        .font(.system(size: 7.4, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6.5)
                                        .padding(.vertical, 2.5)
                                        .background(Color.red.opacity(0.85), in: Capsule())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    withAnimation(.easeOut(duration: 0.14)) {
                                        store.confirmDeleteEventID = nil
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 7.6, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.65))
                                        .frame(width: 18, height: 18)
                                        .background(Color.white.opacity(0.08), in: Circle())
                                }
                                .buttonStyle(.plain)
                            } else {
                                Button {
                                    withAnimation(.easeOut(duration: 0.14)) {
                                        store.confirmDeleteEventID = e.id
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 8.8, weight: .semibold))
                                        .foregroundStyle(Color(red: 1.0, green: 0.44, blue: 0.42))
                                        .frame(width: 20, height: 20)
                                        .background(Color(red: 1.0, green: 0.44, blue: 0.42).opacity(0.12), in: Circle())
                                }
                                .buttonStyle(.plain)
                                .help("Delete log")
                            }
                        }

                        if isExpanded && !isEditing {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    if !e.environment.isEmpty {
                                        Text("Place: \(e.environment)")
                                            .font(.system(size: 7.6, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.72))
                                    }
                                    Text("Intensity: \(e.intensity)/10")
                                        .font(.system(size: 7.6, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.72))
                                    if e.durationSeconds > 0 {
                                        Text("Duration: \(PureRecoveryStore.formatCompactDuration(e.durationSeconds))")
                                            .font(.system(size: 7.6, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.72))
                                    }
                                }
                                if !e.triggers.isEmpty {
                                    Text("Triggers: \(e.triggers.joined(separator: ", "))")
                                        .font(.system(size: 7.6, weight: .medium, design: .rounded))
                                        .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.30).opacity(0.90))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                if !e.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Text(e.notes)
                                        .font(.system(size: 8.1, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.86))
                                        .fixedSize(horizontal: false, vertical: true)
                                        .padding(6)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color.black.opacity(0.24), in: RoundedRectangle(cornerRadius: 6))
                                }
                            }
                            .padding(.top, 2)
                        }

                        if isEditing {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 5) {
                                    Text("Title")
                                        .font(.system(size: 7.4, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.55))
                                        .frame(width: 40, alignment: .leading)
                                    TextField("Rename log...", text: Binding(get: { store.editEventTitle }, set: { store.editEventTitle = $0 }))
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 8.4, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3.5)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                                }

                                HStack(spacing: 4) {
                                    ForEach(PureEventType.allCases) { t in
                                        let sel = (store.editEventType == t)
                                        Button {
                                            store.editEventType = t
                                        } label: {
                                            Text(t.rawValue)
                                                .font(.system(size: 7.2, weight: .bold, design: .rounded))
                                                .foregroundStyle(sel ? .black : .white.opacity(0.75))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2.5)
                                                .background(sel ? colorForEventType(t) : Color.white.opacity(0.08), in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }

                                HStack(spacing: 6) {
                                    DatePicker("", selection: Binding(get: { store.editEventDate }, set: { store.editEventDate = $0 }), in: ...Date())
                                        .labelsHidden()
                                        .datePickerStyle(.compact)
                                        .controlSize(.mini)
                                    Spacer()
                                    Text("Int \(store.editEventIntensity)/10")
                                        .font(.system(size: 7.6, weight: .bold, design: .monospaced))
                                        .foregroundStyle(.white.opacity(0.8))
                                    Stepper("", value: Binding(get: { store.editEventIntensity }, set: { store.editEventIntensity = $0 }), in: 1...10)
                                        .labelsHidden()
                                        .controlSize(.mini)
                                }

                                HStack(spacing: 5) {
                                    TextField("Place", text: Binding(get: { store.editEventPlace }, set: { store.editEventPlace = $0 }))
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 8.2, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3.5)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                                    TextField("Triggers (comma)", text: Binding(get: { store.editEventTriggersText }, set: { store.editEventTriggersText = $0 }))
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 8.2, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3.5)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                                }

                                TextEditor(text: Binding(get: { store.editEventNotes }, set: { store.editEventNotes = $0 }))
                                    .font(.system(size: 8.2, design: .rounded))
                                    .foregroundStyle(.white)
                                    .scrollContentBackground(.hidden)
                                    .frame(height: 68)
                                    .padding(4)
                                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))

                                HStack(spacing: 6) {
                                    Spacer()
                                    Button("Cancel") {
                                        withAnimation(.easeOut(duration: 0.14)) { store.cancelEditingEvent() }
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 8.0, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.65))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3.5)
                                    .background(Color.white.opacity(0.08), in: Capsule())

                                    Button("Save") {
                                        withAnimation(.easeOut(duration: 0.16)) { store.saveEditedEvent() }
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 8.0, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 3.5)
                                    .background(Color(red: 0.44, green: 0.90, blue: 0.62), in: Capsule())
                                }
                            }
                            .padding(6)
                            .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 7))
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(isEditing || isExpanded ? 0.08 : 0.045), in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }

    // MARK: PURE Tab 4 — Spiritual & Christian Journal

    private var pureSpiritualTab: some View {
        VStack(alignment: .leading, spacing: 7) {
            VStack(alignment: .leading, spacing: 5) {
                Text("DAILY PRAYER & SCRIPTURE LOG")
                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.36))

                HStack(spacing: 6) {
                    Button {
                        store.journalPrayed.toggle()
                    } label: {
                        Text(store.journalPrayed ? "✓ Prayed" : "Prayed")
                            .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                            .foregroundStyle(store.journalPrayed ? .black : .white.opacity(0.75))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(store.journalPrayed ? Color(red: 0.44, green: 0.90, blue: 0.62) : Color.white.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.journalBibleRead.toggle()
                    } label: {
                        Text(store.journalBibleRead ? "✓ Bible Read" : "Bible Read")
                            .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                            .foregroundStyle(store.journalBibleRead ? .black : .white.opacity(0.75))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(store.journalBibleRead ? Color(red: 1.0, green: 0.80, blue: 0.32) : Color.white.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        store.saveJournalEntry()
                    } label: {
                        Text("Save Entry")
                            .font(.system(size: 8.2, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color(red: 0.44, green: 0.90, blue: 0.62), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                TextField("Scripture (e.g. 1 Corinthians 10:13)...", text: Binding(
                    get: { store.journalScripture },
                    set: { store.journalScripture = $0 }
                ))
                .textFieldStyle(.plain)
                .font(.system(size: 8.8, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 4.5)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))

                TextField("Gratitude, prayer request, or reflection...", text: Binding(
                    get: { store.journalReflection },
                    set: { store.journalReflection = $0 }
                ))
                .textFieldStyle(.plain)
                .font(.system(size: 8.8, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 4.5)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
            }
            .padding(8)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            if !store.spiritualEntries.isEmpty {
                ForEach(store.spiritualEntries.sorted { $0.date > $1.date }) { j in
                    let isEditingJ = (store.editingSpiritualID == j.id)
                    let isExpandedJ = (store.expandedSpiritualID == j.id)
                    let isLongEntry = (j.reflection.count > 95 || j.reflection.contains("\n"))
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 5) {
                            Text(j.scriptureReference.isEmpty ? "Spiritual Reflection" : j.scriptureReference)
                                .font(.system(size: 8.6, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.36))
                                .lineLimit(1)
                            Spacer()
                            Text(j.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.system(size: 7.4, design: .rounded))
                                .foregroundStyle(.white.opacity(0.45))
                            if !isEditingJ && isLongEntry {
                                Button {
                                    withAnimation(.easeOut(duration: 0.16)) {
                                        store.expandedSpiritualID = isExpandedJ ? nil : j.id
                                    }
                                } label: {
                                    Text(isExpandedJ ? "Hide" : "Read all")
                                        .font(.system(size: 7.2, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color(red: 0.48, green: 0.82, blue: 1.0))
                                        .padding(.horizontal, 5.5)
                                        .padding(.vertical, 1.5)
                                        .background(Color(red: 0.48, green: 0.82, blue: 1.0).opacity(0.14), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                            Button {
                                withAnimation(.easeOut(duration: 0.16)) {
                                    if isEditingJ { store.cancelEditingSpiritual() } else { store.beginEditingSpiritual(j) }
                                }
                            } label: {
                                Image(systemName: isEditingJ ? "xmark.circle.fill" : "pencil")
                                    .font(.system(size: 8.6, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.68))
                            }
                            .buttonStyle(.plain)
                            if store.confirmDeleteSpiritualID == j.id {
                                Button {
                                    withAnimation(.easeOut(duration: 0.16)) {
                                        store.deleteSpiritualEntry(id: j.id)
                                    }
                                } label: {
                                    Text("Delete?")
                                        .font(.system(size: 7.2, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.red.opacity(0.85), in: Capsule())
                                }
                                .buttonStyle(.plain)
                                Button {
                                    withAnimation(.easeOut(duration: 0.14)) {
                                        store.confirmDeleteSpiritualID = nil
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 7.4, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.6))
                                }
                                .buttonStyle(.plain)
                            } else {
                                Button {
                                    withAnimation(.easeOut(duration: 0.14)) {
                                        store.confirmDeleteSpiritualID = j.id
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 8.4, weight: .semibold))
                                        .foregroundStyle(Color(red: 1.0, green: 0.44, blue: 0.42))
                                }
                                .buttonStyle(.plain)
                                .help("Delete journal entry")
                            }
                        }
                        if isEditingJ {
                            TextField("Rename title / scripture...", text: Binding(get: { store.editSpiritualTitle }, set: { store.editSpiritualTitle = $0 }))
                                .textFieldStyle(.plain)
                                .font(.system(size: 8.2, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3.5)
                                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                            TextEditor(text: Binding(get: { store.editSpiritualReflection }, set: { store.editSpiritualReflection = $0 }))
                                .font(.system(size: 8.2, design: .rounded))
                                .foregroundStyle(.white)
                                .scrollContentBackground(.hidden)
                                .frame(height: 76)
                                .padding(4)
                                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                            HStack(spacing: 6) {
                                Spacer()
                                Button("Cancel") { store.cancelEditingSpiritual() }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 7.8, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.65))
                                Button("Save") { store.saveEditedSpiritual() }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 7.8, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 3)
                                    .background(Color(red: 0.44, green: 0.90, blue: 0.62), in: Capsule())
                            }
                        } else if !j.reflection.isEmpty {
                            Text(j.reflection)
                                .font(.system(size: 8.2, design: .rounded))
                                .foregroundStyle(.white.opacity(isExpandedJ ? 0.90 : 0.76))
                                .lineLimit(isExpandedJ ? nil : 2)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    withAnimation(.easeOut(duration: 0.16)) {
                                        store.expandedSpiritualID = isExpandedJ ? nil : j.id
                                    }
                                }
                        }
                    }
                    .padding(7)
                    .background(Color.white.opacity(isEditingJ || isExpandedJ ? 0.08 : 0.04), in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }

    // MARK: PURE Tab 5 — Export, Notch Streak Pin & Privacy

    private var pureDataAndPrivacyTab: some View {
        VStack(alignment: .leading, spacing: 7) {
            VStack(alignment: .leading, spacing: 5) {
                Text("NOTCH DISPLAY & PRIVACY")
                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))

                HStack {
                    Text("Always show streak on collapsed notch")
                        .font(.system(size: 8.8, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.88))
                    Spacer()
                    Button {
                        store.showStreakOnNotch.toggle()
                    } label: {
                        Text(store.showStreakOnNotch ? "ON" : "OFF")
                            .font(.system(size: 8.2, weight: .bold, design: .rounded))
                            .foregroundStyle(store.showStreakOnNotch ? .black : .white.opacity(0.65))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(store.showStreakOnNotch ? Color(red: 0.44, green: 0.90, blue: 0.62) : Color.white.opacity(0.10), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                HStack {
                    Text("Discreet Privacy Mask (hide numbers)")
                        .font(.system(size: 8.8, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.88))
                    Spacer()
                    Button {
                        store.isPrivacyMasked.toggle()
                    } label: {
                        Text(store.isPrivacyMasked ? "MASKED" : "VISIBLE")
                            .font(.system(size: 8.2, weight: .bold, design: .rounded))
                            .foregroundStyle(store.isPrivacyMasked ? .black : .white.opacity(0.65))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(store.isPrivacyMasked ? Color(red: 1.0, green: 0.78, blue: 0.30) : Color.white.opacity(0.10), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 5) {
                Text("LOCAL OFFLINE EXPORT")
                    .font(.system(size: 7.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                HStack(spacing: 6) {
                    exportButton("Export CSV") { store.exportCSV() }
                    exportButton("Export JSON") { store.exportJSON() }
                    exportButton("Printable Report") { store.exportPDFReport() }
                }
                Button {
                    store.importJSONBackup()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.down.doc.fill")
                            .font(.system(size: 8.2, weight: .bold))
                        Text("Restore from JSON Backup")
                            .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(Color(red: 0.48, green: 0.84, blue: 1.0))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(Color(red: 0.48, green: 0.84, blue: 1.0).opacity(0.12), in: RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
                if !store.exportStatusMessage.isEmpty {
                    Text(store.exportStatusMessage)
                        .font(.system(size: 8.0, design: .rounded))
                        .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
                }
            }
            .padding(8)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))

            HStack {
                Text("Permanent Local Wipe")
                    .font(.system(size: 8.5, weight: .medium, design: .rounded))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.42))
                Spacer()
                if store.confirmDeleteAllArmed {
                    Button("Confirm Delete All") {
                        store.permanentlyDeleteAllData()
                    }
                    .font(.system(size: 8.2, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.red.opacity(0.82), in: Capsule())
                    .buttonStyle(.plain)

                    Button("Cancel") {
                        store.confirmDeleteAllArmed = false
                    }
                    .font(.system(size: 8.2, design: .rounded))
                    .foregroundStyle(.white.opacity(0.65))
                    .buttonStyle(.plain)
                } else {
                    Button("Delete All Data") {
                        store.confirmDeleteAllArmed = true
                    }
                    .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.42))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.red.opacity(0.14), in: Capsule())
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
        }
    }

    private func exportButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 8.2, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
    }

    private func miniCard(_ title: String, _ value: String, _ tint: Color, sub: String = "") -> some View {
        VStack(alignment: .leading, spacing: 1.5) {
            Text(title)
                .font(.system(size: 6.8, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.42))
                .lineLimit(1)
            Text(value)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if !sub.isEmpty {
                Text(sub)
                    .font(.system(size: 7.0, design: .rounded))
                    .foregroundStyle(.white.opacity(0.52))
                    .lineLimit(1)
            }
        }
        .padding(6.5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
    }

    private func colorForEventType(_ type: PureEventType) -> Color {
        switch type {
        case .resistedUrge: return Color(red: 0.44, green: 0.90, blue: 0.62)
        case .relapse: return Color(red: 1.0, green: 0.42, blue: 0.40)
        case .urge: return Color(red: 1.0, green: 0.78, blue: 0.30)
        case .copingActivity: return Color(red: 0.56, green: 0.84, blue: 1.0)
        case .reflection: return Color(red: 0.78, green: 0.64, blue: 1.0)
        }
    }
}
