import AppKit
import AVFoundation
import Foundation

/// Precision mechanical dial click engine + authentic thermal POS receipt printer machine audio
/// + subtle macOS trackpad haptic feedback.
@MainActor
final class ChartHapticTickEngine {
    static let shared = ChartHapticTickEngine()

    private var players: [AVAudioPlayer] = []
    private var thermalPrinterPlayer: AVAudioPlayer?
    private var lastTickTime: CFAbsoluteTime = 0

    private init() {
        // Pre-synthesize 8 ultra-crisp, warm woody/mechanical click WAV buffers with subtly ascending pitches
        let baseFreqs: [Double] = [920, 990, 1065, 1145, 1230, 1320, 1415, 1520]
        for freq in baseFreqs {
            if let data = Self.makeMechanicalTickWAV(frequency: freq),
               let player = try? AVAudioPlayer(data: data) {
                player.volume = 0.24
                player.prepareToPlay()
                players.append(player)
            }
        }

        // Pre-synthesize a realistic 1.48s shop thermal receipt printer machine sound
        if let printWAV = Self.makeThermalPrinterMachineWAV(),
           let printer = try? AVAudioPlayer(data: printWAV) {
            printer.volume = 0.42
            printer.prepareToPlay()
            self.thermalPrinterPlayer = printer
        }
    }

    func playTick(step index: Int) {
        let now = CFAbsoluteTimeGetCurrent()
        // Tiny 22ms anti-buzz floor so rapid scrubbing produces a crisp "trr-trr-trr-trrrra" roll
        guard now - lastTickTime >= 0.022 else { return }
        lastTickTime = now

        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)

        guard !players.isEmpty else { return }
        let slot = abs(index) % players.count
        let player = players[slot]
        if player.isPlaying {
            player.currentTime = 0
        }
        player.play()
    }

    /// Subtle crisp positive click when checking off a task on the action receipt slip.
    func playCheckChime() {
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        guard players.count >= 6 else {
            playTick(step: 5)
            return
        }
        let p = players[players.count - 1]
        if p.isPlaying { p.currentTime = 0 }
        p.play()
    }

    /// Realistic thermal POS receipt printer sound (stepper motor whir + line-by-line thermal feed chatter + paper-tear snick)
    /// synchronized with the 1.45s top-to-bottom receipt roll animation.
    func playReceiptPrint() {
        if let printer = thermalPrinterPlayer {
            if printer.isPlaying { printer.stop() }
            printer.currentTime = 0
            printer.play()
        }

        // Gentle synchronized trackpad micro-pulses as the paper feeds out, ending with a crisp cutter snap
        Task { @MainActor in
            for _ in 0..<10 {
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                try? await Task.sleep(nanoseconds: 120_000_000)
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        }
    }

    /// Synthesizes a 1.48-second authentic shop thermal receipt printer WAV buffer:
    /// - 0.00s..1.25s: Stepper-motor whir + rhythmic line-feed bursts + papery high-frequency glide
    /// - 1.28s..1.44s: Crisp serrated paper-tear / auto-cutter snick
    private static func makeThermalPrinterMachineWAV() -> Data? {
        let sampleRate = 44100
        let duration = 1.48
        let numSamples = Int(Double(sampleRate) * duration)
        var pcm = [Int16](repeating: 0, count: numSamples)

        // Deterministic PRNG for clean, repeatable papery noise without system RNG overhead
        var seed: UInt64 = 0x5EED_CAFE_1234_5678
        func nextNoise() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let val = Double((seed >> 33) & 0x7FFFFFFF) / Double(0x7FFFFFFF)
            return val * 2.0 - 1.0
        }

        // Simple 1-pole filters for papery hiss and mechanical resonance
        var lpState = 0.0
        var hpPrevIn = 0.0
        var hpState = 0.0

        // Irregular thermal text-line burst timings (simulates printing header, divider, 4 lines, quote)
        let lineBursts: [(Double, Double)] = [
            (0.02, 0.14),
            (0.17, 0.28),
            (0.32, 0.48),
            (0.51, 0.65),
            (0.69, 0.85),
            (0.88, 1.03),
            (1.06, 1.23)
        ]

        for i in 0..<numSamples {
            let t = Double(i) / Double(sampleRate)
            let rawNoise = nextNoise()

            // Band-shaped papery friction noise
            lpState += 0.22 * (rawNoise - lpState)
            hpState = 0.84 * (hpState + rawNoise - hpPrevIn)
            hpPrevIn = rawNoise

            var sample = 0.0

            if t < 1.25 {
                // Smooth fade-in and fade-out of the motor feed
                let masterEnv = min(1.0, t / 0.03) * min(1.0, max(0.0, (1.25 - t) / 0.04))

                // Determine if thermal print head is actively pulsing a text line
                var burstGain = 0.28
                for (start, end) in lineBursts {
                    if t >= start && t <= end {
                        let edgeIn = min(1.0, (t - start) / 0.012)
                        let edgeOut = min(1.0, (end - t) / 0.012)
                        burstGain = max(burstGain, 0.28 + 0.72 * edgeIn * edgeOut)
                    }
                }

                // Stepper motor gear hum (192 Hz fundamental + 384 Hz & 768 Hz mechanical tooth harmonics)
                let motorStepFreq = 29.0 // 29 steps/sec crisp roller chatter
                let stepperPulse = 0.55 + 0.45 * pow(max(0.0, sin(2.0 * .pi * motorStepFreq * t)), 3.0)
                let motorTone = (
                    sin(2.0 * .pi * 192.0 * t) * 0.30 +
                    sin(2.0 * .pi * 384.0 * t) * 0.22 +
                    sin(2.0 * .pi * 768.0 * t) * 0.14 +
                    sin(2.0 * .pi * 1536.0 * t) * 0.08
                ) * stepperPulse

                // Rapid dot-head crisp buzz + paper roller friction
                let headBuzz = sin(2.0 * .pi * 2380.0 * t) * (0.5 + 0.5 * sin(2.0 * .pi * 118.0 * t)) * 0.12
                let paperFeedNoise = (hpState * 0.34 + lpState * 0.14) * stepperPulse

                sample = (motorTone + headBuzz + paperFeedNoise) * burstGain * masterEnv * 0.78
            }

            // 1.29s..1.44s: Crisp thermal-printer serrated cutter / paper tear ("krrt-snick!")
            if t >= 1.29 && t <= 1.44 {
                let dt = t - 1.29
                let tearEnv = exp(-dt * 26.0) * min(1.0, dt / 0.004)
                let snapClick = sin(2.0 * .pi * 1680.0 * dt) * exp(-dt * 120.0) * 0.45
                let paperRip = hpState * (0.55 + 0.45 * sin(2.0 * .pi * 65.0 * dt)) * tearEnv * 0.72
                sample += snapClick + paperRip
            }

            let clamped = max(-0.98, min(0.98, sample))
            pcm[i] = Int16(clamped * 32767.0)
        }

        return encodeWAV(pcm: pcm, sampleRate: sampleRate)
    }

    private static func makeMechanicalTickWAV(frequency: Double) -> Data? {
        let sampleRate: Int = 44100
        let duration: Double = 0.016
        let numSamples = Int(Double(sampleRate) * duration)
        var pcm = [Int16](repeating: 0, count: numSamples)

        for i in 0..<numSamples {
            let t = Double(i) / Double(sampleRate)
            let env = exp(-t * 280.0) * min(1.0, t / 0.0007)
            let body = sin(2.0 * .pi * frequency * t) * 0.65
            let clickHarmonic = sin(2.0 * .pi * (frequency * 2.35) * t) * exp(-t * 520.0) * 0.35
            let sample = (body + clickHarmonic) * env
            let clamped = max(-1.0, min(1.0, sample))
            pcm[i] = Int16(clamped * 32767.0)
        }

        return encodeWAV(pcm: pcm, sampleRate: sampleRate)
    }

    private static func encodeWAV(pcm: [Int16], sampleRate: Int) -> Data {
        let dataSize = pcm.count * 2
        var wav = Data()
        wav.append(contentsOf: [0x52, 0x49, 0x46, 0x46]) // "RIFF"
        var chunkSize = UInt32(36 + dataSize).littleEndian
        wav.append(Data(bytes: &chunkSize, count: 4))
        wav.append(contentsOf: [0x57, 0x41, 0x56, 0x45]) // "WAVE"
        wav.append(contentsOf: [0x66, 0x6D, 0x74, 0x20]) // "fmt "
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
        wav.append(contentsOf: [0x64, 0x61, 0x74, 0x61]) // "data"
        var subchunk2Size = UInt32(dataSize).littleEndian
        wav.append(Data(bytes: &subchunk2Size, count: 4))
        pcm.withUnsafeBufferPointer { buf in
            wav.append(UnsafeBufferPointer(start: UnsafeRawPointer(buf.baseAddress!).assumingMemoryBound(to: UInt8.self), count: dataSize))
        }
        return wav
    }
}
