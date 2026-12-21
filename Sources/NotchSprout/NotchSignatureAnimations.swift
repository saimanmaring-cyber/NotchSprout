import Foundation
import Observation
import SwiftUI

// MARK: - Animation Director (Zero @State — 0% Idle CPU)

@MainActor
@Observable
final class NotchAnimationDirector {
    // Kept at 0.0 for compatibility with progress card
    var sparkLandingPulse: Double = 0.0


    // 3. Quiet Bioluminescent Fireflies (15m / 30m / 45m Deep-Focus Milestones)
    struct FireflyParticle: Identifiable {
        let id: UUID
        let baseAngle: Double
        let speedX: Double
        let speedY: Double
        let phase: Double
        let breathFreq: Double
        let warmTone: Bool
        var spawnedAt: TimeInterval
        var scatterStartedAt: TimeInterval?
        var scatterAngle: Double
    }
    var fireflies: [FireflyParticle] = []
    private var fireflyCleanupTask: Task<Void, Never>? = nil

    // 4. Physical Split-Flap Clock Flip (Final 10s Countdown & PURE Hour/Day Rollovers)
    var splitFlapCurrentText: [String: String] = [:]
    var splitFlapPrevText: [String: String] = [:]
    var splitFlapStartTime: [String: TimeInterval] = [:]
    var splitFlapActiveSlots: Set<String> = []
    private var splitFlapTasks: [String: Task<Void, Never>] = [:]


    // MARK: - 3. Bioluminescent Fireflies (15m -> 2, 30m -> 3, 45m -> 5)

    func syncDeepFocusFireflies(elapsedSeconds: Int, isRunning: Bool, isBreakMode: Bool) {
        guard isRunning && !isBreakMode else { return }
        let targetCount: Int
        if elapsedSeconds >= 2700 {
            targetCount = 5
        } else if elapsedSeconds >= 1800 {
            targetCount = 3
        } else if elapsedSeconds >= 900 {
            targetCount = 2
        } else {
            targetCount = 0
        }

        let activeCount = fireflies.filter { $0.scatterStartedAt == nil }.count
        guard targetCount > activeCount else { return }

        fireflyCleanupTask?.cancel()
        fireflyCleanupTask = nil
        let now = Date().timeIntervalSinceReferenceDate
        for i in activeCount..<targetCount {
            let particle = FireflyParticle(
                id: UUID(),
                baseAngle: Double(i) * 1.28 + Double.random(in: -0.25...0.25),
                speedX: Double.random(in: 0.34...0.58),
                speedY: Double.random(in: 0.28...0.48),
                phase: Double(i) * 1.7 + Double.random(in: 0...2.0),
                breathFreq: Double.random(in: 0.85...1.35),
                warmTone: (i % 2 == 0),
                spawnedAt: now,
                scatterStartedAt: nil,
                scatterAngle: Double(i) * 1.25 + Double.random(in: -0.4...0.4)
            )
            fireflies.append(particle)
        }
    }

    func scatterFireflies() {
        guard !fireflies.isEmpty else { return }
        let now = Date().timeIntervalSinceReferenceDate
        var updated = fireflies
        for i in updated.indices where updated[i].scatterStartedAt == nil {
            updated[i].scatterStartedAt = now
        }
        fireflies = updated

        fireflyCleanupTask?.cancel()
        fireflyCleanupTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 800_000_000)
            if Task.isCancelled { return }
            self?.fireflies.removeAll()
            self?.fireflyCleanupTask = nil
        }
    }

    // MARK: - 4. Physical Split-Flap Clock Flip

    func recordSplitFlapChange(slotID: String, newText: String, shouldFlip: Bool) {
        let existing = splitFlapCurrentText[slotID]
        if existing == nil {
            splitFlapCurrentText[slotID] = newText
            splitFlapPrevText[slotID] = newText
            return
        }
        guard existing != newText else { return }

        if !shouldFlip {
            splitFlapCurrentText[slotID] = newText
            splitFlapPrevText[slotID] = newText
            splitFlapActiveSlots.remove(slotID)
            return
        }

        splitFlapPrevText[slotID] = existing
        splitFlapCurrentText[slotID] = newText
        splitFlapStartTime[slotID] = Date().timeIntervalSinceReferenceDate
        splitFlapActiveSlots.insert(slotID)

        splitFlapTasks[slotID]?.cancel()
        splitFlapTasks[slotID] = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 410_000_000)
            if Task.isCancelled { return }
            self?.splitFlapActiveSlots.remove(slotID)
            self?.splitFlapPrevText[slotID] = newText
            self?.splitFlapTasks[slotID] = nil
        }
    }
}


// MARK: - 3. Quiet Bioluminescent Fireflies Overlay (Deep Focus Milestones)

struct BioluminescentFirefliesOverlay: View {
    var director: NotchAnimationDirector

    var body: some View {
        if !director.fireflies.isEmpty {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let now = tl.date.timeIntervalSinceReferenceDate

                Canvas { ctx, size in
                    guard size.width > 40, size.height > 20 else { return }
                    let w = size.width
                    let h = size.height

                    for f in director.fireflies {
                        let age = max(0, now - f.spawnedAt)
                        let spawnFade = min(1.0, age / 1.1)

                        var scatterProgress = 0.0
                        if let sTime = f.scatterStartedAt {
                            scatterProgress = min(1.0, max(0.0, (now - sTime) / 0.75))
                        }
                        let alpha = spawnFade * (1.0 - scatterProgress)
                        guard alpha > 0.01 else { continue }

                        let t = now
                        let normX = 0.5 + 0.44 * cos(t * f.speedX + f.baseAngle)
                        let normY = 0.5 + 0.42 * sin(t * f.speedY + f.phase)
                        let scatterDist = CGFloat(scatterProgress * scatterProgress) * 44.0
                        let x = CGFloat(normX) * (w - 16) + 8 + cos(CGFloat(f.scatterAngle)) * scatterDist
                        let y = CGFloat(normY) * (h - 14) + 7 + sin(CGFloat(f.scatterAngle)) * scatterDist

                        let breath = 0.42 + 0.58 * (0.5 + 0.5 * sin(t * f.breathFreq + f.phase))
                        let glowColor = f.warmTone
                            ? Color(red: 1.0, green: 0.80, blue: 0.34)
                            : Color(red: 0.72, green: 0.96, blue: 0.44)

                        let haloR: CGFloat = 7.5
                        let haloRect = CGRect(x: x - haloR, y: y - haloR, width: haloR * 2, height: haloR * 2)
                        ctx.fill(
                            Path(ellipseIn: haloRect),
                            with: .radialGradient(
                                Gradient(colors: [glowColor.opacity(0.42 * breath * alpha), .clear]),
                                center: CGPoint(x: x, y: y),
                                startRadius: 0.5,
                                endRadius: haloR
                            )
                        )

                        let coreR: CGFloat = 1.6
                        let coreRect = CGRect(x: x - coreR, y: y - coreR, width: coreR * 2, height: coreR * 2)
                        ctx.fill(Path(ellipseIn: coreRect), with: .color(.white.opacity(0.88 * breath * alpha)))
                    }
                }
            }
            .allowsHitTesting(false)
        }
    }
}

// MARK: - 4. Physical Split-Flap Clock Flip View (Zero @State)

struct SplitFlapTextView: View {
    let text: String
    let slotID: String
    var director: NotchAnimationDirector
    var shouldFlipOnChange: Bool = true
    var font: Font
    var color: Color
    var flapBackground: Color = Color(red: 0.08, green: 0.09, blue: 0.11)

    var body: some View {
        let isFlipping = director.splitFlapActiveSlots.contains(slotID)
        let prevText = director.splitFlapPrevText[slotID] ?? text
        let startTime = director.splitFlapStartTime[slotID] ?? 0

        Group {
            if isFlipping {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { tl in
                    let p = min(1.0, max(0.0, (tl.date.timeIntervalSinceReferenceDate - startTime) / 0.36))
                    splitFlapRow(current: text, previous: prevText, progress: p)
                }
            } else {
                Text(text)
                    .font(font)
                    .monospacedDigit()
                    .foregroundStyle(color)
            }
        }
        .onAppear {
            director.recordSplitFlapChange(slotID: slotID, newText: text, shouldFlip: false)
        }
        .onChange(of: text) { _, newValue in
            director.recordSplitFlapChange(slotID: slotID, newText: newValue, shouldFlip: shouldFlipOnChange)
        }
    }

    private func splitFlapRow(current: String, previous: String, progress: Double) -> some View {
        let currChars = Array(current)
        let prevChars = Array(previous)

        return HStack(spacing: 0) {
            ForEach(0..<currChars.count, id: \.self) { idx in
                let newChar = String(currChars[idx])
                let offset = currChars.count - prevChars.count
                let prevIdx = idx - offset
                let oldChar = (prevIdx >= 0 && prevIdx < prevChars.count) ? String(prevChars[prevIdx]) : newChar

                if newChar == oldChar || newChar == ":" || newChar == " " {
                    Text(newChar)
                        .font(font)
                        .monospacedDigit()
                        .foregroundStyle(color)
                } else {
                    SplitFlapDigitCell(
                        oldChar: oldChar,
                        newChar: newChar,
                        progress: progress,
                        font: font,
                        color: color,
                        flapBackground: flapBackground
                    )
                }
            }
        }
    }
}

private struct SplitFlapDigitCell: View {
    let oldChar: String
    let newChar: String
    let progress: Double
    let font: Font
    let color: Color
    let flapBackground: Color

    var body: some View {
        let firstHalf = progress < 0.5
        let localP = firstHalf ? (progress / 0.5) : ((progress - 0.5) / 0.5)
        let topFoldAngle = firstHalf ? (-localP * 90.0) : -90.0
        let botFoldAngle = firstHalf ? 90.0 : ((1.0 - localP) * 90.0)

        ZStack {
            Text("8")
                .font(font)
                .opacity(0)

            halfDigit(newChar, isTop: true)
            halfDigit(oldChar, isTop: false)

            if firstHalf {
                halfDigit(oldChar, isTop: true)
                    .overlay(Color.black.opacity(localP * 0.45))
                    .rotation3DEffect(.degrees(topFoldAngle), axis: (x: 1, y: 0, z: 0), anchor: .bottom, perspective: 0.45)
            }

            if !firstHalf {
                halfDigit(newChar, isTop: false)
                    .overlay(Color.black.opacity((1.0 - localP) * 0.40))
                    .rotation3DEffect(.degrees(botFoldAngle), axis: (x: 1, y: 0, z: 0), anchor: .top, perspective: 0.45)
            }

            Rectangle()
                .fill(Color.black.opacity(0.65))
                .frame(height: 0.8)
        }
    }

    private func halfDigit(_ char: String, isTop: Bool) -> some View {
        Text(char)
            .font(font)
            .monospacedDigit()
            .foregroundStyle(color)
            .background(flapBackground.opacity(0.72), in: RoundedRectangle(cornerRadius: 2.5, style: .continuous))
            .mask(
                VStack(spacing: 0) {
                    if isTop {
                        Color.white
                        Color.clear
                    } else {
                        Color.clear
                        Color.white
                    }
                }
            )
    }
}
