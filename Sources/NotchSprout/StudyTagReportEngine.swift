import AppKit
import Foundation

// MARK: - Tag-Wise Study Analytics & Report Engine

enum StudyAnalyticsRange: Int, CaseIterable, Identifiable {
    case today = 0
    case last7Days = 1
    case thisMonth = 2
    case allTime = 3

    var id: Int { rawValue }

    var shortLabel: String {
        switch self {
        case .today: return "Today"
        case .last7Days: return "7D"
        case .thisMonth: return "Month"
        case .allTime: return "All"
        }
    }

    var fullLabel: String {
        switch self {
        case .today: return "Today"
        case .last7Days: return "Last 7 Days"
        case .thisMonth: return "This Month"
        case .allTime: return "All Time"
        }
    }

    func includes(_ date: Date, calendar: Calendar = .current, now: Date = Date()) -> Bool {
        switch self {
        case .today:
            return calendar.isDate(date, inSameDayAs: now)
        case .last7Days:
            let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) ?? now
            return date >= start
        case .thisMonth:
            return calendar.isDate(date, equalTo: now, toGranularity: .month)
        case .allTime:
            return true
        }
    }
}

enum StudyTimeOfDaySlot: String, CaseIterable, Identifiable {
    case morning = "Morning"
    case afternoon = "Afternoon"
    case evening = "Evening"
    case night = "Night"

    var id: String { rawValue }

    var hourWindow: String {
        switch self {
        case .morning: return "5 AM – 12 PM"
        case .afternoon: return "12 PM – 5 PM"
        case .evening: return "5 PM – 9 PM"
        case .night: return "9 PM – 5 AM"
        }
    }

    var sfSymbol: String {
        switch self {
        case .morning: return "sunrise.fill"
        case .afternoon: return "sun.max.fill"
        case .evening: return "sunset.fill"
        case .night: return "moon.stars.fill"
        }
    }

    static func from(date: Date, calendar: Calendar = .current) -> StudyTimeOfDaySlot {
        let h = calendar.component(.hour, from: date)
        switch h {
        case 5..<12: return .morning
        case 12..<17: return .afternoon
        case 17..<21: return .evening
        default: return .night
        }
    }
}

struct TagWiseMetric: Identifiable {
    var id: String { tag }
    let tag: String
    let todayMinutes: Int
    let weekMinutes: Int
    let monthMinutes: Int
    let rangeMinutes: Int
    let allTimeMinutes: Int
    let sessionCount: Int
    let activeDays: Int
    let avgMinutesPerActiveDay: Int
    let tasksDone: Int
    let tasksTotal: Int
    let peakSlot: StudyTimeOfDaySlot?
    let slotMinutes: [StudyTimeOfDaySlot: Int]
}

struct MonthTagBucket: Identifiable {
    var id: String { monthKey }
    let monthKey: String
    let label: String
    let minutes: Int
    let activeDays: Int
    let sessions: Int
}

struct DayActivityBucket: Identifiable {
    var id: Int { dayNumber }
    let dayNumber: Int
    let date: Date
    let minutes: Int
    let sessions: Int
}

struct TaskTagSummary: Identifiable {
    let id: UUID
    let title: String
    let tag: String
    let focusedMinutes: Int
    let completedSessions: Int
    let targetSessions: Int
    let isCompleted: Bool
}

@MainActor
enum StudyTagReportEngine {

    static func normalizedTag(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Untagged" : trimmed
    }

    static func allTagNames(store: StudyStore) -> [String] {
        var ordered: [String] = []
        var seen: Set<String> = []
        for t in store.customTags {
            let norm = normalizedTag(t)
            if seen.insert(norm).inserted { ordered.append(norm) }
        }
        for s in store.sessions {
            let norm = normalizedTag(s.tag)
            if seen.insert(norm).inserted { ordered.append(norm) }
        }
        for t in store.tasks {
            let norm = normalizedTag(t.tag)
            if seen.insert(norm).inserted { ordered.append(norm) }
        }
        return ordered
    }

    static func completedSessions(store: StudyStore, tag: String, range: StudyAnalyticsRange) -> [StudySession] {
        let cal = Calendar.current
        let now = Date()
        return store.sessions.filter { session in
            guard session.status == .completed else { return false }
            guard range.includes(session.startedAt, calendar: cal, now: now) else { return false }
            if !tag.isEmpty && normalizedTag(session.tag) != tag { return false }
            return true
        }
    }

    static func allSessions(store: StudyStore, tag: String, range: StudyAnalyticsRange) -> [StudySession] {
        let cal = Calendar.current
        let now = Date()
        return store.sessions
            .filter { session in
                guard range.includes(session.startedAt, calendar: cal, now: now) else { return false }
                if !tag.isEmpty && normalizedTag(session.tag) != tag { return false }
                return true
            }
            .sorted { $0.startedAt > $1.startedAt }
    }

    static func filteredTasks(store: StudyStore, tag: String) -> [StudyTask] {
        if tag.isEmpty { return store.tasks }
        return store.tasks.filter { normalizedTag($0.tag) == tag }
    }

    static func distinctActiveDays(in sessions: [StudySession]) -> Int {
        let cal = Calendar.current
        var days: Set<Date> = []
        for s in sessions {
            days.insert(cal.startOfDay(for: s.startedAt))
        }
        return days.count
    }

    static func timeOfDayBreakdown(sessions: [StudySession]) -> [(slot: StudyTimeOfDaySlot, minutes: Int, percent: Int)] {
        var counts: [StudyTimeOfDaySlot: Int] = [:]
        for slot in StudyTimeOfDaySlot.allCases { counts[slot] = 0 }
        for s in sessions {
            let slot = StudyTimeOfDaySlot.from(date: s.startedAt)
            counts[slot, default: 0] += s.actualMinutes
        }
        let total = max(1, counts.values.reduce(0, +))
        let hasData = counts.values.reduce(0, +) > 0
        return StudyTimeOfDaySlot.allCases.map { slot in
            let mins = counts[slot] ?? 0
            let pct = hasData ? Int((Double(mins) / Double(total) * 100.0).rounded()) : 0
            return (slot, mins, pct)
        }
    }

    static func tagMetrics(store: StudyStore, range: StudyAnalyticsRange) -> [TagWiseMetric] {
        let cal = Calendar.current
        let now = Date()
        let tags = allTagNames(store: store)
        let allCompleted = store.sessions.filter { $0.status == .completed }

        let metrics: [TagWiseMetric] = tags.map { tag in
            let tagAll = allCompleted.filter { normalizedTag($0.tag) == tag }
            let tagRange = tagAll.filter { range.includes($0.startedAt, calendar: cal, now: now) }

            let todayMins = tagAll.filter { StudyAnalyticsRange.today.includes($0.startedAt, calendar: cal, now: now) }.reduce(0) { $0 + $1.actualMinutes }
            let weekMins = tagAll.filter { StudyAnalyticsRange.last7Days.includes($0.startedAt, calendar: cal, now: now) }.reduce(0) { $0 + $1.actualMinutes }
            let monthMins = tagAll.filter { StudyAnalyticsRange.thisMonth.includes($0.startedAt, calendar: cal, now: now) }.reduce(0) { $0 + $1.actualMinutes }
            let rangeMins = tagRange.reduce(0) { $0 + $1.actualMinutes }
            let allTimeMins = tagAll.reduce(0) { $0 + $1.actualMinutes }

            let activeDays = distinctActiveDays(in: tagRange)
            let avgDay = activeDays > 0 ? Int((Double(rangeMins) / Double(activeDays)).rounded()) : 0

            let tasksForTag = store.tasks.filter { normalizedTag($0.tag) == tag }
            let doneCount = tasksForTag.filter { $0.isCompleted }.count

            var slotMins: [StudyTimeOfDaySlot: Int] = [:]
            for s in tagRange {
                let slot = StudyTimeOfDaySlot.from(date: s.startedAt, calendar: cal)
                slotMins[slot, default: 0] += s.actualMinutes
            }
            let peak = slotMins.max(by: { $0.value < $1.value })
            let peakSlot = (peak?.value ?? 0) > 0 ? peak?.key : nil

            return TagWiseMetric(
                tag: tag,
                todayMinutes: todayMins,
                weekMinutes: weekMins,
                monthMinutes: monthMins,
                rangeMinutes: rangeMins,
                allTimeMinutes: allTimeMins,
                sessionCount: tagRange.count,
                activeDays: activeDays,
                avgMinutesPerActiveDay: avgDay,
                tasksDone: doneCount,
                tasksTotal: tasksForTag.count,
                peakSlot: peakSlot,
                slotMinutes: slotMins
            )
        }

        return metrics.sorted { lhs, rhs in
            if lhs.rangeMinutes != rhs.rangeMinutes { return lhs.rangeMinutes > rhs.rangeMinutes }
            if lhs.allTimeMinutes != rhs.allTimeMinutes { return lhs.allTimeMinutes > rhs.allTimeMinutes }
            return lhs.tag.localizedCaseInsensitiveCompare(rhs.tag) == .orderedAscending
        }
    }

    static func monthlyHistory(store: StudyStore, tag: String) -> [MonthTagBucket] {
        let cal = Calendar.current
        let sessions = completedSessions(store: store, tag: tag, range: .allTime)
        let keyFmt = DateFormatter()
        keyFmt.locale = Locale(identifier: "en_US_POSIX")
        keyFmt.dateFormat = "yyyy-MM"
        let labelFmt = DateFormatter()
        labelFmt.dateFormat = "MMM yyyy"

        var grouped: [String: (label: String, minutes: Int, days: Set<Date>, sessions: Int)] = [:]
        for s in sessions {
            let key = keyFmt.string(from: s.startedAt)
            let day = cal.startOfDay(for: s.startedAt)
            if var existing = grouped[key] {
                existing.minutes += s.actualMinutes
                existing.days.insert(day)
                existing.sessions += 1
                grouped[key] = existing
            } else {
                grouped[key] = (labelFmt.string(from: s.startedAt), s.actualMinutes, [day], 1)
            }
        }

        return grouped
            .map { key, val in
                MonthTagBucket(
                    monthKey: key,
                    label: val.label,
                    minutes: val.minutes,
                    activeDays: val.days.count,
                    sessions: val.sessions
                )
            }
            .sorted { $0.monthKey > $1.monthKey }
    }

    static func currentMonthDailyActivity(store: StudyStore, tag: String) -> [DayActivityBucket] {
        let cal = Calendar.current
        let now = Date()
        guard let monthInterval = cal.dateInterval(of: .month, for: now),
              let dayRange = cal.range(of: .day, in: .month, for: now) else {
            return []
        }

        let sessions = completedSessions(store: store, tag: tag, range: .thisMonth)
        var minsByDay: [Int: Int] = [:]
        var countByDay: [Int: Int] = [:]
        for s in sessions {
            let d = cal.component(.day, from: s.startedAt)
            minsByDay[d, default: 0] += s.actualMinutes
            countByDay[d, default: 0] += 1
        }

        return dayRange.compactMap { day in
            guard let date = cal.date(byAdding: .day, value: day - 1, to: monthInterval.start) else { return nil }
            return DayActivityBucket(
                dayNumber: day,
                date: date,
                minutes: minsByDay[day] ?? 0,
                sessions: countByDay[day] ?? 0
            )
        }
    }

    static func taskSummaries(store: StudyStore, tag: String) -> [TaskTagSummary] {
        let tasks = filteredTasks(store: store, tag: tag)
        let completedSessions = store.sessions.filter { $0.status == .completed }

        return tasks.map { t in
            let sessionMins = completedSessions
                .filter { $0.taskID == t.id || ($0.taskID == nil && $0.taskTitle == t.title && normalizedTag($0.tag) == normalizedTag(t.tag)) }
                .reduce(0) { $0 + $1.actualMinutes }
            let totalMins = max(t.focusedMinutes, sessionMins)
            return TaskTagSummary(
                id: t.id,
                title: t.title,
                tag: normalizedTag(t.tag),
                focusedMinutes: totalMins,
                completedSessions: t.completedSessions,
                targetSessions: max(1, t.targetSessions),
                isCompleted: t.isCompleted
            )
        }
        .sorted { lhs, rhs in
            if lhs.focusedMinutes != rhs.focusedMinutes { return lhs.focusedMinutes > rhs.focusedMinutes }
            if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
        }
    }

    static func formatDuration(_ mins: Int) -> String {
        if mins <= 0 { return "0m" }
        let h = mins / 60
        let m = mins % 60
        if h == 0 { return "\(m)m" }
        if m == 0 { return "\(h)h" }
        return "\(h)h \(m)m"
    }

    // MARK: - Tag-Wise Study Report Exports (PDF & CSV)

    static func exportTagWisePDF(
        store: StudyStore,
        selectedTag: String,
        range: StudyAnalyticsRange,
        onPin: @escaping (Bool) -> Void,
        onStatus: @escaping (String) -> Void
    ) {
        let tagLabel = selectedTag.isEmpty ? "All Tags" : selectedTag
        let safeTagFile = tagLabel.replacingOccurrences(of: " ", with: "_").replacingOccurrences(of: "/", with: "-")
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        let defaultName = "NotchSprout_Study_Report_\(safeTagFile)_\(df.string(from: Date())).pdf"

        let panel = NSSavePanel()
        panel.title = "Save Tag-Wise Study Report (PDF)"
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = [.pdf]
        panel.canCreateDirectories = true

        onPin(true)
        let response = panel.runModal()
        onPin(false)

        guard response == .OK, let destURL = panel.url else { return }

        let html = buildHTMLReport(store: store, selectedTag: selectedTag, range: range)
        guard let htmlData = html.data(using: .utf8),
              let attr = try? NSAttributedString(
                data: htmlData,
                options: [
                    .documentType: NSAttributedString.DocumentType.html,
                    .characterEncoding: String.Encoding.utf8.rawValue
                ],
                documentAttributes: nil
              ) else {
            onStatus("Could not build PDF report.")
            return
        }

        let pageWidth: CGFloat = 595
        let margin: CGFloat = 32
        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: pageWidth - margin * 2, height: 842))
        textView.backgroundColor = .white
        textView.textStorage?.setAttributedString(attr)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.containerSize = NSSize(width: pageWidth - margin * 2, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.layoutManager?.ensureLayout(for: textView.textContainer!)
        let usedRect = textView.layoutManager?.usedRect(for: textView.textContainer!) ?? NSRect(x: 0, y: 0, width: pageWidth - margin * 2, height: 842)
        let fullHeight = max(842, ceil(usedRect.height) + 48)
        textView.frame = NSRect(x: 0, y: 0, width: pageWidth - margin * 2, height: fullHeight)

        let pdfData = textView.dataWithPDF(inside: textView.bounds)
        do {
            try pdfData.write(to: destURL, options: .atomic)
            onStatus("Saved PDF report to \(destURL.lastPathComponent)")
        } catch {
            onStatus("Failed to save PDF report.")
        }
    }

    static func exportTagWiseCSV(
        store: StudyStore,
        selectedTag: String,
        range: StudyAnalyticsRange,
        onPin: @escaping (Bool) -> Void,
        onStatus: @escaping (String) -> Void
    ) {
        let tagLabel = selectedTag.isEmpty ? "All_Tags" : selectedTag.replacingOccurrences(of: " ", with: "_")
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        let defaultName = "NotchSprout_Tag_Analytics_\(tagLabel)_\(df.string(from: Date())).csv"

        let panel = NSSavePanel()
        panel.title = "Export Tag-Wise Study Analytics (CSV)"
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.canCreateDirectories = true

        onPin(true)
        let response = panel.runModal()
        onPin(false)

        guard response == .OK, let destURL = panel.url else { return }

        var lines: [String] = []
        lines.append("TAG-WISE SUMMARY (\(range.fullLabel))")
        lines.append("Tag,Today Minutes,7-Day Minutes,This Month Minutes,Selected Range Minutes,All-Time Minutes,Active Days,Avg Min/Day,Sessions,Tasks Done,Tasks Total,Peak Time of Day")
        let metrics = tagMetrics(store: store, range: range).filter { selectedTag.isEmpty || $0.tag == selectedTag }
        for m in metrics {
            lines.append([
                csvEscape(m.tag),
                "\(m.todayMinutes)",
                "\(m.weekMinutes)",
                "\(m.monthMinutes)",
                "\(m.rangeMinutes)",
                "\(m.allTimeMinutes)",
                "\(m.activeDays)",
                "\(m.avgMinutesPerActiveDay)",
                "\(m.sessionCount)",
                "\(m.tasksDone)",
                "\(m.tasksTotal)",
                csvEscape(m.peakSlot?.rawValue ?? "-")
            ].joined(separator: ","))
        }

        lines.append("")
        lines.append("DETAILED SESSION LOG")
        lines.append("Date,Day,Time of Day,Start Time,Tag,Task,Minutes,Status")
        let dateFmt = DateFormatter()
        dateFmt.dateFormat = "yyyy-MM-dd"
        let dayFmt = DateFormatter()
        dayFmt.dateFormat = "EEEE"
        let timeFmt = DateFormatter()
        timeFmt.dateFormat = "h:mm a"

        for s in allSessions(store: store, tag: selectedTag, range: range) {
            let slot = StudyTimeOfDaySlot.from(date: s.startedAt).rawValue
            lines.append([
                dateFmt.string(from: s.startedAt),
                dayFmt.string(from: s.startedAt),
                slot,
                timeFmt.string(from: s.startedAt),
                csvEscape(normalizedTag(s.tag)),
                csvEscape(s.taskTitle ?? ""),
                "\(s.actualMinutes)",
                s.status.rawValue
            ].joined(separator: ","))
        }

        let content = lines.joined(separator: "\n")
        do {
            try content.write(to: destURL, atomically: true, encoding: .utf8)
            onStatus("Exported CSV to \(destURL.lastPathComponent)")
        } catch {
            onStatus("Failed to export CSV.")
        }
    }

    private static func csvEscape(_ raw: String) -> String {
        let escaped = raw.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }

    private static func htmlEscape(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private static func buildHTMLReport(store: StudyStore, selectedTag: String, range: StudyAnalyticsRange) -> String {
        let scopeTitle = selectedTag.isEmpty ? "All Tags" : selectedTag
        let sessions = completedSessions(store: store, tag: selectedTag, range: range)
        let totalMins = sessions.reduce(0) { $0 + $1.actualMinutes }
        let activeDays = distinctActiveDays(in: sessions)
        let avgDay = activeDays > 0 ? Int((Double(totalMins) / Double(activeDays)).rounded()) : 0
        let tasks = taskSummaries(store: store, tag: selectedTag)
        let doneTasks = tasks.filter(\.isCompleted).count
        let slotRows = timeOfDayBreakdown(sessions: sessions)
        let peakSlot = slotRows.max(by: { $0.minutes < $1.minutes })
        let peakText = (peakSlot?.minutes ?? 0) > 0 ? "\(peakSlot!.slot.rawValue) (\(peakSlot!.percent)%)" : "—"

        let metrics = tagMetrics(store: store, range: range).filter { selectedTag.isEmpty || $0.tag == selectedTag }
        let months = monthlyHistory(store: store, tag: selectedTag)

        var tagRowsHTML = ""
        for m in metrics {
            tagRowsHTML += """
            <tr>
                <td><b>\(htmlEscape(m.tag))</b></td>
                <td>\(formatDuration(m.todayMinutes))</td>
                <td>\(formatDuration(m.weekMinutes))</td>
                <td>\(formatDuration(m.monthMinutes))</td>
                <td><b>\(formatDuration(m.allTimeMinutes))</b></td>
                <td>\(m.activeDays)d</td>
                <td>\(m.sessionCount)</td>
                <td>\(m.tasksDone)/\(m.tasksTotal)</td>
                <td>\(htmlEscape(m.peakSlot?.rawValue ?? "—"))</td>
            </tr>
            """
        }

        var slotRowsHTML = ""
        for r in slotRows {
            slotRowsHTML += """
            <tr>
                <td><b>\(htmlEscape(r.slot.rawValue))</b> (\(htmlEscape(r.slot.hourWindow)))</td>
                <td>\(formatDuration(r.minutes))</td>
                <td>\(r.percent)%</td>
            </tr>
            """
        }

        var monthRowsHTML = ""
        for m in months {
            monthRowsHTML += """
            <tr>
                <td><b>\(htmlEscape(m.label))</b></td>
                <td>\(formatDuration(m.minutes))</td>
                <td>\(m.activeDays) days</td>
                <td>\(m.sessions) sessions</td>
            </tr>
            """
        }

        var taskRowsHTML = ""
        for t in tasks.prefix(35) {
            let statusBadge = t.isCompleted ? "Done" : "In Progress"
            taskRowsHTML += """
            <tr>
                <td>\(htmlEscape(t.title))</td>
                <td>\(htmlEscape(t.tag))</td>
                <td>\(formatDuration(t.focusedMinutes))</td>
                <td>\(t.completedSessions)/\(t.targetSessions)</td>
                <td>\(statusBadge)</td>
            </tr>
            """
        }

        let dateFmt = DateFormatter()
        dateFmt.dateStyle = .medium
        dateFmt.timeStyle = .short
        let generatedAt = dateFmt.string(from: Date())

        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <style>
            body { font-family: -apple-system, Helvetica, Arial, sans-serif; color: #1b1f23; font-size: 10.5pt; line-height: 1.4; }
            h1 { font-size: 18pt; margin: 0 0 4px 0; color: #111; }
            h2 { font-size: 12pt; margin: 16px 0 6px 0; color: #1e3a2f; border-bottom: 1px solid #d9e2dc; padding-bottom: 3px; }
            .meta { color: #5c6670; font-size: 9.5pt; margin-bottom: 12px; }
            table { width: 100%; border-collapse: collapse; margin-top: 4px; font-size: 9.2pt; }
            th { background: #f2f5f3; text-align: left; padding: 5px 6px; border: 1px solid #d9e2dc; font-weight: 600; }
            td { padding: 5px 6px; border: 1px solid #e4e8e5; }
            .kpi td { background: #fafcfb; text-align: center; padding: 8px; }
            .kpi-val { font-size: 13pt; font-weight: 700; color: #166534; }
            .kpi-lbl { font-size: 8pt; color: #64748b; text-transform: uppercase; }
        </style>
        </head>
        <body>
            <h1>NotchSprout Tag-Wise Study Report</h1>
            <div class="meta">Scope: <b>\(htmlEscape(scopeTitle))</b> &nbsp;·&nbsp; Range: <b>\(htmlEscape(range.fullLabel))</b> &nbsp;·&nbsp; Generated: \(htmlEscape(generatedAt))</div>

            <table class="kpi">
                <tr>
                    <td><div class="kpi-val">\(formatDuration(totalMins))</div><div class="kpi-lbl">Total Study Time</div></td>
                    <td><div class="kpi-val">\(activeDays) days</div><div class="kpi-lbl">Active Days (Avg \(formatDuration(avgDay))/d)</div></td>
                    <td><div class="kpi-val">\(doneTasks)/\(tasks.count)</div><div class="kpi-lbl">Tasks Completed</div></td>
                    <td><div class="kpi-val">\(htmlEscape(peakText))</div><div class="kpi-lbl">Peak Time of Day</div></td>
                </tr>
            </table>

            <h2>1. Tag-Wise Breakdown (Hours, Days, Sessions &amp; Tasks)</h2>
            <table>
                <tr><th>Tag</th><th>Today</th><th>7 Days</th><th>Month</th><th>All Time</th><th>Active Days</th><th>Sessions</th><th>Tasks</th><th>Peak Time</th></tr>
                \(tagRowsHTML.isEmpty ? "<tr><td colspan='9'>No study sessions recorded yet.</td></tr>" : tagRowsHTML)
            </table>

            <h2>2. Time-of-Day Distribution (\(htmlEscape(scopeTitle)))</h2>
            <table>
                <tr><th>Time Window</th><th>Study Time</th><th>Share</th></tr>
                \(slotRowsHTML)
            </table>

            <h2>3. All-Months Study History (\(htmlEscape(scopeTitle)))</h2>
            <table>
                <tr><th>Month</th><th>Study Time</th><th>Active Days</th><th>Sessions</th></tr>
                \(monthRowsHTML.isEmpty ? "<tr><td colspan='4'>No monthly history yet.</td></tr>" : monthRowsHTML)
            </table>

            <h2>4. Tasks by Tag (\(htmlEscape(scopeTitle)))</h2>
            <table>
                <tr><th>Task</th><th>Tag</th><th>Focused Time</th><th>Sessions</th><th>Status</th></tr>
                \(taskRowsHTML.isEmpty ? "<tr><td colspan='5'>No tasks found for this tag.</td></tr>" : taskRowsHTML)
            </table>
        </body>
        </html>
        """
    }
}
