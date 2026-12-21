import SwiftUI

/// Custom serrated / zigzag thermal receipt paper shape for the viral checkout-slip animation.
private struct ReceiptTicketShape: Shape {
    let toothWidth: CGFloat
    let toothHeight: CGFloat

    init(toothWidth: CGFloat = 10, toothHeight: CGFloat = 5) {
        self.toothWidth = toothWidth
        self.toothHeight = toothHeight
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - toothHeight))

        let count = max(4, Int((rect.width / toothWidth).rounded()))
        let actualWidth = rect.width / CGFloat(count)
        for i in stride(from: count, through: 1, by: -1) {
            let rightX = rect.minX + CGFloat(i) * actualWidth
            let midX = rightX - actualWidth * 0.5
            let leftX = rightX - actualWidth
            path.addLine(to: CGPoint(x: midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: leftX, y: rect.maxY - toothHeight))
        }

        path.closeSubpath()
        return path
    }
}

/// Master Guided Multi-Step Manual Log Wizard + Scrollable Tactile Intensity Dial + Viral Thermal Checkout Slip.
/// NOTE: Zero @State properties (all state lives on @MainActor @Observable PureRecoveryStore).
struct PureManualLogWizardView: View {
    var store: PureRecoveryStore
    var portal: NotchPortalStore

    private let quickPlaces: [String] = [
        "Bedroom", "Study Desk", "Living Room", "Bathroom",
        "In Bed", "Outside", "Workplace", "Travelling"
    ]

    private let reflectionMoods: [String] = [
        "Reflective", "Grateful", "Peaceful", "Determined", "Struggling", "Hopeful"
    ]

    var body: some View {
        VStack(spacing: 7) {
            if store.wizardStep < 7 {
                wizardProgressBar
            }

            Group {
                switch store.wizardStep {
                case 0:
                    stepChooseKind
                case 1:
                    if store.wizardKind == .reflection {
                        stepReflectionDateAndMood
                    } else {
                        stepTriggersSelection
                    }
                case 2:
                    if store.wizardKind == .reflection {
                        stepReflectionText
                    } else {
                        stepDateAndTime
                    }
                case 3:
                    stepPlaceSelection
                case 4:
                    stepIntensityDial
                case 5:
                    if store.wizardKind == .urge {
                        stepUrgeMindAnchorQuestion
                    } else {
                        stepRelapseLessonPage
                    }
                case 6:
                    stepRelapseOvercomePage
                default:
                    stepViralCheckoutReceipt
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    // MARK: - Top Progress & Back Bar

    private var totalStepsForBranch: Int {
        switch store.wizardKind {
        case .reflection: return 3
        case .relapse: return 7
        case .urge: return store.wizardUrgeResisted ? 5 : 6
        }
    }

    private var currentStepTitle: String {
        switch store.wizardStep {
        case 0:
            return "What would you like to log?"
        case 1:
            return store.wizardKind == .reflection ? "Date & Mood" : "What triggered it?"
        case 2:
            return store.wizardKind == .reflection ? "Notebook Reflection" : "When did it happen?"
        case 3:
            return "Where were you?"
        case 4:
            return "How strong was it?"
        case 5:
            if store.wizardKind == .urge {
                let total = max(1, store.wizardUrgeQuestions.count)
                let current = min(total, store.wizardUrgeQuestionIndex + 1)
                return "Pause & Reflect (\(current) of \(total))"
            }
            return "Step 1 of 2 · Lesson Learned"
        case 6:
            return "Step 2 of 2 · Next-Time Plan"
        default:
            return "Action Slip"
        }
    }

    private var wizardProgressBar: some View {
        HStack(spacing: 6) {
            if store.wizardStep > 0 {
                Button {
                    ChartHapticTickEngine.shared.playTick(step: 0)
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        if store.wizardStep == 5 && store.wizardKind == .urge && store.wizardUrgeQuestionIndex > 0 {
                            store.wizardUrgeQuestionIndex -= 1
                        } else {
                            store.wizardStep = max(0, store.wizardStep - 1)
                        }
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 20, height: 20)
                        .background(Color.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
            }

            Text(currentStepTitle)
                .font(.system(size: 10.2, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)

            Spacer()

            HStack(spacing: 3.5) {
                ForEach(0..<totalStepsForBranch, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= store.wizardStep ? store.wizardKind.tint : Color.white.opacity(0.16))
                        .frame(width: idx == store.wizardStep ? 14 : 5, height: 4)
                }
            }
            .animation(.spring(response: 0.25, dampingFraction: 0.85), value: store.wizardStep)
        }
        .padding(.horizontal, 2)
    }

    // MARK: - Step 0: Liquid Glass Category Picker (Urge / Relapse / Note & Reflection)

    private var stepChooseKind: some View {
        VStack(spacing: 9) {
            ForEach(Array(PureMasterLogKind.allCases.enumerated()), id: \.element.id) { idx, kind in
                let isHovered = (store.wizardHoveredKind == kind)
                Button {
                    store.wizardHoveredKind = nil
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                        store.selectWizardKind(kind)
                    }
                } label: {
                    HStack(spacing: 12) {
                        // Luminous Liquid Glass Icon Orb
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [kind.tint.opacity(isHovered ? 0.95 : 0.78), kind.secondaryTint.opacity(isHovered ? 0.95 : 0.72)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 40, height: 40)
                                .overlay(
                                    // Top glossy specular highlight inside the glass orb
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [.white.opacity(isHovered ? 0.55 : 0.36), .clear],
                                                startPoint: .top,
                                                endPoint: .center
                                            )
                                        )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(.white.opacity(isHovered ? 0.65 : 0.34), lineWidth: 0.9)
                                )
                                .shadow(color: kind.tint.opacity(isHovered ? 0.55 : 0.24), radius: isHovered ? 10 : 4, y: 2)

                            Image(systemName: kind.symbol)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
                                .scaleEffect(isHovered ? 1.10 : 1.0)
                        }

                        VStack(alignment: .leading, spacing: 2.5) {
                            Text(kind.rawValue)
                                .font(.system(size: 12.2, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text(kind.subtitle)
                                .font(.system(size: 9.1, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(isHovered ? 0.84 : 0.60))
                                .lineLimit(1)
                        }

                        Spacer()

                        ZStack {
                            Circle()
                                .fill(.white.opacity(isHovered ? 0.18 : 0.07))
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Circle()
                                        .stroke(.white.opacity(isHovered ? 0.36 : 0.12), lineWidth: 0.7)
                                )
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(isHovered ? .white : .white.opacity(0.48))
                                .offset(x: isHovered ? 1.5 : 0)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10.5)
                    .background(
                        ZStack {
                            // Frosted Liquid Glass body
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(.ultraThinMaterial.opacity(isHovered ? 0.72 : 0.48))

                            // Ambient tinted liquid bloom
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            kind.tint.opacity(isHovered ? 0.24 : 0.08),
                                            kind.secondaryTint.opacity(isHovered ? 0.10 : 0.02),
                                            Color.white.opacity(isHovered ? 0.08 : 0.02)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )

                            // Top liquid specular reflection sheen
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            .white.opacity(isHovered ? 0.24 : 0.11),
                                            .white.opacity(0.02),
                                            .clear
                                        ],
                                        startPoint: .top,
                                        endPoint: .center
                                    )
                                )
                        }
                    )
                    .overlay(
                        // Crisp refractive Liquid Glass rim highlight
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        .white.opacity(isHovered ? 0.60 : 0.26),
                                        kind.tint.opacity(isHovered ? 0.62 : 0.24),
                                        .white.opacity(isHovered ? 0.22 : 0.08)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: isHovered ? 1.25 : 0.9
                            )
                    )
                    .shadow(color: kind.tint.opacity(isHovered ? 0.30 : 0.05), radius: isHovered ? 12 : 4, y: isHovered ? 4 : 2)
                    .scaleEffect(isHovered ? 1.022 : 1.0)
                    .offset(y: isHovered ? -1.5 : 0)
                    .animation(.spring(response: 0.28, dampingFraction: 0.72), value: isHovered)
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                        if hovering {
                            if store.wizardHoveredKind != kind {
                                ChartHapticTickEngine.shared.playTick(step: idx)
                            }
                            store.wizardHoveredKind = kind
                        } else if store.wizardHoveredKind == kind {
                            store.wizardHoveredKind = nil
                        }
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.top, 5)
    }

    // MARK: - Step 1 (Urge / Relapse): Multi-Select Triggers + Comma-Separated Custom Input

    private var stepTriggersSelection: some View {
        VStack(spacing: 7) {
            if store.wizardKind == .urge {
                HStack(spacing: 6) {
                    Button {
                        ChartHapticTickEngine.shared.playTick(step: 0)
                        store.wizardUrgeResisted = false
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 8.5, weight: .bold))
                            Text("Having an Urge")
                                .font(.system(size: 9.0, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(!store.wizardUrgeResisted ? .black : .white.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(!store.wizardUrgeResisted ? Color(red: 1.0, green: 0.78, blue: 0.30) : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)

                    Button {
                        ChartHapticTickEngine.shared.playTick(step: 1)
                        store.wizardUrgeResisted = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "shield.checkered")
                                .font(.system(size: 8.5, weight: .bold))
                            Text("Resisted It!")
                                .font(.system(size: 9.0, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(store.wizardUrgeResisted ? .black : .white.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(store.wizardUrgeResisted ? Color(red: 0.44, green: 0.90, blue: 0.62) : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Quick search across all 100 common urge triggers
            HStack(spacing: 5) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
                TextField(
                    "Search 100 common triggers (e.g. exam, reels, lonely, bed)...",
                    text: Binding(
                        get: { store.wizardTriggerSearchText },
                        set: { store.wizardTriggerSearchText = $0 }
                    )
                )
                .textFieldStyle(.plain)
                .font(.system(size: 9.0, design: .rounded))
                .foregroundStyle(.white)
                if !store.wizardTriggerSearchText.isEmpty {
                    Button {
                        store.wizardTriggerSearchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4.5)
            .background(Color.white.opacity(0.065), in: RoundedRectangle(cornerRadius: 8))

            // 10-category filter strip (Popular + 10 science-backed domains)
            if store.wizardTriggerSearchText.trimmingCharacters(in: .whitespaces).isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        let popSel = store.wizardTriggerCategoryIndex == -1
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 0)
                            store.wizardTriggerCategoryIndex = -1
                        } label: {
                            Text("Popular")
                                .font(.system(size: 8.0, weight: popSel ? .bold : .medium, design: .rounded))
                                .foregroundStyle(popSel ? .black : .white.opacity(0.76))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(popSel ? store.wizardKind.tint : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        ForEach(Array(PureEvidencePlaybook.shared.categories.enumerated()), id: \.offset) { idx, cat in
                            let sel = store.wizardTriggerCategoryIndex == idx
                            Button {
                                ChartHapticTickEngine.shared.playTick(step: 0)
                                store.wizardTriggerCategoryIndex = idx
                            } label: {
                                Text(cat.shortTabLabel)
                                    .font(.system(size: 8.0, weight: sel ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(sel ? .black : .white.opacity(0.76))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3.5)
                                    .background(sel ? store.wizardKind.tint : Color.white.opacity(0.08), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .onHover { portal.isHoveringHorizontalScrollRow = $0 }
            }

            let visibleTriggers = PureEvidencePlaybook.shared.triggersFor(
                categoryIndex: store.wizardTriggerCategoryIndex,
                searchQuery: store.wizardTriggerSearchText
            )
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 5), GridItem(.flexible(), spacing: 5)], alignment: .leading, spacing: 5) {
                    ForEach(visibleTriggers, id: \.self) { trigger in
                        let selected = store.draftSelectedTriggers.contains(trigger)
                        Button {
                            store.toggleWizardTrigger(trigger)
                        } label: {
                            HStack(spacing: 3) {
                                if selected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 7.2, weight: .black))
                                }
                                Text(trigger)
                                    .font(.system(size: 8.2, weight: selected ? .bold : .medium, design: .rounded))
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .foregroundStyle(selected ? .black : .white.opacity(0.86))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 5)
                            .background(selected ? store.wizardKind.tint : Color.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 1)
            }
            .frame(maxHeight: 112)

            // Custom comma-separated triggers field
            HStack(spacing: 5) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(store.wizardKind.tint)
                TextField(
                    "Other custom (separate with commas: e.g. exam stress, reels)",
                    text: Binding(
                        get: { store.wizardCustomTriggersText },
                        set: { store.wizardCustomTriggersText = $0 }
                    )
                )
                .textFieldStyle(.plain)
                .font(.system(size: 9.2, design: .rounded))
                .foregroundStyle(.white)
                .onSubmit {
                    store.absorbCustomCommaTriggers()
                }

                if !store.wizardCustomTriggersText.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button {
                        ChartHapticTickEngine.shared.playTick(step: 2)
                        store.absorbCustomCommaTriggers()
                    } label: {
                        Text("Add")
                            .font(.system(size: 8.5, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(store.wizardKind.tint, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6.5)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.white.opacity(0.12), lineWidth: 0.7))

            HStack {
                let count = store.draftSelectedTriggers.count
                Text(count == 0 ? "Tap 1+ reasons or type custom" : "\(count) reason\(count == 1 ? "" : "s") selected")
                    .font(.system(size: 8.6, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))

                Spacer()

                Button {
                    store.absorbCustomCommaTriggers()
                    ChartHapticTickEngine.shared.playTick(step: 2)
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                        store.wizardStep = 2
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("Next: Time")
                            .font(.system(size: 9.8, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color(red: 0.44, green: 0.90, blue: 0.62), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Step 2 (Urge / Relapse): Date & Time (Defaults to Now, Easy Past Adjustment)

    private var stepDateAndTime: some View {
        let resolved = store.resolvedDraftDate()
        let displayFmt: DateFormatter = {
            let f = DateFormatter()
            f.dateFormat = "EEE, d MMM · h:mm a"
            return f
        }()

        return VStack(spacing: 9) {
            // Current selected timestamp display
            VStack(spacing: 3) {
                Text("SELECTED DATE & TIME")
                    .font(.system(size: 7.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                Text(displayFmt.string(from: resolved))
                    .font(.system(size: 14.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color(red: 0.44, green: 0.90, blue: 0.62))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 11))

            // Quick 1-tap past presets
            HStack(spacing: 5) {
                quickTimeChip(label: "Now", minutesAgo: 0)
                quickTimeChip(label: "15m ago", minutesAgo: 15)
                quickTimeChip(label: "30m ago", minutesAgo: 30)
                quickTimeChip(label: "1h ago", minutesAgo: 60)
                quickTimeChip(label: "2h ago", minutesAgo: 120)
            }

            // Exact Date & Time picker controls
            HStack(spacing: 8) {
                DatePicker(
                    "",
                    selection: Binding(get: { store.draftDate }, set: {
                        store.draftDate = $0
                        store.wizardUserEditedTime = true
                    }),
                    in: ...Date(),
                    displayedComponents: .date
                )
                .labelsHidden()
                .datePickerStyle(.compact)
                .controlSize(.small)

                HStack(spacing: 4) {
                    Text(String(format: "%02d:%02d", store.draftHour, store.draftMinute))
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                    Stepper("", value: Binding(get: { store.draftHour }, set: {
                        store.draftHour = $0
                        store.wizardUserEditedTime = true
                        ChartHapticTickEngine.shared.playTick(step: $0)
                    }), in: 0...23)
                    .labelsHidden()
                    .controlSize(.mini)
                    Text("h")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                    Stepper("", value: Binding(get: { store.draftMinute }, set: {
                        store.draftMinute = $0
                        store.wizardUserEditedTime = true
                        ChartHapticTickEngine.shared.playTick(step: $0)
                    }), in: 0...59)
                    .labelsHidden()
                    .controlSize(.mini)
                    Text("m")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 8))
            }

            if store.wizardKind == .relapse {
                HStack(spacing: 6) {
                    Text("Times:")
                        .font(.system(size: 9.2, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.65))
                    ForEach([1, 2, 3], id: \.self) { count in
                        let sel = store.wizardRelapseCount == count
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: count)
                            store.wizardRelapseCount = count
                        } label: {
                            Text("\(count)×")
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .foregroundStyle(sel ? .black : .white.opacity(0.8))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 4.5)
                                .background(sel ? Color(red: 1.0, green: 0.42, blue: 0.40) : Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
            }

            Spacer(minLength: 0)

            HStack {
                Text("Defaults to right now")
                    .font(.system(size: 8.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
                Spacer()
                Button {
                    ChartHapticTickEngine.shared.playTick(step: 2)
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                        store.wizardStep = 3
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("Next: Place")
                            .font(.system(size: 9.8, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color(red: 0.44, green: 0.90, blue: 0.62), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func quickTimeChip(label: String, minutesAgo: Int) -> some View {
        Button {
            store.applyQuickTimeOffset(minutesAgo: minutesAgo)
        } label: {
            Text(label)
                .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.88))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5.5)
                .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step 3 (Urge / Relapse): Place Selection

    private var stepPlaceSelection: some View {
        VStack(spacing: 8) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                ForEach(quickPlaces, id: \.self) { place in
                    let isSelected = store.wizardCustomPlaceText.trimmingCharacters(in: .whitespaces).isEmpty && store.draftEnvironment == place
                    Button {
                        ChartHapticTickEngine.shared.playTick(step: 1)
                        store.draftEnvironment = place
                        store.wizardCustomPlaceText = ""
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: placeIcon(place))
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(place)
                                .font(.system(size: 9.8, weight: isSelected ? .bold : .medium, design: .rounded))
                                .lineLimit(1)
                            Spacer()
                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 10.5))
                            }
                        }
                        .foregroundStyle(isSelected ? .black : .white.opacity(0.86))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(isSelected ? store.wizardKind.tint : Color.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 9))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(store.wizardKind.tint)
                TextField(
                    "Or type another place...",
                    text: Binding(
                        get: { store.wizardCustomPlaceText },
                        set: { store.wizardCustomPlaceText = $0 }
                    )
                )
                .textFieldStyle(.plain)
                .font(.system(size: 9.4, design: .rounded))
                .foregroundStyle(.white)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.white.opacity(0.12), lineWidth: 0.7))

            Spacer(minLength: 0)

            HStack {
                Spacer()
                Button {
                    ChartHapticTickEngine.shared.playTick(step: 2)
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                        store.wizardStep = 4
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("Next: Intensity")
                            .font(.system(size: 9.8, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color(red: 0.44, green: 0.90, blue: 0.62), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func placeIcon(_ place: String) -> String {
        switch place {
        case "Bedroom":     return "bed.double.fill"
        case "Study Desk":  return "desktopcomputer"
        case "Living Room": return "sofa.fill"
        case "Bathroom":    return "drop.fill"
        case "In Bed":      return "moon.zzz.fill"
        case "Outside":     return "sun.max.fill"
        case "Workplace":   return "briefcase.fill"
        default:            return "car.fill"
        }
    }

    // MARK: - Step 4 (Urge / Relapse): Scrollable Tactile Intensity Dial (1–10) with Mechanical Sound

    private func intensityColor(_ value: Int) -> Color {
        switch value {
        case 1...3: return Color(red: 0.44, green: 0.90, blue: 0.62)
        case 4...6: return Color(red: 1.0, green: 0.78, blue: 0.30)
        case 7...8: return Color(red: 1.0, green: 0.56, blue: 0.26)
        default:    return Color(red: 1.0, green: 0.38, blue: 0.38)
        }
    }

    private func intensityLabel(_ value: Int) -> String {
        switch value {
        case 1...2: return "Mild Ripple"
        case 3...4: return "Noticeable"
        case 5...6: return "Moderate Wave"
        case 7...8: return "Strong Pull"
        default:    return "Peak Intensity"
        }
    }

    private var stepIntensityDial: some View {
        let level = store.draftIntensity
        let tint = intensityColor(level)

        return VStack(spacing: 10) {
            // Bold Intensity Readout
            VStack(spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(level)")
                        .font(.system(size: 38, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                        .contentTransition(.numericText())
                    Text("/ 10")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.45))
                }
                Text(intensityLabel(level).uppercased())
                    .font(.system(size: 8.8, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(tint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(tint.opacity(0.16), in: Capsule())
            }
            .animation(.spring(response: 0.22, dampingFraction: 0.8), value: level)

            // Smooth Continuous Slidable / Scrubbable Intensity Scale (Zero +/- buttons needed!)
            VStack(spacing: 6) {
                GeometryReader { geo in
                    let padX: CGFloat = 16
                    let usableW = max(1, geo.size.width - padX * 2)
                    let frac = CGFloat((store.wizardDialPosition - 1.0) / 9.0)
                    let needleX = padX + frac * usableW

                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.055))

                        RoundedRectangle(cornerRadius: 12)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.44, green: 0.90, blue: 0.62).opacity(0.22), tint.opacity(0.32)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(12, needleX + 12))

                        HStack(spacing: 0) {
                            ForEach(1...10, id: \.self) { num in
                                let dist = abs(store.wizardDialPosition - Double(num))
                                let isActive = (num == level)
                                let scaleBoost = max(0.0, 1.0 - dist * 0.55)
                                VStack(spacing: 4) {
                                    RoundedRectangle(cornerRadius: 1.5)
                                        .fill(isActive ? tint : (Double(num) <= store.wizardDialPosition ? tint.opacity(0.65) : Color.white.opacity(0.28)))
                                        .frame(width: isActive ? 3 : 1.6, height: 11 + CGFloat(scaleBoost * 12))
                                    Text("\(num)")
                                        .font(.system(size: isActive ? 11.5 : 9.0, weight: isActive ? .black : .semibold, design: .monospaced))
                                        .foregroundStyle(isActive ? tint : .white.opacity(0.55))
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.horizontal, 6)

                        VStack(spacing: 1) {
                            Image(systemName: "arrowtriangle.down.fill")
                                .font(.system(size: 7.5))
                                .foregroundStyle(tint)
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(tint)
                                .frame(width: 2.5, height: 42)
                                .shadow(color: tint.opacity(0.75), radius: 5)
                        }
                        .position(x: needleX, y: geo.size.height / 2.0)
                    }
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(tint.opacity(0.32), lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let ratio = max(0.0, min(1.0, (value.location.x - padX) / usableW))
                                store.scrubWizardDial(to: 1.0 + Double(ratio) * 9.0)
                            }
                            .onEnded { _ in
                                store.snapWizardDial()
                            }
                    )
                }
                .frame(height: 64)
                .onHover { portal.isHoveringHorizontalScrollRow = $0 }

                Text("Slide smoothly left or right along the scale")
                    .font(.system(size: 8.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
            }

            if store.wizardKind == .urge && store.wizardUrgeResisted {
                TextField(
                    "Optional note: what helped you resist it?",
                    text: Binding(get: { store.draftNotes }, set: { store.draftNotes = $0 })
                )
                .textFieldStyle(.plain)
                .font(.system(size: 9.0, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.12), lineWidth: 0.6))
            }

            Spacer(minLength: 0)

            // Primary Action: Relapse -> Step 5 (Lesson Learned); Active Urge -> Step 5 (Compulsory Mind-Anchor); Resisted Urge -> Victory Slip
            if store.wizardKind == .relapse {
                Button {
                    ChartHapticTickEngine.shared.playTick(step: 2)
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                        store.wizardStep = 5
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("Next: What Lesson Did You Learn?")
                            .font(.system(size: 10.2, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9.6, weight: .bold))
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9.5)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 1.0, green: 0.54, blue: 0.48), Color(red: 1.0, green: 0.74, blue: 0.44)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 11)
                    )
                }
                .buttonStyle(.plain)
            } else if !store.wizardUrgeResisted {
                Button {
                    ChartHapticTickEngine.shared.playTick(step: 2)
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                        store.wizardStep = 5
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("Continue")
                            .font(.system(size: 10.6, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9.8, weight: .bold))
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9.5)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 1.0, green: 0.78, blue: 0.30), Color(red: 0.44, green: 0.90, blue: 0.62)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 11)
                    )
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    store.submitMasterLogAndPrintReceipt()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "printer.filled.and.paper")
                            .font(.system(size: 10.5, weight: .bold))
                        Text("Save & Print Victory Slip")
                            .font(.system(size: 10.6, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9.5)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 0.44, green: 0.90, blue: 0.62), Color(red: 0.48, green: 0.84, blue: 1.0)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 11)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Warm Wood-Desk & White Ruled Paper Notebook Surface (Shared Across All Writing Pages)

    private func notebookPaperWritingCard(
        badge: String? = nil,
        badgeAccent: Color = Color(red: 0.62, green: 0.36, blue: 0.12),
        question: String,
        placeholder: String,
        text: Binding<String>
    ) -> some View {
        let woodDark = Color(red: 0.25, green: 0.16, blue: 0.09)
        let woodMid = Color(red: 0.37, green: 0.24, blue: 0.14)
        let woodLight = Color(red: 0.48, green: 0.32, blue: 0.19)
        let paperCream = Color(red: 0.992, green: 0.986, blue: 0.966)
        let inkDark = Color(red: 0.11, green: 0.14, blue: 0.22)
        let ruleBlue = Color(red: 0.56, green: 0.74, blue: 0.92).opacity(0.45)
        let marginRed = Color(red: 0.88, green: 0.42, blue: 0.42).opacity(0.45)
        let hasBadge = !(badge?.isEmpty ?? true)

        return ZStack {
            // Outer warm wood-grain desk surface
            RoundedRectangle(cornerRadius: 13)
                .fill(
                    LinearGradient(
                        colors: [woodMid, woodDark, woodLight.opacity(0.92), woodDark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    Canvas { context, size in
                        let grainCount = 14
                        for i in 0..<grainCount {
                            let baseY = (CGFloat(i) + 0.5) * (size.height / CGFloat(grainCount))
                            var path = Path()
                            path.move(to: CGPoint(x: 0, y: baseY))
                            let wave = (i % 2 == 0) ? CGFloat(2.2) : CGFloat(-2.0)
                            path.addCurve(
                                to: CGPoint(x: size.width, y: baseY + wave * 0.4),
                                control1: CGPoint(x: size.width * 0.33, y: baseY + wave),
                                control2: CGPoint(x: size.width * 0.66, y: baseY - wave)
                            )
                            let isHighlight = (i % 3 == 0)
                            context.stroke(
                                path,
                                with: .color(isHighlight ? Color(red: 0.64, green: 0.46, blue: 0.28).opacity(0.20) : Color(red: 0.14, green: 0.08, blue: 0.04).opacity(0.28)),
                                lineWidth: isHighlight ? 1.0 : 1.4
                            )
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13)
                        .stroke(Color(red: 0.68, green: 0.50, blue: 0.32).opacity(0.38), lineWidth: 1.0)
                )

            // Inner Crisp White Ruled Paper Notebook Sheet
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(paperCream)
                    .shadow(color: .black.opacity(0.34), radius: 5, x: 0, y: 2)

                // Ruled horizontal pale-blue lines + vertical red margin line + subtle top spiral holes
                Canvas { context, size in
                    let lineSpacing: CGFloat = 17.5
                    var y: CGFloat = hasBadge ? 56 : 44
                    while y < size.height - 6 {
                        var line = Path()
                        line.move(to: CGPoint(x: 4, y: y))
                        line.addLine(to: CGPoint(x: size.width - 4, y: y))
                        context.stroke(line, with: .color(ruleBlue), lineWidth: 0.75)
                        y += lineSpacing
                    }

                    // Left vertical notebook margin line
                    var margin = Path()
                    margin.move(to: CGPoint(x: 22, y: 14))
                    margin.addLine(to: CGPoint(x: 22, y: size.height - 4))
                    context.stroke(margin, with: .color(marginRed), lineWidth: 0.9)

                    // Top subtle spiral binding punch holes
                    let holeCount = 11
                    let padX: CGFloat = 24
                    let usable = max(1, size.width - padX * 2)
                    for i in 0..<holeCount {
                        let cx = padX + (CGFloat(i) / CGFloat(max(1, holeCount - 1))) * usable
                        let holeRect = CGRect(x: cx - 2.4, y: 4.0, width: 4.8, height: 4.8)
                        context.fill(Path(ellipseIn: holeRect), with: .color(woodDark.opacity(0.65)))
                        context.stroke(Path(ellipseIn: holeRect), with: .color(Color.black.opacity(0.18)), lineWidth: 0.5)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .allowsHitTesting(false)

                VStack(alignment: .leading, spacing: 4) {
                    if let badge, !badge.isEmpty {
                        Text(badge.uppercased())
                            .font(.system(size: 7.4, weight: .black, design: .rounded))
                            .tracking(0.6)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.2)
                            .background(badgeAccent, in: Capsule())
                    }

                    Text(question)
                        .font(.system(size: 9.4, weight: .bold, design: .serif))
                        .foregroundStyle(inkDark)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(1.5)

                    ZStack(alignment: .topLeading) {
                        if text.wrappedValue.isEmpty {
                            Text(placeholder)
                                .font(.system(size: 9.4, design: .serif))
                                .italic()
                                .foregroundStyle(Color(red: 0.44, green: 0.47, blue: 0.54))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 4)
                                .allowsHitTesting(false)
                        }

                        TextEditor(text: text)
                            .font(.system(size: 9.8, weight: .medium, design: .serif))
                            .foregroundStyle(Color(red: 0.10, green: 0.16, blue: 0.32))
                            .scrollContentBackground(.hidden)
                            .environment(\.colorScheme, .light)
                            .padding(.horizontal, 0)
                            .padding(.vertical, 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.leading, 27)
                .padding(.trailing, 10)
                .padding(.top, 13)
                .padding(.bottom, 7)
            }
            .padding(7)
        }
    }

    // MARK: - Step 5 (Active Urge Only): Multi-Question Notebook Reflection (5-10 Non-Repeating Questions)

    private var stepUrgeMindAnchorQuestion: some View {
        let total = max(1, store.wizardUrgeQuestions.count)
        let idx = max(0, min(total - 1, store.wizardUrgeQuestionIndex))
        let promptText = idx < store.wizardUrgeQuestions.count
            ? store.wizardUrgeQuestions[idx].prompt
            : "Write one honest reason you are choosing to stay clean right now."
        let currentAnswer = idx < store.wizardUrgeAnswers.count ? store.wizardUrgeAnswers[idx] : ""
        let charCount = currentAnswer.trimmingCharacters(in: .whitespacesAndNewlines).count
        let minRequired = 10
        let isUnlocked = charCount >= minRequired
        let isLastQuestion = (idx >= total - 1)

        return VStack(spacing: 7) {
            notebookPaperWritingCard(
                question: promptText,
                placeholder: "Write your answer here...",
                text: Binding(
                    get: {
                        idx < store.wizardUrgeAnswers.count ? store.wizardUrgeAnswers[idx] : ""
                    },
                    set: { newValue in
                        if idx < store.wizardUrgeAnswers.count {
                            store.wizardUrgeAnswers[idx] = newValue
                        }
                    }
                )
            )
            .id("urge-q-\(idx)")
            .frame(maxHeight: .infinity)

            Button {
                guard isUnlocked else {
                    ChartHapticTickEngine.shared.playTick(step: 0)
                    return
                }
                if isLastQuestion {
                    store.submitMasterLogAndPrintReceipt()
                } else {
                    ChartHapticTickEngine.shared.playTick(step: 2)
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        store.wizardUrgeQuestionIndex = min(total - 1, idx + 1)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    if !isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9.8, weight: .bold))
                        Text("Write your answer to continue")
                            .font(.system(size: 10.0, weight: .bold, design: .rounded))
                    } else if isLastQuestion {
                        Image(systemName: "printer.filled.and.paper")
                            .font(.system(size: 10.0, weight: .bold))
                        Text("Continue & Print Slip")
                            .font(.system(size: 10.2, weight: .bold, design: .rounded))
                    } else {
                        Text("Next")
                            .font(.system(size: 10.4, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9.6, weight: .bold))
                    }
                }
                .foregroundStyle(isUnlocked ? .black : .white.opacity(0.60))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    isUnlocked
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [Color(red: 0.44, green: 0.90, blue: 0.62), Color(red: 0.48, green: 0.84, blue: 1.0)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    : AnyShapeStyle(Color.white.opacity(0.10)),
                    in: RoundedRectangle(cornerRadius: 10)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Step 5 (Relapse Only): Notebook Page 1 — What Lesson Did You Learn?

    private var stepRelapseLessonPage: some View {
        let charCount = store.wizardRelapseLessonText.trimmingCharacters(in: .whitespacesAndNewlines).count
        let isUnlocked = charCount >= 10
        return VStack(spacing: 7) {
            notebookPaperWritingCard(
                badge: "STEP 1 OF 2 · LESSON LEARNED",
                badgeAccent: Color(red: 0.72, green: 0.28, blue: 0.24),
                question: "What lesson did you learn from this moment? What caught you off guard?",
                placeholder: "Write honestly without shame — e.g., what trigger, thought, or habit led here...",
                text: Binding(
                    get: { store.wizardRelapseLessonText },
                    set: { store.wizardRelapseLessonText = $0 }
                )
            )
            .frame(maxHeight: .infinity)

            Button {
                guard isUnlocked else {
                    ChartHapticTickEngine.shared.playTick(step: 0)
                    return
                }
                ChartHapticTickEngine.shared.playTick(step: 2)
                withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                    store.wizardStep = 6
                }
            } label: {
                HStack(spacing: 6) {
                    if !isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9.8, weight: .bold))
                        Text("Write your answer to continue")
                            .font(.system(size: 10.0, weight: .bold, design: .rounded))
                    } else {
                        Text("Next: How Will You Overcome Next Time?")
                            .font(.system(size: 10.0, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                }
                .foregroundStyle(isUnlocked ? .black : .white.opacity(0.60))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    isUnlocked
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [Color(red: 1.0, green: 0.56, blue: 0.46), Color(red: 1.0, green: 0.76, blue: 0.42)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    : AnyShapeStyle(Color.white.opacity(0.10)),
                    in: RoundedRectangle(cornerRadius: 10)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Step 6 (Relapse Only): Notebook Page 2 — How Will You Overcome Next Time?

    private var stepRelapseOvercomePage: some View {
        let charCount = store.wizardRelapseOvercomeText.trimmingCharacters(in: .whitespacesAndNewlines).count
        let isUnlocked = charCount >= 10
        return VStack(spacing: 7) {
            notebookPaperWritingCard(
                badge: "STEP 2 OF 2 · NEXT-TIME PLAN",
                badgeAccent: Color(red: 0.16, green: 0.54, blue: 0.36),
                question: "How will you overcome this exact situation next time? Write your concrete plan.",
                placeholder: "e.g., Put phone outside the bedroom by 10 PM, stand up immediately, pray & walk...",
                text: Binding(
                    get: { store.wizardRelapseOvercomeText },
                    set: { store.wizardRelapseOvercomeText = $0 }
                )
            )
            .frame(maxHeight: .infinity)

            Button {
                guard isUnlocked else {
                    ChartHapticTickEngine.shared.playTick(step: 0)
                    return
                }
                store.submitMasterLogAndPrintReceipt()
            } label: {
                HStack(spacing: 6) {
                    if !isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9.8, weight: .bold))
                        Text("Write your answer to continue")
                            .font(.system(size: 10.0, weight: .bold, design: .rounded))
                    } else {
                        Image(systemName: "printer.filled.and.paper")
                            .font(.system(size: 10.2, weight: .bold))
                        Text("Save to Journal, Reset Streak & Print Slip")
                            .font(.system(size: 10.0, weight: .bold, design: .rounded))
                    }
                }
                .foregroundStyle(isUnlocked ? .black : .white.opacity(0.60))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    isUnlocked
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [Color(red: 0.44, green: 0.90, blue: 0.62), Color(red: 0.48, green: 0.84, blue: 1.0)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    : AnyShapeStyle(Color.white.opacity(0.10)),
                    in: RoundedRectangle(cornerRadius: 10)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Branch B (Note / Reflection): Step 1 Date & Mood

    private var stepReflectionDateAndMood: some View {
        VStack(spacing: 9) {
            HStack(spacing: 8) {
                DatePicker(
                    "",
                    selection: Binding(
                        get: { store.draftDate },
                        set: {
                            store.draftDate = $0
                            store.wizardUserEditedTime = true
                        }
                    ),
                    in: ...Date(),
                    displayedComponents: .date
                )
                .labelsHidden()
                .datePickerStyle(.compact)
                .controlSize(.small)

                Button {
                    store.applyQuickTimeOffset(minutesAgo: 0)
                } label: {
                    Text("Now")
                        .font(.system(size: 8.6, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.88))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4.5)
                        .background(Color.white.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("HOW ARE YOU FEELING?")
                    .font(.system(size: 7.8, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 5), GridItem(.flexible(), spacing: 5), GridItem(.flexible(), spacing: 5)], spacing: 5) {
                    ForEach(reflectionMoods, id: \.self) { mood in
                        let sel = store.wizardReflectionMood == mood
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 1)
                            store.wizardReflectionMood = mood
                        } label: {
                            Text(mood)
                                .font(.system(size: 9.0, weight: sel ? .bold : .medium, design: .rounded))
                                .foregroundStyle(sel ? .black : .white.opacity(0.82))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(sel ? Color(red: 0.78, green: 0.66, blue: 1.0) : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(spacing: 8) {
                Button {
                    ChartHapticTickEngine.shared.playTick(step: 0)
                    store.journalPrayed.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: store.journalPrayed ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 10))
                        Text("Prayed Today")
                            .font(.system(size: 9.0, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(store.journalPrayed ? Color(red: 0.44, green: 0.90, blue: 0.62) : .white.opacity(0.65))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6.5)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                Button {
                    ChartHapticTickEngine.shared.playTick(step: 1)
                    store.journalBibleRead.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: store.journalBibleRead ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 10))
                        Text("Read Scripture")
                            .font(.system(size: 9.0, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(store.journalBibleRead ? Color(red: 0.44, green: 0.90, blue: 0.62) : .white.opacity(0.65))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6.5)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)

            HStack {
                Spacer()
                Button {
                    ChartHapticTickEngine.shared.playTick(step: 2)
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                        store.wizardStep = 2
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("Next: Open Notebook")
                            .font(.system(size: 9.8, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color(red: 0.78, green: 0.66, blue: 1.0), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Branch B (Note / Reflection): Step 2 Wood & White Paper Notebook

    private var stepReflectionText: some View {
        let isUnlocked = store.journalReflection.trimmingCharacters(in: .whitespacesAndNewlines).count >= 3
        return VStack(spacing: 7) {
            notebookPaperWritingCard(
                badge: "JOURNAL · \(store.wizardReflectionMood)",
                badgeAccent: Color(red: 0.42, green: 0.30, blue: 0.72),
                question: "Write what's on your heart — a win, a lesson, a prayer, or a reminder to yourself.",
                placeholder: "Start writing in your notebook...",
                text: Binding(
                    get: { store.journalReflection },
                    set: { store.journalReflection = $0 }
                )
            )
            .frame(maxHeight: .infinity)

            Button {
                guard isUnlocked else {
                    ChartHapticTickEngine.shared.playTick(step: 0)
                    return
                }
                store.submitMasterLogAndPrintReceipt()
            } label: {
                HStack(spacing: 6) {
                    if !isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9.8, weight: .bold))
                        Text("Write a reflection to save")
                            .font(.system(size: 10.0, weight: .bold, design: .rounded))
                    } else {
                        Image(systemName: "printer.filled.and.paper")
                            .font(.system(size: 10.5, weight: .bold))
                        Text("Save to Journal & Print Reflection Slip")
                            .font(.system(size: 10.2, weight: .bold, design: .rounded))
                    }
                }
                .foregroundStyle(isUnlocked ? .black : .white.opacity(0.60))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    isUnlocked
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [Color(red: 0.78, green: 0.66, blue: 1.0), Color(red: 0.44, green: 0.90, blue: 0.62)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    : AnyShapeStyle(Color.white.opacity(0.10)),
                    in: RoundedRectangle(cornerRadius: 11)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Step 5: Viral Thermal Checkout Receipt Slip Animation + Interactive Room Checklist

    private var stepViralCheckoutReceipt: some View {
        VStack(spacing: 0) {
            // Compact Dark Thermal Printer Slot
            ZStack {
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.black.opacity(0.82))
                    .frame(height: 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.white.opacity(0.18), lineWidth: 0.8)
                    )
                Capsule()
                    .fill(Color.white.opacity(0.24))
                    .frame(width: 84, height: 2)
            }
            .padding(.horizontal, 22)
            .zIndex(2)

            if store.wizardReceiptLoading {
                VStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                        .tint(Color(red: 0.44, green: 0.90, blue: 0.62))
                    Text("PRINTING YOUR SLIP...")
                        .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.80))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let slip = store.wizardActiveReceipt {
                let progress = store.wizardReceiptPrintProgress
                let startOffset: CGFloat = (slip.style == .activeUrge) ? -255.0 : -185.0
                ScrollView(showsIndicators: false) {
                    thermalReceiptCard(slip: slip)
                        .padding(.horizontal, 24)
                        .padding(.top, 0)
                        .padding(.bottom, 8)
                        .offset(y: startOffset * (1.0 - progress))
                }
                .clipped()
            }
        }
    }

    private func thermalReceiptCard(slip: PureReceiptSlip) -> some View {
        let doneCount = slip.tasks.filter(\.isDone).count
        let totalCount = slip.tasks.count
        let allDone = totalCount > 0 && doneCount == totalCount
        let ink = Color(red: 0.11, green: 0.12, blue: 0.14)
        let mutedInk = Color(red: 0.38, green: 0.40, blue: 0.44)
        let paper = Color(red: 0.98, green: 0.97, blue: 0.94)
        let emeraldInk = Color(red: 0.08, green: 0.56, blue: 0.34)
        let stampFmt: DateFormatter = {
            let f = DateFormatter()
            f.dateFormat = "dd MMM · HH:mm"
            return f
        }()

        return VStack(alignment: .leading, spacing: 4.5) {
            // Compact single-line summary (no PURE header, no receipt code, no local badge)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(slip.kindLabel.uppercased())
                    .font(.system(size: 8.4, weight: .black, design: .monospaced))
                    .foregroundStyle(ink)
                if let intensity = slip.intensity {
                    Text("· \(intensity)/10")
                        .font(.system(size: 8.2, weight: .black, design: .monospaced))
                        .foregroundStyle(intensity >= 7 ? Color(red: 0.82, green: 0.22, blue: 0.20) : emeraldInk)
                }
                Spacer()
                Text(stampFmt.string(from: slip.loggedAt))
                    .font(.system(size: 7.4, weight: .semibold, design: .monospaced))
                    .foregroundStyle(mutedInk)
            }

            HStack(spacing: 4) {
                Text(slip.place)
                    .font(.system(size: 7.4, weight: .semibold, design: .monospaced))
                    .foregroundStyle(mutedInk)
                if !slip.triggers.isEmpty {
                    Text("· \(slip.triggers.prefix(3).joined(separator: ", "))")
                        .font(.system(size: 7.4, weight: .medium, design: .monospaced))
                        .foregroundStyle(mutedInk)
                        .lineLimit(1)
                }
            }

            Text(slip.headline)
                .font(.system(size: 8.4, weight: .semibold, design: .rounded))
                .foregroundStyle(ink)
                .fixedSize(horizontal: false, vertical: true)

            receiptDivider(color: mutedInk.opacity(0.32))

            // Purpose-Built Body by Slip Type
            switch slip.style {
            case .activeUrge:
                // Compact Interactive In-Room Checklist (4 fresh unique science-backed tasks)
                VStack(spacing: 3.5) {
                    ForEach(slip.tasks) { task in
                        Button {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                                store.toggleReceiptTask(id: task.id)
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 5) {
                                Image(systemName: task.isDone ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(task.isDone ? emeraldInk : ink.opacity(0.65))
                                    .padding(.top, 0.5)

                                Text(task.title)
                                    .font(.system(size: 8.4, weight: task.isDone ? .medium : .semibold, design: .rounded))
                                    .strikethrough(task.isDone, color: emeraldInk)
                                    .foregroundStyle(task.isDone ? mutedInk : ink)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                Text(task.durationTag)
                                    .font(.system(size: 7.3, weight: .bold, design: .monospaced))
                                    .foregroundStyle(task.isDone ? emeraldInk : mutedInk)
                            }
                            .padding(.horizontal, 5.5)
                            .padding(.vertical, 3.5)
                            .background(
                                task.isDone ? emeraldInk.opacity(0.10) : ink.opacity(0.04),
                                in: RoundedRectangle(cornerRadius: 5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

            case .resistedUrge:
                // Victory Slip (No urge checklist, no doctor names)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(emeraldInk)
                        Text("VICTORY LOCKED IN")
                            .font(.system(size: 8.2, weight: .black, design: .monospaced))
                            .foregroundStyle(emeraldInk)
                    }
                    if let insight = slip.insightLine {
                        Text(insight)
                            .font(.system(size: 8.2, weight: .medium, design: .rounded))
                            .foregroundStyle(ink.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(emeraldInk.opacity(0.10), in: RoundedRectangle(cornerRadius: 6))

            case .relapseReset:
                // Calm, Shame-Free Reset & Streak Reset Slip (No urge checklist, no doctor names)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.counterclockwise.circle.fill")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(Color(red: 0.72, green: 0.28, blue: 0.24))
                        Text("FRESH START · STREAK RESET")
                            .font(.system(size: 7.9, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(red: 0.72, green: 0.28, blue: 0.24))
                    }
                    if let insight = slip.insightLine {
                        Text(insight)
                            .font(.system(size: 8.1, weight: .medium, design: .rounded))
                            .foregroundStyle(ink.opacity(0.86))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let note = slip.notePreview, !note.isEmpty {
                        Text("Note saved to Journal: \"\(note)\"")
                            .font(.system(size: 7.7, weight: .semibold, design: .rounded))
                            .foregroundStyle(mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 2)
                    }
                }
                .padding(7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ink.opacity(0.055), in: RoundedRectangle(cornerRadius: 6))

            case .reflectionNote:
                // Saved Reflection Slip (No urge checklist!)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Image(systemName: "book.closed.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(red: 0.36, green: 0.28, blue: 0.64))
                        Text("SAVED TO JOURNAL")
                            .font(.system(size: 7.8, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(red: 0.36, green: 0.28, blue: 0.64))
                    }
                    if let preview = slip.notePreview {
                        Text(preview)
                            .font(.system(size: 8.2, weight: .medium, design: .rounded))
                            .foregroundStyle(ink.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(red: 0.36, green: 0.28, blue: 0.64).opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
            }

            receiptDivider(color: mutedInk.opacity(0.32))

            // Unique Never-Repeating Quote
            Text("\"\(slip.encouragement)\"")
                .font(.system(size: 8.0, weight: .semibold, design: .rounded))
                .italic()
                .foregroundStyle(ink.opacity(0.82))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 1)

            // Compact Footer
            HStack(spacing: 6) {
                if slip.style == .activeUrge {
                    Text(allDone ? "✓ ALL DONE" : "DONE \(doneCount)/\(totalCount)")
                        .font(.system(size: 7.6, weight: .black, design: .monospaced))
                        .foregroundStyle(allDone ? emeraldInk : mutedInk)
                } else if let stat = slip.footerStat {
                    Text(stat.uppercased())
                        .font(.system(size: 7.4, weight: .bold, design: .monospaced))
                        .foregroundStyle(slip.style == .resistedUrge ? emeraldInk : mutedInk)
                }

                Spacer()

                if slip.style == .activeUrge && store.wizardActiveUrgeEventID != nil {
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                            store.markActiveSlipUrgeAsResisted()
                        }
                    } label: {
                        HStack(spacing: 3.5) {
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 8.2, weight: .bold))
                            Text("I Beat This Urge")
                                .font(.system(size: 8.1, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(emeraldInk, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    ChartHapticTickEngine.shared.playTick(step: 2)
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                        store.notchSubMode = 0
                    }
                } label: {
                    Text(slip.style == .activeUrge ? "Close" : "Done")
                        .font(.system(size: 8.2, weight: .bold, design: .rounded))
                        .foregroundStyle(slip.style == .activeUrge ? ink : .white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4.5)
                        .background(slip.style == .activeUrge ? ink.opacity(0.12) : ink, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 11)
        .padding(.top, 9)
        .padding(.bottom, 13)
        .background(
            ReceiptTicketShape(toothWidth: 9, toothHeight: 4.5)
                .fill(paper)
                .shadow(color: .black.opacity(0.36), radius: 7, y: 3)
        )
    }

    private func receiptDivider(color: Color) -> some View {
        Rectangle()
            .fill(.clear)
            .frame(height: 1)
            .overlay(
                GeometryReader { geo in
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: 0.5))
                        p.addLine(to: CGPoint(x: geo.size.width, y: 0.5))
                    }
                    .stroke(color, style: StrokeStyle(lineWidth: 0.9, dash: [3, 3]))
                }
            )
    }
}
