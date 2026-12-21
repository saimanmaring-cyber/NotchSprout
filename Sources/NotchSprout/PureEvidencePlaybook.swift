import Foundation

/// Offline, 100% science-backed library of 100 common urge triggers and 1,000 completely unique
/// in-room / in-chair micro-actions grounded in peer-reviewed clinicians and neuroscientists.
@MainActor
final class PureEvidencePlaybook {
    static let shared = PureEvidencePlaybook()

    struct PlaybookFile: Codable {
        let version: String?
        let total_categories: Int?
        let total_triggers: Int?
        let total_unique_actions: Int?
        let categories: [PlaybookCategory]
    }

    struct PlaybookCategory: Codable, Identifiable {
        let name: String
        let science_summary: String
        let triggers: [PlaybookTrigger]

        var id: String { name }

        var shortTabLabel: String {
            let clean = name.components(separatedBy: ". ").dropFirst().joined(separator: ". ")
            let base = clean.isEmpty ? name : clean
            if base.localizedCaseInsensitiveContains("Stress") { return "Stress" }
            if base.localizedCaseInsensitiveContains("Boredom") { return "Boredom" }
            if base.localizedCaseInsensitiveContains("Loneliness") { return "Loneliness" }
            if base.localizedCaseInsensitiveContains("Late-Night") || base.localizedCaseInsensitiveContains("Bedroom") { return "Late Night" }
            if base.localizedCaseInsensitiveContains("Fatigue") || base.localizedCaseInsensitiveContains("Depletion") { return "Fatigue" }
            if base.localizedCaseInsensitiveContains("Social") || base.localizedCaseInsensitiveContains("Relationship") { return "Social" }
            if base.localizedCaseInsensitiveContains("Digital") || base.localizedCaseInsensitiveContains("Visual") { return "Digital" }
            if base.localizedCaseInsensitiveContains("Anxiety") || base.localizedCaseInsensitiveContains("Doubt") { return "Anxiety" }
            if base.localizedCaseInsensitiveContains("Celebration") || base.localizedCaseInsensitiveContains("Complacency") { return "Wins" }
            if base.localizedCaseInsensitiveContains("Cognitive") || base.localizedCaseInsensitiveContains("Thought") { return "Mind Traps" }
            return String(base.prefix(11))
        }
    }

    struct PlaybookTrigger: Codable, Identifiable {
        let name: String
        let actions: [PlaybookAction]

        var id: String { name }
    }

    struct PlaybookAction: Codable {
        let title: String
        let duration: String
        let framework: String

        var shortResearcher: String {
            if let range = framework.range(of: "—") {
                return framework[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if let range = framework.range(of: " - ") {
                return framework[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            }
            return framework
        }
    }

    struct SelectionResult {
        let tasks: [PureReceiptTask]
        let newlyUsedTitles: [String]
        let didResetPool: Bool
        let matchedTriggerSummary: String
    }

    private(set) var categories: [PlaybookCategory] = []
    private(set) var allTriggers: [String] = []
    private var triggerToCategoryIndex: [String: Int] = [:]
    private var triggerByNormalizedName: [String: PlaybookTrigger] = [:]

    /// Top everyday triggers surfaced first under the "Popular" tab in the wizard.
    var popularTriggers: [String] {
        let preferred = [
            "Exam or Academic Pressure",
            "Endless Reels, Shorts, or TikTok Scrolling",
            "Feeling Lonely While Alone in Your Room",
            "Late-Night Phone Scrolling in Bed",
            "Exhaustion After a Long Day",
            "Boredom During Unstructured Free Time",
            "Procrastinating on a Hard Study Task",
            "Accidental Explicit Exposure Online",
            "Sudden Intrusive Sexual Thought",
            "Overthinking a Worrisome Future",
            "Staying in Bed After Waking Up",
            "Feeling Unappreciated or Rejected",
            "Mental Burnout From Long Screen Hours",
            "Conflict With Partner, Family, or Friend",
            "Mindless YouTube Rabbit Hole",
            "\"Just One Quick Peek\" Bargain Thought"
        ]
        let existing = preferred.filter { triggerByNormalizedName[normalize($0)] != nil }
        if !existing.isEmpty { return existing }
        return Array(allTriggers.prefix(16))
    }

    private init() {
        loadFromBundle()
    }

    private func loadFromBundle() {
        var candidateURLs: [URL] = []
        if let bundleURL = Bundle.main.url(forResource: "pure_1000_playbook", withExtension: "json") {
            candidateURLs.append(bundleURL)
        }
        // Fallback paths for development / non-bundled runs
        let execDir = Bundle.main.bundleURL.deletingLastPathComponent()
        let cwdDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
        candidateURLs.append(execDir.appendingPathComponent("Resources/pure_1000_playbook.json"))
        candidateURLs.append(cwdDir.appendingPathComponent("Resources/pure_1000_playbook.json"))

        for url in candidateURLs {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(PlaybookFile.self, from: data),
               !decoded.categories.isEmpty {
                self.categories = decoded.categories
                rebuildIndexes()
                return
            }
        }
    }

    private func rebuildIndexes() {
        var triggers: [String] = []
        var catMap: [String: Int] = [:]
        var trigMap: [String: PlaybookTrigger] = [:]

        for (cIdx, cat) in categories.enumerated() {
            for trig in cat.triggers {
                triggers.append(trig.name)
                let norm = normalize(trig.name)
                catMap[norm] = cIdx
                trigMap[norm] = trig
            }
        }
        self.allTriggers = triggers
        self.triggerToCategoryIndex = catMap
        self.triggerByNormalizedName = trigMap
    }

    func triggersFor(categoryIndex: Int, searchQuery: String) -> [String] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            let tokens = q.split(separator: " ").map(String.init)
            return allTriggers.filter { name in
                let lower = name.lowercased()
                return tokens.allSatisfy { lower.contains($0) }
            }
        }
        if categoryIndex < 0 {
            return popularTriggers
        }
        guard categoryIndex < categories.count else { return popularTriggers }
        return categories[categoryIndex].triggers.map(\.name)
    }

    /// Picks 4 completely fresh, non-repeating in-room actions matched to the user's triggers,
    /// place, and intensity. Never repeats any previously shown action until the relevant pool rotates.
    func pickFourFreshActions(
        selectedTriggers: [String],
        place: String,
        intensity: Int,
        shownActionTitles: Set<String>
    ) -> SelectionResult {
        guard !categories.isEmpty else {
            return emergencyFallbackResult(selectedTriggers: selectedTriggers)
        }

        // 1. Resolve user triggers (both canonical & custom typed) to matched PlaybookTriggers + category indices
        var matchedTriggers: [PlaybookTrigger] = []
        var matchedCategoryIndices: [Int] = []
        var seenTriggerNorms: Set<String> = []

        for raw in selectedTriggers {
            if let (trig, cIdx) = resolveBestTrigger(for: raw) {
                let norm = normalize(trig.name)
                if seenTriggerNorms.insert(norm).inserted {
                    matchedTriggers.append(trig)
                }
                if !matchedCategoryIndices.contains(cIdx) {
                    matchedCategoryIndices.append(cIdx)
                }
            }
        }

        // If user didn't pick any trigger, match gently by place/intensity
        if matchedTriggers.isEmpty {
            let placeLower = place.lowercased()
            if placeLower.contains("bed") {
                if let (t, c) = resolveBestTrigger(for: "Late-Night Phone Scrolling in Bed") {
                    matchedTriggers.append(t)
                    matchedCategoryIndices.append(c)
                }
            } else if placeLower.contains("desk") || placeLower.contains("study") {
                if let (t, c) = resolveBestTrigger(for: "Procrastinating on a Hard Study Task") {
                    matchedTriggers.append(t)
                    matchedCategoryIndices.append(c)
                }
            } else if intensity >= 7 {
                if let (t, c) = resolveBestTrigger(for: "Sudden Intrusive Sexual Thought") {
                    matchedTriggers.append(t)
                    matchedCategoryIndices.append(c)
                }
            } else if let firstCat = categories.first, let firstTrig = firstCat.triggers.first {
                matchedTriggers.append(firstTrig)
                matchedCategoryIndices.append(0)
            }
        }

        // 2. Build Tier 1 (interleaved across matched triggers), Tier 2 (same category siblings), Tier 3 (all 1,000)
        var tier1: [PlaybookAction] = []
        let maxLen = matchedTriggers.map { $0.actions.count }.max() ?? 0
        for i in 0..<maxLen {
            for trig in matchedTriggers {
                if i < trig.actions.count {
                    tier1.append(trig.actions[i])
                }
            }
        }

        var tier2: [PlaybookAction] = []
        for cIdx in matchedCategoryIndices where cIdx < categories.count {
            for trig in categories[cIdx].triggers {
                if !seenTriggerNorms.contains(normalize(trig.name)) {
                    tier2.append(contentsOf: trig.actions)
                }
            }
        }

        let tier3: [PlaybookAction] = categories.flatMap { $0.triggers.flatMap(\.actions) }

        // 3. Score candidates for intensity & place while preserving fresh variety
        func prioritize(_ list: [PlaybookAction]) -> [PlaybookAction] {
            let isHigh = intensity >= 7
            let isBed = place.lowercased().contains("bed")
            return list.sorted { a, b in
                scoreAction(a, highIntensity: isHigh, inBed: isBed) > scoreAction(b, highIntensity: isHigh, inBed: isBed)
            }
        }

        var picked: [PlaybookAction] = []
        var pickedNorms: Set<String> = []
        var didResetPool = false

        func takeUnseen(from pool: [PlaybookAction], ignoreHistory: Bool) {
            let ordered = prioritize(pool)
            for act in ordered {
                guard picked.count < 4 else { break }
                let norm = normalize(act.title)
                if pickedNorms.contains(norm) { continue }
                if !ignoreHistory && shownActionTitles.contains(norm) { continue }
                picked.append(act)
                pickedNorms.insert(norm)
            }
        }

        takeUnseen(from: tier1, ignoreHistory: false)
        if picked.count < 4 { takeUnseen(from: tier2, ignoreHistory: false) }
        if picked.count < 4 { takeUnseen(from: tier3, ignoreHistory: false) }

        // Only if the user has completed ALL 1,000 unique actions do we cleanly rotate the pool
        if picked.count < 4 {
            didResetPool = true
            takeUnseen(from: tier1, ignoreHistory: true)
            if picked.count < 4 { takeUnseen(from: tier2, ignoreHistory: true) }
            if picked.count < 4 { takeUnseen(from: tier3, ignoreHistory: true) }
        }

        let receiptTasks = picked.map { act in
            PureReceiptTask(
                title: act.title,
                durationTag: act.duration,
                researcherTag: act.shortResearcher
            )
        }

        let summary = matchedTriggers.prefix(2).map(\.name).joined(separator: " + ")
        return SelectionResult(
            tasks: receiptTasks,
            newlyUsedTitles: picked.map { normalize($0.title) },
            didResetPool: didResetPool,
            matchedTriggerSummary: summary
        )
    }

    // MARK: - Victory & Reset Slip Insights (Non-Checklist, Clean Human Text)

    func buildResistedVictorySummary(triggers: [String], place: String, intensity: Int, totalResisted: Int) -> (headline: String, insight: String) {
        let topTrigger = triggers.first ?? "that wave"
        let headline = intensity >= 7
            ? "You outlasted a heavy \(intensity)/10 wave and stayed in full control."
            : "Wave resisted cleanly at \(intensity)/10 — your brain just built a stronger path."
        let insight = "Standing steady through \"\(topTrigger)\" at \(place) weakens the old habit loop every single time. Win #\(max(1, totalResisted)) is locked in."
        return (headline, insight)
    }

    func buildRelapseResetSummary(triggers: [String], place: String, intensity: Int, count: Int, isBackdated: Bool) -> (headline: String, insight: String) {
        let topTrigger = triggers.first ?? "an unguarded moment"
        let countNote = count > 1 ? " (\(count)x)" : ""
        let headline = isBackdated
            ? "Past relapse\(countNote) logged honestly — your streak now counts cleanly from that moment."
            : "Logged honestly\(countNote) — your current streak has been reset to 0m. No shame, clean start right now."
        let insight = "Pattern noted: \"\(topTrigger)\" at \(place) (\(intensity)/10). Honesty breaks the shame cycle — drink a glass of water, step away from the screen, and win the next 10 minutes cleanly."
        return (headline, insight)
    }

    // MARK: - Matching & Scoring Helpers

    private func resolveBestTrigger(for input: String) -> (PlaybookTrigger, Int)? {
        let norm = normalize(input)
        if let exact = triggerByNormalizedName[norm], let cIdx = triggerToCategoryIndex[norm] {
            return (exact, cIdx)
        }

        // Token overlap matching for custom comma-separated triggers (e.g. "reels", "exam stress", "lonely")
        let stopWords: Set<String> = ["the", "and", "for", "with", "from", "into", "your", "when", "after", "feeling", "being", "about", "that", "this", "just", "over"]
        let inputTokens = Set(
            norm.split(separator: " ")
                .map(String.init)
                .filter { $0.count >= 3 && !stopWords.contains($0) }
        )
        guard !inputTokens.isEmpty else { return nil }

        var bestScore = 0
        var bestMatch: (PlaybookTrigger, Int)? = nil

        for (cIdx, cat) in categories.enumerated() {
            let catNorm = normalize(cat.name)
            for trig in cat.triggers {
                let trigNorm = normalize(trig.name)
                var score = 0
                for tok in inputTokens {
                    if trigNorm.contains(tok) { score += 5 }
                    else if catNorm.contains(tok) { score += 2 }
                }
                if score > bestScore {
                    bestScore = score
                    bestMatch = (trig, cIdx)
                }
            }
        }
        return bestMatch
    }

    private func scoreAction(_ action: PlaybookAction, highIntensity: Bool, inBed: Bool) -> Int {
        let lower = (action.title + " " + action.framework).lowercased()
        var score = 0
        if highIntensity {
            if lower.contains("cold") || lower.contains("splash") || lower.contains("tipp") || lower.contains("dive") { score += 4 }
            if lower.contains("sigh") || lower.contains("breath") || lower.contains("exhale") { score += 3 }
            if lower.contains("pushup") || lower.contains("squat") || lower.contains("stand") || lower.contains("walk") { score += 3 }
            if lower.contains("phone") || lower.contains("close") || lower.contains("lock") { score += 2 }
        }
        if inBed {
            if lower.contains("bed") || lower.contains("feet") || lower.contains("stand") || lower.contains("lamp") || lower.contains("across the room") {
                score += 4
            }
        }
        return score
    }

    private func normalize(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: "[^a-z0-9 ]", with: " ", options: .regularExpression)
            .split(separator: " ")
            .joined(separator: " ")
    }

    private func emergencyFallbackResult(selectedTriggers: [String]) -> SelectionResult {
        let fallback = [
            PureReceiptTask(title: "Place your phone face-down across the room for 10 minutes", durationTag: "15s", researcherTag: ""),
            PureReceiptTask(title: "Do 3 physiological sighs: double inhale through nose, long slow exhale", durationTag: "30s", researcherTag: ""),
            PureReceiptTask(title: "Stand up and perform 15 brisk squats beside your chair", durationTag: "40s", researcherTag: ""),
            PureReceiptTask(title: "Drink a full glass of cool water slowly while looking at a distant point", durationTag: "30s", researcherTag: "")
        ]
        return SelectionResult(
            tasks: fallback,
            newlyUsedTitles: fallback.map { normalize($0.title) },
            didResetPool: false,
            matchedTriggerSummary: selectedTriggers.first ?? "General"
        )
    }
}
