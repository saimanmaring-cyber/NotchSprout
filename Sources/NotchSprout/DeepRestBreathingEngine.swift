import AppKit
import AVFoundation
import SwiftUI

// MARK: - Science-Backed Deep Rest Breathing Patterns & Pace

/// Science-backed breathing patterns tailored for study breaks and nervous-system recovery.
enum DeepRestBreathPattern: String, CaseIterable, Identifiable, Sendable {
    case autoReset = "Auto"
    case boxFocus = "Box"
    case coherentWave = "Wave"
    case unwind478 = "4-7-8"

    var id: String { rawValue }

    var fullName: String {
        switch self {
        case .autoReset: return "Auto Reset"
        case .boxFocus: return "Box Focus"
        case .coherentWave: return "Coherent Wave"
        case .unwind478: return "4-7-8 Unwind"
        }
    }

    var shortSubtitle: String {
        switch self {
        case .autoReset: return "3 sighs → 4-6 calm"
        case .boxFocus: return "4-4-4-4 steady focus"
        case .coherentWave: return "5.5-5.5 smooth flow"
        case .unwind478: return "4-7-8 deep release"
        }
    }

    var next: DeepRestBreathPattern {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .autoReset }
        return all[(idx + 1) % all.count]
    }
}

/// Adaptive lung-comfort pace multiplier so no one ever feels strained or short of breath.
enum DeepRestBreathPace: String, CaseIterable, Identifiable, Sendable {
    case gentle = "Gentle"
    case standard = "Normal"
    case deep = "Deep"

    var id: String { rawValue }

    var durationMultiplier: Double {
        switch self {
        case .gentle: return 0.85
        case .standard: return 1.00
        case .deep: return 1.18
        }
    }

    var next: DeepRestBreathPace {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .standard }
        return all[(idx + 1) % all.count]
    }
}

enum DeepRestBreathPhase: String, Equatable, Sendable {
    case inhale
    case topUp
    case holdFull
    case exhale
    case holdEmpty
}

/// Deterministic snapshot of the breathing animation, copy, and progressive body-scan cue at any timestamp.
struct DeepRestBreathSnapshot: Sendable {
    let phase: DeepRestBreathPhase
    let phaseLabel: String
    let phaseInstruction: String
    /// Organic lung expansion in 0.0...1.0 (0.18 at rest, 1.0 at peak inhale).
    let expansion: Double
    /// Progress within the current phase (0.0...1.0).
    let phaseProgress: Double
    /// 0.0...1.0 pulse active during the Physiological Sigh's second "top-up" inhale for the outward ripple ring.
    let topUpRipple: Double
    /// 0.0...1.0 calm stillness shimmer active during holds.
    let holdShimmer: Double
    /// 1-based breath count since the current break or pattern began.
    let breathNumber: Int
    /// Context badge (e.g. "Sigh 2/3", "Slow Calm 4-6", "Box 4-4-4-4").
    let subModeBadge: String
    /// Progressive body-release cue rotating gently every 2 breaths.
    let bodyScanCue: String
    /// True during the final 15 seconds warm-return sunrise transition.
    let isWarmReturn: Bool

    private static let bodyScanCues: [String] = [
        "Soften the muscles around your eyes and forehead",
        "Unclench your jaw and let your tongue rest softly",
        "Let your shoulders drop an inch away from your ears",
        "Relax your hands and let your belly soften",
        "Nothing to solve right now — just follow the exhale"
    ]

    /// Smooth cosine ease-in-out curve that matches natural lung acceleration and soft turnaround.
    private static func cosineEase(_ u: Double) -> Double {
        let clamped = max(0.0, min(1.0, u))
        return 0.5 - 0.5 * cos(clamped * .pi)
    }

    /// Evaluates the exact breathing state at `elapsed` seconds since the Deep Rest pattern began.
    static func evaluate(
        elapsed: Double,
        pattern: DeepRestBreathPattern,
        pace: DeepRestBreathPace,
        isWarmReturn: Bool
    ) -> DeepRestBreathSnapshot {
        let scale = pace.durationMultiplier
        let tTotal = max(0.0, elapsed)

        let phase: DeepRestBreathPhase
        let phaseLabel: String
        let phaseInstruction: String
        let expansion: Double
        let phaseProgress: Double
        var topUpRipple: Double = 0.0
        var holdShimmer: Double = 0.0
        let breathNumber: Int
        let subModeBadge: String

        switch pattern {
        case .autoReset:
            // Phase A: First 3 breaths are Physiological Sighs (~27s) to drop acute stress immediately.
            // Phase B: Seamlessly transitions into 4-in / 6-out Slow Calm so longer breaks feel effortless and never dizzy.
            let sighIn1 = 2.4 * scale
            let sighTop = 1.0 * scale
            let sighOut = 5.6 * scale
            let sighCycle = sighIn1 + sighTop + sighOut
            let sighStageTotal = sighCycle * 3.0

            if tTotal < sighStageTotal {
                let idx = Int(tTotal / sighCycle)
                let localT = tTotal - Double(idx) * sighCycle
                breathNumber = idx + 1
                subModeBadge = "Sigh \(min(3, idx + 1))/3"

                if localT < sighIn1 {
                    let u = localT / sighIn1
                    phase = .inhale
                    phaseLabel = "Inhale"
                    phaseInstruction = isWarmReturn ? "One last grounding breath" : "Inhale softly through nose"
                    expansion = 0.18 + cosineEase(u) * 0.62 // 0.18 -> 0.80
                    phaseProgress = u
                } else if localT < sighIn1 + sighTop {
                    let u = (localT - sighIn1) / sighTop
                    phase = .topUp
                    phaseLabel = "Top-up"
                    phaseInstruction = "Tiny second sip of air"
                    expansion = 0.80 + cosineEase(u) * 0.20 // 0.80 -> 1.00
                    phaseProgress = u
                    topUpRipple = u
                } else {
                    let u = (localT - sighIn1 - sighTop) / sighOut
                    phase = .exhale
                    phaseLabel = "Long exhale"
                    phaseInstruction = isWarmReturn ? "Ease gently back to focus" : "Long, slow exhale..."
                    expansion = 1.00 - cosineEase(u) * 0.82 // 1.00 -> 0.18
                    phaseProgress = u
                }
            } else {
                let calmElapsed = tTotal - sighStageTotal
                let calmIn = 4.0 * scale
                let calmOut = 6.0 * scale
                let calmCycle = calmIn + calmOut
                let idx = Int(calmElapsed / calmCycle)
                let localT = calmElapsed - Double(idx) * calmCycle
                breathNumber = 3 + idx + 1
                subModeBadge = "Slow Calm 4-6"

                if localT < calmIn {
                    let u = localT / calmIn
                    phase = .inhale
                    phaseLabel = "Inhale"
                    phaseInstruction = isWarmReturn ? "One last grounding breath" : "Breathe in gently..."
                    expansion = 0.18 + cosineEase(u) * 0.82
                    phaseProgress = u
                } else {
                    let u = (localT - calmIn) / calmOut
                    phase = .exhale
                    phaseLabel = "Long exhale"
                    phaseInstruction = isWarmReturn ? "Ease gently back to focus" : "Slow, unhurried exhale..."
                    expansion = 1.00 - cosineEase(u) * 0.82
                    phaseProgress = u
                }
            }

        case .boxFocus:
            let seg = 4.0 * scale
            let cycle = seg * 4.0
            let idx = Int(tTotal / cycle)
            let localT = tTotal - Double(idx) * cycle
            breathNumber = idx + 1
            subModeBadge = "Box 4-4-4-4"

            if localT < seg {
                let u = localT / seg
                phase = .inhale
                phaseLabel = "Inhale"
                phaseInstruction = isWarmReturn ? "One last grounding breath" : "Steady inhale through nose"
                expansion = 0.18 + cosineEase(u) * 0.82
                phaseProgress = u
            } else if localT < seg * 2.0 {
                let u = (localT - seg) / seg
                phase = .holdFull
                phaseLabel = "Hold"
                phaseInstruction = "Hold gently — stay soft"
                expansion = 1.00
                phaseProgress = u
                holdShimmer = 0.5 + 0.5 * sin(u * .pi * 2.0)
            } else if localT < seg * 3.0 {
                let u = (localT - seg * 2.0) / seg
                phase = .exhale
                phaseLabel = "Exhale"
                phaseInstruction = isWarmReturn ? "Ease gently back to focus" : "Smooth, even exhale"
                expansion = 1.00 - cosineEase(u) * 0.82
                phaseProgress = u
            } else {
                let u = (localT - seg * 3.0) / seg
                phase = .holdEmpty
                phaseLabel = "Rest"
                phaseInstruction = "Rest empty for a calm beat"
                expansion = 0.18
                phaseProgress = u
                holdShimmer = 0.5 + 0.5 * sin(u * .pi * 2.0)
            }

        case .coherentWave:
            let half = 5.5 * scale
            let cycle = half * 2.0
            let idx = Int(tTotal / cycle)
            let localT = tTotal - Double(idx) * cycle
            breathNumber = idx + 1
            subModeBadge = "Coherent 5.5-5.5"

            if localT < half {
                let u = localT / half
                phase = .inhale
                phaseLabel = "Inhale"
                phaseInstruction = isWarmReturn ? "One last grounding breath" : "Smooth wave in..."
                expansion = 0.18 + cosineEase(u) * 0.82
                phaseProgress = u
            } else {
                let u = (localT - half) / half
                phase = .exhale
                phaseLabel = "Exhale"
                phaseInstruction = isWarmReturn ? "Ease gently back to focus" : "Smooth wave out..."
                expansion = 1.00 - cosineEase(u) * 0.82
                phaseProgress = u
            }

        case .unwind478:
            let dIn = 4.0 * scale
            let dHold = 7.0 * scale
            let dOut = 8.0 * scale
            let cycle = dIn + dHold + dOut
            let idx = Int(tTotal / cycle)
            let localT = tTotal - Double(idx) * cycle
            breathNumber = idx + 1
            subModeBadge = "4-7-8 Unwind"

            if localT < dIn {
                let u = localT / dIn
                phase = .inhale
                phaseLabel = "Inhale"
                phaseInstruction = isWarmReturn ? "One last grounding breath" : "Quiet inhale through nose"
                expansion = 0.18 + cosineEase(u) * 0.82
                phaseProgress = u
            } else if localT < dIn + dHold {
                let u = (localT - dIn) / dHold
                phase = .holdFull
                phaseLabel = "Hold"
                phaseInstruction = "Float softly — release tension"
                expansion = 1.00
                phaseProgress = u
                holdShimmer = 0.5 + 0.5 * sin(u * .pi * 3.0)
            } else {
                let u = (localT - dIn - dHold) / dOut
                phase = .exhale
                phaseLabel = "Long exhale"
                phaseInstruction = isWarmReturn ? "Ease gently back to focus" : "Long, releasing exhale..."
                expansion = 1.00 - cosineEase(u) * 0.82
                phaseProgress = u
            }
        }

        let cueIndex = ((max(1, breathNumber) - 1) / 2) % bodyScanCues.count
        let cue = isWarmReturn
            ? "Warm sunrise return — gently bring your focus back"
            : bodyScanCues[cueIndex]

        return DeepRestBreathSnapshot(
            phase: phase,
            phaseLabel: phaseLabel,
            phaseInstruction: phaseInstruction,
            expansion: expansion,
            phaseProgress: phaseProgress,
            topUpRipple: topUpRipple,
            holdShimmer: holdShimmer,
            breathNumber: breathNumber,
            subModeBadge: subModeBadge,
            bodyScanCue: cue,
            isWarmReturn: isWarmReturn
        )
    }
}

// MARK: - Eyes-Closed Audio & Subtle Haptic Breath Guide

/// Ultra-gentle synthesized warm tone guide so you can close your eyes during Deep Rest
/// and stay effortlessly in sync with every inhale, top-up/hold, exhale, and sunrise return.
@MainActor
final class DeepRestAudioGuide {
    static let shared = DeepRestAudioGuide()

    private var inhalePlayer: AVAudioPlayer?
    private var topUpHoldPlayer: AVAudioPlayer?
    private var exhalePlayer: AVAudioPlayer?
    private var sunrisePlayer: AVAudioPlayer?

    private var lastPhaseKey: String = ""
    private var didPlaySunriseForCurrentBreak: Bool = false

    private init() {
        let inhaleData = Self.makeWarmSwellWAV(startFreq: 220.0, endFreq: 293.66, duration: 1.55, harmonicMix: 0.22)
        if let p = try? AVAudioPlayer(data: inhaleData) {
            p.volume = 0.24
            p.prepareToPlay()
            inhalePlayer = p
        }
        let shimmerData = Self.makeShimmerBellWAV(freq: 528.0, duration: 0.78)
        if let p = try? AVAudioPlayer(data: shimmerData) {
            p.volume = 0.16
            p.prepareToPlay()
            topUpHoldPlayer = p
        }
        let exhaleData = Self.makeWarmSwellWAV(startFreq: 293.66, endFreq: 196.0, duration: 2.15, harmonicMix: 0.16)
        if let p = try? AVAudioPlayer(data: exhaleData) {
            p.volume = 0.22
            p.prepareToPlay()
            exhalePlayer = p
        }
        let sunriseData = Self.makeSunriseChordWAV(duration: 2.4)
        if let p = try? AVAudioPlayer(data: sunriseData) {
            p.volume = 0.26
            p.prepareToPlay()
            sunrisePlayer = p
        }
    }

    func resetSession() {
        lastPhaseKey = ""
        didPlaySunriseForCurrentBreak = false
        stopAll()
    }

    func stopAll() {
        inhalePlayer?.stop()
        topUpHoldPlayer?.stop()
        exhalePlayer?.stop()
        sunrisePlayer?.stop()
    }

    func handleSnapshot(_ snap: DeepRestBreathSnapshot, audioEnabled: Bool) {
        if snap.isWarmReturn && !didPlaySunriseForCurrentBreak {
            didPlaySunriseForCurrentBreak = true
            if audioEnabled {
                playPlayer(sunrisePlayer)
            }
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        }

        let key = "\(snap.breathNumber)-\(snap.phase.rawValue)"
        guard key != lastPhaseKey else { return }
        lastPhaseKey = key

        guard audioEnabled else { return }

        switch snap.phase {
        case .inhale:
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            playPlayer(inhalePlayer)
        case .topUp, .holdFull:
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            playPlayer(topUpHoldPlayer)
        case .exhale:
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
            playPlayer(exhalePlayer)
        case .holdEmpty:
            break
        }
    }

    private func playPlayer(_ player: AVAudioPlayer?) {
        guard let player else { return }
        if player.isPlaying {
            player.stop()
        }
        player.currentTime = 0
        player.play()
    }

    /// Synthesizes a silky, click-free warm sine/fifth pad glide for inhale & exhale.
    private static func makeWarmSwellWAV(startFreq: Double, endFreq: Double, duration: Double, harmonicMix: Double) -> Data {
        let sampleRate = 44100
        let count = Int(Double(sampleRate) * duration)
        var pcm = [Int16](repeating: 0, count: count)
        var phase1 = 0.0
        var phase2 = 0.0

        for i in 0..<count {
            let u = Double(i) / Double(max(1, count - 1))
            // Smooth raised-cosine envelope (zero click at start or end)
            let attack = min(1.0, u / 0.24)
            let release = min(1.0, (1.0 - u) / 0.55)
            let env = (0.5 - 0.5 * cos(attack * .pi)) * (0.5 - 0.5 * cos(release * .pi))

            let freq = startFreq + (endFreq - startFreq) * (0.5 - 0.5 * cos(u * .pi))
            phase1 += (2.0 * .pi * freq) / Double(sampleRate)
            phase2 += (2.0 * .pi * (freq * 1.5)) / Double(sampleRate) // soft perfect fifth

            let sample = (sin(phase1) * (1.0 - harmonicMix) + sin(phase2) * harmonicMix) * env * 0.52
            pcm[i] = Int16(max(-0.98, min(0.98, sample)) * 32767.0)
        }
        return encodeWAV(pcm: pcm, sampleRate: sampleRate)
    }

    /// Delicate singing-bowl shimmer for top-up breath or hold transition.
    private static func makeShimmerBellWAV(freq: Double, duration: Double) -> Data {
        let sampleRate = 44100
        let count = Int(Double(sampleRate) * duration)
        var pcm = [Int16](repeating: 0, count: count)

        for i in 0..<count {
            let t = Double(i) / Double(sampleRate)
            let u = Double(i) / Double(max(1, count - 1))
            let env = min(1.0, t / 0.045) * exp(-t * 4.2) * (1.0 - pow(u, 4.0))
            let s = sin(2.0 * .pi * freq * t) * 0.72 + sin(2.0 * .pi * (freq * 1.5) * t) * 0.28
            pcm[i] = Int16(max(-0.98, min(0.98, s * env * 0.48)) * 32767.0)
        }
        return encodeWAV(pcm: pcm, sampleRate: sampleRate)
    }

    /// Gentle warm sunrise major-9th chord chime for the final 15-second return.
    private static func makeSunriseChordWAV(duration: Double) -> Data {
        let sampleRate = 44100
        let count = Int(Double(sampleRate) * duration)
        var pcm = [Int16](repeating: 0, count: count)
        let notes: [(freq: Double, delay: Double, gain: Double)] = [
            (261.63, 0.00, 0.32), // C4
            (329.63, 0.14, 0.28), // E4
            (392.00, 0.28, 0.26), // G4
            (493.88, 0.42, 0.20), // B4
            (587.33, 0.56, 0.18)  // D5
        ]

        for i in 0..<count {
            let t = Double(i) / Double(sampleRate)
            var sum = 0.0
            for n in notes where t >= n.delay {
                let dt = t - n.delay
                let env = min(1.0, dt / 0.05) * exp(-dt * 1.65)
                sum += sin(2.0 * .pi * n.freq * dt) * env * n.gain
            }
            pcm[i] = Int16(max(-0.98, min(0.98, sum * 0.75)) * 32767.0)
        }
        return encodeWAV(pcm: pcm, sampleRate: sampleRate)
    }

    private static func encodeWAV(pcm: [Int16], sampleRate: Int) -> Data {
        let dataSize = pcm.count * 2
        var wav = Data()
        wav.append(contentsOf: [0x52, 0x49, 0x46, 0x46])
        var chunkSize = UInt32(36 + dataSize).littleEndian
        wav.append(Data(bytes: &chunkSize, count: 4))
        wav.append(contentsOf: [0x57, 0x41, 0x56, 0x45])
        wav.append(contentsOf: [0x66, 0x6D, 0x74, 0x20])
        var subchunk1Size = UInt32(16).littleEndian
        wav.append(Data(bytes: &subchunk1Size, count: 4))
        var audioFormat = UInt16(1).littleEndian
        wav.append(Data(bytes: &audioFormat, count: 2))
        var numChannels = UInt16(1).littleEndian
        wav.append(Data(bytes: &numChannels, count: 2))
        var sr = UInt32(sampleRate).littleEndian
        wav.append(Data(bytes: &sr, count: 4))
        var byteRate = UInt32(sampleRate * 2).littleEndian
        wav.append(Data(bytes: &byteRate, count: 4))
        var blockAlign = UInt16(2).littleEndian
        wav.append(Data(bytes: &blockAlign, count: 2))
        var bitsPerSample = UInt16(16).littleEndian
        wav.append(Data(bytes: &bitsPerSample, count: 2))
        wav.append(contentsOf: [0x64, 0x61, 0x74, 0x61])
        var subchunk2Size = UInt32(dataSize).littleEndian
        wav.append(Data(bytes: &subchunk2Size, count: 4))
        pcm.withUnsafeBufferPointer { buf in
            wav.append(UnsafeBufferPointer(start: UnsafeRawPointer(buf.baseAddress!).assumingMemoryBound(to: UInt8.self), count: dataSize))
        }
        return wav
    }
}

// MARK: - Living 6-Petal Translucent Breathing Lotus (Apple Mindfulness-Inspired)

/// Silky 60 FPS multi-petal translucent breathing lotus that:
/// - Unfolds 6 luminous overlapping petals with a gentle quarter-turn rotation on inhale
/// - Shifts color temperature with lung fullness (twilight indigo -> luminous lavender-aqua, or warm sunrise gold in final 15s)
/// - Emits a distinct outward ripple ring on the Physiological Sigh's tiny second "top-up" breath
/// - Holds a calm, weightless stillness shimmer during breath holds
struct BreathingLotusView: View {
    let snapshot: DeepRestBreathSnapshot
    let isActive: Bool
    var size: CGFloat = 78

    var body: some View {
        Canvas { ctx, sz in
            let center = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
            let maxR = min(sz.width, sz.height) * 0.46
            let exp = isActive ? CGFloat(snapshot.expansion) : CGFloat(0.42)
            let isSunrise = snapshot.isWarmReturn

            // Color temperature shift synced to lung fullness (Headspace + Apple Mindfulness craft)
            let petalA: Color
            let petalB: Color
            let auraColor: Color
            if isSunrise {
                petalA = Color(
                    red: 0.98,
                    green: 0.68 + Double(exp) * 0.16,
                    blue: 0.30 + Double(exp) * 0.14
                )
                petalB = Color(
                    red: 1.00,
                    green: 0.80 + Double(exp) * 0.10,
                    blue: 0.46 + Double(exp) * 0.12
                )
                auraColor = Color(red: 1.00, green: 0.76, blue: 0.34)
            } else {
                // Cool twilight indigo at rest -> luminous aurora lavender & sea-teal at full inhale
                petalA = Color(
                    red: 0.38 + Double(exp) * 0.24,
                    green: 0.52 + Double(exp) * 0.30,
                    blue: 0.96
                )
                petalB = Color(
                    red: 0.32 + Double(exp) * 0.14,
                    green: 0.76 + Double(exp) * 0.16,
                    blue: 0.92 + Double(exp) * 0.06
                )
                auraColor = Color(
                    red: 0.48 + Double(exp) * 0.18,
                    green: 0.68 + Double(exp) * 0.18,
                    blue: 0.98
                )
            }

            // 1. Soft ambient twilight aura behind the lotus
            let auraR = maxR * (0.68 + exp * 0.42)
            let auraRect = CGRect(x: center.x - auraR, y: center.y - auraR, width: auraR * 2, height: auraR * 2)
            ctx.fill(
                Path(ellipseIn: auraRect),
                with: .radialGradient(
                    Gradient(colors: [
                        auraColor.opacity(0.28 + Double(exp) * 0.14 + snapshot.holdShimmer * 0.08),
                        auraColor.opacity(0.0)
                    ]),
                    center: center,
                    startRadius: 1,
                    endRadius: auraR
                )
            )

            // 2. Signature Physiological Sigh "Top-Up" outward ripple ring
            if isActive && snapshot.topUpRipple > 0.01 {
                let rip = CGFloat(snapshot.topUpRipple)
                let ripR = maxR * (0.68 + rip * 0.42)
                let ripAlpha = (1.0 - Double(rip)) * 0.72
                let ripRect = CGRect(x: center.x - ripR, y: center.y - ripR, width: ripR * 2, height: ripR * 2)
                ctx.stroke(
                    Path(ellipseIn: ripRect),
                    with: .color(Color.white.opacity(ripAlpha)),
                    lineWidth: max(1.0, size * 0.018)
                )
            }

            // 3. Six overlapping translucent petals using additive luminous blending
            var additiveCtx = ctx
            additiveCtx.blendMode = .plusLighter

            let petalCount = 6
            let baseRotation = Double(exp) * (.pi * 0.50) // Gentle 90-degree bloom rotation
            let petalRadius = maxR * (0.29 + exp * 0.25)
            let petalOffset = maxR * (0.07 + exp * 0.34)
            let petalAlpha = 0.28 + Double(exp) * 0.22 + snapshot.holdShimmer * 0.07

            for i in 0..<petalCount {
                let angle = baseRotation + (Double(i) / Double(petalCount)) * (.pi * 2.0)
                let px = center.x + CGFloat(cos(angle)) * petalOffset
                let py = center.y + CGFloat(sin(angle)) * petalOffset
                let rect = CGRect(x: px - petalRadius, y: py - petalRadius, width: petalRadius * 2, height: petalRadius * 2)
                let col = (i % 2 == 0) ? petalA : petalB
                additiveCtx.fill(
                    Path(ellipseIn: rect),
                    with: .radialGradient(
                        Gradient(colors: [
                            col.opacity(petalAlpha * 1.15),
                            col.opacity(petalAlpha * 0.55)
                        ]),
                        center: CGPoint(x: px, y: py),
                        startRadius: 0.5,
                        endRadius: petalRadius
                    )
                )
            }

            // 4. Luminous pearl core that steadies the eye during holds
            let coreR = maxR * (0.14 + exp * 0.11 + CGFloat(snapshot.holdShimmer) * 0.03)
            let coreRect = CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)
            additiveCtx.fill(
                Path(ellipseIn: coreRect),
                with: .radialGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.75 + snapshot.holdShimmer * 0.20),
                        auraColor.opacity(0.0)
                    ]),
                    center: center,
                    startRadius: 0.5,
                    endRadius: coreR
                )
            )
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

// MARK: - Optional 1-Tap Full-Screen "Dim Screen" Sanctuary Veil

private final class SanctuaryVeilWindow: NSWindow {
    var onEscapeKey: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape key immediately exits Sanctuary Veil
            onEscapeKey?()
            return
        }
        super.keyDown(with: event)
    }
}

private struct SanctuaryBlurBackdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .fullScreenUI
        view.blendingMode = .behindWindow
        view.state = .active
        view.appearance = NSAppearance(named: .darkAqua)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

@MainActor
final class DeepRestSanctuaryController {
    private var windows: [NSWindow] = []
    private var keyMonitor: Any?
    private(set) var isVisible: Bool = false

    func show(viewModel: TimerViewModel, onDismiss: @escaping () -> Void) {
        if isVisible { return }
        isVisible = true

        let screens = NSScreen.screens.isEmpty ? [NSScreen.main].compactMap { $0 } : NSScreen.screens

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 {
                Task { @MainActor in onDismiss() }
                return nil
            }
            return event
        }

        for screen in screens {
            let content = DeepRestSanctuaryVeilView(viewModel: viewModel, onDismiss: onDismiss)
            let hosting = NSHostingView(rootView: content)
            hosting.frame = CGRect(origin: .zero, size: screen.frame.size)

            let win = SanctuaryVeilWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            win.onEscapeKey = onDismiss
            win.isReleasedWhenClosed = false
            win.setFrame(screen.frame, display: true)
            win.isOpaque = false
            win.backgroundColor = .clear
            win.hasShadow = false
            // Sit just below the notch floating panel so you never lose your notch, while gently veiling the desktop
            win.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue - 1)
            win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            win.contentView = hosting
            win.alphaValue = 0.0
            win.makeKeyAndOrderFront(nil)
            windows.append(win)

            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.45
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                win.animator().alphaValue = 1.0
            }
        }
    }

    func dismiss(animated: Bool = true) {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
        let windowsToClose = windows
        windows.removeAll()
        isVisible = false

        guard !windowsToClose.isEmpty else { return }

        if animated {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.28
                ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
                for win in windowsToClose {
                    win.animator().alphaValue = 0.0
                }
            }, completionHandler: {
                Task { @MainActor in
                    for win in windowsToClose {
                        win.orderOut(nil)
                        win.contentView = nil
                    }
                }
            })
        } else {
            for win in windowsToClose {
                win.orderOut(nil)
                win.contentView = nil
            }
        }
    }
}

private struct DeepRestSanctuaryVeilView: View {
    var viewModel: TimerViewModel
    var onDismiss: () -> Void

    var body: some View {
        let isRunning = (viewModel.state == .running)
        let isWarmReturn = viewModel.isBreakWarmReturnActive

        ZStack {
            // Soft translucent dark glass blur + warm twilight tint (never harsh pure black)
            SanctuaryBlurBackdrop()
                .ignoresSafeArea()

            RadialGradient(
                colors: isWarmReturn
                    ? [Color(red: 0.18, green: 0.13, blue: 0.07).opacity(0.76), Color(red: 0.06, green: 0.05, blue: 0.07).opacity(0.88)]
                    : [Color(red: 0.08, green: 0.10, blue: 0.18).opacity(0.78), Color(red: 0.04, green: 0.05, blue: 0.09).opacity(0.90)],
                center: .center,
                startRadius: 40,
                endRadius: 680
            )
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture {
                onDismiss()
            }

            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isRunning)) { timeline in
                let elapsed = max(0.0, timeline.date.timeIntervalSince(viewModel.deepRestElapsedAnchor))
                let snap = DeepRestBreathSnapshot.evaluate(
                    elapsed: elapsed,
                    pattern: viewModel.deepRestPattern,
                    pace: viewModel.deepRestPace,
                    isWarmReturn: isWarmReturn
                )

                VStack(spacing: 24) {
                    Spacer(minLength: 40)

                    // Quiet remaining break clock
                    Text(viewModel.formattedTime)
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.54))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.07), in: Capsule())

                    // Hero 220px 6-Petal Breathing Lotus
                    BreathingLotusView(snapshot: snap, isActive: isRunning, size: 220)

                    // Clear, calm phase title + progressive body-scan cue
                    VStack(spacing: 8) {
                        Text(isRunning ? snap.phaseInstruction : "Break Paused")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.94))
                            .tracking(-0.3)

                        Text(snap.bodyScanCue)
                            .font(.system(size: 13.5, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.56))
                            .animation(.easeInOut(duration: 0.5), value: snap.bodyScanCue)
                    }

                    // Subtle controls bar (Pattern, Pace, Eyes-Closed Sound, Return)
                    HStack(spacing: 8) {
                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 1)
                            viewModel.cycleDeepRestPattern()
                        } label: {
                            Text(viewModel.deepRestPattern.fullName)
                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.82))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Color.white.opacity(0.10), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 1)
                            viewModel.cycleDeepRestPace()
                        } label: {
                            Text("Pace: \(viewModel.deepRestPace.rawValue)")
                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.76))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            ChartHapticTickEngine.shared.playTick(step: 2)
                            viewModel.toggleDeepRestAudioGuide()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: viewModel.deepRestAudioGuideEnabled ? "speaker.wave.2.fill" : "speaker.slash")
                                    .font(.system(size: 10.5, weight: .semibold))
                                Text(viewModel.deepRestAudioGuideEnabled ? "Eyes-Closed Audio On" : "Audio Off")
                                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(viewModel.deepRestAudioGuideEnabled ? Color(red: 0.64, green: 0.84, blue: 1.0) : .white.opacity(0.68))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                viewModel.deepRestAudioGuideEnabled ? Color(red: 0.48, green: 0.72, blue: 1.0).opacity(0.18) : Color.white.opacity(0.08),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)

                    Spacer(minLength: 24)

                    Text("Click anywhere or press Esc to return to your screen")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.36))
                        .padding(.bottom, 32)
                }
                .padding(.horizontal, 32)
            }
        }
    }
}
