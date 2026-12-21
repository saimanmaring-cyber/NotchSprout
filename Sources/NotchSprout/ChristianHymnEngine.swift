import Foundation

/// 4-bus 3D spatial audio frame routed into macOS AVAudioEnvironmentNode (HRTFHQ)
struct SpatialStemFrame {
    var lead: Float
    var padLeft: Float
    var arpRight: Float
    var bassRhythm: Float

    static let zero = SpatialStemFrame(lead: 0, padLeft: 0, arpRight: 0, bassRhythm: 0)
}

enum WorshipLeadVoice {
    case cathedralOrgan
    case feltGrandPiano
    case celticFlute
    case christmasCelesta
    case worshipStrings
    case gospelRhodes
}

struct HymnNote {
    /// MIDI note number (0 = rest)
    let midi: Int
    /// Duration in beats
    let beats: Double
    /// Root MIDI note for the accompanying chord (bass octave, e.g. 43 = G2)
    let chordRoot: Int
    /// Chord intervals above chordRoot + 12 (e.g. [0, 4, 7] major, [0, 3, 7] minor)
    let chord: [Int]
}

struct WorshipHymnSpec {
    let bpm: Double
    let leadVoice: WorshipLeadVoice
    let harpStyle: Int          // 0: gentle harp roll, 1: celesta snowfall shimmer, 2: acoustic fingerpick, 3: sanctuary chime
    let hasSoftPulse: Bool      // gentle warm worship pulse (only for upbeat gospel/modern tracks)
    let hasSleighShimmer: Bool  // subtle soft Christmas sleigh-bell shimmer
    let notes: [HymnNote]
    let totalBeats: Double

    init(
        bpm: Double,
        leadVoice: WorshipLeadVoice,
        harpStyle: Int = 0,
        hasSoftPulse: Bool = false,
        hasSleighShimmer: Bool = false,
        notes: [HymnNote]
    ) {
        self.bpm = bpm
        self.leadVoice = leadVoice
        self.harpStyle = harpStyle
        self.hasSoftPulse = hasSoftPulse
        self.hasSleighShimmer = hasSleighShimmer
        self.notes = notes
        self.totalBeats = notes.reduce(0.0) { $0 + $1.beats }
    }
}

/// Dedicated warm acoustic-retro synthesizer for authentic Christian Worship & Christmas hymns
final class ChristianHymnRenderer: @unchecked Sendable {
    private var leadPhase: Double = 0.0
    private var leadPhase2: Double = 0.0
    private var leadPhase3: Double = 0.0
    private var padPhases: [Double] = [0, 0, 0, 0]
    private var padDetunePhases: [Double] = [0, 0, 0, 0]
    private var arpPhase: Double = 0.0
    private var arpPhase2: Double = 0.0
    private var bassPhase: Double = 0.0
    private var bassSubPhase: Double = 0.0
    private var shimmerPhase: Double = 0.0

    // Warm smoothing filters per 3D bus
    private var lpLead: Double = 0.0
    private var lpPad: Double = 0.0
    private var lpArp: Double = 0.0
    private var lpBass: Double = 0.0
    private var smoothChordRoot: Double = 48.0
    private var smoothLeadFreq: Double = 440.0
    private var lastNoteIndex: Int = -1
    private var rng: UInt64 = 0x5A17C0FFEE123456

    func reset() {
        leadPhase = 0; leadPhase2 = 0; leadPhase3 = 0
        padPhases = [0, 0, 0, 0]; padDetunePhases = [0, 0, 0, 0]
        arpPhase = 0; arpPhase2 = 0
        bassPhase = 0; bassSubPhase = 0; shimmerPhase = 0
        lpLead = 0; lpPad = 0; lpArp = 0; lpBass = 0
        lastNoteIndex = -1
    }

    private func midiToFreq(_ midi: Double) -> Double {
        440.0 * pow(2.0, (midi - 69.0) / 12.0)
    }

    private func nextNoise() -> Double {
        rng ^= rng >> 12
        rng ^= rng << 25
        rng ^= rng >> 27
        let u = Double((rng &* 0x2545F4914F6CDD1D) >> 40) / Double(1 << 24)
        return u * 2.0 - 1.0
    }

    func render(mode: AmbientSoundMode, time: Double, dt: Double) -> SpatialStemFrame? {
        guard let spec = Self.spec(for: mode) else { return nil }
        let beatDur = 60.0 / spec.bpm
        let currentBeat = (time / beatDur).truncatingRemainder(dividingBy: spec.totalBeats)

        // Locate active hymn note & elapsed time within note
        var accum = 0.0
        var activeIdx = 0
        var noteElapsedBeats = 0.0
        for (idx, n) in spec.notes.enumerated() {
            if currentBeat < accum + n.beats {
                activeIdx = idx
                noteElapsedBeats = currentBeat - accum
                break
            }
            accum += n.beats
        }
        let note = spec.notes[activeIdx]
        let noteElapsed = noteElapsedBeats * beatDur
        let noteDuration = note.beats * beatDur
        let releaseFade = min(1.0, max(0.0, (noteDuration - noteElapsed) / 0.065))

        // 1. LEAD MELODY (Front-Center Elevated 3D Bus)
        var leadSample = 0.0
        if note.midi > 0 {
            let targetFreq = midiToFreq(Double(note.midi))
            if lastNoteIndex != activeIdx {
                lastNoteIndex = activeIdx
                if spec.leadVoice != .celticFlute {
                    smoothLeadFreq = targetFreq
                }
            }
            // Gentle portamento for flute/strings, direct pitch for piano/celesta/organ
            let glideRate = (spec.leadVoice == .celticFlute || spec.leadVoice == .worshipStrings) ? 0.008 : 0.35
            smoothLeadFreq += (targetFreq - smoothLeadFreq) * glideRate

            // Expressive gentle vibrato on sustained notes
            let vibDepth: Double
            switch spec.leadVoice {
            case .celticFlute:     vibDepth = noteElapsed > 0.16 ? 0.0042 : 0.0
            case .worshipStrings:  vibDepth = noteElapsed > 0.22 ? 0.0036 : 0.0
            case .cathedralOrgan:  vibDepth = 0.0012
            default:               vibDepth = 0.0
            }
            let vibrato = 1.0 + sin(time * 5.2 * 2.0 * .pi) * vibDepth
            let f = smoothLeadFreq * vibrato

            leadPhase = (leadPhase + f * dt).truncatingRemainder(dividingBy: 1.0)
            leadPhase2 = (leadPhase2 + f * 2.0015 * dt).truncatingRemainder(dividingBy: 1.0)
            leadPhase3 = (leadPhase3 + f * 3.002 * dt).truncatingRemainder(dividingBy: 1.0)

            let p1 = leadPhase * 2.0 * .pi
            let p2 = leadPhase2 * 2.0 * .pi
            let p3 = leadPhase3 * 2.0 * .pi

            switch spec.leadVoice {
            case .cathedralOrgan:
                // Authentic pipe organ drawbars (8' + 4' + 2-2/3' + soft 2' shimmer)
                let attack = min(1.0, noteElapsed / 0.045)
                let chiff = nextNoise() * exp(-noteElapsed * 90.0) * 0.05
                let pipes = sin(p1) * 0.56
                    + sin(p2) * 0.26
                    + sin(p3) * 0.12
                    + sin(p1 * 4.0) * 0.06
                leadSample = (pipes + chiff) * attack * releaseFade * 0.36

            case .feltGrandPiano:
                // Warm felt grand piano: soft wooden hammer + rich decay + singing sustain
                let attack = min(1.0, noteElapsed / 0.010)
                let bodyEnv = exp(-noteElapsed * 1.45) * 0.72 + exp(-noteElapsed * 0.38) * 0.28
                let brightEnv = exp(-noteElapsed * 6.5)
                let piano = sin(p1) * 0.68
                    + sin(p2) * (0.24 + 0.18 * brightEnv)
                    + sin(p3) * (0.09 + 0.12 * brightEnv)
                    + sin(p1 * 4.0) * 0.05 * brightEnv
                leadSample = piano * attack * bodyEnv * releaseFade * 0.44

            case .celticFlute:
                // Warm Irish wooden flute: gentle air breath + pure mellow tone
                let attack = min(1.0, noteElapsed / 0.065)
                let breath = nextNoise() * exp(-noteElapsed * 24.0) * 0.07
                let tone = sin(p1) * 0.78 + sin(p2) * 0.18 + sin(p3) * 0.04
                leadSample = (tone + breath) * attack * releaseFade * 0.38

            case .christmasCelesta:
                // Crystalline Christmas celesta / music-box bells (shimmering overtones)
                let attack = min(1.0, noteElapsed / 0.005)
                let env = exp(-noteElapsed * 1.65)
                let bell = sin(p1) * 0.62
                    + sin(p2) * 0.22 * exp(-noteElapsed * 2.2)
                    + sin(p1 * 2.756) * 0.16 * exp(-noteElapsed * 4.2)
                    + sin(p1 * 5.404) * 0.08 * exp(-noteElapsed * 7.5)
                leadSample = bell * attack * env * 0.44

            case .worshipStrings:
                // Lush chamber strings / sanctuary violin lead
                let attack = min(1.0, noteElapsed / 0.14)
                let swell = 0.78 + 0.22 * sin(min(1.0, noteElapsed / max(0.3, noteDuration)) * .pi)
                let warmSaw = (leadPhase * 2.0 - 1.0) * 0.28 + sin(p1) * 0.54 + sin(p2) * 0.18
                leadSample = warmSaw * attack * swell * releaseFade * 0.34

            case .gospelRhodes:
                // Soulful warm Rhodes electric piano with gentle bell tine
                let attack = min(1.0, noteElapsed / 0.008)
                let env = exp(-noteElapsed * 1.6) * 0.75 + exp(-noteElapsed * 0.45) * 0.25
                let tine = sin(p1 * 7.0) * exp(-noteElapsed * 14.0) * 0.14
                let rhodes = sin(p1) * 0.72 + sin(p2) * 0.20 + tine
                let tremolo = 0.90 + 0.10 * sin(time * 3.8 * 2.0 * .pi)
                leadSample = rhodes * attack * env * tremolo * releaseFade * 0.40
            }
        }

        // 2. WIDE-LEFT 3D WORSHIP PAD / CHOIR / STRINGS (Enveloping Warm Harmony)
        let chordCount = min(4, note.chord.count)
        let padBreath = 0.76 + 0.24 * sin(time * 0.55)
        var padSum = 0.0
        for i in 0..<chordCount {
            let midiNote = Double(note.chordRoot + 12 + note.chord[i])
            let f1 = midiToFreq(midiNote) * (1.0 + Double(i - 1) * 0.0016)
            let f2 = midiToFreq(midiNote) * (0.9978 - Double(i) * 0.0007)
            padPhases[i] = (padPhases[i] + f1 * dt).truncatingRemainder(dividingBy: 1.0)
            padDetunePhases[i] = (padDetunePhases[i] + f2 * dt).truncatingRemainder(dividingBy: 1.0)

            let v1 = sin(padPhases[i] * 2.0 * .pi) * 0.65
                + sin(padPhases[i] * 4.0 * .pi) * 0.24
                + sin(padPhases[i] * 6.0 * .pi) * 0.08
            let v2 = sin(padDetunePhases[i] * 2.0 * .pi) * 0.65
                + sin(padDetunePhases[i] * 4.0 * .pi) * 0.22
            padSum += (v1 + v2) * 0.5
        }
        let padSample = (padSum / Double(max(1, chordCount))) * padBreath * 0.30

        // 3. WIDE-RIGHT ELEVATED 3D HARP / CHIMES / SHIMMER
        let arpStepDur = beatDur / 2.0 // Gentle 8th-note rolling harp
        let arpIdx = Int(time / arpStepDur)
        let arpLocalT = time.truncatingRemainder(dividingBy: arpStepDur)
        let pattern = [0, 1, 2, 1, 2, 0]
        let deg = note.chord[pattern[arpIdx % pattern.count] % note.chord.count]
        let octaveShift = (arpIdx % 6 == 4 || arpIdx % 6 == 5) ? 24 : 12
        let arpFreq = midiToFreq(Double(note.chordRoot + octaveShift + deg))
        arpPhase = (arpPhase + arpFreq * dt).truncatingRemainder(dividingBy: 1.0)
        arpPhase2 = (arpPhase2 + arpFreq * 2.0 * dt).truncatingRemainder(dividingBy: 1.0)

        var arpSample = 0.0
        switch spec.harpStyle {
        case 1: // Christmas snowfall celesta shimmer
            let env = min(1.0, arpLocalT / 0.006) * exp(-arpLocalT * 4.6)
            let bell = sin(arpPhase * 2.0 * .pi) * 0.64
                + sin(arpPhase * 5.52 * .pi) * 0.24 * exp(-arpLocalT * 6.0)
                + sin(arpPhase2 * 2.0 * .pi) * 0.12
            arpSample = bell * env * 0.24
        case 3: // Sanctuary slow golden chime
            let slowStep = beatDur * 2.0
            let slowT = time.truncatingRemainder(dividingBy: slowStep)
            let env = min(1.0, slowT / 0.015) * exp(-slowT * 1.6)
            arpSample = (sin(arpPhase * 2.0 * .pi) * 0.72 + sin(arpPhase2 * 2.0 * .pi) * 0.28) * env * 0.20
        default: // Warm acoustic Celtic harp pluck
            let env = min(1.0, arpLocalT / 0.008) * exp(-arpLocalT * 4.2)
            let tri = 4.0 * abs(arpPhase - 0.5) - 1.0
            let harp = sin(arpPhase * 2.0 * .pi) * 0.68 + tri * 0.22 + sin(arpPhase2 * 2.0 * .pi) * 0.10 * exp(-arpLocalT * 8.0)
            arpSample = harp * env * 0.23
        }

        // Optional soft Christmas sleigh-bell sparkle on Winter Bethlehem
        if spec.hasSleighShimmer {
            let sleighStep = beatDur / 2.0
            let sT = time.truncatingRemainder(dividingBy: sleighStep)
            let sEnv = exp(-sT * 16.0) * 0.045
            shimmerPhase = (shimmerPhase + 3520.0 * dt).truncatingRemainder(dividingBy: 1.0)
            arpSample += (sin(shimmerPhase * 2.0 * .pi) * 0.5 + nextNoise() * 0.5) * sEnv
        }

        // 4. CENTER-GROUNDED 3D DEEP ORGAN PEDAL / WARM CELLO BASS
        smoothChordRoot += (Double(note.chordRoot) - smoothChordRoot) * 0.015
        let bassFreq = midiToFreq(smoothChordRoot)
        bassPhase = (bassPhase + bassFreq * dt).truncatingRemainder(dividingBy: 1.0)
        bassSubPhase = (bassSubPhase + bassFreq * 0.5 * dt).truncatingRemainder(dividingBy: 1.0)
        let bassSwell = 0.78 + 0.22 * sin(time * 0.9)
        var bassSample = (sin(bassPhase * 2.0 * .pi) * 0.66
            + sin(bassPhase * 4.0 * .pi) * 0.18
            + sin(bassSubPhase * 2.0 * .pi) * 0.24) * bassSwell * 0.28

        // Gentle warm worship heartbeat pulse (only on joyful gospel/modern worship tracks)
        if spec.hasSoftPulse {
            let pulseT = time.truncatingRemainder(dividingBy: beatDur)
            let softThump = sin(pulseT * 75.0 * 2.0 * .pi) * exp(-pulseT * 18.0) * 0.09
            bassSample += softThump
        }

        // Warm analog-style low-pass smoothing per 3D bus (removes any digital harshness)
        lpLead += 0.26 * (leadSample - lpLead)
        lpPad  += 0.12 * (padSample - lpPad)
        lpArp  += 0.30 * (arpSample - lpArp)
        lpBass += 0.10 * (bassSample - lpBass)

        return SpatialStemFrame(
            lead: Float(tanh(lpLead * 1.15) * 0.88),
            padLeft: Float(tanh(lpPad * 1.15) * 0.85),
            arpRight: Float(tanh(lpArp * 1.15) * 0.85),
            bassRhythm: Float(tanh(lpBass * 1.15) * 0.86)
        )
    }

    // MARK: - Authentic Christian Worship & Christmas Hymn Scores (13 Tracks)

    static func spec(for mode: AmbientSoundMode) -> WorshipHymnSpec? {
        switch mode {
        case .amazingGrace:     return hymnAmazingGrace
        case .stillWaters:      return hymnStillWaters
        case .beThouMyVision:   return hymnBeThouMyVision
        case .howGreatThouArt:  return hymnHowGreatThouArt
        case .livingHope:       return hymnLivingHope
        case .graceAndPeace:    return hymnGraceAndPeace
        case .morningMercies:   return hymnMorningMercies
        case .cornerstone:      return hymnCornerstone
        case .jehovahJireh:     return hymnJehovahJireh
        case .quietSanctuary:   return hymnQuietSanctuary
        case .silentNight:      return hymnSilentNight
        case .oHolyNight:       return hymnOHolyNight
        case .winterBethlehem:  return hymnWinterBethlehem
        default:                return nil
        }
    }

    // Chord intervals
    private static let maj  = [0, 4, 7]
    private static let minor = [0, 3, 7]
    private static let maj7 = [0, 4, 7, 11]
    private static let dom7 = [0, 4, 7, 10]
    private static let min7 = [0, 3, 7, 10]
    private static let add9 = [0, 2, 4, 7]

    // 1. AMAZING GRACE (New Britain, 3/4, Key of G Major)
    private static let hymnAmazingGrace = WorshipHymnSpec(
        bpm: 74, leadVoice: .cathedralOrgan, harpStyle: 0,
        notes: [
            HymnNote(midi: 62, beats: 1.0, chordRoot: 43, chord: maj),  // A-
            HymnNote(midi: 67, beats: 2.0, chordRoot: 43, chord: maj),  // ma-
            HymnNote(midi: 71, beats: 0.5, chordRoot: 43, chord: maj),  // zing
            HymnNote(midi: 67, beats: 0.5, chordRoot: 43, chord: maj),
            HymnNote(midi: 71, beats: 2.0, chordRoot: 43, chord: maj),  // grace
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: dom7), // how
            HymnNote(midi: 67, beats: 2.0, chordRoot: 48, chord: maj),  // sweet
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // the
            HymnNote(midi: 62, beats: 2.0, chordRoot: 43, chord: maj),  // sound
            HymnNote(midi: 62, beats: 1.0, chordRoot: 43, chord: maj),  // That
            HymnNote(midi: 67, beats: 2.0, chordRoot: 43, chord: maj),  // saved
            HymnNote(midi: 71, beats: 0.5, chordRoot: 43, chord: maj),  // a
            HymnNote(midi: 67, beats: 0.5, chordRoot: 43, chord: maj),
            HymnNote(midi: 71, beats: 2.0, chordRoot: 40, chord: min7), // wretch
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: min7), // like
            HymnNote(midi: 74, beats: 3.0, chordRoot: 38, chord: dom7), // me!
            HymnNote(midi: 74, beats: 1.0, chordRoot: 38, chord: dom7), // I
            HymnNote(midi: 71, beats: 1.5, chordRoot: 43, chord: maj),  // once
            HymnNote(midi: 74, beats: 0.5, chordRoot: 43, chord: maj),  // was
            HymnNote(midi: 74, beats: 0.5, chordRoot: 43, chord: maj),
            HymnNote(midi: 71, beats: 0.5, chordRoot: 43, chord: maj),
            HymnNote(midi: 67, beats: 2.0, chordRoot: 48, chord: maj),  // lost,
            HymnNote(midi: 62, beats: 1.0, chordRoot: 43, chord: maj),  // but
            HymnNote(midi: 64, beats: 1.5, chordRoot: 48, chord: maj),  // now
            HymnNote(midi: 67, beats: 0.5, chordRoot: 48, chord: maj),  // am
            HymnNote(midi: 67, beats: 0.5, chordRoot: 48, chord: maj),
            HymnNote(midi: 64, beats: 0.5, chordRoot: 48, chord: maj),
            HymnNote(midi: 62, beats: 2.0, chordRoot: 43, chord: maj),  // found,
            HymnNote(midi: 62, beats: 1.0, chordRoot: 43, chord: maj),  // Was
            HymnNote(midi: 67, beats: 2.0, chordRoot: 40, chord: min7), // blind
            HymnNote(midi: 71, beats: 0.5, chordRoot: 48, chord: maj),  // but
            HymnNote(midi: 67, beats: 0.5, chordRoot: 48, chord: maj),
            HymnNote(midi: 71, beats: 2.0, chordRoot: 43, chord: maj),  // now
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: dom7), // I
            HymnNote(midi: 67, beats: 4.0, chordRoot: 43, chord: add9)  // see.
        ]
    )

    // 2. STILL WATERS (The Lord's My Shepherd / Crimond, 3/4, Key of F Major)
    private static let hymnStillWaters = WorshipHymnSpec(
        bpm: 72, leadVoice: .feltGrandPiano, harpStyle: 0,
        notes: [
            HymnNote(midi: 60, beats: 1.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 65, beats: 2.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 67, beats: 2.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 65, beats: 1.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 64, beats: 2.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 65, beats: 1.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 67, beats: 3.0, chordRoot: 48, chord: dom7),
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 69, beats: 2.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 70, beats: 1.0, chordRoot: 46, chord: maj),
            HymnNote(midi: 69, beats: 2.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 65, beats: 2.0, chordRoot: 38, chord: min7),
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: dom7),
            HymnNote(midi: 65, beats: 3.0, chordRoot: 41, chord: add9),
            HymnNote(midi: 72, beats: 1.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 72, beats: 2.0, chordRoot: 46, chord: maj7),
            HymnNote(midi: 70, beats: 1.0, chordRoot: 46, chord: maj),
            HymnNote(midi: 69, beats: 2.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 69, beats: 2.0, chordRoot: 38, chord: min7),
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: min7),
            HymnNote(midi: 65, beats: 4.0, chordRoot: 41, chord: add9)
        ]
    )

    // 3. BE THOU MY VISION (Traditional Irish Slane, 3/4, Key of D Major)
    private static let hymnBeThouMyVision = WorshipHymnSpec(
        bpm: 84, leadVoice: .celticFlute, harpStyle: 0,
        notes: [
            HymnNote(midi: 62, beats: 1.0, chordRoot: 38, chord: maj),  // Be
            HymnNote(midi: 62, beats: 1.0, chordRoot: 38, chord: maj),  // Thou
            HymnNote(midi: 64, beats: 0.5, chordRoot: 38, chord: maj),  // my
            HymnNote(midi: 62, beats: 0.5, chordRoot: 38, chord: maj),
            HymnNote(midi: 59, beats: 1.0, chordRoot: 43, chord: maj),  // vi-
            HymnNote(midi: 57, beats: 1.0, chordRoot: 45, chord: maj),  // sion,
            HymnNote(midi: 57, beats: 0.5, chordRoot: 45, chord: maj),  // O
            HymnNote(midi: 59, beats: 0.5, chordRoot: 45, chord: maj),
            HymnNote(midi: 62, beats: 1.0, chordRoot: 38, chord: maj),  // Lord
            HymnNote(midi: 62, beats: 1.0, chordRoot: 38, chord: maj),  // of
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: maj),  // my
            HymnNote(midi: 66, beats: 3.0, chordRoot: 38, chord: maj),  // heart
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: maj),  // Naught
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: maj),  // be
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: maj),  // all
            HymnNote(midi: 64, beats: 1.0, chordRoot: 40, chord: min7), // else
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: maj),  // to
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: maj),  // me
            HymnNote(midi: 71, beats: 1.0, chordRoot: 47, chord: min7), // save
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: maj),  // that
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: maj),  // Thou
            HymnNote(midi: 69, beats: 3.0, chordRoot: 45, chord: maj),  // art
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // Thou
            HymnNote(midi: 71, beats: 0.5, chordRoot: 43, chord: maj),  // my
            HymnNote(midi: 73, beats: 0.5, chordRoot: 43, chord: maj),  // best
            HymnNote(midi: 74, beats: 0.5, chordRoot: 38, chord: maj),  // thought
            HymnNote(midi: 73, beats: 0.5, chordRoot: 38, chord: maj),
            HymnNote(midi: 71, beats: 1.0, chordRoot: 47, chord: min7), // by
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: maj),  // day
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: maj),  // or
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: maj),  // by
            HymnNote(midi: 62, beats: 1.0, chordRoot: 38, chord: maj),  // night,
            HymnNote(midi: 62, beats: 0.5, chordRoot: 38, chord: maj),
            HymnNote(midi: 64, beats: 0.5, chordRoot: 38, chord: maj),
            HymnNote(midi: 66, beats: 2.0, chordRoot: 47, chord: min7), // Wak-ing
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: maj),  // or
            HymnNote(midi: 62, beats: 1.0, chordRoot: 43, chord: maj),  // sleep-
            HymnNote(midi: 59, beats: 1.0, chordRoot: 43, chord: maj),  // ing
            HymnNote(midi: 57, beats: 1.0, chordRoot: 45, chord: maj),  // Thy
            HymnNote(midi: 57, beats: 1.0, chordRoot: 45, chord: maj),  // pre-
            HymnNote(midi: 59, beats: 1.0, chordRoot: 43, chord: maj),  // sence
            HymnNote(midi: 62, beats: 1.0, chordRoot: 38, chord: maj),  // my
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: dom7), // light.
            HymnNote(midi: 62, beats: 4.0, chordRoot: 38, chord: add9)
        ]
    )

    // 4. HOW GREAT THOU ART (O Store Gud Chorus, 4/4, Key of G Major)
    private static let hymnHowGreatThouArt = WorshipHymnSpec(
        bpm: 74, leadVoice: .feltGrandPiano, harpStyle: 0,
        notes: [
            HymnNote(midi: 62, beats: 0.5, chordRoot: 43, chord: maj),  // Then
            HymnNote(midi: 67, beats: 0.5, chordRoot: 43, chord: maj),  // sings
            HymnNote(midi: 71, beats: 0.5, chordRoot: 43, chord: maj),  // my
            HymnNote(midi: 74, beats: 1.5, chordRoot: 43, chord: maj),  // soul,
            HymnNote(midi: 71, beats: 0.5, chordRoot: 43, chord: maj),  // my
            HymnNote(midi: 72, beats: 0.5, chordRoot: 48, chord: maj),  // Sa-
            HymnNote(midi: 71, beats: 0.5, chordRoot: 48, chord: maj),  // vior
            HymnNote(midi: 69, beats: 0.5, chordRoot: 48, chord: maj),  // God
            HymnNote(midi: 67, beats: 0.5, chordRoot: 48, chord: maj),  // to
            HymnNote(midi: 64, beats: 1.5, chordRoot: 48, chord: maj),  // Thee,
            HymnNote(midi: 67, beats: 0.5, chordRoot: 43, chord: maj),  // How
            HymnNote(midi: 67, beats: 0.5, chordRoot: 43, chord: maj),  // great
            HymnNote(midi: 66, beats: 0.5, chordRoot: 38, chord: dom7), // Thou
            HymnNote(midi: 67, beats: 0.5, chordRoot: 38, chord: dom7), // art!
            HymnNote(midi: 69, beats: 0.5, chordRoot: 38, chord: dom7),
            HymnNote(midi: 67, beats: 2.5, chordRoot: 43, chord: maj),
            HymnNote(midi: 62, beats: 0.5, chordRoot: 43, chord: maj),  // Then
            HymnNote(midi: 67, beats: 0.5, chordRoot: 43, chord: maj),  // sings
            HymnNote(midi: 71, beats: 0.5, chordRoot: 43, chord: maj),  // my
            HymnNote(midi: 74, beats: 1.5, chordRoot: 43, chord: maj),  // soul,
            HymnNote(midi: 71, beats: 0.5, chordRoot: 40, chord: min7), // my
            HymnNote(midi: 72, beats: 0.5, chordRoot: 48, chord: maj),  // Sa-
            HymnNote(midi: 71, beats: 0.5, chordRoot: 48, chord: maj),  // vior
            HymnNote(midi: 69, beats: 0.5, chordRoot: 48, chord: maj),  // God
            HymnNote(midi: 67, beats: 0.5, chordRoot: 48, chord: maj),  // to
            HymnNote(midi: 64, beats: 1.5, chordRoot: 48, chord: maj),  // Thee,
            HymnNote(midi: 67, beats: 0.5, chordRoot: 43, chord: maj),  // How
            HymnNote(midi: 69, beats: 0.5, chordRoot: 45, chord: min7), // great
            HymnNote(midi: 71, beats: 0.5, chordRoot: 43, chord: maj),  // Thou
            HymnNote(midi: 72, beats: 0.5, chordRoot: 38, chord: dom7), // art!
            HymnNote(midi: 69, beats: 0.5, chordRoot: 38, chord: dom7),
            HymnNote(midi: 67, beats: 3.5, chordRoot: 43, chord: add9)
        ]
    )

    // 5. LIVING HOPE (Modern Worship Piano Anthem, 4/4, Key of D Major)
    private static let hymnLivingHope = WorshipHymnSpec(
        bpm: 74, leadVoice: .feltGrandPiano, harpStyle: 0, hasSoftPulse: true,
        notes: [
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: add9),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: add9),
            HymnNote(midi: 74, beats: 2.0, chordRoot: 38, chord: add9),
            HymnNote(midi: 73, beats: 1.0, chordRoot: 45, chord: maj),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: maj),
            HymnNote(midi: 64, beats: 2.0, chordRoot: 45, chord: maj),
            HymnNote(midi: 66, beats: 1.0, chordRoot: 47, chord: min7),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 47, chord: min7),
            HymnNote(midi: 71, beats: 2.0, chordRoot: 47, chord: min7),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 43, chord: add9),
            HymnNote(midi: 66, beats: 1.0, chordRoot: 43, chord: add9),
            HymnNote(midi: 62, beats: 2.0, chordRoot: 43, chord: add9),
            // Chorus lift (Hallelujah!)
            HymnNote(midi: 74, beats: 1.5, chordRoot: 43, chord: maj7),
            HymnNote(midi: 73, beats: 0.5, chordRoot: 43, chord: maj7),
            HymnNote(midi: 71, beats: 1.0, chordRoot: 38, chord: maj),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: maj),
            HymnNote(midi: 71, beats: 1.5, chordRoot: 45, chord: maj),
            HymnNote(midi: 69, beats: 0.5, chordRoot: 45, chord: maj),
            HymnNote(midi: 66, beats: 2.0, chordRoot: 47, chord: min7),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 43, chord: add9),
            HymnNote(midi: 66, beats: 1.0, chordRoot: 45, chord: maj),
            HymnNote(midi: 62, beats: 4.0, chordRoot: 38, chord: add9)
        ]
    )

    // 6. GRACE & PEACE (It Is Well With My Soul, 4/4, Key of C Major)
    private static let hymnGraceAndPeace = WorshipHymnSpec(
        bpm: 72, leadVoice: .christmasCelesta, harpStyle: 3,
        notes: [
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // When
            HymnNote(midi: 67, beats: 2.0, chordRoot: 48, chord: maj),  // peace
            HymnNote(midi: 65, beats: 1.0, chordRoot: 41, chord: maj),  // like
            HymnNote(midi: 64, beats: 2.0, chordRoot: 48, chord: maj),  // a
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // ri-
            HymnNote(midi: 62, beats: 1.0, chordRoot: 43, chord: dom7), // ver
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // at-
            HymnNote(midi: 65, beats: 1.0, chordRoot: 41, chord: maj),  // tend-
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),  // eth
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // my
            HymnNote(midi: 65, beats: 1.0, chordRoot: 43, chord: dom7), // way,
            HymnNote(midi: 64, beats: 3.0, chordRoot: 48, chord: maj),
            // It is well with my soul
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // It
            HymnNote(midi: 72, beats: 2.0, chordRoot: 48, chord: maj),  // is
            HymnNote(midi: 72, beats: 2.0, chordRoot: 45, chord: min7), // well
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // with
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj7), // my
            HymnNote(midi: 67, beats: 2.0, chordRoot: 48, chord: maj),  // soul,
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),  // It
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // is
            HymnNote(midi: 65, beats: 1.0, chordRoot: 43, chord: dom7), // well
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // with
            HymnNote(midi: 62, beats: 1.0, chordRoot: 43, chord: dom7), // my
            HymnNote(midi: 60, beats: 3.0, chordRoot: 48, chord: add9)  // soul.
        ]
    )

    // 7. MORNING MERCIES (Great Is Thy Faithfulness, 3/4, Key of D Major)
    private static let hymnMorningMercies = WorshipHymnSpec(
        bpm: 80, leadVoice: .gospelRhodes, harpStyle: 0,
        notes: [
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: maj),  // Great
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: maj),  // is
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: maj),  // Thy
            HymnNote(midi: 66, beats: 1.0, chordRoot: 45, chord: maj),  // faith-
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: maj),  // ful-
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: maj),  // ness
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: maj),  // Mor-
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: maj),  // ning
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: maj),  // by
            HymnNote(midi: 67, beats: 1.0, chordRoot: 38, chord: maj),  // mor-
            HymnNote(midi: 66, beats: 2.0, chordRoot: 38, chord: maj),  // ning
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: maj),  // new
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // mer-
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: maj),  // cies
            HymnNote(midi: 67, beats: 1.0, chordRoot: 40, chord: min7), // I
            HymnNote(midi: 66, beats: 1.0, chordRoot: 45, chord: maj),  // see;
            HymnNote(midi: 64, beats: 2.0, chordRoot: 45, chord: dom7),
            HymnNote(midi: 69, beats: 2.0, chordRoot: 45, chord: maj),  // Great
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: maj),  // is
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: maj),  // Thy
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: maj),  // faith-
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: maj),  // ful-
            HymnNote(midi: 71, beats: 2.0, chordRoot: 43, chord: maj),  // ness
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: maj),  // Lord
            HymnNote(midi: 66, beats: 1.0, chordRoot: 45, chord: maj),  // un-
            HymnNote(midi: 64, beats: 1.0, chordRoot: 45, chord: dom7), // to
            HymnNote(midi: 62, beats: 4.0, chordRoot: 38, chord: add9)  // me!
        ]
    )

    // 8. CORNERSTONE (My Hope Is Built on Nothing Less / Solid Rock, 3/4, Key of C Major)
    private static let hymnCornerstone = WorshipHymnSpec(
        bpm: 82, leadVoice: .feltGrandPiano, harpStyle: 0,
        notes: [
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // My
            HymnNote(midi: 72, beats: 1.0, chordRoot: 48, chord: maj),  // hope
            HymnNote(midi: 76, beats: 1.0, chordRoot: 48, chord: maj),  // is
            HymnNote(midi: 79, beats: 2.0, chordRoot: 48, chord: maj),  // built
            HymnNote(midi: 76, beats: 1.0, chordRoot: 48, chord: maj),  // on
            HymnNote(midi: 74, beats: 1.0, chordRoot: 43, chord: maj),  // no-
            HymnNote(midi: 72, beats: 1.0, chordRoot: 43, chord: maj),  // thing
            HymnNote(midi: 74, beats: 2.0, chordRoot: 43, chord: dom7), // less
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: dom7), // Than
            HymnNote(midi: 72, beats: 1.0, chordRoot: 45, chord: min7), // Je-
            HymnNote(midi: 74, beats: 1.0, chordRoot: 41, chord: maj),  // sus'
            HymnNote(midi: 76, beats: 2.0, chordRoot: 48, chord: maj),  // blood
            HymnNote(midi: 72, beats: 1.0, chordRoot: 41, chord: maj),  // and
            HymnNote(midi: 74, beats: 3.0, chordRoot: 43, chord: dom7), // righteousness
            // On Christ the solid Rock I stand
            HymnNote(midi: 76, beats: 1.0, chordRoot: 48, chord: maj),  // On
            HymnNote(midi: 76, beats: 2.0, chordRoot: 48, chord: maj),  // Christ
            HymnNote(midi: 76, beats: 1.0, chordRoot: 48, chord: maj),  // the
            HymnNote(midi: 77, beats: 2.0, chordRoot: 41, chord: maj),  // so-
            HymnNote(midi: 77, beats: 1.0, chordRoot: 41, chord: maj),  // lid
            HymnNote(midi: 76, beats: 2.0, chordRoot: 48, chord: maj),  // Rock
            HymnNote(midi: 74, beats: 1.0, chordRoot: 43, chord: maj),  // I
            HymnNote(midi: 72, beats: 2.0, chordRoot: 45, chord: min7), // stand
            HymnNote(midi: 74, beats: 1.0, chordRoot: 41, chord: maj),  // all
            HymnNote(midi: 76, beats: 1.0, chordRoot: 48, chord: maj),  // o-
            HymnNote(midi: 74, beats: 1.0, chordRoot: 43, chord: dom7), // ther
            HymnNote(midi: 72, beats: 4.0, chordRoot: 48, chord: add9)  // ground.
        ]
    )

    // 9. JEHOVAH JIREH (Joyful Soulful Gospel Worship, 4/4, Key of G Major)
    private static let hymnJehovahJireh = WorshipHymnSpec(
        bpm: 84, leadVoice: .gospelRhodes, harpStyle: 0, hasSoftPulse: true,
        notes: [
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj7),
            HymnNote(midi: 74, beats: 1.0, chordRoot: 43, chord: maj7),
            HymnNote(midi: 76, beats: 1.5, chordRoot: 43, chord: maj7),
            HymnNote(midi: 74, beats: 0.5, chordRoot: 43, chord: maj7),
            HymnNote(midi: 71, beats: 2.0, chordRoot: 40, chord: min7),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 40, chord: min7),
            HymnNote(midi: 67, beats: 1.0, chordRoot: 40, chord: min7),
            HymnNote(midi: 69, beats: 1.5, chordRoot: 48, chord: maj7),
            HymnNote(midi: 71, beats: 0.5, chordRoot: 48, chord: maj7),
            HymnNote(midi: 74, beats: 2.0, chordRoot: 48, chord: maj7),
            HymnNote(midi: 71, beats: 1.0, chordRoot: 38, chord: dom7),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: dom7),
            HymnNote(midi: 67, beats: 2.0, chordRoot: 43, chord: add9),
            HymnNote(midi: 74, beats: 1.0, chordRoot: 48, chord: maj7),
            HymnNote(midi: 76, beats: 1.0, chordRoot: 48, chord: maj7),
            HymnNote(midi: 79, beats: 2.0, chordRoot: 43, chord: maj7),
            HymnNote(midi: 76, beats: 1.0, chordRoot: 40, chord: min7),
            HymnNote(midi: 74, beats: 1.0, chordRoot: 45, chord: min7),
            HymnNote(midi: 71, beats: 1.0, chordRoot: 38, chord: dom7),
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: dom7),
            HymnNote(midi: 67, beats: 4.0, chordRoot: 43, chord: add9)
        ]
    )

    // 10. QUIET SANCTUARY (Be Still, My Soul / Finlandia, 4/4, Key of F Major)
    private static let hymnQuietSanctuary = WorshipHymnSpec(
        bpm: 64, leadVoice: .worshipStrings, harpStyle: 3,
        notes: [
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),  // Be
            HymnNote(midi: 71, beats: 1.0, chordRoot: 41, chord: maj),  // still,
            HymnNote(midi: 72, beats: 2.0, chordRoot: 41, chord: maj),  // my
            HymnNote(midi: 71, beats: 1.0, chordRoot: 46, chord: maj7), // soul,
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),  // the
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // Lord
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),  // is
            HymnNote(midi: 65, beats: 1.0, chordRoot: 38, chord: min7), // on
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: dom7), // thy
            HymnNote(midi: 69, beats: 3.0, chordRoot: 41, chord: maj),  // side;
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 71, beats: 1.0, chordRoot: 46, chord: maj),
            HymnNote(midi: 72, beats: 2.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 74, beats: 1.0, chordRoot: 46, chord: maj7),
            HymnNote(midi: 72, beats: 1.0, chordRoot: 41, chord: maj),
            HymnNote(midi: 69, beats: 2.0, chordRoot: 38, chord: min7),
            HymnNote(midi: 67, beats: 2.0, chordRoot: 48, chord: dom7),
            HymnNote(midi: 65, beats: 4.0, chordRoot: 41, chord: add9)
        ]
    )

    // 11. SILENT NIGHT ✦ (Stille Nacht, 3/4, Key of C Major — Christmas Celesta & Choir)
    private static let hymnSilentNight = WorshipHymnSpec(
        bpm: 68, leadVoice: .christmasCelesta, harpStyle: 1,
        notes: [
            HymnNote(midi: 67, beats: 1.5, chordRoot: 48, chord: maj),  // Si-
            HymnNote(midi: 69, beats: 0.5, chordRoot: 48, chord: maj),  // lent
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // night,
            HymnNote(midi: 64, beats: 3.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 67, beats: 1.5, chordRoot: 48, chord: maj),  // Ho-
            HymnNote(midi: 69, beats: 0.5, chordRoot: 48, chord: maj),  // ly
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // night!
            HymnNote(midi: 64, beats: 3.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 74, beats: 2.0, chordRoot: 43, chord: dom7), // All
            HymnNote(midi: 74, beats: 1.0, chordRoot: 43, chord: dom7), // is
            HymnNote(midi: 71, beats: 3.0, chordRoot: 43, chord: maj),  // calm,
            HymnNote(midi: 72, beats: 2.0, chordRoot: 48, chord: maj),  // All
            HymnNote(midi: 72, beats: 1.0, chordRoot: 48, chord: maj),  // is
            HymnNote(midi: 67, beats: 3.0, chordRoot: 48, chord: maj),  // bright
            HymnNote(midi: 69, beats: 2.0, chordRoot: 41, chord: maj),  // Round
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),  // yon
            HymnNote(midi: 72, beats: 1.5, chordRoot: 41, chord: maj),  // vir-
            HymnNote(midi: 71, beats: 0.5, chordRoot: 41, chord: maj),  // gin
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),  // Mo-
            HymnNote(midi: 67, beats: 1.5, chordRoot: 48, chord: maj),  // ther
            HymnNote(midi: 69, beats: 0.5, chordRoot: 48, chord: maj),  // and
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // Child
            HymnNote(midi: 64, beats: 3.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 74, beats: 2.0, chordRoot: 43, chord: dom7), // Sleep
            HymnNote(midi: 74, beats: 1.0, chordRoot: 43, chord: dom7), // in
            HymnNote(midi: 77, beats: 1.5, chordRoot: 43, chord: dom7), // hea-
            HymnNote(midi: 74, beats: 0.5, chordRoot: 43, chord: dom7), // ven-
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: dom7), // ly
            HymnNote(midi: 72, beats: 3.0, chordRoot: 48, chord: maj),  // peace,
            HymnNote(midi: 76, beats: 3.0, chordRoot: 45, chord: min7),
            HymnNote(midi: 72, beats: 1.5, chordRoot: 48, chord: maj),  // Sleep
            HymnNote(midi: 67, beats: 0.5, chordRoot: 48, chord: maj),  // in
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // hea-
            HymnNote(midi: 67, beats: 1.5, chordRoot: 43, chord: dom7), // ven-
            HymnNote(midi: 65, beats: 0.5, chordRoot: 43, chord: dom7), // ly
            HymnNote(midi: 62, beats: 1.0, chordRoot: 43, chord: dom7), // peace.
            HymnNote(midi: 60, beats: 4.0, chordRoot: 48, chord: add9)
        ]
    )

    // 12. O HOLY NIGHT ✦ (Cantique de Noël, 6/8 feel, Key of C Major — Christmas Strings & Chimes)
    private static let hymnOHolyNight = WorshipHymnSpec(
        bpm: 66, leadVoice: .worshipStrings, harpStyle: 1,
        notes: [
            HymnNote(midi: 64, beats: 1.5, chordRoot: 48, chord: maj),  // O
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // ho-
            HymnNote(midi: 64, beats: 0.5, chordRoot: 48, chord: maj),  // ly
            HymnNote(midi: 67, beats: 2.0, chordRoot: 48, chord: maj),  // night,
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // the
            HymnNote(midi: 69, beats: 1.0, chordRoot: 41, chord: maj),  // stars
            HymnNote(midi: 69, beats: 0.5, chordRoot: 41, chord: maj),  // are
            HymnNote(midi: 65, beats: 1.0, chordRoot: 41, chord: maj),  // bright-
            HymnNote(midi: 69, beats: 0.5, chordRoot: 41, chord: maj),  // ly
            HymnNote(midi: 72, beats: 3.0, chordRoot: 48, chord: maj),  // shin-ing,
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),  // It
            HymnNote(midi: 67, beats: 0.5, chordRoot: 48, chord: maj),  // is
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // the
            HymnNote(midi: 62, beats: 0.5, chordRoot: 43, chord: dom7), // night
            HymnNote(midi: 60, beats: 1.5, chordRoot: 48, chord: maj),  // of
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // our
            HymnNote(midi: 65, beats: 0.5, chordRoot: 41, chord: maj),  // dear
            HymnNote(midi: 67, beats: 1.5, chordRoot: 43, chord: dom7), // Sa-
            HymnNote(midi: 65, beats: 1.0, chordRoot: 43, chord: dom7), // vior's
            HymnNote(midi: 62, beats: 0.5, chordRoot: 43, chord: dom7), // birth!
            HymnNote(midi: 60, beats: 3.0, chordRoot: 48, chord: maj),
            // Fall on your knees! O hear the angel voices!
            HymnNote(midi: 67, beats: 1.5, chordRoot: 43, chord: maj),
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: maj),
            HymnNote(midi: 67, beats: 0.5, chordRoot: 43, chord: maj),
            HymnNote(midi: 69, beats: 1.5, chordRoot: 41, chord: maj),
            HymnNote(midi: 67, beats: 1.0, chordRoot: 48, chord: maj),
            HymnNote(midi: 69, beats: 0.5, chordRoot: 41, chord: maj),
            HymnNote(midi: 71, beats: 1.5, chordRoot: 43, chord: dom7),
            HymnNote(midi: 74, beats: 1.5, chordRoot: 43, chord: dom7),
            HymnNote(midi: 72, beats: 4.0, chordRoot: 48, chord: add9)
        ]
    )

    // 13. WINTER BETHLEHEM ✦ (O Little Town of Bethlehem, 4/4, Key of G Major — Celesta & Sleigh-Bell Shimmer)
    private static let hymnWinterBethlehem = WorshipHymnSpec(
        bpm: 78, leadVoice: .christmasCelesta, harpStyle: 1, hasSleighShimmer: true,
        notes: [
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // O
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // lit-
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // tle
            HymnNote(midi: 70, beats: 1.0, chordRoot: 43, chord: maj),  // town
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // of
            HymnNote(midi: 74, beats: 1.0, chordRoot: 48, chord: maj),  // Beth-
            HymnNote(midi: 72, beats: 1.0, chordRoot: 48, chord: maj),  // le-
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // hem,
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: min7), // how
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: maj),  // still
            HymnNote(midi: 66, beats: 1.0, chordRoot: 38, chord: dom7), // we
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: maj),  // see
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: dom7), // thee
            HymnNote(midi: 62, beats: 3.0, chordRoot: 38, chord: dom7), // lie!
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // A-
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // bove
            HymnNote(midi: 71, beats: 1.0, chordRoot: 43, chord: maj),  // thy
            HymnNote(midi: 74, beats: 1.0, chordRoot: 43, chord: maj),  // deep
            HymnNote(midi: 72, beats: 1.0, chordRoot: 48, chord: maj),  // and
            HymnNote(midi: 64, beats: 1.0, chordRoot: 48, chord: maj),  // dream-
            HymnNote(midi: 69, beats: 1.0, chordRoot: 45, chord: min7), // less
            HymnNote(midi: 67, beats: 1.0, chordRoot: 43, chord: maj),  // sleep
            HymnNote(midi: 71, beats: 1.0, chordRoot: 40, chord: min7), // the
            HymnNote(midi: 69, beats: 1.0, chordRoot: 38, chord: dom7), // si-
            HymnNote(midi: 67, beats: 4.0, chordRoot: 43, chord: add9)  // lent stars go by.
        ]
    )
}
