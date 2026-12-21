import AppKit
import Foundation
import Observation

enum SessionStatus: String, Codable {
    case completed
    case withered
}

enum TreeSpecies: String, Codable {
    case sprout   // < 15 min
    case pine     // 15 - 29 min
    case oak      // 30 - 59 min
    case golden   // 60+ min

    static func forMinutes(_ minutes: Int) -> TreeSpecies {
        switch minutes {
        case ..<15: return .sprout
        case 15..<30: return .pine
        case 30..<60: return .oak
        default: return .golden
        }
    }

    var label: String {
        switch self {
        case .sprout: return "Sprout"
        case .pine: return "Pine"
        case .oak: return "Oak"
        case .golden: return "Golden Tree"
        }
    }
}

enum TaskPriority: Int, Codable, CaseIterable, Comparable {
    case normal = 0
    case medium = 1
    case high = 2

    static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var label: String {
        switch self {
        case .normal: return "Normal"
        case .medium: return "Med"
        case .high: return "High"
        }
    }

    var next: TaskPriority {
        switch self {
        case .normal: return .medium
        case .medium: return .high
        case .high: return .normal
        }
    }
}

enum TaskDateFilter: String, CaseIterable, Identifiable {
    case today = "Today"
    case upcoming = "Upcoming 7d"
    case byDate = "Pick Date"
    case all = "All"
    case done = "Done"

    var id: String { rawValue }
}

struct TaskDateSection: Identifiable {
    let id: String
    let title: String
    let isOverdue: Bool
    let isCompletedSection: Bool
    let tasks: [StudyTask]
}

struct StudyTask: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var tag: String
    var targetSessions: Int
    var completedSessions: Int
    var focusedMinutes: Int
    var isCompleted: Bool
    let createdAt: Date
    var priority: TaskPriority?
    var completedAt: Date?
    var dueDate: Date? = nil
    var sheetTopicRow: Int? = nil
    var sheetTargetDate: String? = nil
    var sheetPYQCount: Int? = nil

    var effectivePriority: TaskPriority {
        priority ?? .normal
    }

    static func parseSheetDate(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "dd MMM yyyy"
        if let d = fmt.date(from: trimmed) { return d }
        fmt.dateFormat = "d MMM yyyy"
        return fmt.date(from: trimmed)
    }

    var effectiveDueDate: Date {
        if let dueDate { return dueDate }
        if let parsed = Self.parseSheetDate(sheetTargetDate) { return parsed }
        return createdAt
    }

    var isOverdue: Bool {
        guard !isCompleted else { return false }
        let cal = Calendar.current
        return cal.startOfDay(for: effectiveDueDate) < cal.startOfDay(for: Date())
    }

    var isDueToday: Bool {
        Calendar.current.isDateInToday(effectiveDueDate)
    }

    var shortDateLabel: String {
        let cal = Calendar.current
        let fmt = DateFormatter()
        fmt.dateFormat = "d MMM"
        if isCompleted {
            let d = completedAt ?? effectiveDueDate
            return "Done · \(fmt.string(from: d))"
        }
        let d = effectiveDueDate
        if cal.isDateInToday(d) {
            return "Today · \(fmt.string(from: d))"
        }
        if cal.isDateInTomorrow(d) {
            return "Tmrw · \(fmt.string(from: d))"
        }
        if isOverdue {
            return "Overdue · \(fmt.string(from: d))"
        }
        return fmt.string(from: d)
    }
}

struct StudySession: Identifiable, Codable, Equatable {
    let id: UUID
    var startedAt: Date
    var endedAt: Date
    var plannedMinutes: Int
    var actualSeconds: Int
    var tag: String
    var status: SessionStatus
    var species: TreeSpecies
    var taskID: UUID?
    var taskTitle: String?
    var isManual: Bool?

    var actualMinutes: Int {
        max(1, actualSeconds / 60)
    }
}

enum ForestRange: String, CaseIterable, Identifiable {
    case today = "Today"
    case week = "Week"
    case month = "Month"
    case year = "Year"
    case all = "All"

    var id: String { rawValue }
}

@MainActor
@Observable
final class StudyStore {
    var sessions: [StudySession] = []
    var tasks: [StudyTask] = []
    var customTags: [String] = []
    var activeTaskID: UUID?
    var onTaskToggled: ((StudyTask) -> Void)?
    var onTaskDueDateChanged: ((StudyTask) -> Void)?

    private let sessionsURL: URL
    private let tasksURL: URL
    private let tagsURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let folder = appSupport.appendingPathComponent("NotchSprout", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        self.sessionsURL = folder.appendingPathComponent("sessions.json")
        self.tasksURL = folder.appendingPathComponent("tasks.json")
        self.tagsURL = folder.appendingPathComponent("tags.json")

        let wipeKey = "NotchSprout.DidWipeStudyDataV1"
        if !UserDefaults.standard.bool(forKey: wipeKey) {
            try? FileManager.default.removeItem(at: sessionsURL)
            try? FileManager.default.removeItem(at: tasksURL)
            try? FileManager.default.removeItem(at: tagsURL)
            for key in [
                "NotchSprout.GoogleSheetWebAppURL",
                "NotchSprout.GoogleSheetAutoSync",
                "NotchSprout.GoogleSheetAutoTickSlots",
                "NotchSprout.GoogleSheetSyncDailyGoal",
                "NotchSprout.GoogleSheetSnapshotCache"
            ] {
                UserDefaults.standard.removeObject(forKey: key)
            }
            UserDefaults.standard.set(true, forKey: wipeKey)
        }

        load()
    }

    var activeTask: StudyTask? {
        guard let activeTaskID else { return nil }
        return tasks.first { $0.id == activeTaskID && !$0.isCompleted }
    }

    var pendingTasks: [StudyTask] {
        tasks
            .filter { !$0.isCompleted }
            .sorted {
                if $0.effectivePriority != $1.effectivePriority {
                    return $0.effectivePriority > $1.effectivePriority
                }
                return $0.createdAt > $1.createdAt
            }
    }

    var completedTasks: [StudyTask] {
        tasks
            .filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
    }

    func addTask(title: String, tag: String, targetSessions: Int = 2, priority: TaskPriority = .normal, dueDate: Date? = Date()) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let task = StudyTask(
            id: UUID(),
            title: trimmed,
            tag: tag,
            targetSessions: max(1, min(12, targetSessions)),
            completedSessions: 0,
            focusedMinutes: 0,
            isCompleted: false,
            createdAt: Date(),
            priority: priority,
            completedAt: nil,
            dueDate: dueDate ?? Date()
        )
        tasks.insert(task, at: 0)
        if activeTaskID == nil {
            activeTaskID = task.id
        }
        saveTasks()
    }

    func setTaskDueDate(id: UUID, dueDate: Date) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[idx].dueDate = dueDate
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "dd MMM yyyy"
        tasks[idx].sheetTargetDate = fmt.string(from: dueDate)
        let updated = tasks[idx]
        saveTasks()
        onTaskDueDateChanged?(updated)
    }

    func cycleTaskDueDate(id: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let current = cal.startOfDay(for: tasks[idx].effectiveDueDate)
        let diff = cal.dateComponents([.day], from: today, to: current).day ?? 0
        let nextOffset: Int
        if diff < 0 { nextOffset = 0 }
        else if diff == 0 { nextOffset = 1 }
        else if diff == 1 { nextOffset = 3 }
        else if diff <= 3 { nextOffset = 7 }
        else { nextOffset = 0 }
        if let newDate = cal.date(byAdding: .day, value: nextOffset, to: today) {
            setTaskDueDate(id: id, dueDate: newDate)
        }
    }

    func taskCount(for filter: TaskDateFilter, pickedDate: Date = Date(), tagFilter: String = "") -> Int {
        let base = tagFilter.isEmpty ? tasks : tasks.filter { $0.tag == tagFilter }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let next7 = cal.date(byAdding: .day, value: 7, to: today) ?? today
        switch filter {
        case .today:
            return base.filter { !$0.isCompleted && ($0.isDueToday || $0.isOverdue) }.count
        case .upcoming:
            return base.filter {
                guard !$0.isCompleted else { return false }
                let d = cal.startOfDay(for: $0.effectiveDueDate)
                return d > today && d <= next7
            }.count
        case .byDate:
            return base.filter { cal.isDate($0.effectiveDueDate, inSameDayAs: pickedDate) }.count
        case .all:
            return base.filter { !$0.isCompleted }.count
        case .done:
            return base.filter { $0.isCompleted }.count
        }
    }

    func groupedTaskSections(filter: TaskDateFilter, pickedDate: Date = Date(), tagFilter: String = "") -> [TaskDateSection] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let next7 = cal.date(byAdding: .day, value: 7, to: today) ?? today
        let base = tagFilter.isEmpty ? tasks : tasks.filter { $0.tag == tagFilter }

        let dayHeaderFmt = DateFormatter()
        dayHeaderFmt.dateFormat = "EEE, d MMM"

        func sortActive(_ list: [StudyTask]) -> [StudyTask] {
            list.sorted {
                if $0.effectivePriority != $1.effectivePriority { return $0.effectivePriority > $1.effectivePriority }
                return $0.createdAt > $1.createdAt
            }
        }

        func sectionTitle(for day: Date) -> String {
            let label = dayHeaderFmt.string(from: day).uppercased()
            if cal.isDateInToday(day) { return "TODAY · \(label)" }
            if cal.isDateInTomorrow(day) { return "TOMORROW · \(label)" }
            return label
        }

        var sections: [TaskDateSection] = []

        switch filter {
        case .today:
            let overdue = sortActive(base.filter { !$0.isCompleted && $0.isOverdue })
            if !overdue.isEmpty {
                sections.append(TaskDateSection(id: "overdue", title: "OVERDUE", isOverdue: true, isCompletedSection: false, tasks: overdue))
            }
            let dueToday = sortActive(base.filter { !$0.isCompleted && $0.isDueToday })
            if !dueToday.isEmpty {
                sections.append(TaskDateSection(id: "today", title: sectionTitle(for: today), isOverdue: false, isCompletedSection: false, tasks: dueToday))
            }
            let doneToday = base.filter { $0.isCompleted && cal.isDateInToday($0.completedAt ?? $0.effectiveDueDate) }
                .sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
            if !doneToday.isEmpty {
                sections.append(TaskDateSection(id: "done-today", title: "COMPLETED TODAY", isOverdue: false, isCompletedSection: true, tasks: doneToday))
            }

        case .upcoming:
            let upcoming = base.filter {
                guard !$0.isCompleted else { return false }
                let d = cal.startOfDay(for: $0.effectiveDueDate)
                return d > today && d <= next7
            }
            let grouped = Dictionary(grouping: upcoming) { cal.startOfDay(for: $0.effectiveDueDate) }
            for day in grouped.keys.sorted() {
                if let items = grouped[day] {
                    sections.append(TaskDateSection(id: "day-\(day.timeIntervalSince1970)", title: sectionTitle(for: day), isOverdue: false, isCompletedSection: false, tasks: sortActive(items)))
                }
            }

        case .byDate:
            let activeOnDay = sortActive(base.filter { !$0.isCompleted && cal.isDate($0.effectiveDueDate, inSameDayAs: pickedDate) })
            if !activeOnDay.isEmpty {
                sections.append(TaskDateSection(id: "picked-active", title: sectionTitle(for: pickedDate), isOverdue: cal.startOfDay(for: pickedDate) < today, isCompletedSection: false, tasks: activeOnDay))
            }
            let doneOnDay = base.filter { $0.isCompleted && cal.isDate($0.effectiveDueDate, inSameDayAs: pickedDate) }
            if !doneOnDay.isEmpty {
                sections.append(TaskDateSection(id: "picked-done", title: "COMPLETED", isOverdue: false, isCompletedSection: true, tasks: doneOnDay))
            }

        case .all:
            let overdue = sortActive(base.filter { !$0.isCompleted && $0.isOverdue })
            if !overdue.isEmpty {
                sections.append(TaskDateSection(id: "all-overdue", title: "OVERDUE", isOverdue: true, isCompletedSection: false, tasks: overdue))
            }
            let activeNonOverdue = base.filter { !$0.isCompleted && !$0.isOverdue }
            let grouped = Dictionary(grouping: activeNonOverdue) { cal.startOfDay(for: $0.effectiveDueDate) }
            for day in grouped.keys.sorted() {
                if let items = grouped[day] {
                    sections.append(TaskDateSection(id: "all-\(day.timeIntervalSince1970)", title: sectionTitle(for: day), isOverdue: false, isCompletedSection: false, tasks: sortActive(items)))
                }
            }
            let completed = base.filter { $0.isCompleted }.sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
            if !completed.isEmpty {
                sections.append(TaskDateSection(id: "all-done", title: "COMPLETED", isOverdue: false, isCompletedSection: true, tasks: completed))
            }

        case .done:
            let completed = base.filter { $0.isCompleted }
            let grouped = Dictionary(grouping: completed) { cal.startOfDay(for: $0.completedAt ?? $0.effectiveDueDate) }
            for day in grouped.keys.sorted(by: >) {
                if let items = grouped[day] {
                    let sorted = items.sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
                    sections.append(TaskDateSection(id: "done-\(day.timeIntervalSince1970)", title: "DONE · \(sectionTitle(for: day))", isOverdue: false, isCompletedSection: true, tasks: sorted))
                }
            }
        }

        return sections
    }

    func cycleTaskPriority(id: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[idx].priority = tasks[idx].effectivePriority.next
        saveTasks()
    }

    func renameTask(id: UUID, newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[idx].title = trimmed
        saveTasks()
    }

    func selectTask(id: UUID?) {
        activeTaskID = id
    }

    func addCustomTag(_ rawTag: String) {
        let trimmed = rawTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !customTags.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            customTags.append(trimmed)
            saveTags()
        }
    }

    func removeCustomTag(_ tag: String) {
        customTags.removeAll { $0 == tag }
        for i in tasks.indices where tasks[i].tag == tag {
            tasks[i].tag = ""
        }
        saveTags()
        saveTasks()
    }

    func renameCustomTag(from oldTag: String, to newRawTag: String) {
        let trimmed = newRawTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, oldTag != trimmed else { return }
        if let idx = customTags.firstIndex(of: oldTag) {
            if customTags.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                customTags.remove(at: idx)
            } else {
                customTags[idx] = trimmed
            }
        }
        for i in tasks.indices where tasks[i].tag == oldTag {
            tasks[i].tag = trimmed
        }
        for i in sessions.indices where sessions[i].tag == oldTag {
            sessions[i].tag = trimmed
        }
        saveTags()
        saveTasks()
        saveSessions()
    }

    func toggleTaskCompletion(id: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[idx].isCompleted.toggle()
        tasks[idx].completedAt = tasks[idx].isCompleted ? Date() : nil
        if tasks[idx].isCompleted && activeTaskID == id {
            activeTaskID = pendingTasks.first?.id
        } else if !tasks[idx].isCompleted && activeTaskID == nil {
            activeTaskID = id
        }
        let updated = tasks[idx]
        saveTasks()
        onTaskToggled?(updated)
    }

    func deleteTask(id: UUID) {
        tasks.removeAll { $0.id == id }
        if activeTaskID == id {
            activeTaskID = tasks.first(where: { !$0.isCompleted })?.id
        }
        saveTasks()
    }

    func recordSession(
        startedAt: Date,
        endedAt: Date = Date(),
        plannedMinutes: Int,
        actualSeconds: Int,
        tag: String,
        completed: Bool,
        taskID: UUID? = nil,
        taskTitle: String? = nil
    ) {
        if !completed && actualSeconds < 15 {
            return
        }
        let session = StudySession(
            id: UUID(),
            startedAt: startedAt,
            endedAt: endedAt,
            plannedMinutes: plannedMinutes,
            actualSeconds: max(1, actualSeconds),
            tag: tag,
            status: completed ? .completed : .withered,
            species: TreeSpecies.forMinutes(completed ? plannedMinutes : max(1, actualSeconds / 60)),
            taskID: taskID,
            taskTitle: taskTitle,
            isManual: false
        )
        sessions.insert(session, at: 0)
        sessions.sort { $0.startedAt > $1.startedAt }
        saveSessions()

        if completed, let taskID, let idx = tasks.firstIndex(where: { $0.id == taskID }) {
            tasks[idx].completedSessions += 1
            tasks[idx].focusedMinutes += max(1, actualSeconds / 60)
            saveTasks()
        }
    }

    func addCustomSession(
        startedAt: Date,
        minutes: Int,
        tag: String,
        taskTitle: String,
        completed: Bool
    ) {
        let clampedMins = max(1, min(999, minutes))
        let secs = clampedMins * 60
        let session = StudySession(
            id: UUID(),
            startedAt: startedAt,
            endedAt: startedAt.addingTimeInterval(Double(secs)),
            plannedMinutes: clampedMins,
            actualSeconds: secs,
            tag: tag,
            status: completed ? .completed : .withered,
            species: TreeSpecies.forMinutes(clampedMins),
            taskID: nil,
            taskTitle: taskTitle.isEmpty ? nil : taskTitle,
            isManual: true
        )
        if !tag.isEmpty {
            addCustomTag(tag)
        }
        sessions.insert(session, at: 0)
        sessions.sort { $0.startedAt > $1.startedAt }
        saveSessions()
    }

    func updateSession(
        id: UUID,
        startedAt: Date,
        actualMinutes: Int,
        tag: String,
        taskTitle: String,
        completed: Bool
    ) {
        guard let idx = sessions.firstIndex(where: { $0.id == id }) else { return }
        let linkedTaskID = sessions[idx].taskID
        let clampedMins = max(1, min(999, actualMinutes))
        sessions[idx].startedAt = startedAt
        sessions[idx].endedAt = startedAt.addingTimeInterval(Double(clampedMins * 60))
        sessions[idx].plannedMinutes = clampedMins
        sessions[idx].actualSeconds = clampedMins * 60
        sessions[idx].tag = tag
        sessions[idx].taskTitle = taskTitle.isEmpty ? nil : taskTitle
        sessions[idx].status = completed ? .completed : .withered
        sessions[idx].species = TreeSpecies.forMinutes(clampedMins)
        if !tag.isEmpty {
            addCustomTag(tag)
        }
        sessions.sort { $0.startedAt > $1.startedAt }
        saveSessions()
        if let linkedTaskID {
            recalculateTaskStats(for: linkedTaskID)
        }
    }

    func deleteSession(id: UUID) {
        let linkedTaskID = sessions.first(where: { $0.id == id })?.taskID
        sessions.removeAll { $0.id == id }
        saveSessions()
        if let linkedTaskID {
            recalculateTaskStats(for: linkedTaskID)
        }
    }

    private func recalculateTaskStats(for taskID: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskID }) else { return }
        let completedForTask = sessions.filter { $0.taskID == taskID && $0.status == .completed }
        tasks[idx].completedSessions = completedForTask.count
        tasks[idx].focusedMinutes = completedForTask.reduce(0) { $0 + $1.actualMinutes }
        saveTasks()
    }

    func filteredSessions(for range: ForestRange) -> [StudySession] {
        let cal = Calendar.current
        let now = Date()
        switch range {
        case .today:
            return sessions.filter { cal.isDateInToday($0.startedAt) }
        case .week:
            guard let start = cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now)) else {
                return sessions
            }
            return sessions.filter { $0.startedAt >= start }
        case .month:
            guard let start = cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: now)) else {
                return sessions
            }
            return sessions.filter { $0.startedAt >= start }
        case .year:
            guard let start = cal.date(byAdding: .day, value: -364, to: cal.startOfDay(for: now)) else {
                return sessions
            }
            return sessions.filter { $0.startedAt >= start }
        case .all:
            return sessions
        }
    }

    var todayCompletedCount: Int {
        let cal = Calendar.current
        return sessions.filter { cal.isDateInToday($0.startedAt) && $0.status == .completed }.count
    }

    var todayFocusSeconds: Int {
        let cal = Calendar.current
        return sessions
            .filter { cal.isDateInToday($0.startedAt) && $0.status == .completed }
            .reduce(0) { $0 + $1.actualSeconds }
    }

    var todayFormattedDuration: String {
        Self.formatDuration(seconds: todayFocusSeconds)
    }

    func sessions(on date: Date) -> [StudySession] {
        let cal = Calendar.current
        return sessions.filter { cal.isDate($0.startedAt, inSameDayAs: date) }
    }

    func completedSessions(on date: Date) -> [StudySession] {
        sessions(on: date).filter { $0.status == .completed }
    }

    func focusSeconds(on date: Date) -> Int {
        completedSessions(on: date).reduce(0) { $0 + $1.actualSeconds }
    }

    func focusDeltaMinutesVsPreviousDay(for date: Date) -> Int {
        let cal = Calendar.current
        guard let prevDay = cal.date(byAdding: .day, value: -1, to: date) else { return 0 }
        let currentMins = focusSeconds(on: date) / 60
        let prevMins = focusSeconds(on: prevDay) / 60
        return currentMins - prevMins
    }

    func last7Days(endingOn date: Date) -> [DayBucket] {
        dayBuckets(days: 7, format: "EEE", endingOn: date)
    }

    func tagBreakdown(on date: Date) -> [(tag: String, minutes: Int)] {
        let list = completedSessions(on: date)
        var map: [String: Int] = [:]
        for s in list {
            let key = s.tag.isEmpty ? "Untagged" : s.tag
            map[key, default: 0] += s.actualMinutes
        }
        return map.map { ($0.key, $0.value) }.sorted { $0.minutes > $1.minutes }
    }

    var totalCompletedTrees: Int {
        sessions.filter { $0.status == .completed }.count
    }

    var totalFocusSeconds: Int {
        sessions.filter { $0.status == .completed }.reduce(0) { $0 + $1.actualSeconds }
    }

    var completionRatePercent: Int {
        guard !sessions.isEmpty else { return 100 }
        let completed = sessions.filter { $0.status == .completed }.count
        return Int((Double(completed) / Double(sessions.count) * 100).rounded())
    }

    var currentStreakDays: Int {
        let cal = Calendar.current
        let completedDays = Set(
            sessions
                .filter { $0.status == .completed }
                .map { cal.startOfDay(for: $0.startedAt) }
        )
        guard !completedDays.isEmpty else { return 0 }

        var checkDay = cal.startOfDay(for: Date())
        if !completedDays.contains(checkDay) {
            guard let yesterday = cal.date(byAdding: .day, value: -1, to: checkDay),
                  completedDays.contains(yesterday) else {
                return 0
            }
            checkDay = yesterday
        }

        var streak = 0
        while completedDays.contains(checkDay) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: checkDay) else { break }
            checkDay = prev
        }
        return streak
    }

    struct DayBucket: Identifiable {
        let id: Date
        let label: String
        let minutes: Int
    }

    var last7Days: [DayBucket] {
        dayBuckets(days: 7, format: "EEE")
    }

    var last30Days: [DayBucket] {
        dayBuckets(days: 30, format: "d")
    }

    private func dayBuckets(days: Int, format: String, endingOn anchorDate: Date = Date()) -> [DayBucket] {
        let cal = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = format
        let endDay = cal.startOfDay(for: anchorDate)

        var totalsByDay: [Date: Int] = [:]
        for s in sessions where s.status == .completed {
            let day = cal.startOfDay(for: s.startedAt)
            totalsByDay[day, default: 0] += s.actualSeconds
        }

        return (0..<days).reversed().compactMap { offset -> DayBucket? in
            guard let day = cal.date(byAdding: .day, value: -offset, to: endDay) else { return nil }
            let secs = totalsByDay[day] ?? 0
            return DayBucket(id: day, label: formatter.string(from: day), minutes: secs / 60)
        }
    }

    struct HeatmapCell: Identifiable {
        let id: Date
        let minutes: Int
    }

    var yearlyHeatmapWeeks: [[HeatmapCell]] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var totalsByDay: [Date: Int] = [:]
        for s in sessions where s.status == .completed {
            let day = cal.startOfDay(for: s.startedAt)
            totalsByDay[day, default: 0] += s.actualSeconds
        }

        // 52 weeks (364 days)
        let totalDays = 52 * 7
        var weeks: [[HeatmapCell]] = []
        var currentWeek: [HeatmapCell] = []
        for offset in (0..<totalDays).reversed() {
            if let day = cal.date(byAdding: .day, value: -offset, to: today) {
                let mins = (totalsByDay[day] ?? 0) / 60
                currentWeek.append(HeatmapCell(id: day, minutes: mins))
                if currentWeek.count == 7 {
                    weeks.append(currentWeek)
                    currentWeek = []
                }
            }
        }
        if !currentWeek.isEmpty {
            weeks.append(currentWeek)
        }
        return weeks
    }

    func tagBreakdown(for range: ForestRange) -> [(tag: String, minutes: Int)] {
        let list = filteredSessions(for: range).filter { $0.status == .completed }
        var map: [String: Int] = [:]
        for s in list {
            let key = s.tag.isEmpty ? "Untagged" : s.tag
            map[key, default: 0] += s.actualMinutes
        }
        return map.map { ($0.key, $0.value) }.sorted { $0.minutes > $1.minutes }
    }

    static func formatDuration(seconds: Int) -> String {
        let mins = seconds / 60
        let hours = mins / 60
        let remMins = mins % 60
        if hours > 0 {
            return "\(hours)h \(remMins)m"
        }
        return "\(mins)m"
    }

    func exportCSV() -> String {
        var lines = ["Date,Start Time,Duration (min),Planned (min),Tag,Task,Status,Tree,Source"]
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        let tf = DateFormatter()
        tf.dateFormat = "HH:mm"
        for s in sessions {
            let escapedTask = (s.taskTitle ?? "").replacingOccurrences(of: "\"", with: "\"\"")
            let row = [
                df.string(from: s.startedAt),
                tf.string(from: s.startedAt),
                "\(s.actualMinutes)",
                "\(s.plannedMinutes)",
                s.tag,
                "\"\(escapedTask)\"",
                s.status.rawValue,
                s.species.label,
                (s.isManual ?? false) ? "Manual" : "Timer"
            ].joined(separator: ",")
            lines.append(row)
        }
        return lines.joined(separator: "\n")
    }

    private struct FullBackupPayload: Codable {
        let sessions: [StudySession]
        let tasks: [StudyTask]
        let customTags: [String]
    }

    func exportJSONData() -> Data? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let payload = FullBackupPayload(sessions: sessions, tasks: tasks, customTags: customTags)
        return try? encoder.encode(payload)
    }

    func importSessions(from url: URL) -> Int {
        guard let data = try? Data(contentsOf: url) else { return 0 }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        if let full = try? decoder.decode(FullBackupPayload.self, from: data) {
            let existingSessionIDs = Set(sessions.map(\.id))
            let newSessions = full.sessions.filter { !existingSessionIDs.contains($0.id) }
            sessions.append(contentsOf: newSessions)
            sessions.sort { $0.startedAt > $1.startedAt }

            let existingTaskIDs = Set(tasks.map(\.id))
            let newTasks = full.tasks.filter { !existingTaskIDs.contains($0.id) }
            tasks.append(contentsOf: newTasks)

            for tag in full.customTags {
                if !customTags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) {
                    customTags.append(tag)
                }
            }

            saveSessions()
            saveTasks()
            saveTags()
            return newSessions.count + newTasks.count
        }

        if let decoded = try? decoder.decode([StudySession].self, from: data) {
            let existingIDs = Set(sessions.map(\.id))
            let newItems = decoded.filter { !existingIDs.contains($0.id) }
            sessions.append(contentsOf: newItems)
            sessions.sort { $0.startedAt > $1.startedAt }
            saveSessions()
            return newItems.count
        }
        return 0
    }

    private func load() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: sessionsURL),
           let decoded = try? decoder.decode([StudySession].self, from: data) {
            sessions = decoded
        }
        if let data = try? Data(contentsOf: tasksURL),
           let decoded = try? decoder.decode([StudyTask].self, from: data) {
            tasks = decoded
            activeTaskID = tasks.first(where: { !$0.isCompleted })?.id
        }
        if let data = try? Data(contentsOf: tagsURL),
           let decoded = try? JSONDecoder().decode([String].self, from: data) {
            customTags = decoded
        }
    }

    private func saveSessions() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(sessions) {
            try? data.write(to: sessionsURL, options: .atomic)
        }
    }

    private func saveTasks() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(tasks) {
            try? data.write(to: tasksURL, options: .atomic)
        }
    }

    private func saveTags() {
        if let data = try? JSONEncoder().encode(customTags) {
            try? data.write(to: tagsURL, options: .atomic)
        }
    }
}
