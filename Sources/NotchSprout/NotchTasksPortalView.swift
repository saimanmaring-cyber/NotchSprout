import SwiftUI

/// Design 3 — Subject-Grouped Study Board
/// - Organizes tasks cleanly under collapsible, color-coded Subject Tag cards (Polity, Economy, CSAT, General, etc.)
/// - Each subject card has its own mini progress bar, completion count, and 1-tap "+ Add to Subject" button
/// - Top Subject Strip lets you jump to any single subject or view All Subjects at once
/// - Hover-reveal Play / Priority / Rename / Delete actions keep every subject card calm and scannable
struct NotchTasksPortalView: View {
    var viewModel: TimerViewModel

    private var store: StudyStore { viewModel.studyStore }

    private let limeAccent = Color(red: 0.56, green: 0.92, blue: 0.34)
    private let amberAccent = Color(red: 1.0, green: 0.78, blue: 0.28)
    private let coralAccent = Color(red: 1.0, green: 0.42, blue: 0.38)

    private var activeFilter: String {
        let raw = viewModel.notchTaskFilter
        if raw == "Daily" || raw == "Today" { return "Today" }
        if raw == "Active" || raw == "Upcoming" { return "Upcoming" }
        if raw == "Done" { return "Done" }
        if raw == "All" { return "All" }
        return "Today"
    }

    private var shouldShowQuickAddOptions: Bool {
        viewModel.isQuickAddOptionsExpanded
            || !viewModel.newTaskText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private struct SubjectGroup: Identifiable {
        let id: String
        let tagName: String
        let displayTitle: String
        let tasks: [StudyTask]
        let completedCount: Int
        let pendingCount: Int
    }

    var body: some View {
        let cal = Calendar.current
        let todayPending = store.pendingTasks.filter { $0.isDueToday || $0.isOverdue }
        let todayCompleted = store.completedTasks.filter { cal.isDateInToday($0.completedAt ?? $0.effectiveDueDate) }
        let upcomingPending = store.pendingTasks.filter { !$0.isDueToday && !$0.isOverdue }

        let todayTotal = todayPending.count + todayCompleted.count
        let todayRatio: Double = todayTotal > 0 ? Double(todayCompleted.count) / Double(todayTotal) : 0

        let scopedTasks: [StudyTask] = {
            switch activeFilter {
            case "Today":
                return todayPending + todayCompleted
            case "Upcoming":
                return upcomingPending
            case "Done":
                return store.completedTasks
            default:
                return store.pendingTasks + store.completedTasks
            }
        }()

        let visibleGroups = buildSubjectGroups(from: scopedTasks)

        VStack(alignment: .leading, spacing: 7) {
            // 1. HEADER: Time Filter Pills + Today Completion Ring
            HStack(spacing: 4) {
                HStack(spacing: 2) {
                    filterPill("Today", count: todayPending.count)
                    filterPill("Upcoming", count: upcomingPending.count)
                    filterPill("Done", count: store.completedTasks.count)
                    filterPill("All", count: store.pendingTasks.count + store.completedTasks.count)
                }
                .padding(2)
                .background(Color.white.opacity(0.055), in: Capsule())

                Spacer(minLength: 4)

                HStack(spacing: 5) {
                    if todayTotal > 0 {
                        ZStack {
                            Circle()
                                .stroke(Color.white.opacity(0.14), lineWidth: 1.8)
                            Circle()
                                .trim(from: 0, to: todayRatio)
                                .stroke(limeAccent, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .frame(width: 12, height: 12)

                        Text("\(todayCompleted.count)/\(todayTotal) today")
                            .font(.system(size: 8.4, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.66))
                    } else {
                        Text(todayDateString)
                            .font(.system(size: 8.6, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
            }

            // 2. SUBJECT STRIP (All Subjects + Color-Coded Subject Pills + Safe +Tag Creator)
            subjectStrip(scopedTasks: scopedTasks)

            // 3. COMPACT QUICK-ADD BAR (Auto-targets selected subject!)
            quickAddSubjectBar

            // Inline Rename Bar
            if viewModel.isRenamingInlineTask, let active = store.activeTask {
                inlineRenameBar(for: active)
            }

            // 4. SUBJECT-GROUPED COLLAPSIBLE BOARD
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 7) {
                    if visibleGroups.isEmpty {
                        emptyStateCard(
                            viewModel.isFilteringTasksByTag && !viewModel.selectedTag.isEmpty
                                ? "No tasks under #\(viewModel.selectedTag) yet — add one above"
                                : "No tasks in this view — add your first study goal above"
                        )
                    } else {
                        ForEach(visibleGroups) { group in
                            subjectGroupCard(group)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .frame(height: listScrollHeight)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
    }

    private var listScrollHeight: CGFloat {
        var h: CGFloat = 250
        if shouldShowQuickAddOptions { h -= 28 }
        if viewModel.isRenamingInlineTask { h -= 32 }
        return max(168, h)
    }

    // MARK: - Subject Strip

    private func subjectStrip(scopedTasks: [StudyTask]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4.5) {
                let showingAll = !viewModel.isFilteringTasksByTag || viewModel.selectedTag.isEmpty
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        viewModel.isFilteringTasksByTag = false
                    }
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.system(size: 7.5))
                        Text("All Subjects")
                            .font(.system(size: 8.5, weight: showingAll ? .bold : .medium, design: .rounded))
                    }
                    .foregroundStyle(showingAll ? .black : .white.opacity(0.68))
                    .padding(.horizontal, 7.5)
                    .padding(.vertical, 3.2)
                    .background(showingAll ? Color.white.opacity(0.92) : Color.white.opacity(0.07), in: Capsule())
                }
                .buttonStyle(.plain)

                ForEach(store.customTags, id: \.self) { tag in
                    let isSelected = viewModel.isFilteringTasksByTag && viewModel.selectedTag == tag
                    let accent = subjectColor(for: tag)
                    let pendingInTag = scopedTasks.filter { $0.tag == tag && !$0.isCompleted }.count

                    Button {
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                            if isSelected {
                                viewModel.isFilteringTasksByTag = false
                            } else {
                                viewModel.selectedTag = tag
                                viewModel.isFilteringTasksByTag = true
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(isSelected ? .black.opacity(0.7) : accent)
                                .frame(width: 5.5, height: 5.5)
                            Text(tag)
                                .font(.system(size: 8.5, weight: isSelected ? .bold : .medium, design: .rounded))
                            if pendingInTag > 0 {
                                Text("\(pendingInTag)")
                                    .font(.system(size: 7.6, weight: .bold, design: .monospaced))
                                    .foregroundStyle(isSelected ? .black.opacity(0.65) : .white.opacity(0.45))
                            }
                        }
                        .foregroundStyle(isSelected ? .black : .white.opacity(0.80))
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 3.2)
                        .background(
                            isSelected ? accent : accent.opacity(0.12),
                            in: Capsule()
                        )
                        .overlay(
                            Capsule().strokeBorder(accent.opacity(isSelected ? 0 : 0.28), lineWidth: 0.65)
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Rename Subject") {
                            viewModel.startRenamingTag(tag)
                        }
                        Divider()
                        Button("Delete Subject", role: .destructive) {
                            viewModel.deleteTag(tag)
                        }
                    }
                }

                // Inline + Subject creator
                if viewModel.isAddingInlineTag {
                    HStack(spacing: 3.5) {
                        TextField(
                            viewModel.renamingTagOriginal != nil ? "Rename..." : "New subject...",
                            text: Binding(
                                get: { viewModel.newTagTitle },
                                set: { viewModel.newTagTitle = $0 }
                            )
                        )
                        .textFieldStyle(.plain)
                        .font(.system(size: 8.6, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 68)
                        .onSubmit { viewModel.addTagFromInput() }

                        Button { viewModel.addTagFromInput() } label: {
                            Image(systemName: "checkmark")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(limeAccent)
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.isAddingInlineTag = false
                            viewModel.renamingTagOriginal = nil
                            viewModel.newTagTitle = ""
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.13), in: Capsule())
                } else {
                    Button {
                        viewModel.renamingTagOriginal = nil
                        viewModel.newTagTitle = ""
                        viewModel.isAddingInlineTag = true
                    } label: {
                        HStack(spacing: 2.5) {
                            Image(systemName: "plus")
                                .font(.system(size: 7.4, weight: .bold))
                            Text("Subject")
                                .font(.system(size: 8.3, weight: .medium, design: .rounded))
                        }
                        .foregroundStyle(.white.opacity(0.58))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.2)
                        .background(Color.white.opacity(0.065), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }
    }

    // MARK: - Quick-Add Bar

    private var quickAddSubjectBar: some View {
        let targetSubject = viewModel.selectedTag
        let accent = targetSubject.isEmpty ? limeAccent : subjectColor(for: targetSubject)

        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 7) {
                Circle()
                    .fill(accent)
                    .frame(width: 7, height: 7)

                TextField(
                    targetSubject.isEmpty
                        ? "Add task to General & press Enter..."
                        : "Add task to \(targetSubject) & press Enter...",
                    text: Binding(
                        get: { viewModel.newTaskText },
                        set: { viewModel.newTaskText = $0 }
                    )
                )
                .textFieldStyle(.plain)
                .font(.system(size: 10.8, design: .rounded))
                .foregroundStyle(.white.opacity(0.94))
                .onSubmit {
                    submitNewTask()
                }

                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        viewModel.isQuickAddOptionsExpanded.toggle()
                    }
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 9.2, weight: .semibold))
                        .foregroundStyle(shouldShowQuickAddOptions ? accent : .white.opacity(0.45))
                        .frame(width: 22, height: 20)
                        .background(Color.white.opacity(shouldShowQuickAddOptions ? 0.11 : 0.05), in: Capsule())
                }
                .buttonStyle(.plain)
                .help("Due date & session count")

                if !viewModel.newTaskText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button("Add") {
                        submitNewTask()
                    }
                    .font(.system(size: 9.2, weight: .bold, design: .rounded))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8.5)
                    .padding(.vertical, 3)
                    .background(accent, in: Capsule())
                    .buttonStyle(.plain)
                }
            }

            if shouldShowQuickAddOptions {
                HStack(spacing: 8) {
                    HStack(spacing: 3) {
                        dueChip("Today", preset: 0)
                        dueChip("Tmrw", preset: 1)
                        dueChip("Next Wk", preset: 2)
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 3) {
                        ForEach([1, 2, 3, 4], id: \.self) { count in
                            let active = viewModel.quickAddTargetSessions == count
                            Button {
                                viewModel.quickAddTargetSessions = count
                            } label: {
                                Text("\(count)×")
                                    .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                                    .foregroundStyle(active ? .black : .white.opacity(0.58))
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 2)
                                    .background(active ? Color.white.opacity(0.92) : Color.white.opacity(0.07), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 9.5)
                .fill(Color.white.opacity(0.055))
                .overlay(RoundedRectangle(cornerRadius: 9.5).strokeBorder(accent.opacity(0.22), lineWidth: 0.75))
        )
        .animation(.spring(response: 0.25, dampingFraction: 0.86), value: shouldShowQuickAddOptions)
    }

    // MARK: - Subject Group Card

    private func subjectGroupCard(_ group: SubjectGroup) -> some View {
        let accent = group.tagName.isEmpty ? Color.white.opacity(0.65) : subjectColor(for: group.tagName)
        let isCollapsed = viewModel.collapsedTaskTagGroups.contains(group.id)
        let total = group.tasks.count
        let ratio = total > 0 ? Double(group.completedCount) / Double(total) : 0

        return VStack(alignment: .leading, spacing: 5) {
            // Card Header
            HStack(spacing: 6) {
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.84)) {
                        if isCollapsed {
                            viewModel.collapsedTaskTagGroups.remove(group.id)
                        } else {
                            viewModel.collapsedTaskTagGroups.insert(group.id)
                        }
                    }
                } label: {
                    HStack(spacing: 5.5) {
                        Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                            .font(.system(size: 8.0, weight: .bold))
                            .foregroundStyle(.white.opacity(0.45))
                            .frame(width: 10)

                        Circle()
                            .fill(accent)
                            .frame(width: 6.5, height: 6.5)

                        Text(group.displayTitle)
                            .font(.system(size: 10.0, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))

                        Text("\(group.completedCount)/\(total)")
                            .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.44))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                // Mini subject progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.08))
                        Capsule()
                            .fill(accent.opacity(0.85))
                            .frame(width: max(ratio > 0 ? 4 : 0, geo.size.width * ratio))
                    }
                }
                .frame(width: 44, height: 3)

                Spacer(minLength: 4)

                // 1-tap "+ Add to this subject" button
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                        viewModel.selectedTag = group.tagName
                        viewModel.isQuickAddOptionsExpanded = true
                        viewModel.collapsedTaskTagGroups.remove(group.id)
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(accent)
                        .frame(width: 18, height: 18)
                        .background(accent.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Add task to \(group.displayTitle)")
            }
            .padding(.horizontal, 9)
            .padding(.top, 7)
            .padding(.bottom, isCollapsed ? 7 : 2)

            // Tasks inside this Subject Card
            if !isCollapsed {
                VStack(spacing: 3.5) {
                    ForEach(group.tasks) { task in
                        subjectTaskRow(task, subjectAccent: accent)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.bottom, 6)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 11)
                .fill(Color.white.opacity(0.036))
                .overlay(
                    RoundedRectangle(cornerRadius: 11)
                        .strokeBorder(accent.opacity(0.18), lineWidth: 0.8)
                )
        )
    }

    private func subjectTaskRow(_ task: StudyTask, subjectAccent: Color) -> some View {
        let isActive = (store.activeTaskID == task.id && !task.isCompleted)
        let isHovered = (viewModel.hoveredTaskID == task.id)
        let isRunningThisTask = isActive && viewModel.state == .running && !viewModel.isBreakMode

        return HStack(spacing: 4) {
            // Checkbox with generous 28x28 clickable target
            Button {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                    store.toggleTaskCompletion(id: task.id)
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(task.isCompleted ? limeAccent : Color.white.opacity(0.06))
                        .frame(width: 16, height: 16)
                        .overlay(
                            Circle().strokeBorder(
                                task.isCompleted ? limeAccent : (isActive ? subjectAccent : Color.white.opacity(0.36)),
                                lineWidth: 1.5
                            )
                        )
                    if task.isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.black)
                    }
                }
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Title + session dots
            Button {
                if !task.isCompleted {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                        store.selectTask(id: task.id)
                        if !task.tag.isEmpty {
                            viewModel.selectedTag = task.tag
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(task.title)
                        .font(.system(size: 10.6, weight: isActive ? .semibold : .regular, design: .rounded))
                        .strikethrough(task.isCompleted, color: .white.opacity(0.35))
                        .foregroundStyle(task.isCompleted ? .white.opacity(0.36) : .white.opacity(0.90))
                        .lineLimit(1)

                    if isActive {
                        Text(isRunningThisTask ? "LIVE" : "ACTIVE")
                            .font(.system(size: 7.0, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 4.5)
                            .padding(.vertical, 1)
                            .background(isRunningThisTask ? limeAccent : subjectAccent, in: Capsule())
                    }

                    Spacer(minLength: 4)

                    // Compact session dots
                    let safeTarget = max(1, min(5, task.targetSessions))
                    HStack(spacing: 2.5) {
                        ForEach(0..<safeTarget, id: \.self) { idx in
                            Circle()
                                .fill(idx < task.completedSessions ? subjectAccent : Color.white.opacity(0.15))
                                .frame(width: 4, height: 4)
                        }
                    }

                    if task.isOverdue && !task.isCompleted {
                        Text("Overdue")
                            .font(.system(size: 7.4, weight: .bold, design: .rounded))
                            .foregroundStyle(amberAccent)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Hover-reveal controls
            if isHovered {
                HStack(spacing: 2.5) {
                    if !task.isCompleted {
                        Button {
                            startOrPauseTask(task)
                        } label: {
                            Image(systemName: isRunningThisTask ? "pause.fill" : "play.fill")
                                .font(.system(size: 8.2, weight: .bold))
                                .foregroundStyle(isRunningThisTask ? .black : limeAccent)
                                .frame(width: 19, height: 19)
                                .background(isRunningThisTask ? limeAccent : limeAccent.opacity(0.16), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            store.cycleTaskPriority(id: task.id)
                        } label: {
                            Image(systemName: "flag.fill")
                                .font(.system(size: 7.8))
                                .foregroundStyle(task.effectivePriority == .high ? coralAccent : amberAccent.opacity(0.7))
                                .frame(width: 18, height: 18)
                        }
                        .buttonStyle(.plain)

                        Button {
                            store.selectTask(id: task.id)
                            viewModel.renameTaskText = task.title
                            viewModel.isRenamingInlineTask = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 8.2))
                                .foregroundStyle(.white.opacity(0.58))
                                .frame(width: 18, height: 18)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) {
                            if viewModel.hoveredTaskID == task.id {
                                viewModel.hoveredTaskID = nil
                            }
                            store.deleteTask(id: task.id)
                        }
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 8.2))
                            .foregroundStyle(.white.opacity(0.46))
                            .frame(width: 18, height: 18)
                    }
                    .buttonStyle(.plain)
                }
                .transition(.opacity)
            } else if !task.isCompleted && task.effectivePriority == .high {
                Circle()
                    .fill(coralAccent)
                    .frame(width: 5, height: 5)
            }
        }
        .padding(.leading, 2)
        .padding(.trailing, 7)
        .padding(.vertical, 2.5)
        .background(
            RoundedRectangle(cornerRadius: 7.5)
                .fill(isActive ? subjectAccent.opacity(0.11) : (isHovered ? Color.white.opacity(0.06) : Color.clear))
        )
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.13)) {
                if hovering {
                    viewModel.hoveredTaskID = task.id
                } else if viewModel.hoveredTaskID == task.id {
                    viewModel.hoveredTaskID = nil
                }
            }
        }
    }

    // MARK: - Grouping & Helpers

    private func buildSubjectGroups(from tasks: [StudyTask]) -> [SubjectGroup] {
        let filtered: [StudyTask]
        if viewModel.isFilteringTasksByTag && !viewModel.selectedTag.isEmpty {
            filtered = tasks.filter { $0.tag == viewModel.selectedTag }
        } else {
            filtered = tasks
        }

        var bucket: [String: [StudyTask]] = [:]
        for task in filtered {
            bucket[task.tag, default: []].append(task)
        }

        // Order: customTags in user's order first, then any extra tags, then General ("") last
        var orderedKeys: [String] = []
        for tag in store.customTags where bucket[tag] != nil {
            orderedKeys.append(tag)
        }
        for key in bucket.keys.sorted() where !key.isEmpty && !orderedKeys.contains(key) {
            orderedKeys.append(key)
        }
        if bucket[""] != nil {
            orderedKeys.append("")
        }

        return orderedKeys.compactMap { key in
            guard let items = bucket[key], !items.isEmpty else { return nil }
            let sortedItems = items.sorted { lhs, rhs in
                if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
                if lhs.id == store.activeTaskID { return true }
                if rhs.id == store.activeTaskID { return false }
                return lhs.effectivePriority == .high && rhs.effectivePriority != .high
            }
            let doneCount = sortedItems.filter { $0.isCompleted }.count
            return SubjectGroup(
                id: key.isEmpty ? "__general__" : key,
                tagName: key,
                displayTitle: key.isEmpty ? "General" : key,
                tasks: sortedItems,
                completedCount: doneCount,
                pendingCount: sortedItems.count - doneCount
            )
        }
    }

    private func subjectColor(for tag: String) -> Color {
        let palette: [Color] = [
            Color(red: 0.56, green: 0.92, blue: 0.34), // Lime
            Color(red: 0.38, green: 0.84, blue: 0.98), // Sky
            Color(red: 0.98, green: 0.72, blue: 0.30), // Warm Amber
            Color(red: 0.74, green: 0.62, blue: 1.00), // Lavender
            Color(red: 1.00, green: 0.52, blue: 0.64), // Rose
            Color(red: 0.36, green: 0.90, blue: 0.72)  // Mint
        ]
        if let idx = store.customTags.firstIndex(of: tag) {
            return palette[idx % palette.count]
        }
        let hash = abs(tag.unicodeScalars.reduce(0) { $0 &+ Int($1.value) })
        return palette[hash % palette.count]
    }

    private func inlineRenameBar(for active: StudyTask) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "pencil")
                .font(.system(size: 9.8, weight: .semibold))
                .foregroundStyle(amberAccent)

            TextField(
                "Rename task...",
                text: Binding(
                    get: { viewModel.renameTaskText },
                    set: { viewModel.renameTaskText = $0 }
                )
            )
            .textFieldStyle(.plain)
            .font(.system(size: 10.6, design: .rounded))
            .foregroundStyle(.white)
            .onSubmit {
                store.renameTask(id: active.id, newTitle: viewModel.renameTaskText)
                viewModel.isRenamingInlineTask = false
            }

            Button("Save") {
                store.renameTask(id: active.id, newTitle: viewModel.renameTaskText)
                viewModel.isRenamingInlineTask = false
            }
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .foregroundStyle(.black)
            .padding(.horizontal, 8)
            .padding(.vertical, 2.5)
            .background(amberAccent, in: Capsule())
            .buttonStyle(.plain)

            Button {
                viewModel.isRenamingInlineTask = false
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(amberAccent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
    }

    private func filterPill(_ label: String, count: Int) -> some View {
        let selected = activeFilter == label
        return Button {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                viewModel.notchTaskFilter = label
            }
        } label: {
            HStack(spacing: 3.5) {
                Text(label)
                    .font(.system(size: 9.0, weight: selected ? .bold : .medium, design: .rounded))
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                        .foregroundStyle(selected ? .black.opacity(0.68) : .white.opacity(0.40))
                }
            }
            .foregroundStyle(selected ? .black : .white.opacity(0.70))
            .padding(.horizontal, 7.5)
            .padding(.vertical, 3.2)
            .background(selected ? Color.white.opacity(0.94) : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func dueChip(_ label: String, preset: Int) -> some View {
        let active = viewModel.quickAddDuePreset == preset
        return Button {
            viewModel.quickAddDuePreset = preset
        } label: {
            Text(label)
                .font(.system(size: 8.2, weight: active ? .bold : .medium, design: .rounded))
                .foregroundStyle(active ? .black : .white.opacity(0.58))
                .padding(.horizontal, 6.5)
                .padding(.vertical, 2)
                .background(active ? Color.white.opacity(0.92) : Color.white.opacity(0.07), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func emptyStateCard(_ message: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 16, weight: .light))
                .foregroundStyle(.white.opacity(0.28))
            Text(message)
                .font(.system(size: 10.2, design: .rounded))
                .foregroundStyle(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 136)
        .background(Color.white.opacity(0.028), in: RoundedRectangle(cornerRadius: 10))
    }

    private func startOrPauseTask(_ task: StudyTask) {
        let isSameActive = (store.activeTaskID == task.id)
        if isSameActive && viewModel.state == .running && !viewModel.isBreakMode {
            viewModel.pause()
        } else {
            store.selectTask(id: task.id)
            if !task.tag.isEmpty {
                viewModel.selectedTag = task.tag
            }
            if viewModel.isBreakMode {
                viewModel.setDuration(minutes: viewModel.lastFocusDurationMinutes, isBreak: false)
            }
            if viewModel.state != .running {
                viewModel.start()
            }
        }
    }

    private func submitNewTask() {
        let trimmed = viewModel.newTaskText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let dayOffset: Int = (viewModel.quickAddDuePreset == 1) ? 1 : (viewModel.quickAddDuePreset == 2 ? 7 : 0)
        let due = cal.date(byAdding: .day, value: dayOffset, to: today) ?? Date()

        store.addTask(
            title: trimmed,
            tag: viewModel.selectedTag,
            targetSessions: viewModel.quickAddTargetSessions,
            priority: .normal,
            dueDate: due
        )
        viewModel.newTaskText = ""
        withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
            viewModel.isQuickAddOptionsExpanded = false
        }
    }

    private var todayDateString: String {
        let f = DateFormatter()
        f.dateFormat = "EEE, d MMM"
        return f.string(from: Date())
    }
}
