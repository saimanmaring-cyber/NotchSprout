import SwiftUI

/// Ultra-compact, pure-black 3-Step Pre-Session Flow embedded directly inside the Notch:
/// Step 1: Select Tag -> Step 2: Select Task -> Step 3: Select Mood & Retro Track -> Start!
struct InlineNotchMoodPickerView: View {
    var viewModel: TimerViewModel

    var body: some View {
        let accent = viewModel.notchAccentTheme.color
        let step = viewModel.sessionSetupStep

        VStack(alignment: .leading, spacing: 8) {
            // Top 3-Step Flow Header Bar (tappable to jump to any step anytime)
            HStack(spacing: 5) {
                stepPill(index: 0, title: "1. Tag", filled: !viewModel.selectedTag.isEmpty, accent: accent)
                Image(systemName: "chevron.right")
                    .font(.system(size: 7.5, weight: .bold))
                    .foregroundStyle(.white.opacity(0.28))
                stepPill(index: 1, title: "2. Task", filled: viewModel.studyStore.activeTask != nil, accent: accent)
                Image(systemName: "chevron.right")
                    .font(.system(size: 7.5, weight: .bold))
                    .foregroundStyle(.white.opacity(0.28))
                stepPill(index: 2, title: "3. Music", filled: viewModel.soundEnabled && viewModel.ambientMode != .off, accent: accent)

                Spacer(minLength: 4)

                if step == 2 {
                    Button {
                        let mood = viewModel.selectedStudyMood
                        if !viewModel.isPreviewingMusic && viewModel.ambientMode == .off,
                           let first = mood.tracks.first {
                            viewModel.ambientMode = first
                            viewModel.soundEnabled = true
                        }
                        viewModel.isPreviewingMusic.toggle()
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: viewModel.isPreviewingMusic ? "stop.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 8.5))
                            Text(viewModel.isPreviewingMusic ? "Stop" : "Preview")
                                .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                        }
                        .foregroundStyle(accent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    viewModel.cancelMoodPicker()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.55))
                        .frame(width: 20, height: 20)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
            }

            // Active Step Content
            if step == 0 {
                tagSelectionStep(accent: accent)
            } else if step == 1 {
                taskSelectionStep(accent: accent)
            } else {
                musicSelectionStep(accent: accent)
            }

            // Compact Footer Row tailored to the active step
            footerRow(step: step, accent: accent)
        }
        .padding(.horizontal, 14)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .animation(.spring(response: 0.28, dampingFraction: 0.85), value: viewModel.sessionSetupStep)
    }

    // MARK: - Step Indicator Pill

    private func stepPill(index: Int, title: String, filled: Bool, accent: Color) -> some View {
        let isCurrent = (viewModel.sessionSetupStep == index)
        return Button {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                viewModel.sessionSetupStep = index
            }
        } label: {
            HStack(spacing: 3) {
                if filled && !isCurrent {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 8.0, weight: .bold))
                        .foregroundStyle(accent)
                }
                Text(title)
                    .font(.system(size: 8.8, weight: isCurrent ? .bold : .semibold, design: .monospaced))
                    .foregroundStyle(isCurrent ? .black : (filled ? .white.opacity(0.90) : .white.opacity(0.52)))
            }
            .padding(.horizontal, 7.5)
            .padding(.vertical, 3)
            .background(
                isCurrent ? accent : Color.white.opacity(filled ? 0.11 : 0.06),
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step 1: Select Tag

    private func tagSelectionStep(accent: Color) -> some View {
        let tags = viewModel.studyStore.customTags
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                TextField(
                    "+ Create & select a new tag...",
                    text: Binding(get: { viewModel.sessionSetupNewTagText }, set: { viewModel.sessionSetupNewTagText = $0 })
                )
                .textFieldStyle(.plain)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 7))
                .onSubmit {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        viewModel.addAndSelectPreSessionTag()
                    }
                }

                if !viewModel.sessionSetupNewTagText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                            viewModel.addAndSelectPreSessionTag()
                        }
                    } label: {
                        Text("Add")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(accent, in: RoundedRectangle(cornerRadius: 7))
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    // Quick "No Tag / General" option
                    let noTagSelected = viewModel.selectedTag.isEmpty
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                            viewModel.selectPreSessionTag("")
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "tag.slash")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(noTagSelected ? accent : .white.opacity(0.50))
                                .frame(width: 14)
                            Text("No Tag (General Focus)")
                                .font(.system(size: 10.2, weight: noTagSelected ? .bold : .medium, design: .monospaced))
                                .foregroundStyle(noTagSelected ? accent : .white.opacity(0.82))
                            Spacer()
                            Image(systemName: "arrow.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(
                            noTagSelected ? accent.opacity(0.14) : Color.white.opacity(0.05),
                            in: RoundedRectangle(cornerRadius: 7)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7)
                                .stroke(noTagSelected ? accent.opacity(0.50) : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    ForEach(tags, id: \.self) { tag in
                        let selected = (viewModel.selectedTag == tag)
                        let taskCount = viewModel.studyStore.tasks.filter { !$0.isCompleted && $0.tag == tag }.count
                        Button {
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                viewModel.selectPreSessionTag(tag)
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: selected ? "tag.fill" : "tag")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(selected ? accent : .white.opacity(0.55))
                                    .frame(width: 14)
                                Text(tag)
                                    .font(.system(size: 10.5, weight: selected ? .bold : .medium, design: .monospaced))
                                    .foregroundStyle(selected ? accent : .white.opacity(0.92))
                                    .lineLimit(1)
                                Spacer()
                                if taskCount > 0 {
                                    Text("\(taskCount) \(taskCount == 1 ? "task" : "tasks")")
                                        .font(.system(size: 8.8, design: .monospaced))
                                        .foregroundStyle(.white.opacity(0.45))
                                }
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(selected ? accent : .white.opacity(0.35))
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(
                                selected ? accent.opacity(0.16) : Color.white.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 7)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7)
                                    .stroke(selected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: 126)
        }
    }

    // MARK: - Step 2: Select Task (Filtered/Prioritized by Step 1 Tag)

    private func taskSelectionStep(accent: Color) -> some View {
        let openTasks = viewModel.studyStore.tasks.filter { !$0.isCompleted }
        let sortedTasks: [StudyTask] = {
            guard !viewModel.selectedTag.isEmpty else { return openTasks }
            let matching = openTasks.filter { $0.tag == viewModel.selectedTag }
            let others = openTasks.filter { $0.tag != viewModel.selectedTag }
            return matching + others
        }()
        let activeID = viewModel.studyStore.activeTaskID

        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                TextField(
                    viewModel.selectedTag.isEmpty
                        ? "+ Quick add & select a task..."
                        : "+ Add task under #\(viewModel.selectedTag)...",
                    text: Binding(get: { viewModel.sessionSetupNewTaskText }, set: { viewModel.sessionSetupNewTaskText = $0 })
                )
                .textFieldStyle(.plain)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 7))
                .onSubmit {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        viewModel.addAndSelectPreSessionTask()
                    }
                }

                if !viewModel.sessionSetupNewTaskText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                            viewModel.addAndSelectPreSessionTask()
                        }
                    } label: {
                        Text("Add")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(accent, in: RoundedRectangle(cornerRadius: 7))
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    // Quick "No specific task" option
                    let noTaskSel = (activeID == nil)
                    Button {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                            viewModel.selectPreSessionTask(nil)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "bolt.circle")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(noTaskSel ? accent : .white.opacity(0.50))
                                .frame(width: 14)
                            Text("Free Focus (No Specific Task)")
                                .font(.system(size: 10.2, weight: noTaskSel ? .bold : .medium, design: .monospaced))
                                .foregroundStyle(noTaskSel ? accent : .white.opacity(0.82))
                            Spacer()
                            Image(systemName: "arrow.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(
                            noTaskSel ? accent.opacity(0.14) : Color.white.opacity(0.05),
                            in: RoundedRectangle(cornerRadius: 7)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7)
                                .stroke(noTaskSel ? accent.opacity(0.50) : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    ForEach(sortedTasks) { task in
                        let selected = (activeID == task.id)
                        let matchesTag = !viewModel.selectedTag.isEmpty && task.tag == viewModel.selectedTag
                        Button {
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                viewModel.selectPreSessionTask(task)
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(selected ? accent : (matchesTag ? accent.opacity(0.70) : .white.opacity(0.45)))
                                    .frame(width: 14)

                                Text(task.title)
                                    .font(.system(size: 10.4, weight: selected ? .bold : .medium, design: .monospaced))
                                    .foregroundStyle(selected ? accent : .white.opacity(0.92))
                                    .lineLimit(1)

                                Spacer(minLength: 6)

                                if !task.tag.isEmpty {
                                    Text(task.tag)
                                        .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(matchesTag ? .black : .white.opacity(0.75))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(matchesTag ? accent : Color.white.opacity(0.10), in: Capsule())
                                }

                                Text("\(task.completedSessions)/\(task.targetSessions)")
                                    .font(.system(size: 8.6, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.45))

                                Image(systemName: "arrow.right")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(selected ? accent : .white.opacity(0.35))
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(
                                selected ? accent.opacity(0.16) : Color.white.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 7)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7)
                                    .stroke(selected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: 126)
        }
    }

    // MARK: - Step 3: Select Mood & Retro Track

    private func musicSelectionStep(accent: Color) -> some View {
        let mood = viewModel.selectedStudyMood
        let tracks = mood.tracks
        let tagLabel = viewModel.selectedTag.isEmpty ? nil : "#\(viewModel.selectedTag)"
        let taskLabel = viewModel.studyStore.activeTask?.title

        return VStack(alignment: .leading, spacing: 7) {
            if tagLabel != nil || taskLabel != nil {
                HStack(spacing: 5) {
                    if let tagLabel {
                        Text(tagLabel)
                            .font(.system(size: 8.3, weight: .bold, design: .monospaced))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 2)
                            .background(accent, in: Capsule())
                    }
                    if let taskLabel {
                        Text(taskLabel)
                            .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.84))
                            .lineLimit(1)
                    }
                    Spacer()
                }
            }

            // Scrollable Mood Pills Row
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(StudyMood.allCases) { item in
                        let active = (mood == item)
                        Button {
                            viewModel.selectedStudyMood = item
                            if let first = item.tracks.first {
                                viewModel.ambientMode = first
                                viewModel.soundEnabled = true
                                viewModel.isPreviewingMusic = true
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: item.symbol)
                                    .font(.system(size: 9.5, weight: .bold))
                                Text(shortMoodLabel(item))
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(active ? .black : .white.opacity(0.80))
                            .padding(.vertical, 5.5)
                            .padding(.horizontal, 8)
                            .background(active ? accent : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .onHover { viewModel.portal.isHoveringHorizontalScrollRow = $0 }

            // Compact Scrollable Track List (Pure Black Retro Style)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    ForEach(tracks) { track in
                        let selected = (viewModel.ambientMode == track && viewModel.soundEnabled)
                        Button {
                            viewModel.ambientMode = track
                            viewModel.soundEnabled = true
                            viewModel.isPreviewingMusic = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: selected ? "waveform.circle.fill" : "music.note")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(selected ? accent : .white.opacity(0.55))
                                    .frame(width: 14)

                                Text(track.rawValue)
                                    .font(.system(size: 10.5, weight: selected ? .bold : .medium, design: .monospaced))
                                    .foregroundStyle(selected ? accent : .white.opacity(0.90))
                                    .lineLimit(1)

                                Spacer(minLength: 6)

                                Text(track.subtitle)
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.45))
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                    .frame(maxWidth: 190, alignment: .trailing)

                                if selected {
                                    Circle()
                                        .fill(accent)
                                        .frame(width: 6, height: 6)
                                }
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(
                                selected ? accent.opacity(0.16) : Color.white.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 7)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7)
                                    .stroke(selected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: (tagLabel != nil || taskLabel != nil) ? 106 : 126)
        }
    }

    // MARK: - Footer Row

    private func footerRow(step: Int, accent: Color) -> some View {
        HStack(spacing: 8) {
            if step > 0 {
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        viewModel.sessionSetupStep = max(0, step - 1)
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 8.5, weight: .bold))
                        Text("Back")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    }
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.09), in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    viewModel.askMoodBeforeSession.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: viewModel.askMoodBeforeSession ? "checkmark.square.fill" : "square")
                            .font(.system(size: 10))
                            .foregroundStyle(viewModel.askMoodBeforeSession ? accent : .white.opacity(0.45))
                        Text("Ask next time")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
                .buttonStyle(.plain)
            }

            Spacer()

            if step < 2 {
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                        viewModel.sessionSetupStep = step + 1
                    }
                } label: {
                    Text("Skip")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.78))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(Color.white.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.confirmMoodAndStartSession()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 8.5))
                        Text("Start Now")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5.5)
                    .background(accent, in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    viewModel.skipMoodAndStartSession()
                } label: {
                    Text("Skip Music")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.78))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(Color.white.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.confirmMoodAndStartSession()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9))
                        Text("Start")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5.5)
                    .background(accent, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func shortMoodLabel(_ mood: StudyMood) -> String {
        switch mood {
        case .midnightRest: return "Rest"
        case .nightDrive:   return "Night"
        case .motivation:   return "Drive"
        case .moodBoost:    return "Boost"
        case .calm:         return "Calm"
        case .christian:    return "Faith"
        case .asmr:         return "ASMR"
        }
    }
}
