import Accelerate
import AppKit
import AVFoundation
import Foundation
import os

enum StudyMood: String, CaseIterable, Identifiable {
    case midnightRest = "Midnight Rest"
    case nightDrive = "Night Drive"
    case motivation = "Motivation"
    case moodBoost = "Mood Boost"
    case calm = "Calm & Reading"
    case christian = "Worship & Christmas"
    case asmr = "ASMR"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .midnightRest: return "guitars.fill"
        case .nightDrive:   return "moon.stars.fill"
        case .motivation:   return "bolt.fill"
        case .moodBoost:    return "sun.max.fill"
        case .calm:         return "leaf.fill"
        case .christian:    return "sparkles"
        case .asmr:         return "headphones"
        }
    }

    var tagline: String {
        switch self {
        case .midnightRest: return "10 unique studio dreamy guitar, Rhodes & late-night chill tracks"
        case .nightDrive:   return "Late-night synthwave & deep neon flow"
        case .motivation:   return "Driving beats to lock in & push hard"
        case .moodBoost:    return "Uplifting retro grooves to lift your mood"
        case .calm:         return "Gentle lo-fi & peaceful reading focus"
        case .christian:    return "10 Christian retro hymns & 3 Christmas season melodies"
        case .asmr:         return "12 real high-fidelity binaural & studio ASMR recordings — use headphones"
        }
    }

    var tracks: [AmbientSoundMode] {
        AmbientSoundMode.allCases.filter { $0.mood == self }
    }
}

enum AmbientSoundMode: String, CaseIterable, Identifiable {
    // Midnight Rest — Dedicated 10-Track Studio Indie-Ambient & Dreamy Guitar Playlist
    case rememberToRest = "Remember to Rest"
    case vanillaLofiDrift = "Vanilla Lofi Drift"
    case calmAcousticHorizon = "Calm Acoustic Horizon"
    case dreamyMidnightRhodes = "Dreamy Midnight Rhodes"
    case silkyLofiGuitar = "Silky Lo-Fi Guitar"
    case warmSummerGuitar = "Warm Summer Guitar"
    case velvetRhodes85 = "Velvet Rhodes 85"
    case glowingGuitarTwilight = "Glowing Guitar Twilight"
    case serenePianoSanctuary = "Serene Piano Sanctuary"
    case moodyAcousticGroove = "Moody Acoustic Groove"

    // Night Drive & Synthwave (6)
    case nightDrive = "Night Drive"
    case midnightHighway = "Midnight Highway"
    case neonRain = "Neon Rain"
    case tokyo1988 = "Tokyo 1988"
    case starlightCruise = "Starlight Cruise"
    case arcadeSynth = "Arcade Synth"

    // Motivation & Energy (5)
    case motivation = "Motivation"
    case turboFocus = "Turbo Focus"
    case sunriseSprint = "Sunrise Sprint"
    case bossMode = "Boss Mode"
    case upbeat = "Upbeat"

    // Mood Boost & Feel-Good (7)
    case moodBoost = "Mood Boost"
    case goldenMorning = "Golden Morning"
    case starlightBounce = "Starlight Bounce"
    case cloudNine = "Cloud Nine"
    case arcadeJoy = "Arcade Joy"
    case sunsetCoast = "Sunset Coast"
    case coffeePixels = "Coffee & Pixels"

    // Calm & Reading (4)
    case velvetHorizon = "Velvet Horizon"
    case lofi8Bit = "8-Bit Lo-Fi"
    case pixelForest = "Pixel Forest"
    case gameBoyCalm = "GB Calm"

    // Christian Worship Retro Instrumentals (10)
    case amazingGrace = "Amazing Grace"
    case stillWaters = "Still Waters"
    case beThouMyVision = "Be Thou My Vision"
    case howGreatThouArt = "How Great Thou Art"
    case livingHope = "Living Hope"
    case graceAndPeace = "Grace & Peace"
    case morningMercies = "Morning Mercies"
    case cornerstone = "Cornerstone"
    case jehovahJireh = "Jehovah Jireh"
    case quietSanctuary = "Quiet Sanctuary"

    // Christmas Season Retro Instrumentals (3)
    case silentNight = "Silent Night ✦"
    case oHolyNight = "O Holy Night ✦"
    case winterBethlehem = "Winter Bethlehem ✦"

    // Real High-Fidelity Binaural & Studio ASMR (12)
    case asmrBarbershop = "Virtual Barber Shop"
    case asmrLibrary = "Library Study Hall"
    case asmrNightRain = "Binaural Night Rain"
    case asmrFireplace = "Cozy Fireplace"
    case asmrOceanWaves = "Binaural Ocean Waves"
    case asmrWaterfall = "Binaural Waterfall"
    case asmrThunderstorm = "Thunderstorm Rain"
    case asmrForestBirds = "Dawn Forest Birds"
    case asmrCrickets = "Midnight Crickets"
    case asmrCoffeeShop = "Coffee Shop Ambience"
    case asmrSingingBowls = "Tibetan Singing Bowls"
    case asmrKeyboard = "Keyboard Typing ASMR"

    case off = "Off"

    var id: String { rawValue }

    var bundledAudioStem: String? {
        switch self {
        case .rememberToRest:        return "RememberToRest"
        case .vanillaLofiDrift:      return "VanillaLofiDrift"
        case .calmAcousticHorizon:   return "CalmAcousticHorizon"
        case .dreamyMidnightRhodes:  return "DreamyMidnightRhodes"
        case .silkyLofiGuitar:       return "SilkyLofiGuitar"
        case .warmSummerGuitar:      return "WarmSummerGuitar"
        case .velvetRhodes85:        return "VelvetRhodes85"
        case .glowingGuitarTwilight: return "GlowingGuitarTwilight"
        case .serenePianoSanctuary:  return "SerenePianoSanctuary"
        case .moodyAcousticGroove:   return "MoodyAcousticGroove"
        case .asmrBarbershop:        return "VirtualBarberShop"
        case .asmrLibrary:           return "LibraryStudyHall"
        case .asmrNightRain:         return "BinauralNightRain"
        case .asmrFireplace:         return "CozyFireplace"
        case .asmrOceanWaves:        return "BinauralOceanWaves"
        case .asmrWaterfall:         return "BinauralWaterfall"
        case .asmrThunderstorm:      return "ThunderstormRain"
        case .asmrForestBirds:       return "DawnForestBirds"
        case .asmrCrickets:          return "MidnightCrickets"
        case .asmrCoffeeShop:        return "CoffeeShopAmbience"
        case .asmrSingingBowls:      return "TibetanSingingBowls"
        case .asmrKeyboard:          return "KeyboardTypingASMR"
        default: return nil
        }
    }

    var mood: StudyMood? {
        switch self {
        case .rememberToRest, .vanillaLofiDrift, .calmAcousticHorizon, .dreamyMidnightRhodes,
             .silkyLofiGuitar, .warmSummerGuitar, .velvetRhodes85, .glowingGuitarTwilight,
             .serenePianoSanctuary, .moodyAcousticGroove:
            return .midnightRest
        case .nightDrive, .midnightHighway, .neonRain, .tokyo1988, .starlightCruise, .arcadeSynth:
            return .nightDrive
        case .motivation, .turboFocus, .sunriseSprint, .bossMode, .upbeat:
            return .motivation
        case .moodBoost, .goldenMorning, .starlightBounce, .cloudNine, .arcadeJoy, .sunsetCoast, .coffeePixels:
            return .moodBoost
        case .velvetHorizon, .lofi8Bit, .pixelForest, .gameBoyCalm:
            return .calm
        case .amazingGrace, .stillWaters, .beThouMyVision, .howGreatThouArt, .livingHope,
             .graceAndPeace, .morningMercies, .cornerstone, .jehovahJireh, .quietSanctuary,
             .silentNight, .oHolyNight, .winterBethlehem:
            return .christian
        case .asmrBarbershop, .asmrLibrary, .asmrNightRain, .asmrFireplace, .asmrOceanWaves,
             .asmrWaterfall, .asmrThunderstorm, .asmrForestBirds, .asmrCrickets,
             .asmrCoffeeShop, .asmrSingingBowls, .asmrKeyboard:
            return .asmr
        case .off:
            return nil
        }
    }

    var subtitle: String {
        switch self {
        case .rememberToRest:        return "Daniel Saint Music — extended seamless ambient guitar & soft groove"
        case .vanillaLofiDrift:      return "Warm mellow midnight lo-fi beat for deep relaxed focus"
        case .calmAcousticHorizon:   return "Serene 4-minute warm acoustic guitar composition"
        case .dreamyMidnightRhodes:  return "Lush dreamy Rhodes electric piano & soft late-night texture"
        case .silkyLofiGuitar:       return "Silky melodic lo-fi guitar rhythm & gentle bassline"
        case .warmSummerGuitar:      return "Mellow plucked guitar & warm floating ambient synths"
        case .velvetRhodes85:        return "Downtempo 85 BPM warm Korg Rhodes keys groove"
        case .glowingGuitarTwilight: return "Soft glowing reverb guitar tones for quiet twilight study"
        case .serenePianoSanctuary:  return "Peaceful contemplative solo piano sanctuary theme"
        case .moodyAcousticGroove:   return "Intimate moody acoustic guitar & soft lo-fi percussion"
        case .nightDrive:            return "Hypnotic OutRun synth arpeggios & warm pulsing bass"
        case .midnightHighway:  return "32-bar evolving OutRun cruise with soaring chorus lift"
        case .neonRain:         return "Moody cyberpunk midnight synthwave & starry sparkles"
        case .tokyo1988:        return "Nostalgic retro city-pop chords & bouncy bass groove"
        case .starlightCruise:  return "Dreamy cosmic synthwave pads & cascading arpeggios"
        case .arcadeSynth:      return "Slow-breathing 80s retro synthwave pads & pulse"
        case .motivation:       return "Heroic retro RPG training anthem with punchy beat"
        case .turboFocus:       return "High-energy synthwave runner for peak exam momentum"
        case .sunriseSprint:    return "Uplifting verse-to-chorus retro anthem for morning GS"
        case .bossMode:         return "Locked-in cyberpunk synth bass & sharp focus riffs"
        case .upbeat:           return "Bouncy arcade-pop groove to crush afternoon slumps"
        case .moodBoost:        return "Sunny Nintendo-style major-key bounce & chimes"
        case .goldenMorning:    return "Sparkling Rhodes keys & uplifting gospel-soul retro groove"
        case .starlightBounce:  return "Funky retro clavinet, bouncy octave bass & crisp groove"
        case .cloudNine:        return "Dreamy harp arpeggios, glockenspiel bells & breezy drums"
        case .arcadeJoy:        return "Joyful 16-bit sunshine flute melody & celebratory chorus"
        case .sunsetCoast:      return "Golden-hour tropical steel-drum & breezy island chords"
        case .coffeePixels:     return "Cozy upbeat retro cafe jazz keys & warm vinyl groove"
        case .velvetHorizon:    return "Ultra-smooth ambient synthwave for long reading blocks"
        case .lofi8Bit:         return "Warm 8-bit chords & cozy lo-fi tape groove"
        case .pixelForest:      return "Peaceful 16-bit RPG village pentatonic harp"
        case .gameBoyCalm:      return "Soft handheld music-box lullaby for quiet reading"
        case .amazingGrace:     return "Warm 16-bit cathedral organ & gentle harp hymn"
        case .stillWaters:      return "Psalm 23 peaceful acoustic harp & warm cello pad"
        case .beThouMyVision:   return "Celtic-retro wooden flute & reverent strings"
        case .howGreatThouArt:  return "Majestic retro worship brass-pad & piano chords"
        case .livingHope:       return "Warm worship Rhodes electric piano & soft shimmer"
        case .graceAndPeace:    return "Gentle music-box bells & peaceful choir pad"
        case .morningMercies:   return "Uplifting sunlit harp plucks & warm morning keys"
        case .cornerstone:      return "Steady reverent worship synth pad & deep warm bass"
        case .jehovahJireh:     return "Joyful soulful gospel-Rhodes retro worship groove"
        case .quietSanctuary:   return "Zero-drum cathedral sanctuary pad & shimmering bells"
        case .silentNight:      return "Christmas 16-bit glockenspiel bells & snowfall choir"
        case .oHolyNight:       return "Christmas reverent strings & sparkling starlight chimes"
        case .winterBethlehem:  return "Christmas cozy hearth celesta & joyful sleigh-bell shimmer"
        case .asmrBarbershop:   return "Real binaural haircut audio — wear headphones & close your eyes"
        case .asmrLibrary:      return "Real quiet central library — turning pages, soft footsteps & study hall calm"
        case .asmrNightRain:    return "Real binaural nighttime rain falling outside a forest window"
        case .asmrFireplace:    return "Real indoor wood fireplace crackling and glowing embers"
        case .asmrOceanWaves:   return "Real binaural Mediterranean waves rolling onto a sandy beach"
        case .asmrWaterfall:    return "Real binaural mountain cascade & rushing water"
        case .asmrThunderstorm: return "Real evening thunderstorm with deep rolling thunder & rain"
        case .asmrForestBirds:  return "Real binaural early morning forest dawn chorus"
        case .asmrCrickets:     return "Real summer night crickets chirping in a quiet garden"
        case .asmrCoffeeShop:   return "Real cozy coffee shop atmosphere & gentle background murmur"
        case .asmrSingingBowls: return "Real resonant Tibetan bronze singing bowls for deep calm"
        case .asmrKeyboard:     return "Real close-mic tactile mechanical keyboard typing ASMR"
        case .off:              return "Silent focus mode"
        }
    }
}

enum TypingSoundProfile: String, CaseIterable, Identifiable {
    case creamyMarble = "creamy_marble"
    case deepThock = "deep_thock"
    case topreRaindrop = "topre_raindrop"
    case holyPanda = "holy_panda"
    case bambooMahjong = "bamboo_mahjong"
    case cherryBrown = "cherry_brown"
    case cherryBlue = "cherry_blue"
    case vintageTypewriter = "vintage_typewriter"
    case off = "off"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .creamyMarble: return "Creamy Marble"
        case .deepThock: return "Deep Thock"
        case .topreRaindrop: return "Topre Raindrop"
        case .holyPanda: return "Holy Panda"
        case .bambooMahjong: return "Bamboo Mahjong"
        case .cherryBrown: return "Cherry MX Brown"
        case .cherryBlue: return "Cherry MX Blue"
        case .vintageTypewriter: return "Vintage Typewriter"
        case .off: return "Silent"
        }
    }

    var subtitle: String {
        switch self {
        case .creamyMarble: return "Velvety PE-foam pop"
        case .deepThock: return "Walnut & gasket foam"
        case .topreRaindrop: return "Cushioned raindrop"
        case .holyPanda: return "Round tactile tok"
        case .bambooMahjong: return "ASMR wooden tile"
        case .cherryBrown: return "Classic light tactile"
        case .cherryBlue: return "Bright clicky jacket"
        case .vintageTypewriter: return "Retro carriage strike"
        case .off: return "Typing sound off"
        }
    }
}

enum SpatialAudioMode: String, CaseIterable, Identifiable {
    case spatial8D = "spatial_8d"
    case spatial3D = "spatial_3d"
    case stereo = "stereo"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spatial8D: return "8D Brain-Wrap"
        case .spatial3D: return "3D Concert"
        case .stereo: return "Classic Stereo"
        }
    }

    var subtitle: String {
        switch self {
        case .spatial8D: return "360° circling all around"
        case .spatial3D: return "Wide enveloping hall"
        case .stereo: return "Centered stage"
        }
    }
}

@MainActor
final class FocusAudioEngine {
    private var engine: AVAudioEngine?
    private var environmentNode: AVAudioEnvironmentNode?
    private var typingEnvironmentNode: AVAudioEnvironmentNode?
    private var leadNode: AVAudioSourceNode?
    private var padLeftNode: AVAudioSourceNode?
    private var arpRightNode: AVAudioSourceNode?
    private var bassRhythmNode: AVAudioSourceNode?
    private var typingVoiceNodes: [AVAudioSourceNode] = []
    private var spatialOrbitTimer: Timer?
    private var spatialPhase: Double = 0.0
    private var activeMood: StudyMood? = nil

    private var asmrFilePlayer: AVAudioPlayer?
    private var activeAsmrStem: String? = nil

    // Dual-deck seamless live arrangement engine for extended studio tracks (e.g. Remember to Rest)
    private struct ArrangementMovement {
        let start: TimeInterval
        let end: TimeInterval
    }
    private var arrangerDeckA: AVAudioPlayer?
    private var arrangerDeckB: AVAudioPlayer?
    private var arrangerUseDeckA = true
    private var arrangerTimer: Timer?
    private var arrangerSectionIndex = 0
    private var arrangerIsCrossfading = false
    private var arrangerFadeElapsed: TimeInterval = 0.0
    private let arrangerFadeDuration: TimeInterval = 2.4
    private var arrangerPaused = false

    private var isPlayingMusic = false
    private var shouldKeepMusicRunning = false
    private var chimeStopWorkItem: DispatchWorkItem?
    private let renderState = RetroMusicRenderState()
    private let keystrokeSynth = MechanicalKeystrokeSynth()

    // Smooth fade-in sound swell & real-time 60Hz FFT spectral-flux audio telemetry
    private struct TrackAnalysisBuffer: Sendable {
        let stem: String
        let samples: [Float]
        let sampleRate: Double
    }
    private var wasAnyMusicActive = false
    private var bundledFadeElapsed: Double = 0.0
    private var bundledFadeDuration: Double = 1.45
    private var bundledFadeGain: Float = 1.0
    private var fadeOutTimer: Timer?
    private var isFadingOut = false
    private var fadeOutElapsed: Double = 0.0
    private let fadeOutDuration: Double = 1.25
    private var fadeOutStartGain: Float = 1.0
    private var fadeOutPauseOnly = false
    private var audioTelemetryTimer: Timer?
    private let spectrumAnalyzer = RealTimeAudioSpectrumAnalyzer()
    private var analysisBuffer: TrackAnalysisBuffer? = nil
    private var analysisLoadTask: Task<Void, Never>? = nil
    private var scratchWindow: [Float] = Array(repeating: 0, count: 1024)
    var onAudioLevelsUpdate: ((Float, [Float], Float) -> Void)?

    var musicVolume: Float = 0.28 {
        didSet {
            engine?.mainMixerNode.outputVolume = max(0.0, min(1.0, musicVolume * 1.18))
            let targetVol = max(0.0, min(1.0, musicVolume * 1.45 * bundledFadeGain))
            asmrFilePlayer?.volume = targetVol
            if !arrangerIsCrossfading {
                (arrangerUseDeckA ? arrangerDeckA : arrangerDeckB)?.volume = targetVol
            }
        }
    }
    var spatialAudioMode: SpatialAudioMode = .spatial8D {
        didSet {
            applySpatialModeConfiguration()
        }
    }
    var typingSoundProfile: TypingSoundProfile = .creamyMarble
    var typingVolume: Double = 0.42

    func playStartCue() {
        playOneShotChime(notes: [523.25, 659.25, 783.99], stepDuration: 0.07)
    }

    func playPauseCue() {
        playOneShotChime(notes: [659.25, 523.25], stepDuration: 0.07)
    }

    func playCompleteChime() {
        playOneShotChime(notes: [523.25, 659.25, 783.99, 1046.50], stepDuration: 0.10)
    }

    /// True 3D HRTF spatial keyboard keystroke positioned on a cozy desk right in front of you
    func playTypewriterTick(character: Character? = nil, gain: Double = 1.0) {
        guard typingSoundProfile != .off, typingVolume > 0.005 else { return }
        if !isPlayingMusic {
            renderState.setMode(.off)
            startEngine()
            chimeStopWorkItem?.cancel()
            let work = DispatchWorkItem { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self, !self.shouldKeepMusicRunning else { return }
                    self.stopEngine()
                }
            }
            chimeStopWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.90, execute: work)
        }
        let voiceIdx = keystrokeSynth.allocateVoiceIndex()
        if voiceIdx < typingVoiceNodes.count {
            typingVoiceNodes[voiceIdx].position = Self.spatialDeskPosition(for: character)
        }
        keystrokeSynth.triggerKey(voiceIndex: voiceIdx, profile: typingSoundProfile, gain: gain * typingVolume)
    }

    /// Maps each typed QWERTY letter to its real 3D physical position on a cozy keyboard desk in front of the listener
    private static func spatialDeskPosition(for character: Character?) -> AVAudio3DPoint {
        guard let ch = character?.lowercased().first else {
            return AVAudio3DPoint(x: Float.random(in: -0.36...0.36), y: -0.26, z: -0.52)
        }
        let rows: [String] = [
            "1234567890",
            "qwertyuiop",
            "asdfghjkl;",
            "zxcvbnm,./"
        ]
        for (rowIdx, row) in rows.enumerated() {
            if let idx = row.firstIndex(of: ch) {
                let col = Double(row.distance(from: row.startIndex, to: idx))
                let normX = (col / 9.0) * 2.0 - 1.0 // -1.0 (far left) to +1.0 (far right)
                let x = Float(normX * 0.56)
                let z = Float(-0.60 + Double(rowIdx) * 0.04)
                return AVAudio3DPoint(x: x, y: -0.26, z: z)
            }
        }
        return AVAudio3DPoint(x: Float.random(in: -0.22...0.22), y: -0.26, z: -0.52)
    }

    private func playOneShotChime(notes: [Double], stepDuration: Double) {
        chimeStopWorkItem?.cancel()
        chimeStopWorkItem = nil

        if !isPlayingMusic {
            renderState.setMode(.off)
            startEngine()
        }
        renderState.triggerChime(notes: notes, stepDuration: stepDuration)

        if !shouldKeepMusicRunning {
            let totalDuration = Double(notes.count) * stepDuration + 0.45
            let work = DispatchWorkItem { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self, !self.shouldKeepMusicRunning else { return }
                    self.stopEngine()
                }
            }
            chimeStopWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + totalDuration, execute: work)
        }
    }

    func updateAmbient(isRunning: Bool, mode: AmbientSoundMode, soundEnabled: Bool) {
        let shouldPlay = isRunning && soundEnabled && mode != .off
        let startingFromSilence = shouldPlay && (!wasAnyMusicActive || isFadingOut)
        let switchingTrackMidSession = shouldPlay && wasAnyMusicActive && !isFadingOut && (activeMood != mode.mood || (mode.bundledAudioStem != nil && mode.bundledAudioStem != activeAsmrStem))
        activeMood = shouldPlay ? mode.mood : nil
        wasAnyMusicActive = shouldPlay

        if shouldPlay {
            cancelFadeOut()
            if let stem = mode.bundledAudioStem {
                // Play real untouched binaural audio file directly via AVAudioPlayer (zero synthetic distortion)
                shouldKeepMusicRunning = false
                renderState.setMode(.off)
                if isPlayingMusic && chimeStopWorkItem == nil {
                    stopEngine()
                }
                if startingFromSilence || switchingTrackMidSession {
                    bundledFadeElapsed = 0.0
                    bundledFadeDuration = startingFromSilence ? 1.45 : 0.55
                    bundledFadeGain = 0.0
                }
                startBundledAsmrFile(stem: stem)
                startAudioTelemetryTimer()
                return
            }

            stopBundledAsmrFile()
            shouldKeepMusicRunning = true
            if startingFromSilence || switchingTrackMidSession {
                renderState.beginFadeIn(duration: startingFromSilence ? 1.45 : 0.55)
            }
            renderState.setMode(mode)
            chimeStopWorkItem?.cancel()
            chimeStopWorkItem = nil
            if !isPlayingMusic {
                startEngine()
            }
            configureSpatialAcoustics(for: mode.mood)
            startAudioTelemetryTimer()
            return
        }

        // Smoothly fade study music down to silence over ~1.25s instead of cutting abruptly
        let hasActiveBundled = (asmrFilePlayer?.isPlaying == true) || (!arrangerPaused && (arrangerDeckA?.isPlaying == true || arrangerDeckB?.isPlaying == true))
        let hasActiveSynth = isPlayingMusic && renderState.isPlayingMusicMode
        if hasActiveBundled || hasActiveSynth {
            let pauseOnly = (mode.bundledAudioStem != nil && mode.bundledAudioStem == activeAsmrStem && soundEnabled)
            if !isFadingOut {
                beginSmoothFadeOut(pauseOnly: pauseOnly)
            } else {
                fadeOutPauseOnly = pauseOnly
            }
            return
        }

        cancelFadeOut()
        if let stem = mode.bundledAudioStem, stem == activeAsmrStem, soundEnabled {
            asmrFilePlayer?.pause()
            pauseSeamlessArranger()
        } else {
            stopBundledAsmrFile()
        }
        shouldKeepMusicRunning = false
        renderState.setMode(.off)
        stopAudioTelemetryTimer()
        if isPlayingMusic && chimeStopWorkItem == nil {
            stopEngine()
        }
    }

    private func cancelFadeOut() {
        fadeOutTimer?.invalidate()
        fadeOutTimer = nil
        isFadingOut = false
        fadeOutElapsed = 0.0
    }

    private func beginSmoothFadeOut(pauseOnly: Bool) {
        fadeOutTimer?.invalidate()
        isFadingOut = true
        fadeOutElapsed = 0.0
        fadeOutPauseOnly = pauseOnly
        fadeOutStartGain = max(0.05, bundledFadeGain)
        shouldKeepMusicRunning = false

        if isPlayingMusic && renderState.isPlayingMusicMode {
            renderState.beginFadeOut(duration: fadeOutDuration)
        }

        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickSmoothFadeOut()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        fadeOutTimer = timer
    }

    private func tickSmoothFadeOut() {
        guard isFadingOut else {
            cancelFadeOut()
            return
        }
        fadeOutElapsed += 1.0 / 60.0
        let u = max(0.0, min(1.0, fadeOutElapsed / fadeOutDuration))
        let easeOut = pow(1.0 - u, 2.0)
        bundledFadeGain = fadeOutStartGain * Float(easeOut)

        let targetVol = max(0.0, min(1.0, musicVolume * 1.45 * bundledFadeGain))
        if let player = asmrFilePlayer, player.isPlaying {
            player.volume = targetVol
        }
        if !arrangerPaused, let deckA = arrangerDeckA, let deckB = arrangerDeckB {
            if arrangerIsCrossfading {
                let cfU = max(0.0, min(1.0, arrangerFadeElapsed / arrangerFadeDuration))
                let activeDeck = arrangerUseDeckA ? deckA : deckB
                let incomingDeck = arrangerUseDeckA ? deckB : deckA
                activeDeck.volume = Float(cos(cfU * .pi * 0.5)) * targetVol
                incomingDeck.volume = Float(sin(cfU * .pi * 0.5)) * targetVol
            } else {
                let activeDeck = arrangerUseDeckA ? deckA : deckB
                activeDeck.volume = targetVol
            }
        }

        if u >= 1.0 {
            let shouldPauseOnly = fadeOutPauseOnly
            cancelFadeOut()
            bundledFadeGain = 0.0
            if shouldPauseOnly {
                asmrFilePlayer?.pause()
                pauseSeamlessArranger()
            } else {
                stopBundledAsmrFile()
            }
            renderState.setMode(.off)
            stopAudioTelemetryTimer()
            if isPlayingMusic && chimeStopWorkItem == nil {
                stopEngine()
            }
        }
    }

    private func resolveBundledAsmrURL(stem: String) -> URL? {
        let fm = FileManager.default
        let extensions = ["m4a", "mp3", "wav", "aac", "caf"]
        var searchDirs: [URL] = []
        if let resURL = Bundle.main.resourceURL {
            searchDirs.append(resURL.appendingPathComponent("Music", isDirectory: true))
            searchDirs.append(resURL.appendingPathComponent("ASMR", isDirectory: true))
            searchDirs.append(resURL)
        }
        let execDir = Bundle.main.bundleURL.deletingLastPathComponent()
        let cwdDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
        searchDirs.append(execDir.appendingPathComponent("Resources/Music", isDirectory: true))
        searchDirs.append(execDir.appendingPathComponent("Resources/ASMR", isDirectory: true))
        searchDirs.append(cwdDir.appendingPathComponent("Resources/Music", isDirectory: true))
        searchDirs.append(cwdDir.appendingPathComponent("Resources/ASMR", isDirectory: true))

        for dir in searchDirs {
            for ext in extensions {
                let candidate = dir.appendingPathComponent("\(stem).\(ext)")
                if fm.fileExists(atPath: candidate.path) {
                    return candidate
                }
            }
        }
        return nil
    }

    private func loadAnalysisBuffer(for url: URL, stem: String) {
        if analysisBuffer?.stem == stem { return }
        analysisLoadTask?.cancel()
        analysisLoadTask = Task.detached(priority: .utility) { [weak self] in
            guard let decoded = Self.decodeMonoAnalysisSamples(url: url, stem: stem) else { return }
            guard !Task.isCancelled else { return }
            await MainActor.run { [weak self] in
                guard let self, self.activeAsmrStem == stem else { return }
                self.analysisBuffer = decoded
            }
        }
    }

    private nonisolated static func decodeMonoAnalysisSamples(url: URL, stem: String) -> TrackAnalysisBuffer? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let format = file.processingFormat
        let sr = format.sampleRate
        let channels = Int(format.channelCount)
        guard sr > 0, channels > 0 else { return nil }
        let stride = max(1, Int(round(sr / 22050.0)))
        let effectiveSR = sr / Double(stride)
        let totalFrames = Int(file.length)
        var mono: [Float] = []
        mono.reserveCapacity(max(1024, totalFrames / stride + 1024))
        let chunkFrames: AVAudioFrameCount = 32768
        guard let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: chunkFrames) else { return nil }
        var frameCursor = 0
        while true {
            do {
                try file.read(into: pcm)
            } catch {
                break
            }
            let n = Int(pcm.frameLength)
            if n == 0 { break }
            guard let data = pcm.floatChannelData else { break }
            let ch0 = data[0]
            let ch1 = channels > 1 ? data[1] : nil
            var i = 0
            while i < n {
                if (frameCursor + i) % stride == 0 {
                    let s = ch1 != nil ? (ch0[i] + ch1![i]) * 0.5 : ch0[i]
                    mono.append(s)
                }
                i += 1
            }
            frameCursor += n
            // Cap analysis memory at ~10 minutes of 22kHz mono (~52MB max) for ultra-long ASMR files
            if mono.count > 13_230_000 { break }
        }
        guard mono.count >= 1024 else { return nil }
        return TrackAnalysisBuffer(stem: stem, samples: mono, sampleRate: effectiveSR)
    }

    private func startBundledAsmrFile(stem: String) {
        if stem == "RememberToRest" {
            startSeamlessExtendedTrack(stem: stem)
            return
        }
        if activeAsmrStem == stem, let player = asmrFilePlayer {
            player.isMeteringEnabled = true
            player.volume = max(0.0, min(1.0, musicVolume * 1.45 * bundledFadeGain))
            if !player.isPlaying {
                player.play()
            }
            if let url = resolveBundledAsmrURL(stem: stem) {
                loadAnalysisBuffer(for: url, stem: stem)
            }
            return
        }
        stopBundledAsmrFile()
        guard let url = resolveBundledAsmrURL(stem: stem) else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.isMeteringEnabled = true
            player.volume = max(0.0, min(1.0, musicVolume * 1.45 * bundledFadeGain))
            player.prepareToPlay()
            player.play()
            self.asmrFilePlayer = player
            self.activeAsmrStem = stem
            self.spectrumAnalyzer.reset()
            self.loadAnalysisBuffer(for: url, stem: stem)
        } catch {
            self.asmrFilePlayer = nil
            self.activeAsmrStem = nil
        }
    }

    /// Seamless dual-deck live arrangement for Remember to Rest:
    /// Plays the exact 320kbps studio recording with the intro played only once, then smoothly
    /// crossfades (2.4s equal-power) through evolving guitar, ambient pad, and full-bass movements.
    private static let rememberToRestMovements: [ArrangementMovement] = [
        ArrangementMovement(start: 0.0,  end: 39.8), // Movement 0 (once): Full Intro -> Pad -> Guitar -> Bass Bloom
        ArrangementMovement(start: 18.4, end: 39.8), // Movement 1: Extended Muted Guitar Groove -> Full Bass Bloom
        ArrangementMovement(start: 3.8,  end: 33.2), // Movement 2: Dreamy Late-Night Ambient Pad Bridge (no intro click)
        ArrangementMovement(start: 18.4, end: 39.8), // Movement 3: Guitar Groove -> Full Bass Chorus
        ArrangementMovement(start: 32.5, end: 39.8), // Movement 4: Lush Extended Bass & Guitar Sustain
        ArrangementMovement(start: 3.8,  end: 39.8)  // Movement 5: Full Atmospheric Drift -> Guitar -> Bass Bloom
    ]

    private func startSeamlessExtendedTrack(stem: String) {
        let targetVol = max(0.0, min(1.0, musicVolume * 1.45 * bundledFadeGain))
        if activeAsmrStem == stem, let deckA = arrangerDeckA, let deckB = arrangerDeckB {
            if arrangerPaused {
                arrangerPaused = false
                deckA.isMeteringEnabled = true
                deckB.isMeteringEnabled = true
                let primary = arrangerUseDeckA ? deckA : deckB
                let secondary = arrangerUseDeckA ? deckB : deckA
                if !arrangerIsCrossfading {
                    primary.volume = targetVol
                    if !primary.isPlaying { primary.play() }
                } else {
                    if !primary.isPlaying { primary.play() }
                    if !secondary.isPlaying { secondary.play() }
                }
                startArrangerTimer()
            }
            if let url = resolveBundledAsmrURL(stem: stem) {
                loadAnalysisBuffer(for: url, stem: stem)
            }
            return
        }
        stopBundledAsmrFile()
        guard let url = resolveBundledAsmrURL(stem: stem) else { return }
        do {
            let deckA = try AVAudioPlayer(contentsOf: url)
            let deckB = try AVAudioPlayer(contentsOf: url)
            deckA.numberOfLoops = 0
            deckB.numberOfLoops = 0
            deckA.isMeteringEnabled = true
            deckB.isMeteringEnabled = true
            deckA.prepareToPlay()
            deckB.prepareToPlay()
            deckA.currentTime = Self.rememberToRestMovements[0].start
            deckA.volume = targetVol
            deckB.volume = 0.0
            deckA.play()

            self.arrangerDeckA = deckA
            self.arrangerDeckB = deckB
            self.arrangerUseDeckA = true
            self.arrangerSectionIndex = 0
            self.arrangerIsCrossfading = false
            self.arrangerFadeElapsed = 0.0
            self.arrangerPaused = false
            self.activeAsmrStem = stem
            self.spectrumAnalyzer.reset()
            self.loadAnalysisBuffer(for: url, stem: stem)
            startArrangerTimer()
        } catch {
            stopBundledAsmrFile()
        }
    }

    private func startArrangerTimer() {
        arrangerTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickSeamlessArranger()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        arrangerTimer = timer
    }

    private func tickSeamlessArranger() {
        guard !arrangerPaused, let deckA = arrangerDeckA, let deckB = arrangerDeckB else { return }
        let movements = Self.rememberToRestMovements
        let activeDeck = arrangerUseDeckA ? deckA : deckB
        let incomingDeck = arrangerUseDeckA ? deckB : deckA
        let targetVol = max(0.0, min(1.0, musicVolume * 1.45 * bundledFadeGain))

        if !arrangerIsCrossfading {
            let currentMov = movements[arrangerSectionIndex]
            if activeDeck.currentTime >= currentMov.end - arrangerFadeDuration || !activeDeck.isPlaying {
                let nextIdx = (arrangerSectionIndex + 1 >= movements.count) ? 1 : (arrangerSectionIndex + 1)
                arrangerSectionIndex = nextIdx
                incomingDeck.currentTime = movements[nextIdx].start
                incomingDeck.volume = 0.0
                incomingDeck.play()
                arrangerIsCrossfading = true
                arrangerFadeElapsed = 0.0
            } else {
                activeDeck.volume = targetVol
            }
        } else {
            arrangerFadeElapsed += 1.0 / 30.0
            let u = max(0.0, min(1.0, arrangerFadeElapsed / arrangerFadeDuration))
            // Equal-power cosine/sine crossfade for zero volume dip
            activeDeck.volume = Float(cos(u * .pi * 0.5)) * targetVol
            incomingDeck.volume = Float(sin(u * .pi * 0.5)) * targetVol
            if u >= 1.0 {
                activeDeck.pause()
                activeDeck.volume = 0.0
                incomingDeck.volume = targetVol
                arrangerUseDeckA.toggle()
                arrangerIsCrossfading = false
                arrangerFadeElapsed = 0.0
            }
        }
    }

    private func pauseSeamlessArranger() {
        guard arrangerDeckA != nil else { return }
        arrangerPaused = true
        arrangerTimer?.invalidate()
        arrangerTimer = nil
        arrangerDeckA?.pause()
        arrangerDeckB?.pause()
    }

    private func stopBundledAsmrFile() {
        analysisLoadTask?.cancel()
        analysisLoadTask = nil
        analysisBuffer = nil
        asmrFilePlayer?.stop()
        asmrFilePlayer = nil
        arrangerTimer?.invalidate()
        arrangerTimer = nil
        arrangerDeckA?.stop()
        arrangerDeckB?.stop()
        arrangerDeckA = nil
        arrangerDeckB = nil
        arrangerIsCrossfading = false
        arrangerPaused = false
        activeAsmrStem = nil
    }

    // MARK: - Smooth Sound Swell & Real-Time 60Hz FFT Spectral-Flux Telemetry
    private func startAudioTelemetryTimer() {
        guard audioTelemetryTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickAudioTelemetry()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        audioTelemetryTimer = timer
    }

    private func stopAudioTelemetryTimer() {
        audioTelemetryTimer?.invalidate()
        audioTelemetryTimer = nil
        spectrumAnalyzer.reset()
        onAudioLevelsUpdate?(0.0, [0, 0, 0, 0, 0, 0, 0], 0.0)
    }

    private func fillScratchWindow(from buf: TrackAnalysisBuffer, at time: TimeInterval, gain: Float, accumulate: Bool) {
        let total = buf.samples.count
        guard total >= 1024 else { return }
        let center = Int(time * buf.sampleRate)
        let startIdx = max(0, min(total - 1024, center - 512))
        buf.samples.withUnsafeBufferPointer { src in
            if accumulate {
                for i in 0..<1024 {
                    scratchWindow[i] += src[startIdx + i] * gain
                }
            } else {
                for i in 0..<1024 {
                    scratchWindow[i] = src[startIdx + i] * gain
                }
            }
        }
    }

    private func tickAudioTelemetry() {
        // 1. Advance smooth studio fade-in swell for bundled audio tracks
        if !isFadingOut && bundledFadeGain < 1.0 {
            bundledFadeElapsed += 1.0 / 60.0
            let u = max(0.0, min(1.0, bundledFadeElapsed / max(0.1, bundledFadeDuration)))
            let smooth = u * u * (3.0 - 2.0 * u)
            bundledFadeGain = Float(smooth)
            if let player = asmrFilePlayer, player.isPlaying {
                player.volume = max(0.0, min(1.0, musicVolume * 1.45 * bundledFadeGain))
            }
        }

        var sampleRate: Double = 22050.0
        var hasRealSamples = false
        let swell = max(0.08, bundledFadeGain)

        if let player = asmrFilePlayer, player.isPlaying {
            if let buf = analysisBuffer, buf.stem == activeAsmrStem {
                fillScratchWindow(from: buf, at: player.currentTime, gain: swell, accumulate: false)
                sampleRate = buf.sampleRate
                hasRealSamples = true
            }
        } else if !arrangerPaused, let deckA = arrangerDeckA, let deckB = arrangerDeckB, (deckA.isPlaying || deckB.isPlaying) {
            if let buf = analysisBuffer, buf.stem == activeAsmrStem {
                if arrangerIsCrossfading {
                    let u = max(0.0, min(1.0, arrangerFadeElapsed / arrangerFadeDuration))
                    let activeDeck = arrangerUseDeckA ? deckA : deckB
                    let incomingDeck = arrangerUseDeckA ? deckB : deckA
                    let wOut = Float(cos(u * .pi * 0.5)) * swell
                    let wIn  = Float(sin(u * .pi * 0.5)) * swell
                    fillScratchWindow(from: buf, at: activeDeck.currentTime, gain: wOut, accumulate: false)
                    fillScratchWindow(from: buf, at: incomingDeck.currentTime, gain: wIn, accumulate: true)
                } else {
                    let activeDeck = arrangerUseDeckA ? deckA : deckB
                    fillScratchWindow(from: buf, at: activeDeck.currentTime, gain: swell, accumulate: false)
                }
                sampleRate = buf.sampleRate
                hasRealSamples = true
            }
        } else if isPlayingMusic && shouldKeepMusicRunning {
            let rendered = renderState.readRecentMonoSamples(count: 1024)
            if rendered.samples.count == 1024 {
                scratchWindow = rendered.samples
                sampleRate = rendered.sampleRate
                hasRealSamples = true
            }
        } else {
            stopAudioTelemetryTimer()
            return
        }

        guard hasRealSamples else {
            onAudioLevelsUpdate?(0.0, [0, 0, 0, 0, 0, 0, 0], 0.0)
            return
        }

        let result = spectrumAnalyzer.analyze(samples: scratchWindow, sampleRate: sampleRate)
        let avg = result.bands.reduce(0, +) / Float(max(1, result.bands.count))
        onAudioLevelsUpdate?(avg, result.bands, result.beatImpulse)
    }

    private func configureSpatialAcoustics(for mood: StudyMood?) {
        guard let env = environmentNode else { return }
        env.reverbParameters.enable = true
        switch mood {
        case .christian:
            // Warm cathedral sanctuary 3D acoustics for Christian Worship & Christmas
            env.reverbParameters.loadFactoryReverbPreset(.cathedral)
            env.reverbParameters.level = -3.5
            leadNode?.reverbBlend = 0.46
            padLeftNode?.reverbBlend = 0.62
            arpRightNode?.reverbBlend = 0.56
            bassRhythmNode?.reverbBlend = 0.24
        case .calm:
            env.reverbParameters.loadFactoryReverbPreset(.largeHall2)
            env.reverbParameters.level = -6.5
            leadNode?.reverbBlend = 0.36
            padLeftNode?.reverbBlend = 0.50
            arpRightNode?.reverbBlend = 0.44
            bassRhythmNode?.reverbBlend = 0.14
        case .nightDrive, .moodBoost:
            env.reverbParameters.loadFactoryReverbPreset(.mediumHall)
            env.reverbParameters.level = -8.5
            leadNode?.reverbBlend = 0.28
            padLeftNode?.reverbBlend = 0.44
            arpRightNode?.reverbBlend = 0.40
            bassRhythmNode?.reverbBlend = 0.10
        case .motivation:
            env.reverbParameters.loadFactoryReverbPreset(.mediumRoom)
            env.reverbParameters.level = -11.5
            leadNode?.reverbBlend = 0.18
            padLeftNode?.reverbBlend = 0.30
            arpRightNode?.reverbBlend = 0.28
            bassRhythmNode?.reverbBlend = 0.06
        case .asmr, .midnightRest:
            // Ultra-intimate close-ear studio room
            env.reverbParameters.loadFactoryReverbPreset(.smallRoom)
            env.reverbParameters.level = -14.5
            leadNode?.reverbBlend = 0.14
            padLeftNode?.reverbBlend = 0.18
            arpRightNode?.reverbBlend = 0.18
            bassRhythmNode?.reverbBlend = 0.10
        case .none:
            env.reverbParameters.loadFactoryReverbPreset(.smallRoom)
            env.reverbParameters.level = -18.0
            leadNode?.reverbBlend = 0.05
            padLeftNode?.reverbBlend = 0.05
            arpRightNode?.reverbBlend = 0.05
            bassRhythmNode?.reverbBlend = 0.02
        }
    }

    private func startEngine() {
        let engine = AVAudioEngine()
        let mainMixer = engine.mainMixerNode
        let outputFormat = mainMixer.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        // AVAudioEnvironmentNode spatializes mono point sources into full 3D HRTF stereo/spatial audio
        let monoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!

        renderState.setSampleRate(sampleRate)
        keystrokeSynth.setSampleRate(sampleRate)
        let state = renderState
        let keys = keystrokeSynth

        let env = AVAudioEnvironmentNode()
        env.listenerPosition = AVAudio3DPoint(x: 0.0, y: 0.0, z: 0.0)
        env.listenerAngularOrientation = AVAudio3DAngularOrientation(yaw: 0.0, pitch: 0.0, roll: 0.0)
        env.outputType = (spatialAudioMode == .spatial8D) ? .headphones : .auto
        env.renderingAlgorithm = .HRTFHQ
        env.distanceAttenuationParameters.distanceAttenuationModel = .inverse
        env.distanceAttenuationParameters.referenceDistance = 1.25
        env.distanceAttenuationParameters.maximumDistance = 18.0
        env.distanceAttenuationParameters.rolloffFactor = 0.55

        // Dedicated cozy 3D spatial desk environment for binaural HRTF typing (intimate studio room, separate from cathedral music)
        let typingEnv = AVAudioEnvironmentNode()
        typingEnv.listenerPosition = AVAudio3DPoint(x: 0.0, y: 0.0, z: 0.0)
        typingEnv.listenerAngularOrientation = AVAudio3DAngularOrientation(yaw: 0.0, pitch: 0.0, roll: 0.0)
        typingEnv.outputType = .auto
        typingEnv.renderingAlgorithm = .HRTFHQ
        typingEnv.distanceAttenuationParameters.distanceAttenuationModel = .inverse
        typingEnv.distanceAttenuationParameters.referenceDistance = 0.65
        typingEnv.distanceAttenuationParameters.maximumDistance = 6.0
        typingEnv.distanceAttenuationParameters.rolloffFactor = 0.35
        typingEnv.reverbParameters.enable = true
        typingEnv.reverbParameters.loadFactoryReverbPreset(.smallRoom)
        typingEnv.reverbParameters.level = -15.5

        func makeSpatialBus(_ busIndex: Int, position: AVAudio3DPoint, reverbBlend: Float) -> AVAudioSourceNode {
            let node = AVAudioSourceNode(format: monoFormat) { _, timestamp, frameCount, audioBufferList -> OSStatus in
                let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
                let frames = Int(frameCount)
                let sampleTime = timestamp.pointee.mSampleTime
                for buffer in ablPointer {
                    guard let ptr = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                    state.fillStem(bus: busIndex, sampleTime: sampleTime, frameCount: frames, destination: ptr)
                }
                return noErr
            }
            node.renderingAlgorithm = .HRTFHQ
            node.sourceMode = .spatializeIfMono
            node.position = position
            node.reverbBlend = reverbBlend
            return node
        }

        let lead = makeSpatialBus(0, position: AVAudio3DPoint(x: 0.0, y: 0.35, z: -1.7), reverbBlend: 0.34)
        let padL = makeSpatialBus(1, position: AVAudio3DPoint(x: -3.2, y: 0.70, z: -1.3), reverbBlend: 0.52)
        let arpR = makeSpatialBus(2, position: AVAudio3DPoint(x: 3.2, y: 0.90, z: -1.3), reverbBlend: 0.48)
        let bass = makeSpatialBus(3, position: AVAudio3DPoint(x: 0.0, y: -0.45, z: -1.4), reverbBlend: 0.14)

        // 4 independent 3D-positioned mono keystroke voices so each letter physically lands at its QWERTY spot on the desk
        var keyNodes: [AVAudioSourceNode] = []
        for voiceIdx in 0..<4 {
            let node = AVAudioSourceNode(format: monoFormat) { _, _, frameCount, audioBufferList -> OSStatus in
                let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
                let frames = Int(frameCount)
                for buffer in ablPointer {
                    guard let ptr = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                    keys.renderMonoVoice(voiceIndex: voiceIdx, frameCount: frames, destination: ptr)
                }
                return noErr
            }
            node.renderingAlgorithm = .HRTFHQ
            node.sourceMode = .spatializeIfMono
            node.position = AVAudio3DPoint(x: 0.0, y: -0.26, z: -0.54)
            node.reverbBlend = 0.16
            keyNodes.append(node)
        }

        engine.attach(env)
        engine.attach(typingEnv)
        engine.attach(lead)
        engine.attach(padL)
        engine.attach(arpR)
        engine.attach(bass)
        for node in keyNodes { engine.attach(node) }

        engine.connect(lead, to: env, format: monoFormat)
        engine.connect(padL, to: env, format: monoFormat)
        engine.connect(arpR, to: env, format: monoFormat)
        engine.connect(bass, to: env, format: monoFormat)
        engine.connect(env, to: mainMixer, format: nil)

        for node in keyNodes {
            engine.connect(node, to: typingEnv, format: monoFormat)
        }
        engine.connect(typingEnv, to: mainMixer, format: nil)

        mainMixer.outputVolume = min(1.0, musicVolume * 1.18)

        self.engine = engine
        self.environmentNode = env
        self.typingEnvironmentNode = typingEnv
        self.leadNode = lead
        self.padLeftNode = padL
        self.arpRightNode = arpR
        self.bassRhythmNode = bass
        self.typingVoiceNodes = keyNodes
        configureSpatialAcoustics(for: activeMood)

        do {
            try engine.start()
            self.isPlayingMusic = true
            startSpatialOrbitTimer()
        } catch {
            self.engine = nil
            self.environmentNode = nil
            self.typingEnvironmentNode = nil
            self.leadNode = nil
            self.padLeftNode = nil
            self.arpRightNode = nil
            self.bassRhythmNode = nil
            self.typingVoiceNodes = []
            self.isPlayingMusic = false
        }
    }

    private func applySpatialModeConfiguration() {
        guard let env = environmentNode else { return }
        switch spatialAudioMode {
        case .spatial8D:
            env.outputType = .headphones
            env.renderingAlgorithm = .HRTFHQ
            env.distanceAttenuationParameters.referenceDistance = 1.25
            env.distanceAttenuationParameters.rolloffFactor = 0.55
        case .spatial3D:
            env.outputType = .auto
            env.renderingAlgorithm = .HRTFHQ
            env.distanceAttenuationParameters.referenceDistance = 1.6
            env.distanceAttenuationParameters.rolloffFactor = 0.45
        case .stereo:
            env.outputType = .auto
            env.renderingAlgorithm = .equalPowerPanning
            leadNode?.position = AVAudio3DPoint(x: 0.0, y: 0.0, z: -1.5)
            padLeftNode?.position = AVAudio3DPoint(x: -1.2, y: 0.0, z: -1.5)
            arpRightNode?.position = AVAudio3DPoint(x: 1.2, y: 0.0, z: -1.5)
            bassRhythmNode?.position = AVAudio3DPoint(x: 0.0, y: 0.0, z: -1.5)
        }
    }

    /// Silky 40Hz true 360° 8D binaural spatial engine — wraps melody, chimes, pads, and beats all around & above your head
    private func startSpatialOrbitTimer() {
        spatialOrbitTimer?.invalidate()
        spatialOrbitTimer = Timer.scheduledTimer(withTimeInterval: 0.025, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isPlayingMusic else { return }
                self.spatialPhase += 0.025
                let t = self.spatialPhase

                switch self.spatialAudioMode {
                case .spatial8D:
                    // For 8D ASMR, pull the 360° orbit ultra-close to your ears (scissors, clippers & brushes inches away!)
                    let isAsmr = (self.activeMood == .asmr)
                    let rLead = isAsmr ? 0.92 : 2.15
                    let zLead = isAsmr ? 0.86 : 1.95
                    let rArp  = isAsmr ? 1.05 : 2.45
                    let zArp  = isAsmr ? 0.96 : 2.15
                    let rPad  = isAsmr ? 1.18 : 2.75
                    let zPad  = isAsmr ? 1.08 : 2.35

                    // 1. Lead melody / ASMR scissors & brush: 360° orbit sweeping front -> right ear -> behind head -> left ear
                    let leadAngle = t * (isAsmr ? 0.42 : 0.48)
                    self.leadNode?.position = AVAudio3DPoint(
                        x: Float(sin(leadAngle) * rLead),
                        y: Float((isAsmr ? 0.08 : 0.28) + sin(leadAngle * 0.5) * (isAsmr ? 0.24 : 0.55)),
                        z: Float(-cos(leadAngle) * zLead)
                    )
                    // 2. Arps / harp / ASMR spray & neck brush: counter-rotating 3D halo soaring around temples & crown
                    let arpAngle = -t * (isAsmr ? 0.54 : 0.66) + 1.1
                    self.arpRightNode?.position = AVAudio3DPoint(
                        x: Float(sin(arpAngle) * rArp),
                        y: Float((isAsmr ? 0.25 : 0.85) + cos(arpAngle * 0.75) * (isAsmr ? 0.30 : 0.65)),
                        z: Float(-cos(arpAngle) * zArp)
                    )
                    // 3. Pads / ASMR clippers & rain walls: 360° enveloping blanket 180° opposite the lead
                    let padAngle = t * 0.33 + .pi
                    self.padLeftNode?.position = AVAudio3DPoint(
                        x: Float(sin(padAngle) * rPad),
                        y: Float((isAsmr ? 0.05 : 0.45) + cos(padAngle) * (isAsmr ? 0.18 : 0.35)),
                        z: Float(-cos(padAngle) * zPad)
                    )
                    // 4. Beats / bass / ASMR room warmth: physical figure-8 3D sway around your ears & chest
                    let beatAngle = t * 0.44
                    self.bassRhythmNode?.position = AVAudio3DPoint(
                        x: Float(sin(beatAngle) * (isAsmr ? 0.65 : 1.18)),
                        y: Float(-0.28 + sin(beatAngle * 2.0) * 0.16),
                        z: Float(-1.15 + cos(beatAngle * 2.0) * 0.52)
                    )

                case .spatial3D:
                    // Wide concert-hall 3D stage with gentle organic breathing
                    self.leadNode?.position = AVAudio3DPoint(
                        x: Float(sin(t * 0.24) * 0.55),
                        y: Float(0.35 + sin(t * 0.16) * 0.18),
                        z: -1.65
                    )
                    self.padLeftNode?.position = AVAudio3DPoint(
                        x: Float(-3.0 + sin(t * 0.18) * 0.50),
                        y: Float(0.70 + cos(t * 0.14) * 0.25),
                        z: Float(-1.2 + sin(t * 0.12) * 0.40)
                    )
                    self.arpRightNode?.position = AVAudio3DPoint(
                        x: Float(2.9 + cos(t * 0.26) * 0.65),
                        y: Float(0.95 + sin(t * 0.21) * 0.35),
                        z: Float(-1.2 + cos(t * 0.16) * 0.45)
                    )
                    self.bassRhythmNode?.position = AVAudio3DPoint(x: 0.0, y: -0.40, z: -1.40)

                case .stereo:
                    break
                }
            }
        }
    }

    private func stopEngine() {
        spatialOrbitTimer?.invalidate()
        spatialOrbitTimer = nil
        engine?.stop()
        if let leadNode { engine?.detach(leadNode) }
        if let padLeftNode { engine?.detach(padLeftNode) }
        if let arpRightNode { engine?.detach(arpRightNode) }
        if let bassRhythmNode { engine?.detach(bassRhythmNode) }
        for node in typingVoiceNodes { engine?.detach(node) }
        if let typingEnvironmentNode { engine?.detach(typingEnvironmentNode) }
        if let environmentNode { engine?.detach(environmentNode) }
        engine = nil
        environmentNode = nil
        typingEnvironmentNode = nil
        leadNode = nil
        padLeftNode = nil
        arpRightNode = nil
        bassRhythmNode = nil
        typingVoiceNodes = []
        isPlayingMusic = false
    }
}

/// 4-voice 3D-spatialized physical keyboard synthesizer
/// Each switch profile uses its own dedicated acoustic architecture (zero shared scratchy white-noise hiss).
private final class MechanicalKeystrokeSynth: @unchecked Sendable {
    private struct ModalFilter {
        var low: Double = 0.0
        var band: Double = 0.0
        var f: Double = 0.1
        var q: Double = 0.35

        mutating func configure(freq: Double, resonance: Double, sampleRate: Double) {
            let clamped = max(60.0, min(sampleRate * 0.42, freq))
            f = min(1.35, 2.0 * sin(.pi * clamped / sampleRate))
            q = max(0.05, min(1.0, 1.0 / max(1.0, resonance)))
            low = 0.0
            band = 0.0
        }

        mutating func process(_ x: Double) -> Double {
            low += f * band
            let high = x - low - q * band
            band += f * high
            return band
        }
    }

    private struct KeyVoice {
        var active: Bool = false
        var profile: TypingSoundProfile = .creamyMarble
        var t: Double = 0.0
        var gain: Double = 0.42
        var pitchJitter: Double = 1.0
        var upDelay: Double = 0.026
        var phase1: Double = 0.0
        var phase2: Double = 0.0
        var phase3: Double = 0.0
        var phaseUp: Double = 0.0
        var lp1: Double = 0.0
        var lp2: Double = 0.0
        var filterA = ModalFilter()
        var filterB = ModalFilter()
        var filterUp = ModalFilter()
    }

    private var lock = os_unfair_lock_s()
    private var sampleRate: Double = 44100.0
    private var voices: [KeyVoice] = Array(repeating: KeyVoice(), count: 4)
    private var nextVoiceIndex: Int = 0
    private var rng: UInt64 = 0x9E3779B97F4A7C15

    func setSampleRate(_ sr: Double) {
        os_unfair_lock_lock(&lock)
        sampleRate = max(22050.0, sr)
        os_unfair_lock_unlock(&lock)
    }

    private func nextRand() -> Double {
        rng ^= rng << 13
        rng ^= rng >> 7
        rng ^= rng << 17
        return (Double(rng & 0xFFFF) / 32767.5) - 1.0
    }

    func allocateVoiceIndex() -> Int {
        os_unfair_lock_lock(&lock)
        let idx = nextVoiceIndex
        nextVoiceIndex = (nextVoiceIndex + 1) % voices.count
        os_unfair_lock_unlock(&lock)
        return idx
    }

    func triggerKey(voiceIndex: Int, profile: TypingSoundProfile, gain: Double = 0.42) {
        guard profile != .off, gain > 0.004 else { return }
        os_unfair_lock_lock(&lock)
        let idx = voiceIndex % voices.count
        var v = KeyVoice()
        v.active = true
        v.profile = profile
        v.t = 0.0
        v.gain = max(0.02, min(1.4, gain)) * (0.92 + (nextRand() * 0.5 + 0.5) * 0.16)
        v.pitchJitter = 0.93 + (nextRand() * 0.5 + 0.5) * 0.14
        v.upDelay = 0.025 + (nextRand() * 0.5 + 0.5) * 0.009

        switch profile {
        case .cherryBrown:
            v.filterA.configure(freq: 1950.0 * v.pitchJitter, resonance: 2.5, sampleRate: sampleRate)
            v.filterB.configure(freq: 580.0 * v.pitchJitter, resonance: 3.4, sampleRate: sampleRate)
            v.filterUp.configure(freq: 2500.0 * v.pitchJitter, resonance: 2.6, sampleRate: sampleRate)
        case .cherryBlue:
            v.filterA.configure(freq: 3750.0 * v.pitchJitter, resonance: 5.2, sampleRate: sampleRate)
            v.filterB.configure(freq: 1380.0 * v.pitchJitter, resonance: 3.8, sampleRate: sampleRate)
            v.filterUp.configure(freq: 4100.0 * v.pitchJitter, resonance: 4.5, sampleRate: sampleRate)
        case .vintageTypewriter:
            v.filterA.configure(freq: 2380.0 * v.pitchJitter, resonance: 6.5, sampleRate: sampleRate)
            v.filterB.configure(freq: 920.0 * v.pitchJitter, resonance: 4.2, sampleRate: sampleRate)
            v.filterUp.configure(freq: 2700.0 * v.pitchJitter, resonance: 3.5, sampleRate: sampleRate)
        default:
            // Creamy/Thocky/Topre/HolyPanda/Bamboo use pure smooth resonant modes + velvet felt filters
            v.filterA.configure(freq: 840.0 * v.pitchJitter, resonance: 3.8, sampleRate: sampleRate)
            v.filterB.configure(freq: 420.0 * v.pitchJitter, resonance: 3.2, sampleRate: sampleRate)
            v.filterUp.configure(freq: 1650.0 * v.pitchJitter, resonance: 2.2, sampleRate: sampleRate)
        }

        voices[idx] = v
        os_unfair_lock_unlock(&lock)
    }

    func renderMonoVoice(voiceIndex: Int, frameCount: Int, destination: UnsafeMutablePointer<Float>) {
        os_unfair_lock_lock(&lock)
        let dt = 1.0 / sampleRate
        let idx = voiceIndex % voices.count

        if !voices[idx].active {
            for i in 0..<frameCount { destination[i] = 0.0 }
            os_unfair_lock_unlock(&lock)
            return
        }

        for i in 0..<frameCount {
            guard voices[idx].active else {
                destination[i] = 0.0
                continue
            }
            let t = voices[idx].t
            let pj = voices[idx].pitchJitter
            var sample = 0.0

            switch voices[idx].profile {
            case .creamyMarble:
                // Pure buttery PE-foam marble pop: smooth rounded ceramic-marble resonance + velvety cushion, zero hiss
                let att = min(1.0, t / 0.0020)
                let smoothAtt = att * att * (3.0 - 2.0 * att)
                let f1 = (355.0 * exp(-t * 95.0) + 172.0) * pj
                let f2 = (740.0 * exp(-t * 140.0) + 490.0) * pj
                voices[idx].phase1 = (voices[idx].phase1 + f1 * dt).truncatingRemainder(dividingBy: 1.0)
                voices[idx].phase2 = (voices[idx].phase2 + f2 * dt).truncatingRemainder(dividingBy: 1.0)
                let marbleBody = sin(voices[idx].phase1 * 2.0 * .pi) * exp(-t * 105.0) * 0.92
                let marblePop = sin(voices[idx].phase2 * 2.0 * .pi) * exp(-t * 210.0) * 0.56
                // Ultra-soft velvet felt touch (heavily 2-pole low-passed)
                let n = nextRand()
                voices[idx].lp1 += 0.09 * (n - voices[idx].lp1)
                voices[idx].lp2 += 0.09 * (voices[idx].lp1 - voices[idx].lp2)
                let velvet = voices[idx].lp2 * exp(-t * 260.0) * 0.35
                sample = (marbleBody + marblePop + velvet) * smoothAtt

            case .deepThock:
                // Deep walnut + gasket-mounted bass thock: ultra-warm grounded low thump, zero high click
                let att = min(1.0, t / 0.0028)
                let smoothAtt = att * att * (3.0 - 2.0 * att)
                let fSub = (138.0 * exp(-t * 68.0) + 64.0) * pj
                let fWood = (310.0 * exp(-t * 115.0) + 195.0) * pj
                voices[idx].phase1 = (voices[idx].phase1 + fSub * dt).truncatingRemainder(dividingBy: 1.0)
                voices[idx].phase2 = (voices[idx].phase2 + fWood * dt).truncatingRemainder(dividingBy: 1.0)
                let subThump = sin(voices[idx].phase1 * 2.0 * .pi) * exp(-t * 74.0) * 1.15
                let woodBody = sin(voices[idx].phase2 * 2.0 * .pi) * exp(-t * 165.0) * 0.42
                let n = nextRand()
                voices[idx].lp1 += 0.06 * (n - voices[idx].lp1)
                voices[idx].lp2 += 0.06 * (voices[idx].lp1 - voices[idx].lp2)
                let felt = voices[idx].lp2 * exp(-t * 190.0) * 0.28
                sample = (subThump + woodBody + felt) * smoothAtt

            case .topreRaindrop:
                // Iconic Japanese Topre 45g raindrop: soft cushioned rubber downstroke + rounded hollow cap rebound "pock"
                let att = min(1.0, t / 0.0022)
                let smoothAtt = att * att * (3.0 - 2.0 * att)
                let fDown = (230.0 * exp(-t * 85.0) + 112.0) * pj
                voices[idx].phase1 = (voices[idx].phase1 + fDown * dt).truncatingRemainder(dividingBy: 1.0)
                let downThock = sin(voices[idx].phase1 * 2.0 * .pi) * exp(-t * 115.0) * smoothAtt * 0.90
                // Signature Topre rebound "pock" 25ms later
                let upT = t - voices[idx].upDelay
                var rebound = 0.0
                if upT >= 0.0 && upT < 0.028 {
                    let uAtt = min(1.0, upT / 0.0018)
                    let fUp = (520.0 * exp(-upT * 130.0) + 340.0) * pj
                    voices[idx].phaseUp = (voices[idx].phaseUp + fUp * dt).truncatingRemainder(dividingBy: 1.0)
                    rebound = sin(voices[idx].phaseUp * 2.0 * .pi) * exp(-upT * 175.0) * uAtt * 0.54
                }
                sample = downThock + rebound

            case .holyPanda:
                // Lively, hollow wooden-plastic tactile "tok" + cushioned bottom-out
                let att = min(1.0, t / 0.0012)
                let fTok = (860.0 * exp(-t * 160.0) + 520.0) * pj
                let fCav = (420.0 * exp(-t * 110.0) + 250.0) * pj
                voices[idx].phase1 = (voices[idx].phase1 + fTok * dt).truncatingRemainder(dividingBy: 1.0)
                voices[idx].phase2 = (voices[idx].phase2 + fCav * dt).truncatingRemainder(dividingBy: 1.0)
                let tok = sin(voices[idx].phase1 * 2.0 * .pi) * exp(-t * 210.0) * 0.68
                let cavity = sin(voices[idx].phase2 * 2.0 * .pi) * exp(-t * 125.0) * 0.78
                let n = nextRand()
                let tactileImpulse = (t < 0.006) ? voices[idx].filterA.process(n * exp(-t * 520.0)) * 0.55 : 0.0
                sample = (tok + cavity + tactileImpulse) * att

            case .bambooMahjong:
                // Pure soothing ASMR bamboo/mahjong wooden tile tap: clean harmonic woody resonance
                let att = min(1.0, t / 0.0009)
                let f1 = 620.0 * pj
                let f2 = 1265.0 * pj
                let f3 = 1890.0 * pj
                voices[idx].phase1 = (voices[idx].phase1 + f1 * dt).truncatingRemainder(dividingBy: 1.0)
                voices[idx].phase2 = (voices[idx].phase2 + f2 * dt).truncatingRemainder(dividingBy: 1.0)
                voices[idx].phase3 = (voices[idx].phase3 + f3 * dt).truncatingRemainder(dividingBy: 1.0)
                let w1 = sin(voices[idx].phase1 * 2.0 * .pi) * exp(-t * 130.0) * 0.84
                let w2 = sin(voices[idx].phase2 * 2.0 * .pi) * exp(-t * 240.0) * 0.48
                let w3 = sin(voices[idx].phase3 * 2.0 * .pi) * exp(-t * 380.0) * 0.24
                sample = (w1 + w2 + w3) * att

            case .cherryBrown:
                // Balanced everyday mechanical switch: crisp light plastic contact + warm PBT body + subtle upstroke
                let n = nextRand()
                let envSnap = (t < 0.006) ? (min(1.0, t / 0.00045) * exp(-t * 880.0)) : 0.0
                let envBody = (t < 0.016) ? (min(1.0, t / 0.0009) * exp(-t * 320.0)) : 0.0
                let snap = voices[idx].filterA.process(n * envSnap) * 1.15
                let body = voices[idx].filterB.process(n * envBody) * 1.10
                let fThud = (195.0 * exp(-t * 90.0) + 105.0) * pj
                voices[idx].phase1 = (voices[idx].phase1 + fThud * dt).truncatingRemainder(dividingBy: 1.0)
                let thud = sin(voices[idx].phase1 * 2.0 * .pi) * exp(-t * 145.0) * min(1.0, t / 0.0012) * 0.46
                let upT = t - voices[idx].upDelay
                let up = (upT >= 0.0 && upT < 0.010) ? voices[idx].filterUp.process(nextRand() * exp(-upT * 780.0)) * 0.36 : 0.0
                sample = snap + body + thud + up

            case .cherryBlue:
                // Unmistakable bright clicky Cherry MX Blue: crisp high metallic click-jacket + release click
                let n = nextRand()
                let envClick = (t < 0.005) ? (min(1.0, t / 0.00025) * exp(-t * 1050.0)) : 0.0
                let envClack = (t < 0.014) ? (min(1.0, t / 0.0006) * exp(-t * 380.0)) : 0.0
                let jacket = voices[idx].filterA.process(n * envClick) * 1.65
                let clack = voices[idx].filterB.process(n * envClack) * 0.95
                let fPing = 3450.0 * pj
                voices[idx].phase1 = (voices[idx].phase1 + fPing * dt).truncatingRemainder(dividingBy: 1.0)
                let clickChime = sin(voices[idx].phase1 * 2.0 * .pi) * exp(-t * 720.0) * 0.36
                let upT = t - voices[idx].upDelay
                let upClick = (upT >= 0.0 && upT < 0.009) ? voices[idx].filterUp.process(nextRand() * exp(-upT * 900.0)) * 0.58 : 0.0
                sample = jacket + clack + clickChime + upClick

            case .vintageTypewriter:
                // Classic mechanical typewriter: crisp typebar metallic strike + heavy rubber platen roller thud
                let n = nextRand()
                let envBar = (t < 0.008) ? (min(1.0, t / 0.0003) * exp(-t * 620.0)) : 0.0
                let envMech = (t < 0.018) ? (min(1.0, t / 0.0007) * exp(-t * 280.0)) : 0.0
                let typebar = voices[idx].filterA.process(n * envBar) * 1.40
                let mech = voices[idx].filterB.process(n * envMech) * 0.95
                let fRoller = (310.0 * exp(-t * 85.0) + 135.0) * pj
                voices[idx].phase1 = (voices[idx].phase1 + fRoller * dt).truncatingRemainder(dividingBy: 1.0)
                let roller = sin(voices[idx].phase1 * 2.0 * .pi) * exp(-t * 115.0) * min(1.0, t / 0.001) * 0.62
                let upT = t - (voices[idx].upDelay * 1.15)
                let springRet = (upT >= 0.0 && upT < 0.010) ? voices[idx].filterUp.process(nextRand() * exp(-upT * 820.0)) * 0.30 : 0.0
                sample = typebar + mech + roller + springRet

            case .off:
                sample = 0.0
            }

            // Warm analog soft-clipping, comfortably balanced for 3D HRTF playback
            let out = tanh(sample * 1.10 * voices[idx].gain) * 0.72
            destination[i] = Float(max(-0.95, min(0.95, out)))

            voices[idx].t = t + dt
            if voices[idx].t > 0.085 {
                voices[idx].active = false
            }
        }
        os_unfair_lock_unlock(&lock)
    }
}

private struct RetroSongSpec {
    let bpm: Double
    let verseRoots: [Int]
    let chorusRoots: [Int]
    let bridgeRoots: [Int]
    let verseQuality: [[Int]]
    let chorusQuality: [[Int]]
    let bridgeQuality: [[Int]]
    let verseMelody: [Int]
    let chorusMelody: [Int]
    let arpStyle: Int
    let drumStyle: Int
    let filterCutoff: Double
    let leadBrightness: Double
    let voiceProfile: Int
    /// 0: Synthwave / OutRun Pop
    /// 1: Lo-Fi Hip-Hop / Boom-Bap (heavy swing, dusty kick, woody rimshot, tape wobble)
    /// 2: Deep House / Melodic EDM (4-on-the-floor kick, off-beat open hat, handclap, sidechain pump)
    /// 3: Funk / City-Pop / Nu-Disco (slap-octave bass, crisp clavinet stabs, tight disco hats)
    /// 4: Tropical / Island Chill Pop (syncopated dembow groove, pitched bongos & clave, steel-pan)
    /// 5: Chill-Trap / Future Bass (gliding 808 sub-bass, rolling 32nd hi-hats, fluttering chord swells)
    /// 6: Acoustic Folk / Fingerpicked Harp (soft cajon wood-tap, plucked acoustic strings, airy flute)
    /// 7: Ambient Cinematic / Dream-Pop (weightless choir swells, crystalline bells, no busy drums)
    let genreStyle: Int

    init(
        bpm: Double,
        verseRoots: [Int],
        chorusRoots: [Int],
        bridgeRoots: [Int],
        verseQuality: [[Int]],
        chorusQuality: [[Int]],
        bridgeQuality: [[Int]],
        verseMelody: [Int],
        chorusMelody: [Int],
        arpStyle: Int,
        drumStyle: Int,
        filterCutoff: Double,
        leadBrightness: Double,
        voiceProfile: Int,
        genreStyle: Int = 0
    ) {
        self.bpm = bpm
        self.verseRoots = verseRoots
        self.chorusRoots = chorusRoots
        self.bridgeRoots = bridgeRoots
        self.verseQuality = verseQuality
        self.chorusQuality = chorusQuality
        self.bridgeQuality = bridgeQuality
        self.verseMelody = verseMelody
        self.chorusMelody = chorusMelody
        self.arpStyle = arpStyle
        self.drumStyle = drumStyle
        self.filterCutoff = filterCutoff
        self.leadBrightness = leadBrightness
        self.voiceProfile = voiceProfile
        self.genreStyle = genreStyle
    }
}

private final class RetroMusicRenderState: @unchecked Sendable {
    private var sampleRate: Double = 44100.0
    private var currentMode: AmbientSoundMode = .off
    private var time: Double = 0.0
    private let hymnRenderer = ChristianHymnRenderer()

    // Synchronized 4-bus 3D spatial stem buffers (rendered once per audio callback cycle)
    private var lock = os_unfair_lock_s()
    private var lastSampleTime: Float64 = -1.0
    private var lastFrameCount: Int = 0
    private var leadBuf: [Float] = Array(repeating: 0, count: 4096)
    private var padLeftBuf: [Float] = Array(repeating: 0, count: 4096)
    private var arpRightBuf: [Float] = Array(repeating: 0, count: 4096)
    private var bassBuf: [Float] = Array(repeating: 0, count: 4096)

    // Smooth studio fade-in/fade-out swell & real-time 2048-sample mono ring buffer for true vDSP FFT analysis
    private var musicFadeElapsed: Double = 2.0
    private var musicFadeDuration: Double = 1.45
    private var isMusicFadingOut: Bool = false
    private var musicFadeOutElapsed: Double = 0.0
    private var musicFadeOutDuration: Double = 1.25
    private var stemBassRMS: Float = 0.0
    private var stemLeadRMS: Float = 0.0
    private var stemPadRMS: Float = 0.0
    private var stemArpRMS: Float = 0.0
    private var monoRing: [Float] = Array(repeating: 0, count: 2048)
    private var monoRingWriteIdx: Int = 0

    private var leadPhase: Double = 0.0
    private var leadDetunePhase: Double = 0.0
    private var fmPhase: Double = 0.0
    private var arpPhase: Double = 0.0
    private var bassPhase: Double = 0.0
    private var chordPhase1: Double = 0.0
    private var chordPhase2: Double = 0.0
    private var chordPhase3: Double = 0.0
    private var kickPhase: Double = 0.0
    private var percPhase: Double = 0.0
    private var heldLeadFreq: Double = 0.0
    private var heldLeadAge: Double = 99.0
    private var lastLeadStepIdx: Int = -1
    private var lpFilter: Double = 0.0
    private var lpFilter2: Double = 0.0
    private var lpLead: Double = 0.0
    private var lpPad: Double = 0.0
    private var lpArp: Double = 0.0
    private var lpBass: Double = 0.0
    private var rainFilter: Double = 0.0
    private var rng: UInt64 = 0xCAFEBABE12345678

    private var chimeNotes: [Double] = []
    private var chimeStepDuration: Double = 0.08
    private var chimeElapsed: Double = 999.0
    private var chimePhase: Double = 0.0

    private var tickElapsed: Double = 999.0
    private var tickPhase: Double = 0.0
    private var tickPitch: Double = 172.0
    private var tickGain: Double = 1.0
    private var tickLP: Double = 0.0
    private var tickLP2: Double = 0.0

    func setSampleRate(_ sr: Double) {
        os_unfair_lock_lock(&lock)
        sampleRate = max(22050.0, sr)
        os_unfair_lock_unlock(&lock)
    }

    var isPlayingMusicMode: Bool {
        os_unfair_lock_lock(&lock)
        let active = (currentMode != .off)
        os_unfair_lock_unlock(&lock)
        return active
    }

    func beginFadeIn(duration: Double = 1.45) {
        os_unfair_lock_lock(&lock)
        isMusicFadingOut = false
        musicFadeOutElapsed = 0.0
        musicFadeElapsed = 0.0
        musicFadeDuration = max(0.15, duration)
        os_unfair_lock_unlock(&lock)
    }

    func beginFadeOut(duration: Double = 1.25) {
        os_unfair_lock_lock(&lock)
        isMusicFadingOut = true
        musicFadeOutElapsed = 0.0
        musicFadeOutDuration = max(0.15, duration)
        os_unfair_lock_unlock(&lock)
    }

    func readStemLevels() -> (bass: Float, lead: Float, pad: Float, arp: Float) {
        os_unfair_lock_lock(&lock)
        let levels = (stemBassRMS, stemLeadRMS, stemPadRMS, stemArpRMS)
        os_unfair_lock_unlock(&lock)
        return levels
    }

    func readRecentMonoSamples(count: Int) -> (samples: [Float], sampleRate: Double) {
        os_unfair_lock_lock(&lock)
        let n = min(count, monoRing.count)
        var out = Array(repeating: Float(0), count: n)
        let ringCount = monoRing.count
        var readIdx = (monoRingWriteIdx - n + ringCount) % ringCount
        for i in 0..<n {
            out[i] = monoRing[readIdx]
            readIdx = (readIdx + 1) % ringCount
        }
        let sr = sampleRate
        os_unfair_lock_unlock(&lock)
        return (out, sr)
    }

    func setMode(_ mode: AmbientSoundMode) {
        os_unfair_lock_lock(&lock)
        if currentMode != mode {
            currentMode = mode
            time = 0.0
            hymnRenderer.reset()
            lpLead = 0; lpPad = 0; lpArp = 0; lpBass = 0
            heldLeadFreq = 0.0; heldLeadAge = 99.0; lastLeadStepIdx = -1
            if mode == .off {
                stemBassRMS = 0; stemLeadRMS = 0; stemPadRMS = 0; stemArpRMS = 0
            }
        }
        os_unfair_lock_unlock(&lock)
    }

    func triggerChime(notes: [Double], stepDuration: Double) {
        os_unfair_lock_lock(&lock)
        chimeNotes = notes
        chimeStepDuration = stepDuration
        chimeElapsed = 0.0
        chimePhase = 0.0
        os_unfair_lock_unlock(&lock)
    }

    func triggerTypewriterTick(gain: Double = 1.0) {
        os_unfair_lock_lock(&lock)
        tickElapsed = 0.0
        tickPhase = 0.0
        tickLP = 0.0
        tickLP2 = 0.0
        tickPitch = 172.0 + nextNoise() * 14.0
        tickGain = max(0.2, min(1.5, gain))
        os_unfair_lock_unlock(&lock)
    }

    private func midiToFreq(_ midi: Int) -> Double {
        440.0 * pow(2.0, Double(midi - 69) / 12.0)
    }

    /// Thread-safe, phase-locked 4-bus 3D stem renderer for AVAudioEnvironmentNode
    func fillStem(bus: Int, sampleTime: Float64, frameCount: Int, destination: UnsafeMutablePointer<Float>) {
        os_unfair_lock_lock(&lock)
        if frameCount > leadBuf.count {
            leadBuf = Array(repeating: 0, count: frameCount)
            padLeftBuf = Array(repeating: 0, count: frameCount)
            arpRightBuf = Array(repeating: 0, count: frameCount)
            bassBuf = Array(repeating: 0, count: frameCount)
        }
        if sampleTime != lastSampleTime || frameCount != lastFrameCount {
            lastSampleTime = sampleTime
            lastFrameCount = frameCount
            var sumLead: Float = 0
            var sumPad: Float = 0
            var sumArp: Float = 0
            var sumBass: Float = 0
            let ringCount = monoRing.count
            for i in 0..<frameCount {
                let frame = nextSpatialFrame()
                leadBuf[i] = frame.lead
                padLeftBuf[i] = frame.padLeft
                arpRightBuf[i] = frame.arpRight
                bassBuf[i] = frame.bassRhythm
                let monoMix = (frame.lead + frame.padLeft + frame.arpRight + frame.bassRhythm) * 0.42
                monoRing[monoRingWriteIdx] = monoMix
                monoRingWriteIdx = (monoRingWriteIdx + 1) % ringCount
                sumLead += frame.lead * frame.lead
                sumPad += frame.padLeft * frame.padLeft
                sumArp += frame.arpRight * frame.arpRight
                sumBass += frame.bassRhythm * frame.bassRhythm
            }
            let inv = 1.0 / Float(max(1, frameCount))
            stemLeadRMS = sqrt(sumLead * inv)
            stemPadRMS = sqrt(sumPad * inv)
            stemArpRMS = sqrt(sumArp * inv)
            stemBassRMS = sqrt(sumBass * inv)
        }
        switch bus {
        case 0: for i in 0..<frameCount { destination[i] = leadBuf[i] }
        case 1: for i in 0..<frameCount { destination[i] = padLeftBuf[i] }
        case 2: for i in 0..<frameCount { destination[i] = arpRightBuf[i] }
        default: for i in 0..<frameCount { destination[i] = bassBuf[i] }
        }
        os_unfair_lock_unlock(&lock)
    }

    /// 3-band frequency crossover so even legacy retro tracks swirl in true 8D with separated bass, mids, and sparkling highs
    private func wrapLegacy(_ s: Double) -> SpatialStemFrame {
        lpBass += 0.045 * (s - lpBass)
        lpLead += 0.24 * (s - lpLead)
        let low = lpBass
        let mid = lpLead - lpBass
        let high = s - lpLead
        return SpatialStemFrame(
            lead: Float(max(-0.78, min(0.78, mid * 1.18 + high * 0.25))),
            padLeft: Float(max(-0.78, min(0.78, mid * 0.65 + low * 0.35))),
            arpRight: Float(max(-0.78, min(0.78, high * 1.35 + mid * 0.25))),
            bassRhythm: Float(max(-0.78, min(0.78, low * 1.30)))
        )
    }

    private func nextSpatialFrame() -> SpatialStemFrame {
        let dt = 1.0 / sampleRate
        time += dt

        var frame: SpatialStemFrame
        if let worship = hymnRenderer.render(mode: currentMode, time: time, dt: dt) {
            frame = worship
        } else {
            switch currentMode {
            case .off:             frame = .zero
            case .lofi8Bit:        frame = renderSong(Self.songLofi8Bit, dt: dt)
            case .pixelForest:     frame = renderSong(Self.songPixelForest, dt: dt)
            case .arcadeSynth:     frame = renderSong(Self.songArcadeSynth, dt: dt)
            case .gameBoyCalm:     frame = renderSong(Self.songGameBoyCalm, dt: dt)
            case .moodBoost:       frame = renderSong(Self.songMoodBoost, dt: dt)
            case .motivation:      frame = renderSong(Self.songMotivation, dt: dt)
            case .upbeat:          frame = renderSong(Self.songUpbeat, dt: dt)
            case .nightDrive:      frame = renderSong(Self.songNightDrive, dt: dt)
            case .midnightHighway: frame = renderSong(Self.songMidnightHighway, dt: dt)
            case .neonRain:        frame = renderSong(Self.songNeonRain, dt: dt)
            case .tokyo1988:       frame = renderSong(Self.songTokyo1988, dt: dt)
            case .starlightCruise: frame = renderSong(Self.songStarlightCruise, dt: dt)
            case .turboFocus:      frame = renderSong(Self.songTurboFocus, dt: dt)
            case .sunriseSprint:   frame = renderSong(Self.songSunriseSprint, dt: dt)
            case .bossMode:        frame = renderSong(Self.songBossMode, dt: dt)
            case .goldenMorning:   frame = renderSong(Self.songGoldenMorning, dt: dt)
            case .starlightBounce: frame = renderSong(Self.songStarlightBounce, dt: dt)
            case .cloudNine:       frame = renderSong(Self.songCloudNine, dt: dt)
            case .arcadeJoy:       frame = renderSong(Self.songArcadeJoy, dt: dt)
            case .sunsetCoast:     frame = renderSong(Self.songSunsetCoast, dt: dt)
            case .coffeePixels:    frame = renderSong(Self.songCoffeePixels, dt: dt)
            case .velvetHorizon:   frame = renderSong(Self.songVelvetHorizon, dt: dt)
            default:               frame = .zero
            }
        }

        // Smooth studio sound-swell fade-in / fade-out applied strictly to music stems (never attenuating UI chimes)
        if isMusicFadingOut {
            musicFadeOutElapsed += dt
            let u = max(0.0, min(1.0, musicFadeOutElapsed / musicFadeOutDuration))
            let fade = Float(pow(1.0 - u, 2.0))
            frame.lead *= fade
            frame.padLeft *= fade
            frame.arpRight *= fade
            frame.bassRhythm *= fade
        } else if musicFadeElapsed < musicFadeDuration {
            musicFadeElapsed += dt
            let u = max(0.0, min(1.0, musicFadeElapsed / musicFadeDuration))
            let swell = Float(u * u * (3.0 - 2.0 * u))
            frame.lead *= swell
            frame.padLeft *= swell
            frame.arpRight *= swell
            frame.bassRhythm *= swell
        }

        // UI Chimes & Creamy Typewriter ticks routed to centered front bus
        var uiExtra = 0.0
        if !chimeNotes.isEmpty {
            let totalDur = Double(chimeNotes.count) * chimeStepDuration
            if chimeElapsed < totalDur {
                let idx = min(chimeNotes.count - 1, Int(chimeElapsed / chimeStepDuration))
                let localT = chimeElapsed - Double(idx) * chimeStepDuration
                let env = exp(-localT * 14.0) * min(1.0, localT / 0.008)
                chimePhase += chimeNotes[idx] * dt
                if chimePhase >= 1.0 { chimePhase -= 1.0 }
                let tri = 4.0 * abs(chimePhase - 0.5) - 1.0
                uiExtra += tri * env * 0.28
                chimeElapsed += dt
            }
        }

        if tickElapsed < 0.056 {
            // Creamy, buttery lubed-keycap thock: smoothstep attack, warm low-mid body, velvet 2-pole filtered felt touch
            let attack = min(1.0, tickElapsed / 0.0035)
            let smoothAttack = attack * attack * (3.0 - 2.0 * attack)
            let env = exp(-tickElapsed * 68.0) * smoothAttack
            let dropFreq = tickPitch * exp(-tickElapsed * 38.0) + 82.0
            tickPhase = (tickPhase + dropFreq * dt).truncatingRemainder(dividingBy: 1.0)
            let warmThock = sin(tickPhase * 2.0 * .pi) * 0.86
            let creamyBody = sin(tickPhase * 4.0 * .pi) * 0.20 * exp(-tickElapsed * 75.0)
            let rawTap = nextNoise()
            tickLP += 0.14 * (rawTap - tickLP)
            tickLP2 += 0.14 * (tickLP - tickLP2)
            let softFeltTap = tickLP2 * exp(-tickElapsed * 120.0) * 0.42
            let rawTick = (warmThock + creamyBody + softFeltTap) * env * 1.15 * tickGain
            uiExtra += tanh(rawTick * 0.95)
            tickElapsed += dt
        }

        if uiExtra != 0.0 {
            frame.bassRhythm = Float(tanh((Double(frame.bassRhythm) + uiExtra) * 1.05) * 0.94)
        }

        return frame
    }

    // 48-bar 8-Genre Pop Song Production Engine:
    // Every track belongs to one of 8 unmistakable genres (Synthwave, Lo-Fi Hip-Hop, Deep House EDM,
    // Funk City-Pop, Tropical Island, Chill-Trap / Future Bass, Acoustic Folk, Ambient Cinematic),
    // with genre-native swing, 8 distinct drum/percussion kits, 8 bass/chord/arp engines, true singing
    // legato melodies (-1 sustain + portamento glide), and a 48-bar 7-section Pop Hook arc.
    private func renderSong(_ spec: RetroSongSpec, dt: Double) -> SpatialStemFrame {
        let g = spec.genreStyle
        let vp = spec.voiceProfile

        let beatDur = 60.0 / spec.bpm
        let sixteenthDur = beatDur / 4.0
        let eighthDur = beatDur / 2.0
        let barDur = beatDur * 4.0

        let totalBars = Int(time / barDur)
        let songCycle = totalBars / 48
        let cycleBar = totalBars % 48

        // Map 48-bar song arc into 7 distinct musical sections
        let section: Int
        let barInSection: Int
        if cycleBar < 4 {
            section = 0; barInSection = cycleBar          // Intro (4 bars)
        } else if cycleBar < 12 {
            section = 1; barInSection = cycleBar - 4      // Verse 1 (8 bars)
        } else if cycleBar < 16 {
            section = 2; barInSection = cycleBar - 12     // Pre-Chorus Lift (4 bars)
        } else if cycleBar < 24 {
            section = 3; barInSection = cycleBar - 16     // HOOK / Chorus 1 (8 bars)
        } else if cycleBar < 32 {
            section = 4; barInSection = cycleBar - 24     // Verse 2 Syncopated Shift (8 bars)
        } else if cycleBar < 40 {
            section = 5; barInSection = cycleBar - 32     // Emotional Bridge (8 bars)
        } else {
            section = 6; barInSection = cycleBar - 40     // Final HOOK + Smooth Outro (8 bars)
        }

        // Genre-native swing timing (Lo-Fi lazy boom-bap 0.61, Funk shuffle 0.56, Tropical sway 0.55)
        let swingRatio: Double
        switch g {
        case 1: swingRatio = 0.61
        case 3: swingRatio = 0.56
        case 4: swingRatio = 0.55
        default: swingRatio = 0.50
        }

        let barLocalT = time.truncatingRemainder(dividingBy: barDur)
        let eighthPairIndex = Int(barLocalT / eighthDur) % 8
        let pairLocalT = barLocalT.truncatingRemainder(dividingBy: eighthDur)
        let firstHalfDur = eighthDur * swingRatio
        let secondHalfDur = max(0.001, eighthDur * (1.0 - swingRatio))
        let isSwungOdd16 = pairLocalT >= firstHalfDur
        let step16 = (eighthPairIndex * 2 + (isSwungOdd16 ? 1 : 0)) % 16
        let local16T = isSwungOdd16 ? (pairLocalT - firstHalfDur) : pairLocalT

        // Swung 8th-note grid for expressive melodies (beats split with gentle musical swing)
        let beatIndexInBar = Int(barLocalT / beatDur) % 4
        let beatLocalT = barLocalT.truncatingRemainder(dividingBy: beatDur)
        let eighthSwing = (g == 1) ? 0.58 : ((g == 3 || g == 4) ? 0.54 : 0.50)
        let firstEighthDur = beatDur * eighthSwing
        let isOdd8 = beatLocalT >= firstEighthDur
        let step8InBar = beatIndexInBar * 2 + (isOdd8 ? 1 : 0)
        let step8In2Bars = ((totalBars % 2) * 8 + step8InBar) % 16
        let global8Step = totalBars * 8 + step8InBar
        let local8T = isOdd8 ? (beatLocalT - firstEighthDur) : beatLocalT

        // Analog tape pitch wobble exclusively for Lo-Fi Hip-Hop (genreStyle 1)
        let pitchDrift: Double = (g == 1)
            ? (1.0 + 0.0028 * sin(time * 0.85 * 2.0 * .pi) + 0.0012 * sin(time * 2.1 * 2.0 * .pi))
            : 1.0

        let isOutro = (section == 6 && barInSection >= 6)
        let isDropBreath = ((section == 2 && barInSection == 3) || (section == 5 && barInSection == 7)) && step16 >= 14
        let isHook = (section == 3) || (section == 6 && !isOutro)

        // Chord selection per section (Verse 2 flips the second half order for harmonic freshness)
        let chordIdx: Int
        if section == 4 && barInSection >= 4 {
            let flipped = [2, 3, 1, 0]
            chordIdx = flipped[barInSection % 4]
        } else {
            chordIdx = barInSection % 4
        }

        let rootMidi: Int
        let quality: [Int]
        switch section {
        case 0, 1, 4:
            rootMidi = spec.verseRoots[chordIdx]
            quality = spec.verseQuality[chordIdx]
        case 2, 5:
            rootMidi = spec.bridgeRoots[chordIdx]
            quality = spec.bridgeQuality[chordIdx]
        default:
            rootMidi = spec.chorusRoots[chordIdx]
            quality = spec.chorusQuality[chordIdx]
        }

        // =========================================================================
        // 1. BASS — 8 genre-specific bass engines + section rhythm evolution
        // =========================================================================
        var bassOctaveJump = 0
        var bassGate = 1.0
        var bassEnv = 1.0
        var bassPitchBend = 1.0

        switch g {
        case 1: // Lo-Fi Hip-Hop: deep lazy rounded pocket bass
            switch section {
            case 0, 5:
                bassEnv = min(1.0, barLocalT / 0.06) * exp(-barLocalT * 0.85)
                bassGate = 0.78
            case 2:
                bassEnv = (step16 == 0 || step16 == 8) ? (min(1.0, local8T / 0.010) * exp(-local8T * 3.0)) : 0.0
                bassGate = isDropBreath ? 0.0 : 0.90
            default:
                let isHit = (step16 == 0 || step16 == 7 || step16 == 10)
                bassEnv = isHit ? (min(1.0, local16T / 0.012) * exp(-local16T * 4.5)) : 0.14 * exp(-local16T * 6.0)
                bassGate = isOutro ? 0.60 : (isHook ? 1.05 : 0.88)
            }
        case 2: // Deep House / Melodic EDM: pumping sidechained bass ducking on every quarter-note kick
            let sidechain = 0.22 + 0.78 * min(1.0, beatLocalT / (beatDur * 0.42))
            switch section {
            case 0:
                bassEnv = min(1.0, barLocalT / 0.05) * 0.65
                bassGate = 0.72
            case 1:
                let hit = (step16 == 0 || step16 == 6 || step16 == 12)
                bassEnv = hit ? (min(1.0, local16T / 0.005) * exp(-local16T * 6.5)) : 0.15
                bassGate = 0.92 * sidechain
            case 2:
                bassEnv = min(1.0, local8T / 0.004) * exp(-local8T * 6.0)
                bassGate = isDropBreath ? 0.0 : (0.90 + Double(barInSection) * 0.04)
            case 4:
                let hit = (step16 == 2 || step16 == 6 || step16 == 10 || step16 == 14) // off-beat house bass!
                bassOctaveJump = (step16 == 14) ? 12 : 0
                bassEnv = hit ? (min(1.0, local16T / 0.004) * exp(-local16T * 7.5)) : 0.0
                bassGate = 1.04
            case 5:
                bassEnv = (barInSection < 4) ? (0.65 + 0.35 * sin((barLocalT / barDur) * .pi)) : (min(1.0, local8T / 0.006) * exp(-local8T * 5.0))
                bassGate = isDropBreath ? 0.0 : 0.88
            default:
                if isOutro {
                    bassEnv = exp(-barLocalT * 1.1)
                    bassGate = 0.62
                } else {
                    bassOctaveJump = (step16 % 4 == 2) ? 12 : 0
                    bassEnv = min(1.0, local16T / 0.003) * exp(-local16T * 5.5) * sidechain
                    bassGate = 1.15
                }
            }
        case 3: // Funk / City-Pop / Nu-Disco: snappy slap-octave funk bassline
            let funkHit: Bool
            switch section {
            case 0:
                funkHit = (step16 == 0 || step16 == 8)
                bassGate = 0.78
            case 1:
                funkHit = (step16 == 0 || step16 == 6 || step16 == 8 || step16 == 14)
                bassOctaveJump = (step16 == 6 || step16 == 14) ? 12 : 0
                bassGate = 0.95
            case 2:
                funkHit = (step16 % 2 == 0) && !isDropBreath
                bassOctaveJump = (step16 % 4 == 2) ? 12 : 0
                bassGate = 0.98
            case 5:
                funkHit = (step16 == 0 || step16 == 10) && !isDropBreath
                bassGate = 0.85
            default:
                funkHit = !isOutro && (step16 == 0 || step16 == 2 || step16 == 6 || step16 == 8 || step16 == 10 || step16 == 14)
                bassOctaveJump = (step16 == 2 || step16 == 10 || step16 == 14) ? 12 : 0
                bassGate = isOutro ? 0.55 : 1.08
            }
            bassEnv = funkHit ? (min(1.0, local16T / 0.0025) * exp(-local16T * 11.5)) : (isOutro ? exp(-barLocalT * 1.2) : 0.0)
        case 4: // Tropical / Island Chill Pop: syncopated dembow island bass (0, 6, 12)
            switch section {
            case 0, 5:
                bassEnv = min(1.0, barLocalT / 0.06) * exp(-barLocalT * 1.1)
                bassGate = isDropBreath ? 0.0 : 0.82
            default:
                let isDembow = (step16 == 0 || step16 == 6 || step16 == 12 || (section == 4 && step16 == 14))
                bassOctaveJump = (step16 == 12 && isHook) ? 7 : 0 // warm fifth bounce!
                bassEnv = isDembow ? (min(1.0, local16T / 0.008) * exp(-local16T * 5.2)) : 0.0
                bassGate = isOutro ? 0.55 : (isHook ? 1.08 : 0.92)
            }
        case 5: // Chill-Trap / Future Bass: massive gliding 808 sub-bass with real pitch slides!
            let is808Hit: Bool
            switch section {
            case 0:
                is808Hit = (step16 == 0)
                bassGate = 0.80
            case 1:
                is808Hit = (step16 == 0 || step16 == 10)
                bassGate = 0.96
            case 2:
                is808Hit = (step16 == 0 || step16 == 8) && !isDropBreath
                bassGate = 1.00
            case 4:
                is808Hit = (step16 == 0 || step16 == 7 || step16 == 10 || step16 == 14)
                bassGate = 1.05
            case 5:
                is808Hit = (step16 == 0) && !isDropBreath
                bassGate = 0.92
            default:
                is808Hit = !isOutro && (step16 == 0 || step16 == 6 || step16 == 10)
                bassGate = isOutro ? 0.55 : 1.18
            }
            if isHook && barInSection % 4 == 3 && step16 >= 12 {
                // Iconic trap 808 upward pitch glide on bar 4 turnaround
                let slideU = min(1.0, (Double(step16 - 12) * sixteenthDur + local16T) / (beatDur))
                bassPitchBend = 1.0 + 0.5 * slideU
            }
            bassEnv = is808Hit
                ? (min(1.0, local16T / 0.004) * exp(-local16T * 2.4))
                : (isOutro ? exp(-barLocalT * 1.0) : (0.52 * exp(-barLocalT * 1.6)))
        case 6: // Acoustic Folk / Fingerpicked Harp: warm plucked root-fifth upright/acoustic bass
            let isPluck = (step16 == 0 || step16 == 8 || (isHook && step16 == 12))
            bassOctaveJump = (step16 == 8) ? 7 : 0
            bassEnv = isPluck ? (min(1.0, local8T / 0.008) * exp(-local8T * 3.8)) : 0.0
            bassGate = isOutro ? 0.55 : (section == 0 ? 0.68 : 0.92)
        case 7: // Ambient Cinematic / Dream-Pop: deep slow-breathing bowed drone
            bassEnv = min(1.0, barLocalT / 0.22) * (0.58 + 0.42 * sin((barLocalT / barDur) * .pi))
            bassGate = isOutro ? 0.55 : (isHook ? 1.05 : 0.82)
        default: // 0: Synthwave / OutRun Pop — driving 16th/8th retro synth bass
            switch section {
            case 0:
                bassEnv = min(1.0, barLocalT / 0.08) * (0.62 + 0.30 * sin((barLocalT / barDur) * .pi))
                bassGate = 0.72
            case 1:
                let isPocketHit = (step16 == 0 || step16 == 6 || step16 == 12)
                bassEnv = isPocketHit ? (min(1.0, local8T / 0.008) * exp(-local8T * 4.2)) : 0.18 * exp(-local16T * 9.0)
                bassGate = 0.88
            case 2:
                bassEnv = min(1.0, local8T / 0.005) * exp(-local8T * 5.8)
                bassOctaveJump = (barInSection >= 2 && step16 % 4 == 2) ? 12 : 0
                bassGate = isDropBreath ? 0.0 : (0.88 + Double(barInSection) * 0.05)
            case 4:
                let isSyncHit = (step16 == 0 || step16 == 3 || step16 == 6 || step16 == 10 || step16 == 14)
                bassOctaveJump = (step16 == 3 || step16 == 14) ? 12 : 0
                bassEnv = isSyncHit ? (min(1.0, local16T / 0.003) * exp(-local16T * 10.0)) : 0.0
                bassGate = 0.96
            case 5:
                bassEnv = (barInSection < 4) ? (0.68 + 0.32 * sin((barLocalT / barDur) * .pi)) : (min(1.0, local8T / 0.006) * exp(-local8T * 5.5))
                bassGate = isDropBreath ? 0.0 : 0.86
            default:
                if isOutro {
                    bassEnv = exp(-barLocalT * 0.9)
                    bassGate = 0.65
                } else {
                    bassOctaveJump = (step16 % 4 == 2) ? 12 : 0
                    bassEnv = min(1.0, local16T / 0.004) * exp(-local16T * (step16 % 2 == 0 ? 6.5 : 10.5))
                    bassGate = 1.08
                }
            }
        }

        let bassFreq = midiToFreq(rootMidi + bassOctaveJump) * bassPitchBend * pitchDrift
        bassPhase = (bassPhase + bassFreq * dt).truncatingRemainder(dividingBy: 1.0)
        let bassRaw: Double
        if g == 5 {
            // Saturated warm 808 sub-bass
            let sub = sin(bassPhase * 2.0 * .pi) * 0.88 + sin(bassPhase * 4.0 * .pi) * 0.22
            bassRaw = tanh(sub * 1.9) * 0.30
        } else if g == 3 {
            // Funky FM slap-octave bass
            let fmMod = sin(bassPhase * 6.0 * .pi) * (2.4 * exp(-local16T * 19.0))
            bassRaw = sin(bassPhase * 2.0 * .pi + fmMod) * 0.28
        } else if g == 2 {
            // Deep House punchy saw-sub bass
            let saw = (bassPhase * 2.0 - 1.0) * 0.55 + sin(bassPhase * 2.0 * .pi) * 0.65
            bassRaw = tanh(saw * 1.6) * 0.28
        } else if g == 6 {
            // Plucked acoustic bass
            bassRaw = (sin(bassPhase * 2.0 * .pi) * 0.78 + (4.0 * abs(bassPhase - 0.5) - 1.0) * 0.22) * 0.25
        } else if g == 7 {
            // Bowed cello cinematic drone
            bassRaw = ((bassPhase * 2.0 - 1.0) * 0.36 + sin(bassPhase * 2.0 * .pi) * 0.64) * 0.24
        } else if vp == 4 {
            let saw = (bassPhase * 2.0 - 1.0) * 0.72 + (bassPhase < 0.22 ? 0.55 : -0.55)
            bassRaw = tanh(saw * 2.4) * 0.27
        } else if g == 1 || g == 4 {
            bassRaw = (sin(bassPhase * 2.0 * .pi) * 0.86 + sin(bassPhase * 4.0 * .pi) * 0.14) * 0.27
        } else {
            bassRaw = ((bassPhase * 2.0 - 1.0) * 0.42 + (4.0 * abs(bassPhase - 0.5) - 1.0) * 0.58) * 0.25
        }
        let bass = bassRaw * bassEnv * bassGate

        // =========================================================================
        // 2. CHORDS / PADS — 8 genre-specific harmonic textures & rhythmic shapes
        // =========================================================================
        let p1Freq = midiToFreq(rootMidi + 12 + quality[0]) * pitchDrift
        let p2Freq = midiToFreq(rootMidi + 12 + quality[1]) * 1.0035 * pitchDrift
        let p3Freq = midiToFreq(rootMidi + 12 + quality[2]) * 0.9965 * pitchDrift
        chordPhase1 = (chordPhase1 + p1Freq * dt).truncatingRemainder(dividingBy: 1.0)
        chordPhase2 = (chordPhase2 + p2Freq * dt).truncatingRemainder(dividingBy: 1.0)
        chordPhase3 = (chordPhase3 + p3Freq * dt).truncatingRemainder(dividingBy: 1.0)

        let padBase: Double
        switch g {
        case 1: // Lo-Fi Rhodes electric piano with warm vintage tremolo
            let trem = 0.80 + 0.20 * sin(time * 3.8 * 2.0 * .pi)
            let tine = exp(-barLocalT * 4.5) * 0.28
            let r1 = sin(chordPhase1 * 2.0 * .pi) + tine * sin(chordPhase1 * 4.0 * .pi)
            let r2 = sin(chordPhase2 * 2.0 * .pi) + tine * sin(chordPhase2 * 4.0 * .pi)
            let r3 = sin(chordPhase3 * 2.0 * .pi) + tine * sin(chordPhase3 * 4.0 * .pi)
            padBase = (r1 + r2 + r3) * trem * 0.125
        case 2, 5: // Deep House / Future Bass: lush detuned supersaw chords
            let s1 = (chordPhase1 * 2.0 - 1.0) * 0.62 + sin(chordPhase1 * 2.0 * .pi) * 0.38
            let s2 = (chordPhase2 * 2.0 - 1.0) * 0.62 + sin(chordPhase2 * 2.0 * .pi) * 0.38
            let s3 = (chordPhase3 * 2.0 - 1.0) * 0.62 + sin(chordPhase3 * 2.0 * .pi) * 0.38
            padBase = (s1 + s2 + s3) * 0.105
        case 3: // Funk / City-Pop: crisp brassy clavinet / synth-brass stabs
            let b1 = (chordPhase1 < 0.22 ? 1.0 : -1.0) * 0.45 + (chordPhase1 * 2.0 - 1.0) * 0.55
            let b2 = (chordPhase2 < 0.22 ? 1.0 : -1.0) * 0.45 + (chordPhase2 * 2.0 - 1.0) * 0.55
            let b3 = (chordPhase3 < 0.22 ? 1.0 : -1.0) * 0.45 + (chordPhase3 * 2.0 - 1.0) * 0.55
            padBase = (b1 + b2 + b3) * 0.095
        case 4: // Tropical / Island: warm sunny triangle organ / skank chords
            let t1 = 4.0 * abs(chordPhase1 - 0.5) - 1.0
            let t2 = 4.0 * abs(chordPhase2 - 0.5) - 1.0
            let t3 = 4.0 * abs(chordPhase3 - 0.5) - 1.0
            padBase = (t1 + t2 + t3) * 0.115
        case 6: // Acoustic Folk: warm open string triad
            let a1 = sin(chordPhase1 * 2.0 * .pi) * 0.72 + (4.0 * abs(chordPhase1 - 0.5) - 1.0) * 0.28
            let a2 = sin(chordPhase2 * 2.0 * .pi) * 0.72 + (4.0 * abs(chordPhase2 - 0.5) - 1.0) * 0.28
            let a3 = sin(chordPhase3 * 2.0 * .pi) * 0.72 + (4.0 * abs(chordPhase3 - 0.5) - 1.0) * 0.28
            padBase = (a1 + a2 + a3) * 0.11
        case 7: // Ambient Cinematic: weightless cathedral choir harmonic swell
            let c1 = sin(chordPhase1 * 2.0 * .pi) + 0.28 * sin(chordPhase1 * 4.0 * .pi) + 0.14 * sin(chordPhase1 * 6.0 * .pi)
            let c2 = sin(chordPhase2 * 2.0 * .pi) + 0.28 * sin(chordPhase2 * 4.0 * .pi)
            let c3 = sin(chordPhase3 * 2.0 * .pi) + 0.20 * sin(chordPhase3 * 4.0 * .pi)
            padBase = (c1 + c2 + c3) * 0.105
        default: // 0: Synthwave warm analog poly-pad
            let w1 = (chordPhase1 * 2.0 - 1.0) * 0.45 + sin(chordPhase1 * 2.0 * .pi) * 0.55
            let w2 = (chordPhase2 * 2.0 - 1.0) * 0.45 + sin(chordPhase2 * 2.0 * .pi) * 0.55
            let w3 = (chordPhase3 * 2.0 - 1.0) * 0.45 + sin(chordPhase3 * 2.0 * .pi) * 0.55
            padBase = (w1 + w2 + w3) * 0.10
        }

        let padShape: Double
        if g == 3 {
            // Funk / City-Pop: tight off-beat stabs in Verse/Hook, lush sustain in Bridge
            if section == 5 || section == 0 || isOutro {
                padShape = (0.50 + 0.50 * sin((barLocalT / barDur) * .pi)) * 0.95
            } else {
                let isFunkStab = (step16 == 2 || step16 == 6 || step16 == 10 || step16 == 14)
                padShape = isFunkStab ? (min(1.0, local16T / 0.005) * exp(-local16T * 11.0) * (isHook ? 1.28 : 1.05)) : 0.12
            }
        } else if g == 4 {
            // Tropical Island: classic breezy off-beat reggae/island skank chords
            if section == 0 || section == 5 || isOutro {
                padShape = (0.55 + 0.45 * sin((barLocalT / barDur) * .pi)) * 0.90
            } else {
                let isSkank = (step16 == 2 || step16 == 6 || step16 == 10 || step16 == 14)
                padShape = isSkank ? (min(1.0, local16T / 0.006) * exp(-local16T * 9.5) * 1.18) : 0.18
            }
        } else if g == 5 && isHook {
            // Future Bass Hook: signature LFO-fluttering supersaw chord swells!
            let flutter = 0.52 + 0.48 * sin(time * (spec.bpm / 15.0) * 2.0 * .pi)
            padShape = flutter * 1.25
        } else if g == 2 && (isHook || section == 4) {
            // Deep House: strong sidechain pumping chords on every kick
            let housePump = 0.25 + 0.75 * min(1.0, beatLocalT / (beatDur * 0.45))
            padShape = housePump * 1.22
        } else if g == 7 {
            // Ambient Cinematic: ultra-smooth breathing swells
            padShape = (0.48 + 0.52 * sin((barLocalT / barDur) * .pi)) * (isHook ? 1.30 : 1.05)
        } else {
            switch section {
            case 0: padShape = (0.45 + 0.55 * sin((barLocalT / barDur) * .pi)) * 0.92
            case 1: padShape = min(1.0, barLocalT / 0.025) * (0.62 + 0.38 * exp(-barLocalT * 1.1)) * 0.88
            case 2: padShape = isDropBreath ? 0.15 : (min(1.0, local8T / 0.015) * (0.65 + 0.35 * exp(-local8T * 3.0)) * (0.80 + Double(barInSection) * 0.09))
            case 3, 6:
                if isOutro {
                    padShape = (0.50 + 0.50 * sin((barLocalT / barDur) * .pi)) * 0.80
                } else {
                    let sidechain = (spec.drumStyle > 0) ? (0.64 + 0.36 * min(1.0, beatLocalT / (beatDur * 0.38))) : 1.0
                    padShape = sidechain * 1.15
                }
            case 4:
                let isOffStab = (step16 == 2 || step16 == 6 || step16 == 11 || step16 == 14)
                padShape = isOffStab ? (min(1.0, local16T / 0.008) * exp(-local16T * 8.5) * 1.15) : 0.18
            default:
                padShape = isDropBreath ? 0.12 : ((0.58 + 0.42 * sin((barLocalT / barDur) * .pi)) * 1.22)
            }
        }
        let pad = padBase * padShape

        // =========================================================================
        // 3. ARPEGGIO / PLUCK — genre-native accompaniment layer
        // =========================================================================
        let arpNotes = quality.map { rootMidi + 24 + $0 }
        let arpIdx: Int
        let arpActive: Bool
        let arpDecay: Double
        let arpLevel: Double

        if g == 6 {
            // Acoustic Folk: continuous rolling fingerpicked harp/guitar pattern
            let folkSeq = [0, 1, 2, 3, 2, 1, 2, 3]
            arpIdx = folkSeq[(step16 / 2) % folkSeq.count] % arpNotes.count
            arpActive = (step16 % 2 == 0) && !isDropBreath
            arpDecay = 4.8
            arpLevel = isHook ? 0.185 : 0.145
        } else if g == 7 {
            // Ambient Cinematic: sparse floating crystalline bells
            arpIdx = (barInSection + step16 / 4) % arpNotes.count
            arpActive = (step16 == 0 || (isHook && step16 == 10))
            arpDecay = 1.9
            arpLevel = isHook ? 0.15 : 0.115
        } else if g == 1 {
            // Lo-Fi Hip-Hop: sparse cozy jazz-key sparkles (never busy 16th-note trance arps!)
            arpIdx = (step16 / 4 + barInSection) % arpNotes.count
            arpActive = !isDropBreath && (step16 == 0 || step16 == 6 || (isHook && step16 == 12))
            arpDecay = 5.5
            arpLevel = isHook ? 0.14 : 0.105
        } else {
            switch section {
            case 0:
                arpIdx = (step16 / 4) % arpNotes.count
                arpActive = (step16 % 4 == 0)
                arpDecay = 3.2; arpLevel = 0.125
            case 1:
                arpIdx = (step16 / 2) % arpNotes.count
                arpActive = (step16 % 2 == 0)
                arpDecay = 7.5; arpLevel = 0.115
            case 2:
                let upSeq = [0, 1, 2, 3, 1, 2, 3, 2]
                arpIdx = upSeq[step16 % upSeq.count] % arpNotes.count
                arpActive = !isDropBreath
                arpDecay = 12.0; arpLevel = 0.15 + Double(barInSection) * 0.015
            case 3, 6:
                if isOutro {
                    arpIdx = (step16 / 4) % arpNotes.count
                    arpActive = (step16 % 4 == 0)
                    arpDecay = 3.5; arpLevel = 0.10
                } else {
                    let seq = [0, 1, 2, 3, 2, 1, 0, 1]
                    arpIdx = (spec.arpStyle == 1) ? (seq[step16 % seq.count] % arpNotes.count) : (step16 % arpNotes.count)
                    arpActive = true
                    arpDecay = (spec.arpStyle == 3) ? 4.0 : 10.5
                    arpLevel = 0.175
                }
            case 4:
                let syncSteps = [0, 3, 6, 8, 11, 14]
                arpActive = syncSteps.contains(step16)
                arpIdx = (step16 / 3 + barInSection) % arpNotes.count
                arpDecay = 13.5; arpLevel = 0.145
            default:
                let bridgeSeq = [0, 2, 1, 3]
                arpIdx = bridgeSeq[(step16 / 2) % bridgeSeq.count] % arpNotes.count
                arpActive = !isDropBreath && (barInSection < 4 ? (step16 % 4 == 0 || step16 == 10) : (step16 % 2 == 0))
                arpDecay = (barInSection < 4) ? 3.8 : 9.5
                arpLevel = (barInSection < 4) ? 0.13 : 0.155
            }
        }

        let arpFreq = midiToFreq(arpNotes[arpIdx]) * pitchDrift
        arpPhase = (arpPhase + arpFreq * dt).truncatingRemainder(dividingBy: 1.0)
        var arp = 0.0
        if arpActive {
            let arpT = (g == 7 || section == 0 || isOutro) ? (barLocalT.truncatingRemainder(dividingBy: beatDur)) : local16T
            switch g {
            case 4: // Tropical steel-drum / marimba arp
                let steelEnv = min(1.0, arpT / 0.0025) * exp(-arpT * max(5.5, arpDecay * 0.9))
                let steel = sin(arpPhase * 2.0 * .pi) * 0.68 + sin(arpPhase * 4.0 * .pi) * 0.24 + sin(arpPhase * 6.0 * .pi) * 0.14 * exp(-arpT * 20.0)
                arp = steel * steelEnv * arpLevel * 1.15
            case 6: // Acoustic nylon-string harp/guitar pluck
                let woodEnv = min(1.0, arpT / 0.002) * exp(-arpT * arpDecay)
                let pluck = sin(arpPhase * 2.0 * .pi) * 0.72 + (4.0 * abs(arpPhase - 0.5) - 1.0) * 0.28
                arp = pluck * woodEnv * arpLevel * 1.15
            case 7: // Crystalline FM bell shimmer
                let bellEnv = min(1.0, arpT / 0.005) * exp(-arpT * 2.0)
                let bell = sin(arpPhase * 2.0 * .pi + sin(arpPhase * 7.0 * .pi) * 1.1 * exp(-arpT * 8.0))
                arp = bell * bellEnv * arpLevel * 1.05
            default:
                let arpEnv = min(1.0, arpT / 0.004) * exp(-arpT * arpDecay)
                let arpWave = (arpPhase * 2.0 - 1.0) * 0.35 + sin(arpPhase * 2.0 * .pi) * 0.65
                arp = arpWave * arpEnv * arpLevel
            }
        }

        // =========================================================================
        // 4. LEAD MELODY — True Singing Legato (-1 sustain + portamento glide)
        //    ONE unforgettable Signature Hook (Sections 3 & 6) + distinct sections
        // =========================================================================
        var rawToken = 0
        var leadOctaveShift = 0
        var leadLevel = 0.19
        var leadDecay = 2.6

        switch section {
        case 0: // Intro: soft Hook tease on bars 2-3
            if barInSection >= 2 {
                rawToken = spec.chorusMelody[step8In2Bars % spec.chorusMelody.count]
                leadOctaveShift = -12
                leadLevel = 0.12
                leadDecay = 2.4
            }
        case 1: // Verse 1: expressive A/B phrasing
            let idx = step8In2Bars % spec.verseMelody.count
            rawToken = spec.verseMelody[idx]
            if barInSection >= 4 && rawToken > 0 && idx >= 12 {
                rawToken += 2
            }
            leadLevel = 0.175
            leadDecay = 2.8
        case 2: // Pre-Chorus: rising chord-tone lift building into the Hook
            if !isDropBreath {
                if step16 == 0 || step16 == 6 || step16 == 12 {
                    let qIdx = (step16 == 0) ? 1 : (step16 == 6 ? 2 : 3)
                    rawToken = rootMidi + 24 + quality[min(qIdx, quality.count - 1)]
                } else {
                    rawToken = -1 // hold smoothly between stabs
                }
                leadLevel = 0.155 + Double(barInSection) * 0.015
                leadDecay = 4.2
            }
        case 3: // THE HOOK (Chorus 1): full signature Hook + soaring upper octave on bars 6-7
            rawToken = spec.chorusMelody[step8In2Bars % spec.chorusMelody.count]
            if barInSection >= 6 && rawToken > 0 {
                leadOctaveShift = 12
            }
            leadLevel = 0.235
            leadDecay = 2.2
        case 4: // Verse 2: syncopated re-imagined phrasing
            let shift = (songCycle % 2 == 1) ? 6 : 4
            let rotatedIdx = (step8In2Bars + shift) % spec.verseMelody.count
            let candidate = spec.verseMelody[rotatedIdx]
            if candidate > 0 && !(barInSection % 2 == 1 && step16 == 0) {
                rawToken = candidate + (barInSection >= 4 && step8In2Bars % 4 == 2 ? 3 : 0)
            } else if candidate == -1 {
                rawToken = -1
            }
            leadLevel = 0.185
            leadDecay = 3.4
        case 5: // Bridge: slow lyrical sustained counter-melody
            if !isDropBreath {
                if step16 == 0 || step16 == 8 {
                    let extIdx = (step16 == 0) ? 2 : 3
                    rawToken = rootMidi + 24 + quality[min(extIdx, quality.count - 1)] + (barInSection >= 4 ? 12 : 0)
                } else {
                    rawToken = -1
                }
                leadLevel = (barInSection < 4) ? 0.16 : 0.19
                leadDecay = 1.4
            }
        default: // Section 6 — Final HOOK + Warm Outro
            if isOutro {
                if barInSection == 6 && step16 == 0 {
                    rawToken = spec.chorusMelody.first(where: { $0 > 0 }) ?? (rootMidi + 24)
                } else if barInSection == 7 && step16 == 0 {
                    rawToken = rootMidi + 24
                } else {
                    rawToken = -1
                }
                leadLevel = 0.135
                leadDecay = 1.2
            } else {
                rawToken = spec.chorusMelody[step8In2Bars % spec.chorusMelody.count]
                if barInSection >= 4 && rawToken > 0 {
                    leadOctaveShift = 12
                }
                leadLevel = 0.245
                leadDecay = 2.1
            }
        }

        // Update legato state on step transitions
        if global8Step != lastLeadStepIdx {
            lastLeadStepIdx = global8Step
            if rawToken > 0 {
                let targetF = midiToFreq(rawToken + leadOctaveShift)
                if heldLeadFreq <= 1.0 { heldLeadFreq = targetF }
                heldLeadAge = 0.0
            } else if rawToken == 0 {
                heldLeadAge = 99.0 // clean rest
            }
            // If rawToken == -1, keep heldLeadFreq & let heldLeadAge continue naturally (true singing legato!)
        }

        var lead = 0.0
        if rawToken != 0 && heldLeadAge < 4.0 {
            let targetF = (rawToken > 0) ? midiToFreq(rawToken + leadOctaveShift) : heldLeadFreq
            // Smooth portamento glide between notes (silky for Synthwave/Lo-Fi/Ambient, snappy for Funk/Tropical)
            let glideSpeed = (g == 3 || g == 4) ? 0.045 : 0.012
            heldLeadFreq += (targetF - heldLeadFreq) * glideSpeed
            heldLeadAge += dt

            let vibDelay = min(1.0, max(0.0, (heldLeadAge - 0.14) / 0.22))
            let vib = 1.0 + (0.0038 * vibDelay) * sin(time * 5.2 * 2.0 * .pi)
            let f = heldLeadFreq * vib * pitchDrift

            leadPhase = (leadPhase + f * dt).truncatingRemainder(dividingBy: 1.0)
            leadDetunePhase = (leadDetunePhase + f * 1.0055 * dt).truncatingRemainder(dividingBy: 1.0)
            fmPhase = (fmPhase + f * 2.0 * dt).truncatingRemainder(dividingBy: 1.0)

            let attackDur = (g == 7) ? 0.055 : ((g == 3 || g == 4) ? 0.004 : 0.012)
            let env = min(1.0, heldLeadAge / attackDur) * exp(-heldLeadAge * leadDecay)

            switch vp {
            case 0: // Lush detuned analog supersaw lead
                let saw1 = leadPhase * 2.0 - 1.0
                let saw2 = leadDetunePhase * 2.0 - 1.0
                lead = (saw1 * 0.5 + saw2 * 0.5) * env * leadLevel
            case 1: // Dreamy FM electric bell
                let bellMod = sin(fmPhase * 3.0 * .pi) * 0.9 * exp(-heldLeadAge * 6.0)
                lead = sin(leadPhase * 2.0 * .pi + bellMod) * env * leadLevel
            case 3: // Silky floating dream-pop sine lead
                lead = (sin(leadPhase * 2.0 * .pi) * 0.8 + sin(leadDetunePhase * 2.0 * .pi) * 0.2) * env * (leadLevel * 0.92)
            case 4: // Aggressive cyberpunk FM lead
                let fm = sin(fmPhase * 2.0 * .pi) * 1.65
                lead = tanh(sin(leadPhase * 2.0 * .pi + fm) * 1.4) * env * leadLevel
            case 5: // Warm wooden folk flute / acoustic harp lead
                let tri = 4.0 * abs(leadPhase - 0.5) - 1.0
                lead = (tri * 0.60 + sin(leadPhase * 2.0 * .pi) * 0.40) * env * (leadLevel * 1.06)
            case 6: // Sunny tropical steel-pan / marimba lead
                let panEnv = min(1.0, heldLeadAge / 0.003) * exp(-heldLeadAge * max(3.5, leadDecay * 1.35))
                lead = (sin(leadPhase * 2.0 * .pi) * 0.70 + sin(fmPhase * 2.0 * .pi) * 0.30) * panEnv * leadLevel
            case 7: // Cozy warm Rhodes / jazz-keys lead
                lead = (sin(leadPhase * 2.0 * .pi) * 0.82 + sin(fmPhase * 2.0 * .pi) * 0.18 * exp(-heldLeadAge * 5.0)) * env * leadLevel
            case 8: // Ethereal cinematic choir-pad lead
                lead = (sin(leadPhase * 2.0 * .pi) * 0.75 + sin(leadDetunePhase * 2.0 * .pi) * 0.25) * env * (leadLevel * 0.90)
            case 9: // Gospel-soul warm Rhodes chime
                let chime = sin(fmPhase * 3.0 * .pi) * 0.65 * exp(-heldLeadAge * 6.0)
                lead = (sin(leadPhase * 2.0 * .pi + chime) * 0.78 + sin(leadDetunePhase * 2.0 * .pi) * 0.22) * env * (leadLevel * 1.05)
            case 10: // Funky clavinet / city-pop synth brass lead
                let clav = (leadPhase < 0.18 ? 1.0 : -1.0) * 0.52 + sin(fmPhase * 2.0 * .pi) * 0.48
                lead = clav * env * (leadLevel * 1.02)
            case 11: // Sparkling music-box glockenspiel
                let glockEnv = min(1.0, heldLeadAge / 0.002) * exp(-heldLeadAge * max(3.5, leadDecay * 1.5))
                let glock = sin(leadPhase * 2.0 * .pi + sin(fmPhase * 4.0 * .pi) * 0.8 * exp(-heldLeadAge * 9.0))
                lead = glock * glockEnv * (leadLevel * 1.02)
            case 12: // Bright Future-Bass / Sunshine flute synth
                let flute = sin(leadPhase * 2.0 * .pi) * 0.58 + (leadPhase < 0.25 ? 1.0 : -1.0) * 0.42
                lead = flute * env * (leadLevel * 1.05)
            default:
                let pulse = (leadPhase < 0.30 ? 1.0 : -1.0) * 0.5 + (leadDetunePhase < 0.30 ? 1.0 : -1.0) * 0.5
                let warm = sin(leadPhase * 2.0 * .pi) * 0.6 + (4.0 * abs(leadPhase - 0.5) - 1.0) * 0.4
                let b = spec.leadBrightness
                lead = (pulse * b + warm * (1.0 - b)) * env * leadLevel
            }
        }

        // =========================================================================
        // 5. DRUMS & PERCUSSION — 8 COMPLETELY DIFFERENT GENRE KITS
        // =========================================================================
        var drums = 0.0
        var riserShimmer = 0.0

        if !isDropBreath && !isOutro {
            switch g {
            case 1: // LO-FI HIP-HOP / BOOM-BAP: dusty muffled kick + woody rimshot + lazy swung shaker
                let isKick = (section == 0 && barInSection >= 2 && step16 == 0)
                    || (section == 1 && (step16 == 0 || step16 == 7 || step16 == 10))
                    || (section == 2 && (step16 == 0 || step16 == 8))
                    || (isHook && (step16 == 0 || step16 == 7 || step16 == 10 || step16 == 15))
                    || (section == 4 && (step16 == 0 || step16 == 3 || step16 == 10))
                    || (section == 5 && barInSection >= 4 && step16 == 0)
                let isRim = (section == 1 || isHook || section == 4) && (step16 == 4 || step16 == 12)
                    || (section == 5 && barInSection < 4 && step16 == 8)
                let isHat = (section != 0 || barInSection >= 1) && (step16 % 2 == 0)

                if isKick {
                    let kFreq = 95.0 * exp(-local16T * 24.0) + 38.0
                    kickPhase = (kickPhase + kFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(kickPhase * 2.0 * .pi) * exp(-local16T * 16.0) * (isHook ? 0.23 : 0.19)
                }
                if isRim {
                    // Authentic woody boom-bap rimshot (pitched wood body + crisp knock)
                    let rFreq = 640.0 * exp(-local16T * 65.0) + 390.0
                    percPhase = (percPhase + rFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    let wood = sin(percPhase * 2.0 * .pi) * exp(-local16T * 52.0) * 0.13
                    let snap = nextNoise() * exp(-local16T * 75.0) * 0.055
                    drums += wood + snap
                }
                if isHat {
                    drums += nextNoise() * exp(-local16T * 52.0) * 0.022
                }

            case 2: // DEEP HOUSE / MELODIC EDM: 4-on-the-floor kick + handclap + sizzling off-beat open hat
                let isKick = (section == 0 && barInSection >= 2 && step16 % 4 == 0)
                    || (section == 1 && (step16 == 0 || step16 == 4 || step16 == 8 || step16 == 12))
                    || (section == 2 && step16 % 4 == 0)
                    || (isHook && step16 % 4 == 0)
                    || (section == 4 && step16 % 4 == 0)
                    || (section == 5 && barInSection >= 4 && step16 % 4 == 0)
                let isClap = (section == 1 || isHook || section == 4) && (step16 == 4 || step16 == 12)
                    || (section == 2 && barInSection == 2 && step16 % 2 == 0)
                    || (section == 2 && barInSection == 3 && step16 < 14)
                let isOpenHat = (isHook || section == 4 || section == 1) && (step16 == 2 || step16 == 6 || step16 == 10 || step16 == 14)
                let isCrash = isHook && barInSection == 0 && barLocalT < beatDur * 2.5

                if isKick {
                    let kFreq = 155.0 * exp(-local16T * 36.0) + 46.0
                    kickPhase = (kickPhase + kFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(kickPhase * 2.0 * .pi) * exp(-local16T * 22.0) * (isHook ? 0.25 : 0.21)
                }
                if isClap {
                    // Layered double-tap EDM handclap
                    let c1 = exp(-local16T * 30.0)
                    let c2 = (local16T > 0.011) ? exp(-(local16T - 0.011) * 26.0) : 0.0
                    let ramp = (section == 2 && barInSection >= 2) ? (0.55 + Double(step16) / 28.0) : 1.0
                    drums += nextNoise() * (c1 * 0.65 + c2 * 0.75) * 0.088 * ramp
                }
                if isOpenHat {
                    drums += nextNoise() * exp(-local16T * 17.0) * (isHook ? 0.044 : 0.030)
                }
                if isCrash {
                    riserShimmer += nextNoise() * exp(-barLocalT * 2.2) * 0.062
                }

            case 3: // FUNK / CITY-POP / NU-DISCO: tight disco kick + crisp snare with ghost notes + snappy hat barks
                let isKick = (section == 0 && barInSection >= 2 && step16 == 0)
                    || (section == 1 && (step16 == 0 || step16 == 6 || step16 == 8 || step16 == 14))
                    || (section == 2 && step16 % 4 == 0)
                    || (isHook && (step16 == 0 || step16 == 4 || step16 == 8 || step16 == 12))
                    || (section == 4 && (step16 == 0 || step16 == 3 || step16 == 10))
                    || (section == 5 && barInSection >= 4 && (step16 == 0 || step16 == 8))
                let isSnare = (section != 0 && section != 5) && (step16 == 4 || step16 == 12)
                    || (section == 2 && barInSection == 3 && step16 < 14 && step16 % 2 == 0)
                    || (section == 5 && step16 == 8)
                let isGhost = (isHook || section == 4) && (step16 == 7 || step16 == 15)
                let isOpenHat = (isHook || section == 4) && (step16 == 6 || step16 == 14)
                let isClosedHat = (section != 0 || barInSection >= 1) && !isOpenHat

                if isKick {
                    let kFreq = 140.0 * exp(-local16T * 34.0) + 48.0
                    kickPhase = (kickPhase + kFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(kickPhase * 2.0 * .pi) * exp(-local16T * 24.0) * 0.21
                }
                if isSnare {
                    let bodyF = 210.0 * exp(-local16T * 40.0) + 145.0
                    percPhase = (percPhase + bodyF * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(percPhase * 2.0 * .pi) * exp(-local16T * 28.0) * 0.08 + nextNoise() * exp(-local16T * 26.0) * 0.085
                } else if isGhost {
                    drums += nextNoise() * exp(-local16T * 45.0) * 0.038
                }
                if isOpenHat {
                    drums += nextNoise() * exp(-local16T * 19.0) * 0.042
                } else if isClosedHat {
                    drums += nextNoise() * exp(-local16T * 75.0) * ((step16 % 2 == 0) ? 0.036 : 0.022)
                }

            case 4: // TROPICAL / ISLAND CHILL POP: dembow kick + pitched wooden bongos + clave + maraca shaker
                let isKick = (section == 0 && barInSection >= 2 && step16 == 0)
                    || (section == 1 && (step16 == 0 || step16 == 10))
                    || (section == 2 && (step16 == 0 || step16 == 6 || step16 == 12))
                    || ((isHook || section == 4) && (step16 == 0 || step16 == 6 || step16 == 12))
                    || (section == 5 && barInSection >= 4 && (step16 == 0 || step16 == 6))
                let isHighBongo = (section != 0 && section != 5) && (step16 == 3 || step16 == 11)
                let isLowBongo = (isHook || section == 4) && (step16 == 6 || step16 == 14)
                let isClave = (section == 1 || isHook || section == 4) && (step16 == 0 || step16 == 3 || step16 == 6 || step16 == 10 || step16 == 12)
                let isShaker = (section != 0 || barInSection >= 1)

                if isKick {
                    let kFreq = 115.0 * exp(-local16T * 26.0) + 46.0
                    kickPhase = (kickPhase + kFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(kickPhase * 2.0 * .pi) * exp(-local16T * 19.0) * 0.20
                }
                if isHighBongo {
                    let bFreq = 440.0 * exp(-local16T * 38.0) + 310.0
                    percPhase = (percPhase + bFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(percPhase * 2.0 * .pi) * exp(-local16T * 26.0) * 0.135
                } else if isLowBongo {
                    let bFreq = 280.0 * exp(-local16T * 32.0) + 195.0
                    percPhase = (percPhase + bFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(percPhase * 2.0 * .pi) * exp(-local16T * 22.0) * 0.145
                }
                if isClave {
                    let claveWave = sin(time * 1480.0 * 2.0 * .pi) * exp(-local16T * 68.0) * 0.058
                    drums += claveWave
                }
                if isShaker {
                    let accent = (step16 % 4 == 2) ? 0.032 : 0.018
                    drums += nextNoise() * exp(-local16T * 45.0) * accent
                }

            case 5: // CHILL-TRAP / FUTURE BASS: half-time snap snare on beat 3 + booming 808 kick + rapid 32nd-note hi-hat rolls!
                let isKick = (section == 0 && barInSection >= 2 && step16 == 0)
                    || (section == 1 && (step16 == 0 || step16 == 10))
                    || (section == 2 && (step16 == 0 || step16 == 8))
                    || (isHook && (step16 == 0 || step16 == 6 || step16 == 10))
                    || (section == 4 && (step16 == 0 || step16 == 7 || step16 == 10))
                    || (section == 5 && barInSection >= 4 && step16 == 0)
                let isTrapSnare = (section != 0) && (step16 == 8) // signature half-time beat 3 snap!
                    || (section == 2 && barInSection == 3 && step16 < 14 && step16 % 2 == 0)
                let isRollStep = (isHook || section == 4) && (step16 == 3 || step16 == 11 || step16 == 14 || step16 == 15)
                let isHat = (section != 0 || barInSection >= 1) && (step16 % 2 == 0 || isRollStep)
                let isCrash = isHook && barInSection == 0 && barLocalT < beatDur * 2.5

                if isKick {
                    let kFreq = 128.0 * exp(-local16T * 28.0) + 40.0
                    kickPhase = (kickPhase + kFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(kickPhase * 2.0 * .pi) * exp(-local16T * 17.0) * 0.24
                }
                if isTrapSnare {
                    let snap = nextNoise() * exp(-local16T * 22.0) * 0.105
                    let body = sin(time * 215.0 * 2.0 * .pi) * exp(-local16T * 35.0) * 0.075
                    drums += snap + body
                }
                if isRollStep {
                    // Authentic rapid 32nd-note trap hi-hat roll (2 crisp strikes per 16th step!)
                    let subT = local16T.truncatingRemainder(dividingBy: sixteenthDur * 0.5)
                    drums += nextNoise() * exp(-subT * 95.0) * 0.036
                } else if isHat {
                    drums += nextNoise() * exp(-local16T * 78.0) * 0.028
                }
                if isCrash {
                    riserShimmer += nextNoise() * exp(-barLocalT * 2.2) * 0.058
                }

            case 6: // ACOUSTIC FOLK / FINGERPICKED HARP: warm wooden cajon tap & gentle shaker ONLY in Hook & Verse 2
                if isHook || section == 4 {
                    let isCajonBass = (step16 == 0 || step16 == 10)
                    let isCajonSlap = (step16 == 4 || step16 == 12)
                    let isBrush = (step16 % 2 == 0)
                    if isCajonBass {
                        let cFreq = 105.0 * exp(-local16T * 28.0) + 58.0
                        kickPhase = (kickPhase + cFreq * dt).truncatingRemainder(dividingBy: 1.0)
                        drums += sin(kickPhase * 2.0 * .pi) * exp(-local16T * 22.0) * 0.145
                    }
                    if isCajonSlap {
                        let sFreq = 320.0 * exp(-local16T * 45.0) + 210.0
                        percPhase = (percPhase + sFreq * dt).truncatingRemainder(dividingBy: 1.0)
                        drums += sin(percPhase * 2.0 * .pi) * exp(-local16T * 42.0) * 0.075 + nextNoise() * exp(-local16T * 60.0) * 0.032
                    }
                    if isBrush {
                        drums += nextNoise() * exp(-local16T * 48.0) * 0.016
                    }
                }

            case 7: // AMBIENT CINEMATIC / DREAM-POP: zero busy drums, only whisper-soft heartbeat sub in the Hook
                if isHook && step16 == 0 {
                    let hFreq = 66.0 * exp(-local16T * 14.0) + 36.0
                    kickPhase = (kickPhase + hFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(kickPhase * 2.0 * .pi) * exp(-local16T * 11.0) * 0.13
                }

            default: // 0: SYNTHWAVE / OUTRUN POP — punchy 80s Linn kick, big gated snare, 80s synth-tom fills
                let isKick = (section == 0 && barInSection >= 2 && step16 == 0)
                    || (section == 1 && (step16 == 0 || step16 == 10))
                    || (section == 2 && step16 % 4 == 0)
                    || (isHook && (step16 == 0 || step16 == 8 || step16 == 14))
                    || (section == 4 && (step16 == 0 || step16 == 3 || step16 == 10))
                    || (section == 5 && (barInSection < 4 ? (step16 == 0) : (step16 == 0 || step16 == 6 || step16 == 8 || step16 == 12)))
                let isTomFill = (barInSection == 3 || barInSection == 7) && (section == 1 || section == 3) && step16 >= 12
                let isSnare = !isTomFill && (
                    (section == 0 && barInSection == 3 && (step16 == 12 || step16 == 14 || step16 == 15))
                    || (section == 1 && (step16 == 4 || step16 == 12))
                    || (section == 2 && (barInSection == 3 ? (step16 < 14) : (barInSection == 2 ? (step16 % 2 == 0) : (step16 == 4 || step16 == 12))))
                    || ((isHook || section == 4) && (step16 == 4 || step16 == 12))
                    || (section == 5 && (barInSection < 4 ? (step16 == 8) : (step16 == 4 || step16 == 12)))
                )
                let isHat = (section != 0 || barInSection >= 1) && (step16 % 2 == 0)
                let isCrash = isHook && barInSection == 0 && barLocalT < beatDur * 2.5

                if isKick {
                    let kFreq = 140.0 * exp(-local16T * 30.0) + 45.0
                    kickPhase = (kickPhase + kFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(kickPhase * 2.0 * .pi) * exp(-local16T * 20.0) * (isHook ? 0.23 : 0.19)
                }
                if isTomFill {
                    // Classic descending 80s Simmons synth-tom fill!
                    let tomIndex = Double(step16 - 12) // 0, 1, 2, 3
                    let tFreq = (240.0 - tomIndex * 38.0) * exp(-local16T * 24.0) + (95.0 - tomIndex * 14.0)
                    percPhase = (percPhase + tFreq * dt).truncatingRemainder(dividingBy: 1.0)
                    drums += sin(percPhase * 2.0 * .pi) * exp(-local16T * 18.0) * 0.17
                } else if isSnare {
                    let buildRamp = (section == 2 && barInSection >= 2) ? (0.55 + Double(step16) / 28.0) : 1.0
                    drums += nextNoise() * exp(-local16T * 12.5) * 0.105 * buildRamp
                }
                if isHat {
                    drums += nextNoise() * exp(-local16T * 65.0) * 0.028
                }
                if isCrash {
                    riserShimmer += nextNoise() * exp(-barLocalT * 2.4) * 0.055
                }
            }
        }

        // Smooth shimmer riser on final 2 bars of Pre-Chorus & Bridge leading into the Hook
        if g != 6 && g != 7 && ((section == 2 && barInSection >= 2) || (section == 5 && barInSection >= 6)) {
            let rampBars = (section == 2) ? Double(barInSection - 2) : Double(barInSection - 6)
            let progress = min(1.0, (rampBars * barDur + barLocalT) / (barDur * 2.0))
            if !isDropBreath {
                riserShimmer += nextNoise() * (progress * progress) * 0.048
            }
        }

        // Atmospheric textures: midnight rain for Neon Rain (vp 1), cozy vinyl crackle for Lo-Fi Hip-Hop (g == 1)
        var atmosphere = riserShimmer
        if vp == 1 {
            let white = nextNoise()
            rainFilter += 0.16 * (white - rainFilter)
            atmosphere += (white - rainFilter) * 0.042
        } else if g == 1 {
            let n = nextNoise()
            let crackle = (abs(n) > 0.9960) ? (n * 0.15) : 0.0
            atmosphere += n * 0.011 + crackle
        }

        // Dynamic filter arc across the 7 sections
        let sectionCutoffBoost: Double
        switch section {
        case 0: sectionCutoffBoost = -0.025
        case 1: sectionCutoffBoost = 0.005
        case 2: sectionCutoffBoost = 0.015 + Double(barInSection) * 0.012
        case 3: sectionCutoffBoost = 0.058
        case 4: sectionCutoffBoost = 0.022
        case 5: sectionCutoffBoost = (barInSection < 4) ? -0.020 : (0.010 + Double(barInSection - 4) * 0.010)
        default: sectionCutoffBoost = isOutro ? -0.030 : 0.068
        }

        let cutoff = max(0.062, min(0.38, spec.filterCutoff + sectionCutoffBoost))
        lpLead += min(0.44, cutoff * 1.72) * (lead - lpLead)
        lpPad  += min(0.30, cutoff * 1.20) * ((pad + atmosphere * 0.55) - lpPad)
        lpArp  += min(0.46, cutoff * 1.92) * ((arp + atmosphere * 0.45) - lpArp)
        lpBass += min(0.38, cutoff * 1.58) * ((bass + drums) - lpBass)
        return SpatialStemFrame(
            lead: Float(tanh(lpLead * 1.45) * 0.85),
            padLeft: Float(tanh(lpPad * 1.55) * 0.85),
            arpRight: Float(tanh(lpArp * 1.55) * 0.85),
            bassRhythm: Float(tanh(lpBass * 1.35) * 0.85)
        )
    }

    // 8 Classic Tracks Rebuilt Across Distinct Genres, Keys, Tempos & Singing Legato Melodies (-1 = sustain)
    private static let songLofi8Bit = RetroSongSpec(
        bpm: 76,
        verseRoots:  [41, 38, 46, 48], // Fmaj9 - Dm9 - Bbmaj7 - C9 (warm cozy jazz lo-fi)
        chorusRoots: [46, 48, 41, 38],
        bridgeRoots: [43, 48, 45, 38],
        verseQuality:  [[0, 4, 7, 14], [0, 3, 7, 14], [0, 4, 7, 11], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 14], [0, 3, 7, 14]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 14]],
        verseMelody:  [69, -1, 72, 74, -1, 0, 72, 69, 65, -1, 69, 72, 70, -1, 0, 0],
        chorusMelody: [77, -1, 74, 72, 74, -1, 77, 0, 72, -1, 74, 72, 69, -1, 65, 0],
        arpStyle: 2, drumStyle: 1, filterCutoff: 0.11, leadBrightness: 0.25, voiceProfile: 7, genreStyle: 1
    )

    private static let songPixelForest = RetroSongSpec(
        bpm: 90,
        verseRoots:  [45, 40, 42, 38], // Aadd9 - E - F#m7 - Dadd9 (warm acoustic folk)
        chorusRoots: [38, 40, 45, 42],
        bridgeRoots: [42, 38, 45, 40],
        verseQuality:  [[0, 2, 4, 7], [0, 4, 7, 12], [0, 3, 7, 10], [0, 2, 4, 7]],
        chorusQuality: [[0, 2, 4, 7], [0, 4, 7, 12], [0, 2, 4, 7], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 2, 4, 7], [0, 2, 4, 7], [0, 4, 7, 12]],
        verseMelody:  [73, 76, 81, -1, 76, 73, 71, 0, 69, 71, 73, -1, 71, 68, 64, 0],
        chorusMelody: [81, -1, 80, 76, 74, -1, 76, 0, 73, 74, 76, 81, 76, -1, 73, 0],
        arpStyle: 1, drumStyle: 0, filterCutoff: 0.14, leadBrightness: 0.34, voiceProfile: 5, genreStyle: 6
    )

    private static let songArcadeSynth = RetroSongSpec(
        bpm: 94,
        verseRoots:  [42, 38, 45, 40], // F#m9 - Dmaj7 - A - E (dark chill-trap / future bass)
        chorusRoots: [38, 40, 42, 45],
        bridgeRoots: [47, 38, 40, 42],
        verseQuality:  [[0, 3, 7, 14], [0, 4, 7, 11], [0, 2, 7, 12], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 14], [0, 2, 7, 12]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 14]],
        verseMelody:  [69, -1, 73, 76, -1, 73, 71, 0, 68, -1, 69, 73, 71, -1, 66, 0],
        chorusMelody: [78, -1, 76, 73, 76, 81, -1, 0, 73, 74, 76, 73, 71, -1, 69, 0],
        arpStyle: 2, drumStyle: 2, filterCutoff: 0.145, leadBrightness: 0.44, voiceProfile: 0, genreStyle: 5
    )

    private static let songGameBoyCalm = RetroSongSpec(
        bpm: 72,
        verseRoots:  [48, 45, 41, 43], // Cadd9 - Am9 - Fmaj7 - Gsus2 (weightless ambient lullaby)
        chorusRoots: [41, 48, 43, 45],
        bridgeRoots: [45, 41, 43, 48],
        verseQuality:  [[0, 2, 4, 7], [0, 3, 7, 14], [0, 4, 7, 11], [0, 2, 7, 12]],
        chorusQuality: [[0, 4, 7, 11], [0, 2, 4, 7], [0, 2, 7, 12], [0, 3, 7, 14]],
        bridgeQuality: [[0, 3, 7, 14], [0, 4, 7, 11], [0, 2, 7, 12], [0, 2, 4, 7]],
        verseMelody:  [79, -1, -1, 76, 72, -1, 74, 0, 72, -1, 76, 79, 76, -1, 0, 0],
        chorusMelody: [84, -1, 81, 79, -1, 76, 74, 0, 76, -1, 79, 81, 76, -1, 72, 0],
        arpStyle: 1, drumStyle: 0, filterCutoff: 0.115, leadBrightness: 0.26, voiceProfile: 11, genreStyle: 7
    )

    private static let songMoodBoost = RetroSongSpec(
        bpm: 106,
        verseRoots:  [43, 40, 48, 50], // Gmaj9 - Em9 - Cadd9 - D (sunny future bass bounce)
        chorusRoots: [48, 50, 43, 40],
        bridgeRoots: [45, 48, 50, 43],
        verseQuality:  [[0, 4, 7, 14], [0, 3, 7, 14], [0, 2, 4, 7], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 14], [0, 3, 7, 14]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 14]],
        verseMelody:  [71, 74, 79, -1, 76, 74, 71, 0, 72, 74, 76, 79, -1, 74, 71, 0],
        chorusMelody: [83, -1, 81, 79, 76, -1, 83, 0, 79, 76, 74, 79, -1, 74, 71, 0],
        arpStyle: 1, drumStyle: 2, filterCutoff: 0.175, leadBrightness: 0.46, voiceProfile: 12, genreStyle: 5
    )

    private static let songMotivation = RetroSongSpec(
        bpm: 126,
        verseRoots:  [38, 45, 47, 43], // D - A - Bm7 - G (driving deep-house / melodic EDM anthem)
        chorusRoots: [43, 45, 47, 50],
        bridgeRoots: [47, 43, 38, 45],
        verseQuality:  [[0, 4, 7, 12], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 11]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 12]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        verseMelody:  [69, -1, 74, 73, 69, -1, 71, 0, 69, 73, 76, -1, 74, 73, 69, 0],
        chorusMelody: [81, -1, 78, 76, 78, -1, 81, 0, 74, 76, 78, -1, 73, -1, 74, 0],
        arpStyle: 0, drumStyle: 3, filterCutoff: 0.175, leadBrightness: 0.54, voiceProfile: 0, genreStyle: 2
    )

    private static let songUpbeat = RetroSongSpec(
        bpm: 120,
        verseRoots:  [41, 43, 45, 48], // Fmaj7 - Gm7 - Am7 - C9 (funky nu-disco pop)
        chorusRoots: [41, 48, 43, 45],
        bridgeRoots: [38, 41, 43, 48],
        verseQuality:  [[0, 4, 7, 11], [0, 3, 7, 10], [0, 3, 7, 10], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 3, 7, 10], [0, 4, 7, 10]],
        verseMelody:  [69, 72, 74, 0, 77, 74, 72, 69, 70, 0, 72, 77, 76, 74, 72, 0],
        chorusMelody: [81, -1, 79, 77, 74, 79, 81, 0, 77, 74, 72, 76, 77, -1, 0, 0],
        arpStyle: 2, drumStyle: 4, filterCutoff: 0.18, leadBrightness: 0.48, voiceProfile: 10, genreStyle: 3
    )

    private static let songNightDrive = RetroSongSpec(
        bpm: 112,
        verseRoots:  [45, 41, 48, 43], // Am - Fmaj7 - C - G (classic 80s OutRun Synthwave)
        chorusRoots: [41, 43, 45, 48],
        bridgeRoots: [38, 41, 45, 43],
        verseQuality:  [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 12]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 3, 7, 10], [0, 4, 7, 10]],
        verseMelody:  [72, -1, 76, 74, 72, -1, 69, 0, 65, 69, 72, -1, 71, 67, 64, 0],
        chorusMelody: [79, -1, 76, 74, 76, -1, 72, 0, 74, 76, 79, 81, -1, 79, 76, 0],
        arpStyle: 0, drumStyle: 2, filterCutoff: 0.15, leadBrightness: 0.46, voiceProfile: 0, genreStyle: 0
    )

    // 14 Multi-Section Signature Songs Across All 8 Genres
    private static let songMidnightHighway = RetroSongSpec(
        bpm: 124,
        verseRoots:  [37, 45, 40, 47], // C#m - A - E - B (fast nocturnal OutRun Synthwave)
        chorusRoots: [45, 47, 37, 40],
        bridgeRoots: [42, 45, 47, 44],
        verseQuality:  [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 12]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10]],
        verseMelody:  [73, -1, 76, 75, 73, -1, 68, 0, 69, 71, 73, -1, 71, 68, 66, 0],
        chorusMelody: [80, -1, 78, 76, 80, 83, -1, 0, 76, 78, 80, 76, 75, -1, 73, 0],
        arpStyle: 0, drumStyle: 2, filterCutoff: 0.145, leadBrightness: 0.50, voiceProfile: 0, genreStyle: 0
    )

    private static let songNeonRain = RetroSongSpec(
        bpm: 78,
        verseRoots:  [38, 46, 41, 45], // Dm9 - Bbmaj7 - Fmaj9 - Am7 (moody rainy Lo-Fi Hip-Hop)
        chorusRoots: [46, 48, 50, 45],
        bridgeRoots: [43, 46, 38, 45],
        verseQuality:  [[0, 3, 7, 14], [0, 4, 7, 11], [0, 4, 7, 14], [0, 3, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 14], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 3, 7, 14], [0, 3, 7, 10]],
        verseMelody:  [69, -1, 65, 67, -1, 0, 65, 62, 65, -1, 69, 67, -1, 0, 64, 0],
        chorusMelody: [74, -1, 72, 69, -1, 70, 69, 0, 65, -1, 69, 72, 69, -1, 67, 0],
        arpStyle: 3, drumStyle: 1, filterCutoff: 0.115, leadBrightness: 0.34, voiceProfile: 1, genreStyle: 1
    )

    private static let songTokyo1988 = RetroSongSpec(
        bpm: 116,
        verseRoots:  [46, 48, 45, 50], // Bbmaj7 - C9 - Am7 - Dm9 (1980s Tokyo Funk / City-Pop)
        chorusRoots: [46, 48, 41, 45],
        bridgeRoots: [43, 48, 45, 50],
        verseQuality:  [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 14]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 14]],
        verseMelody:  [69, 72, 74, -1, 72, 69, 67, 0, 65, 69, 72, -1, 69, 67, 65, 0],
        chorusMelody: [77, -1, 76, 74, 72, 74, 77, 0, 74, 72, 69, 74, 76, -1, 72, 0],
        arpStyle: 2, drumStyle: 4, filterCutoff: 0.165, leadBrightness: 0.46, voiceProfile: 2, genreStyle: 3
    )

    private static let songStarlightCruise = RetroSongSpec(
        bpm: 74,
        verseRoots:  [40, 48, 43, 47], // Em9 - Cmaj9 - Gmaj7 - Bm7 (weightless cosmic Ambient Dream-Pop)
        chorusRoots: [48, 50, 40, 43],
        bridgeRoots: [45, 48, 43, 47],
        verseQuality:  [[0, 3, 7, 14], [0, 4, 7, 14], [0, 4, 7, 11], [0, 3, 7, 10]],
        chorusQuality: [[0, 4, 7, 14], [0, 2, 7, 12], [0, 3, 7, 14], [0, 4, 7, 11]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 14], [0, 4, 7, 11], [0, 3, 7, 10]],
        verseMelody:  [71, -1, -1, 74, 76, -1, 71, 0, 67, -1, 71, -1, 69, -1, 64, 0],
        chorusMelody: [79, -1, -1, 78, 76, -1, 71, 0, 72, -1, 76, 79, 78, -1, 74, 0],
        arpStyle: 1, drumStyle: 0, filterCutoff: 0.12, leadBrightness: 0.28, voiceProfile: 3, genreStyle: 7
    )

    private static let songTurboFocus = RetroSongSpec(
        bpm: 132,
        verseRoots:  [36, 44, 46, 43], // Cm - Abmaj7 - Bb - Gm (high-speed 132 BPM Deep House / Tech-House)
        chorusRoots: [44, 46, 48, 43],
        bridgeRoots: [41, 44, 46, 43],
        verseQuality:  [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10]],
        verseMelody:  [67, 70, 72, -1, 75, 74, 72, 70, 67, 0, 70, 72, 70, 67, 65, 0],
        chorusMelody: [79, -1, 77, 75, 79, -1, 82, 0, 75, 77, 79, -1, 74, -1, 72, 0],
        arpStyle: 0, drumStyle: 3, filterCutoff: 0.17, leadBrightness: 0.58, voiceProfile: 0, genreStyle: 2
    )

    private static let songSunriseSprint = RetroSongSpec(
        bpm: 102,
        verseRoots:  [43, 40, 48, 50], // G - Em9 - Cmaj7 - D (euphoric Future Bass / Chill-Trap anthem)
        chorusRoots: [48, 50, 43, 40],
        bridgeRoots: [45, 48, 50, 43],
        verseQuality:  [[0, 2, 4, 7], [0, 3, 7, 14], [0, 4, 7, 11], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 2, 4, 7], [0, 3, 7, 14]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 2, 4, 7]],
        verseMelody:  [67, 71, 74, -1, 76, 74, 71, 0, 72, 74, 76, -1, 74, 71, 69, 0],
        chorusMelody: [79, -1, 78, 74, 76, -1, 79, 0, 74, 76, 79, 83, -1, 81, 74, 0],
        arpStyle: 1, drumStyle: 2, filterCutoff: 0.165, leadBrightness: 0.45, voiceProfile: 5, genreStyle: 5
    )

    private static let songBossMode = RetroSongSpec(
        bpm: 128,
        verseRoots:  [42, 38, 45, 40], // F#m - D - A - E (gritty cyberpunk Acid-House)
        chorusRoots: [38, 40, 42, 45],
        bridgeRoots: [47, 38, 40, 42],
        verseQuality:  [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 12]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10]],
        verseMelody:  [66, -1, 69, 73, 71, 69, 68, 0, 66, 68, 69, -1, 73, 71, 68, 0],
        chorusMelody: [78, 76, 73, -1, 74, 76, 73, 0, 69, 71, 73, 78, -1, 76, 73, 0],
        arpStyle: 0, drumStyle: 3, filterCutoff: 0.175, leadBrightness: 0.56, voiceProfile: 4, genreStyle: 2
    )

    private static let songSunsetCoast = RetroSongSpec(
        bpm: 104,
        verseRoots:  [38, 47, 43, 45], // Dmaj7 - Bm7 - Gmaj7 - A9 (sunny Tropical Island Steel-Drum Pop)
        chorusRoots: [43, 45, 38, 47],
        bridgeRoots: [40, 43, 45, 38],
        verseQuality:  [[0, 4, 7, 11], [0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11]],
        verseMelody:  [74, -1, 78, 81, 78, 76, 74, 0, 71, 74, 76, -1, 74, 71, 69, 0],
        chorusMelody: [81, 83, 81, 78, 76, 78, 74, -1, 76, 78, 81, 78, 76, -1, 74, 0],
        arpStyle: 2, drumStyle: 4, filterCutoff: 0.17, leadBrightness: 0.38, voiceProfile: 6, genreStyle: 4
    )

    private static let songCoffeePixels = RetroSongSpec(
        bpm: 84,
        verseRoots:  [39, 48, 44, 46], // Ebmaj9 - Cm9 - Abmaj7 - Bb9 (cozy cafe jazz Lo-Fi Hip-Hop)
        chorusRoots: [44, 46, 43, 48],
        bridgeRoots: [41, 46, 39, 48],
        verseQuality:  [[0, 4, 7, 14], [0, 3, 7, 14], [0, 4, 7, 11], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 14]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 10], [0, 4, 7, 14], [0, 3, 7, 14]],
        verseMelody:  [70, 74, 75, -1, 74, 70, 67, 0, 68, 70, 72, -1, 70, 67, 65, 0],
        chorusMelody: [79, -1, 77, 75, -1, 74, 70, 0, 72, 74, 75, 77, -1, 75, 70, 0],
        arpStyle: 2, drumStyle: 1, filterCutoff: 0.12, leadBrightness: 0.28, voiceProfile: 7, genreStyle: 1
    )

    private static let songGoldenMorning = RetroSongSpec(
        bpm: 100,
        verseRoots:  [40, 42, 44, 47], // Emaj7 - F#m7 - G#m7 - B9 (warm Tropical Island Soul Morning)
        chorusRoots: [45, 47, 44, 37],
        bridgeRoots: [37, 45, 47, 40],
        verseQuality:  [[0, 4, 7, 11], [0, 3, 7, 10], [0, 3, 7, 10], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11]],
        verseMelody:  [71, 73, 76, -1, 75, 71, 68, 0, 69, 71, 73, 76, -1, 75, 71, 0],
        chorusMelody: [80, -1, 78, 76, 78, 80, 83, -1, 78, 76, 73, 78, 76, -1, 71, 0],
        arpStyle: 1, drumStyle: 2, filterCutoff: 0.165, leadBrightness: 0.40, voiceProfile: 9, genreStyle: 4
    )

    private static let songStarlightBounce = RetroSongSpec(
        bpm: 118,
        verseRoots:  [44, 46, 48, 37], // Abmaj7 - Bbm7 - Cm7 - Dbmaj7 (slap-bass Funk / Nu-Disco)
        chorusRoots: [37, 39, 48, 41],
        bridgeRoots: [46, 39, 44, 48],
        verseQuality:  [[0, 4, 7, 11], [0, 3, 7, 10], [0, 3, 7, 10], [0, 4, 7, 11]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 10], [0, 4, 7, 11], [0, 3, 7, 10]],
        verseMelody:  [72, 75, 77, 0, 75, 72, 70, 72, 73, 0, 75, 77, 75, 72, 68, 0],
        chorusMelody: [80, 77, 75, 80, 82, -1, 80, 77, 75, 77, 80, 84, 82, -1, 80, 0],
        arpStyle: 2, drumStyle: 4, filterCutoff: 0.175, leadBrightness: 0.50, voiceProfile: 10, genreStyle: 3
    )

    private static let songCloudNine = RetroSongSpec(
        bpm: 98,
        verseRoots:  [46, 48, 50, 41], // Bbadd9 - Csus2 - Dm7 - Fadd9 (breezy Acoustic Folk / Fingerpicked Harp)
        chorusRoots: [46, 48, 45, 50],
        bridgeRoots: [43, 48, 41, 46],
        verseQuality:  [[0, 2, 4, 7], [0, 2, 7, 12], [0, 3, 7, 10], [0, 2, 4, 7]],
        chorusQuality: [[0, 2, 4, 7], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 10], [0, 2, 4, 7], [0, 2, 4, 7]],
        verseMelody:  [74, -1, 77, 79, 77, 74, 72, 0, 70, 72, 74, 77, -1, 74, 72, 0],
        chorusMelody: [81, -1, 79, 77, 79, 81, 84, -1, 79, 77, 74, 77, 79, -1, 77, 0],
        arpStyle: 1, drumStyle: 1, filterCutoff: 0.145, leadBrightness: 0.34, voiceProfile: 11, genreStyle: 6
    )

    private static let songArcadeJoy = RetroSongSpec(
        bpm: 110,
        verseRoots:  [48, 43, 45, 41], // Cmaj9 - G - Am7 - Fmaj7 (joyful celebratory Future Bass)
        chorusRoots: [41, 43, 48, 45],
        bridgeRoots: [38, 43, 45, 48],
        verseQuality:  [[0, 4, 7, 14], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 11]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 14], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 14]],
        verseMelody:  [72, 76, 79, -1, 81, 79, 76, 74, 72, 0, 74, 76, 79, 76, 74, 0],
        chorusMelody: [84, -1, 83, 79, 81, 84, 86, -1, 83, 81, 79, 84, -1, 81, 79, 0],
        arpStyle: 0, drumStyle: 2, filterCutoff: 0.185, leadBrightness: 0.48, voiceProfile: 12, genreStyle: 5
    )

    private static let songVelvetHorizon = RetroSongSpec(
        bpm: 68,
        verseRoots:  [37, 44, 46, 41], // Dbmaj9 - Abadd9 - Bbm9 - Fm7 (deep ultra-slow Ambient Cinematic)
        chorusRoots: [42, 44, 46, 37],
        bridgeRoots: [39, 42, 46, 44],
        verseQuality:  [[0, 4, 7, 14], [0, 2, 4, 7], [0, 3, 7, 14], [0, 3, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 2, 4, 7], [0, 3, 7, 14], [0, 4, 7, 14]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 3, 7, 14], [0, 2, 4, 7]],
        verseMelody:  [73, -1, -1, 77, 75, -1, 72, 0, 68, -1, 72, 73, -1, 0, 0, 0],
        chorusMelody: [80, -1, -1, 77, 75, -1, 73, 0, 72, -1, 75, 77, -1, 73, 0, 0],
        arpStyle: 3, drumStyle: 0, filterCutoff: 0.095, leadBrightness: 0.18, voiceProfile: 8, genreStyle: 7
    )

    // 10 Christian Retro Worship Instrumentals + 3 Christmas Season Retro Instrumentals
    private static let songAmazingGrace = RetroSongSpec(
        bpm: 84,
        verseRoots:  [43, 48, 43, 50],
        chorusRoots: [43, 40, 48, 50],
        bridgeRoots: [48, 43, 40, 50],
        verseQuality:  [[0, 4, 7, 12], [0, 4, 7, 12], [0, 4, 7, 12], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 12], [0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10]],
        bridgeQuality: [[0, 4, 7, 11], [0, 4, 7, 12], [0, 3, 7, 10], [0, 4, 7, 10]],
        verseMelody:  [62, 67, 0, 71, 67, 71, 0, 69, 67, 0, 64, 62, 0, 67, 0, 0],
        chorusMelody: [71, 74, 0, 74, 71, 74, 0, 71, 67, 0, 69, 67, 0, 0, 0, 0],
        arpStyle: 3, drumStyle: 0, filterCutoff: 0.11, leadBrightness: 0.24, voiceProfile: 8
    )

    private static let songStillWaters = RetroSongSpec(
        bpm: 76,
        verseRoots:  [41, 48, 45, 43],
        chorusRoots: [46, 48, 41, 45],
        bridgeRoots: [38, 46, 48, 41],
        verseQuality:  [[0, 4, 7, 11], [0, 4, 7, 12], [0, 3, 7, 10], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11]],
        verseMelody:  [69, 0, 72, 74, 72, 0, 69, 0, 65, 67, 69, 0, 67, 0, 65, 0],
        chorusMelody: [77, 0, 76, 72, 74, 0, 72, 0, 69, 72, 74, 72, 69, 0, 0, 0],
        arpStyle: 1, drumStyle: 0, filterCutoff: 0.10, leadBrightness: 0.20, voiceProfile: 3
    )

    private static let songBeThouMyVision = RetroSongSpec(
        bpm: 92,
        verseRoots:  [38, 43, 45, 38],
        chorusRoots: [43, 38, 47, 45],
        bridgeRoots: [47, 43, 38, 45],
        verseQuality:  [[0, 4, 7, 12], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 12]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 12], [0, 3, 7, 10], [0, 4, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        verseMelody:  [62, 62, 64, 62, 59, 57, 0, 62, 66, 69, 71, 69, 66, 64, 0, 0],
        chorusMelody: [69, 71, 74, 73, 71, 69, 66, 62, 64, 66, 69, 66, 64, 62, 0, 0],
        arpStyle: 2, drumStyle: 0, filterCutoff: 0.12, leadBrightness: 0.26, voiceProfile: 5
    )

    private static let songHowGreatThouArt = RetroSongSpec(
        bpm: 82,
        verseRoots:  [48, 41, 48, 43],
        chorusRoots: [48, 41, 45, 43],
        bridgeRoots: [41, 48, 43, 48],
        verseQuality:  [[0, 4, 7, 12], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 12], [0, 4, 7, 11], [0, 3, 7, 10], [0, 4, 7, 10]],
        bridgeQuality: [[0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10], [0, 4, 7, 12]],
        verseMelody:  [67, 67, 67, 64, 67, 69, 69, 65, 69, 67, 0, 64, 62, 60, 0, 0],
        chorusMelody: [72, 72, 71, 69, 67, 69, 65, 69, 67, 64, 62, 60, 0, 0, 0, 0],
        arpStyle: 3, drumStyle: 1, filterCutoff: 0.12, leadBrightness: 0.30, voiceProfile: 9
    )

    private static let songLivingHope = RetroSongSpec(
        bpm: 96,
        verseRoots:  [48, 43, 45, 41],
        chorusRoots: [41, 48, 43, 45],
        bridgeRoots: [45, 41, 48, 43],
        verseQuality:  [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 11]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 11], [0, 4, 7, 10]],
        verseMelody:  [72, 0, 74, 76, 74, 72, 67, 0, 69, 72, 74, 0, 72, 0, 69, 0],
        chorusMelody: [79, 0, 76, 74, 76, 79, 76, 0, 72, 74, 76, 74, 72, 0, 0, 0],
        arpStyle: 1, drumStyle: 1, filterCutoff: 0.13, leadBrightness: 0.32, voiceProfile: 7
    )

    private static let songGraceAndPeace = RetroSongSpec(
        bpm: 78,
        verseRoots:  [43, 40, 48, 50],
        chorusRoots: [48, 50, 43, 40],
        bridgeRoots: [45, 48, 50, 43],
        verseQuality:  [[0, 4, 7, 11], [0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11]],
        verseMelody:  [71, 0, 74, 71, 67, 0, 69, 0, 72, 71, 69, 0, 67, 0, 0, 0],
        chorusMelody: [79, 0, 76, 74, 71, 0, 74, 0, 72, 74, 76, 74, 71, 0, 0, 0],
        arpStyle: 1, drumStyle: 0, filterCutoff: 0.11, leadBrightness: 0.24, voiceProfile: 11
    )

    private static let songMorningMercies = RetroSongSpec(
        bpm: 102,
        verseRoots:  [41, 46, 48, 41],
        chorusRoots: [46, 48, 45, 38],
        bridgeRoots: [38, 46, 48, 41],
        verseQuality:  [[0, 4, 7, 11], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 11]],
        verseMelody:  [69, 72, 74, 0, 72, 69, 65, 0, 67, 69, 72, 0, 69, 67, 65, 0],
        chorusMelody: [77, 0, 76, 74, 72, 74, 77, 0, 74, 72, 69, 72, 69, 0, 0, 0],
        arpStyle: 2, drumStyle: 1, filterCutoff: 0.14, leadBrightness: 0.34, voiceProfile: 5
    )

    private static let songCornerstone = RetroSongSpec(
        bpm: 88,
        verseRoots:  [48, 45, 41, 43],
        chorusRoots: [41, 45, 43, 48],
        bridgeRoots: [41, 43, 45, 48],
        verseQuality:  [[0, 4, 7, 12], [0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 3, 7, 10], [0, 4, 7, 10], [0, 4, 7, 12]],
        bridgeQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 12]],
        verseMelody:  [72, 0, 72, 71, 69, 0, 67, 0, 65, 67, 69, 0, 67, 0, 64, 0],
        chorusMelody: [76, 79, 79, 0, 76, 74, 72, 0, 74, 76, 74, 72, 72, 0, 0, 0],
        arpStyle: 3, drumStyle: 1, filterCutoff: 0.12, leadBrightness: 0.28, voiceProfile: 1
    )

    private static let songJehovahJireh = RetroSongSpec(
        bpm: 106,
        verseRoots:  [39, 44, 46, 48],
        chorusRoots: [44, 46, 43, 48],
        bridgeRoots: [41, 46, 39, 44],
        verseQuality:  [[0, 4, 7, 11], [0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 10], [0, 3, 7, 10], [0, 3, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 10], [0, 4, 7, 11], [0, 4, 7, 11]],
        verseMelody:  [70, 72, 75, 0, 74, 70, 67, 0, 68, 70, 72, 75, 74, 0, 70, 0],
        chorusMelody: [79, 0, 77, 75, 74, 75, 79, 0, 75, 74, 72, 75, 74, 0, 70, 0],
        arpStyle: 2, drumStyle: 2, filterCutoff: 0.15, leadBrightness: 0.38, voiceProfile: 9
    )

    private static let songQuietSanctuary = RetroSongSpec(
        bpm: 72,
        verseRoots:  [41, 48, 43, 45],
        chorusRoots: [46, 41, 48, 43],
        bridgeRoots: [38, 41, 48, 43],
        verseQuality:  [[0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10], [0, 3, 7, 10]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        verseMelody:  [69, 0, 0, 72, 0, 71, 67, 0, 65, 0, 69, 0, 67, 0, 0, 0],
        chorusMelody: [74, 0, 72, 0, 69, 0, 72, 0, 71, 0, 67, 0, 69, 0, 0, 0],
        arpStyle: 3, drumStyle: 0, filterCutoff: 0.09, leadBrightness: 0.18, voiceProfile: 3
    )

    // 3 Christmas Season Retro Instrumentals
    private static let songSilentNight = RetroSongSpec(
        bpm: 76,
        verseRoots:  [48, 48, 43, 48],
        chorusRoots: [41, 48, 43, 48],
        bridgeRoots: [41, 48, 43, 45],
        verseQuality:  [[0, 4, 7, 12], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 12]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10], [0, 4, 7, 12]],
        bridgeQuality: [[0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10], [0, 3, 7, 10]],
        verseMelody:  [67, 69, 67, 64, 0, 67, 69, 67, 64, 0, 74, 0, 74, 71, 0, 72],
        chorusMelody: [69, 0, 69, 72, 71, 69, 67, 69, 67, 64, 0, 74, 77, 74, 71, 72],
        arpStyle: 1, drumStyle: 0, filterCutoff: 0.12, leadBrightness: 0.26, voiceProfile: 11
    )

    private static let songOHolyNight = RetroSongSpec(
        bpm: 80,
        verseRoots:  [48, 41, 48, 43],
        chorusRoots: [45, 40, 41, 48],
        bridgeRoots: [43, 48, 41, 43],
        verseQuality:  [[0, 4, 7, 12], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        chorusQuality: [[0, 3, 7, 10], [0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 12]],
        bridgeQuality: [[0, 4, 7, 10], [0, 4, 7, 12], [0, 4, 7, 11], [0, 4, 7, 10]],
        verseMelody:  [64, 0, 64, 64, 67, 0, 67, 69, 69, 65, 69, 72, 0, 67, 0, 0],
        chorusMelody: [72, 0, 74, 71, 72, 76, 74, 0, 72, 71, 69, 67, 72, 0, 0, 0],
        arpStyle: 3, drumStyle: 0, filterCutoff: 0.115, leadBrightness: 0.28, voiceProfile: 8
    )

    private static let songWinterBethlehem = RetroSongSpec(
        bpm: 98,
        verseRoots:  [43, 48, 50, 43],
        chorusRoots: [48, 43, 45, 50],
        bridgeRoots: [40, 48, 43, 50],
        verseQuality:  [[0, 4, 7, 11], [0, 4, 7, 11], [0, 4, 7, 10], [0, 4, 7, 12]],
        chorusQuality: [[0, 4, 7, 11], [0, 4, 7, 12], [0, 3, 7, 10], [0, 4, 7, 10]],
        bridgeQuality: [[0, 3, 7, 10], [0, 4, 7, 11], [0, 4, 7, 12], [0, 4, 7, 10]],
        verseMelody:  [74, 71, 67, 71, 74, 79, 78, 74, 72, 71, 69, 71, 67, 0, 0, 0],
        chorusMelody: [79, 78, 76, 74, 76, 74, 71, 67, 69, 71, 72, 74, 71, 67, 0, 0],
        arpStyle: 1, drumStyle: 1, filterCutoff: 0.15, leadBrightness: 0.36, voiceProfile: 11
    )

    // Original 8 Tracks
    private func renderLofi8Bit(dt: Double) -> Double {
        let bpm = 72.0
        let beatDur = 60.0 / bpm
        let barDur = beatDur * 4.0
        let totalCycle = barDur * 4.0
        let t = time.truncatingRemainder(dividingBy: totalCycle)
        let bar = Int(t / barDur) % 4
        let beatInBar = (t.truncatingRemainder(dividingBy: barDur)) / beatDur
        let localBeat = beatInBar.truncatingRemainder(dividingBy: 1.0)

        let chords: [(Double, Double, Double, Double)] = [
            (130.81, 261.63, 329.63, 493.88),
            (110.00, 220.00, 261.63, 392.00),
            (87.31,  174.61, 220.00, 329.63),
            (98.00,  196.00, 246.94, 329.63)
        ]
        let c = chords[bar]

        bassPhase = (bassPhase + c.0 * dt).truncatingRemainder(dividingBy: 1.0)
        let bassTri = 4.0 * abs(bassPhase - 0.5) - 1.0
        let bassEnv = exp(-localBeat * 2.2) * (Int(beatInBar) % 2 == 0 ? 1.0 : 0.45)

        chordPhase1 = (chordPhase1 + c.1 * dt).truncatingRemainder(dividingBy: 1.0)
        chordPhase2 = (chordPhase2 + c.2 * dt).truncatingRemainder(dividingBy: 1.0)
        chordPhase3 = (chordPhase3 + c.3 * dt).truncatingRemainder(dividingBy: 1.0)
        let sq1 = chordPhase1 < 0.35 ? 1.0 : -1.0
        let sq2 = chordPhase2 < 0.35 ? 1.0 : -1.0
        let sq3 = chordPhase3 < 0.35 ? 1.0 : -1.0
        let chordEnv = min(1.0, (t.truncatingRemainder(dividingBy: barDur)) / 0.12) * exp(-(t.truncatingRemainder(dividingBy: barDur)) * 0.45)

        let dust = nextNoise() * 0.012
        let raw = (bassTri * bassEnv * 0.28) + ((sq1 + sq2 + sq3) * 0.065 * chordEnv) + dust
        lpFilter += 0.075 * (raw - lpFilter)
        lpFilter2 += 0.075 * (lpFilter - lpFilter2)
        return lpFilter2 * 1.45
    }

    private func renderPixelForest(dt: Double) -> Double {
        let stepDur = 0.38
        let pattern: [Double] = [
            261.63, 329.63, 392.00, 523.25, 392.00, 329.63,
            293.66, 392.00, 440.00, 587.33, 440.00, 392.00,
            220.00, 261.63, 329.63, 440.00, 329.63, 261.63,
            196.00, 246.94, 329.63, 392.00, 329.63, 246.94
        ]
        let stepIdx = Int(time / stepDur) % pattern.count
        let localT = time.truncatingRemainder(dividingBy: stepDur)
        let freq = pattern[stepIdx]

        let env = min(1.0, localT / 0.015) * exp(-localT * 5.2)
        leadPhase = (leadPhase + freq * dt).truncatingRemainder(dividingBy: 1.0)
        let harp = sin(leadPhase * 2.0 * .pi) * 0.7 + (4.0 * abs(leadPhase - 0.5) - 1.0) * 0.3

        let padRoot = stepIdx < 12 ? 130.81 : 110.00
        bassPhase = (bassPhase + padRoot * dt).truncatingRemainder(dividingBy: 1.0)
        chordPhase1 = (chordPhase1 + (padRoot * 1.5) * dt).truncatingRemainder(dividingBy: 1.0)
        let pad = (sin(bassPhase * 2.0 * .pi) + sin(chordPhase1 * 2.0 * .pi) * 0.6) * 0.14

        let raw = harp * env * 0.32 + pad
        lpFilter += 0.12 * (raw - lpFilter)
        return lpFilter
    }

    private func renderArcadeSynth(dt: Double) -> Double {
        let barDur = 3.2
        let bar = Int(time / barDur) % 4
        let localBar = time.truncatingRemainder(dividingBy: barDur)

        let roots: [Double] = [110.00, 87.31, 130.81, 98.00]
        let fifths: [Double] = [164.81, 130.81, 196.00, 146.83]
        let thirds: [Double] = [261.63, 220.00, 329.63, 246.94]

        let root = roots[bar]
        let fifth = fifths[bar]
        let third = thirds[bar]

        let pulseT = time.truncatingRemainder(dividingBy: 0.4)
        let bassEnv = min(1.0, pulseT / 0.02) * exp(-pulseT * 3.8)
        bassPhase = (bassPhase + root * dt).truncatingRemainder(dividingBy: 1.0)
        let sawBass = (bassPhase * 2.0 - 1.0) * 0.5 + (4.0 * abs(bassPhase - 0.5) - 1.0) * 0.5

        chordPhase1 = (chordPhase1 + (root * 2.0) * dt).truncatingRemainder(dividingBy: 1.0)
        chordPhase2 = (chordPhase2 + (fifth * 2.003) * dt).truncatingRemainder(dividingBy: 1.0)
        chordPhase3 = (chordPhase3 + (third * 0.998) * dt).truncatingRemainder(dividingBy: 1.0)
        let pad = (sin(chordPhase1 * 2.0 * .pi) + sin(chordPhase2 * 2.0 * .pi) + sin(chordPhase3 * 2.0 * .pi)) * 0.11
        let padSwell = 0.72 + 0.28 * sin((localBar / barDur) * .pi)

        let raw = sawBass * bassEnv * 0.22 + pad * padSwell
        lpFilter += 0.065 * (raw - lpFilter)
        lpFilter2 += 0.09 * (lpFilter - lpFilter2)
        return lpFilter2 * 1.4
    }

    private func renderGameBoyCalm(dt: Double) -> Double {
        let stepDur = 0.62
        let melody: [Double] = [
            392.00, 0, 329.63, 261.63, 329.63, 0, 293.66, 0,
            329.63, 0, 392.00, 440.00, 392.00, 0, 261.63, 0
        ]
        let idx = Int(time / stepDur) % melody.count
        let localT = time.truncatingRemainder(dividingBy: stepDur)
        let freq = melody[idx]

        var noteSample = 0.0
        if freq > 0 {
            leadPhase = (leadPhase + freq * dt).truncatingRemainder(dividingBy: 1.0)
            let env = min(1.0, localT / 0.012) * exp(-localT * 3.6)
            let pulse = leadPhase < 0.25 ? 1.0 : -1.0
            let sine = sin(leadPhase * 2.0 * .pi)
            noteSample = (pulse * 0.35 + sine * 0.65) * env * 0.26
        }

        let droneFreq = idx < 8 ? 130.81 : 110.00
        bassPhase = (bassPhase + droneFreq * dt).truncatingRemainder(dividingBy: 1.0)
        let sub = (4.0 * abs(bassPhase - 0.5) - 1.0) * 0.10

        let raw = noteSample + sub
        lpFilter += 0.09 * (raw - lpFilter)
        return lpFilter
    }

    private func renderMoodBoost(dt: Double) -> Double {
        let stepDur = 60.0 / 112.0 / 2.0
        let melody: [Double] = [
            392.00, 493.88, 587.33, 659.25, 587.33, 493.88, 523.25, 0,
            440.00, 523.25, 659.25, 783.99, 659.25, 587.33, 493.88, 0,
            392.00, 493.88, 587.33, 783.99, 659.25, 587.33, 523.25, 493.88,
            440.00, 493.88, 587.33, 659.25, 587.33, 0, 392.00, 0
        ]
        let bassRoots: [Double] = [98.00, 82.41, 130.81, 146.83]
        let stepIdx = Int(time / stepDur) % melody.count
        let localT = time.truncatingRemainder(dividingBy: stepDur)
        let bar = (stepIdx / 8) % 4

        var lead = 0.0
        let freq = melody[stepIdx]
        if freq > 0 {
            leadPhase = (leadPhase + freq * dt).truncatingRemainder(dividingBy: 1.0)
            let env = min(1.0, localT / 0.01) * exp(-localT * 6.5)
            let pulse = leadPhase < 0.25 ? 1.0 : -1.0
            let sine = sin(leadPhase * 2.0 * .pi)
            lead = (pulse * 0.42 + sine * 0.58) * env * 0.24
        }

        let bassFreq = bassRoots[bar] * (stepIdx % 2 == 0 ? 1.0 : 2.0)
        bassPhase = (bassPhase + bassFreq * dt).truncatingRemainder(dividingBy: 1.0)
        let bassEnv = min(1.0, localT / 0.008) * exp(-localT * 7.5)
        let bass = (4.0 * abs(bassPhase - 0.5) - 1.0) * bassEnv * 0.22

        let chimeFreq = bassRoots[bar] * (stepIdx % 2 == 1 ? 6.0 : 4.0)
        chordPhase1 = (chordPhase1 + chimeFreq * dt).truncatingRemainder(dividingBy: 1.0)
        let chimeEnv = (stepIdx % 2 == 1 ? 1.0 : 0.35) * exp(-localT * 11.0)
        let chime = sin(chordPhase1 * 2.0 * .pi) * chimeEnv * 0.10

        let raw = lead + bass + chime
        lpFilter += 0.14 * (raw - lpFilter)
        return lpFilter * 1.18
    }

    private func renderMotivation(dt: Double) -> Double {
        let stepDur = 60.0 / 122.0 / 2.0
        let melody: [Double] = [
            293.66, 369.99, 440.00, 587.33, 554.37, 440.00, 493.88, 440.00,
            329.63, 440.00, 554.37, 659.25, 587.33, 554.37, 440.00, 0,
            493.88, 587.33, 659.25, 739.99, 659.25, 587.33, 493.88, 440.00,
            392.00, 440.00, 493.88, 587.33, 659.25, 587.33, 587.33, 0
        ]
        let bassRoots: [Double] = [73.42, 110.00, 123.47, 98.00]
        let stepIdx = Int(time / stepDur) % melody.count
        let localT = time.truncatingRemainder(dividingBy: stepDur)
        let bar = (stepIdx / 8) % 4

        var lead = 0.0
        let freq = melody[stepIdx]
        if freq > 0 {
            leadPhase = (leadPhase + freq * dt).truncatingRemainder(dividingBy: 1.0)
            let env = min(1.0, localT / 0.008) * exp(-localT * 4.2)
            let pulse = leadPhase < 0.30 ? 1.0 : -1.0
            let tri = 4.0 * abs(leadPhase - 0.5) - 1.0
            lead = (pulse * 0.45 + tri * 0.55) * env * 0.25
        }

        let root = bassRoots[bar]
        bassPhase = (bassPhase + root * dt).truncatingRemainder(dividingBy: 1.0)
        let bassEnv = min(1.0, localT / 0.006) * exp(-localT * 6.5)
        let bass = ((bassPhase * 2.0 - 1.0) * 0.35 + (4.0 * abs(bassPhase - 0.5) - 1.0) * 0.65) * bassEnv * 0.28

        let stepInBar = stepIdx % 8
        var drums = 0.0
        if stepInBar == 0 || stepInBar == 4 {
            let kickFreq = 135.0 * exp(-localT * 28.0) + 42.0
            chordPhase2 = (chordPhase2 + kickFreq * dt).truncatingRemainder(dividingBy: 1.0)
            drums += sin(chordPhase2 * 2.0 * .pi) * exp(-localT * 22.0) * 0.22
        } else if stepInBar == 2 || stepInBar == 6 {
            drums += nextNoise() * exp(-localT * 32.0) * 0.09
        }

        let raw = lead + bass + drums
        lpFilter += 0.13 * (raw - lpFilter)
        lpFilter2 += 0.18 * (lpFilter - lpFilter2)
        return lpFilter2 * 1.25
    }

    private func renderUpbeat(dt: Double) -> Double {
        let stepDur = 60.0 / 126.0 / 2.0
        let melody: [Double] = [
            349.23, 440.00, 523.25, 0, 587.33, 523.25, 440.00, 523.25,
            392.00, 440.00, 523.25, 698.46, 659.25, 587.33, 523.25, 0,
            440.00, 523.25, 659.25, 0, 698.46, 659.25, 587.33, 523.25,
            587.33, 523.25, 440.00, 392.00, 349.23, 0, 523.25, 0
        ]
        let bassWalk: [Double] = [
            87.31, 87.31, 130.81, 87.31, 98.00, 98.00, 146.83, 98.00,
            110.00, 110.00, 164.81, 110.00, 130.81, 130.81, 196.00, 130.81
        ]
        let stepIdx = Int(time / stepDur) % melody.count
        let localT = time.truncatingRemainder(dividingBy: stepDur)

        var lead = 0.0
        let freq = melody[stepIdx]
        if freq > 0 {
            leadPhase = (leadPhase + freq * dt).truncatingRemainder(dividingBy: 1.0)
            let env = min(1.0, localT / 0.008) * exp(-localT * 7.2)
            let pulse = leadPhase < 0.20 ? 1.0 : -1.0
            let sine = sin(leadPhase * 2.0 * .pi)
            lead = (pulse * 0.40 + sine * 0.60) * env * 0.24
        }

        let bFreq = bassWalk[(stepIdx / 2) % bassWalk.count]
        bassPhase = (bassPhase + bFreq * dt).truncatingRemainder(dividingBy: 1.0)
        let bassEnv = min(1.0, localT / 0.008) * exp(-localT * 6.0)
        let bass = (4.0 * abs(bassPhase - 0.5) - 1.0) * bassEnv * 0.24

        var stab = 0.0
        if stepIdx % 2 == 1 {
            chordPhase1 = (chordPhase1 + (bFreq * 4.0) * dt).truncatingRemainder(dividingBy: 1.0)
            chordPhase3 = (chordPhase3 + (bFreq * 5.0) * dt).truncatingRemainder(dividingBy: 1.0)
            let sEnv = exp(-localT * 14.0)
            stab = (sin(chordPhase1 * 2.0 * .pi) + sin(chordPhase3 * 2.0 * .pi)) * sEnv * 0.08
            stab += nextNoise() * exp(-localT * 55.0) * 0.045
        }

        let raw = lead + bass + stab
        lpFilter += 0.15 * (raw - lpFilter)
        return lpFilter * 1.18
    }

    private func renderNightDrive(dt: Double) -> Double {
        let stepDur = 60.0 / 110.0 / 4.0
        let barSteps = 16
        let stepTotal = Int(time / stepDur)
        let bar = (stepTotal / barSteps) % 4
        let stepInBar = stepTotal % barSteps
        let localT = time.truncatingRemainder(dividingBy: stepDur)

        let arps: [[Double]] = [
            [220.00, 261.63, 329.63, 440.00],
            [174.61, 220.00, 261.63, 349.23],
            [261.63, 329.63, 392.00, 523.25],
            [196.00, 246.94, 293.66, 392.00]
        ]
        let roots: [Double] = [110.00, 87.31, 130.81, 98.00]
        let arpNote = arps[bar][stepInBar % 4]

        leadPhase = (leadPhase + arpNote * dt).truncatingRemainder(dividingBy: 1.0)
        let arpEnv = min(1.0, localT / 0.006) * exp(-localT * 10.5)
        let arpWave = (leadPhase * 2.0 - 1.0) * 0.45 + sin(leadPhase * 2.0 * .pi) * 0.55
        let arp = arpWave * arpEnv * 0.19

        let bassT = time.truncatingRemainder(dividingBy: stepDur * 2.0)
        let bassEnv = min(1.0, bassT / 0.01) * exp(-bassT * 5.2)
        bassPhase = (bassPhase + roots[bar] * dt).truncatingRemainder(dividingBy: 1.0)
        let bass = ((bassPhase * 2.0 - 1.0) * 0.40 + (4.0 * abs(bassPhase - 0.5) - 1.0) * 0.60) * bassEnv * 0.25

        chordPhase1 = (chordPhase1 + (roots[bar] * 2.0) * dt).truncatingRemainder(dividingBy: 1.0)
        chordPhase2 = (chordPhase2 + (roots[bar] * 3.004) * dt).truncatingRemainder(dividingBy: 1.0)
        let pad = (sin(chordPhase1 * 2.0 * .pi) + sin(chordPhase2 * 2.0 * .pi) * 0.7) * 0.09

        let raw = arp + bass + pad
        lpFilter += 0.11 * (raw - lpFilter)
        lpFilter2 += 0.16 * (lpFilter - lpFilter2)
        return lpFilter2 * 1.25
    }

    private func nextNoise() -> Double {
        rng ^= rng >> 12
        rng ^= rng << 25
        rng ^= rng >> 27
        let u = Double((rng &* 0x2545F4914F6CDD1D) >> 40) / Double(1 << 24)
        return u * 2.0 - 1.0
    }
}

/// Real-time 1024-point Accelerate (vDSP) FFT spectral analyzer with 7 logarithmic perceptual bands,
/// pink-noise tilt compensation, per-band adaptive AGC, and half-wave rectified spectral-flux kick detection.
@MainActor
private final class RealTimeAudioSpectrumAnalyzer {
    private let fftSize = 1024
    private let log2n: vDSP_Length = 10
    private let halfSize = 512

    nonisolated(unsafe) private var fftSetup: FFTSetup?
    private var hannWindow: [Float]
    private var windowed: [Float]
    private var realp: [Float]
    private var imagp: [Float]
    private var magnitudes: [Float]
    private var prevLowMags: [Float]
    private var fluxHistory: [Float]
    private var fluxHistoryIdx: Int = 0
    private var bandCeilingDb: [Float]
    private var beatCooldownFrames: Int = 0

    // 7 perceptual logarithmic frequency bands (Hz) & +3 dB/octave pink-noise tilt compensation
    private let bandEdgesHz: [(low: Double, high: Double)] = [
        (32, 95),       // 0: Sub-bass / kick body
        (95, 220),      // 1: Bass / punch
        (220, 500),     // 2: Low-mids / warm guitar & piano
        (500, 1150),    // 3: Core mids / melody body
        (1150, 2600),   // 4: Upper-mids / plucked attack
        (2600, 5800),   // 5: Presence / snare & shimmer
        (5800, 10500)   // 6: Air / hi-hats & sparkle
    ]
    private let pinkTiltWeights: [Float] = [0.78, 0.92, 1.08, 1.25, 1.48, 1.75, 2.05]

    init() {
        self.fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))
        var window = [Float](repeating: 0, count: 1024)
        vDSP_hann_window(&window, vDSP_Length(1024), Int32(vDSP_HANN_NORM))
        self.hannWindow = window
        self.windowed = [Float](repeating: 0, count: 1024)
        self.realp = [Float](repeating: 0, count: 512)
        self.imagp = [Float](repeating: 0, count: 512)
        self.magnitudes = [Float](repeating: 0, count: 512)
        self.prevLowMags = [Float](repeating: 0, count: 64)
        self.fluxHistory = [Float](repeating: 0, count: 24)
        self.bandCeilingDb = [Float](repeating: -20.0, count: 7)
    }

    deinit {
        if let setup = fftSetup {
            vDSP_destroy_fftsetup(setup)
        }
    }

    func reset() {
        for i in 0..<prevLowMags.count { prevLowMags[i] = 0 }
        for i in 0..<fluxHistory.count { fluxHistory[i] = 0 }
        fluxHistoryIdx = 0
        for i in 0..<bandCeilingDb.count { bandCeilingDb[i] = -20.0 }
        beatCooldownFrames = 0
    }

    func analyze(samples: [Float], sampleRate: Double) -> (bands: [Float], beatImpulse: Float) {
        guard let setup = fftSetup, samples.count >= fftSize, sampleRate > 1000 else {
            return ([0, 0, 0, 0, 0, 0, 0], 0)
        }

        // 1. Apply precomputed Hann window into reusable scratch buffer
        vDSP_vmul(samples, 1, hannWindow, 1, &windowed, 1, vDSP_Length(fftSize))

        // 2. Pack real signal into split complex & run forward real-to-complex FFT
        realp.withUnsafeMutableBufferPointer { rBuf in
            imagp.withUnsafeMutableBufferPointer { iBuf in
                var split = DSPSplitComplex(realp: rBuf.baseAddress!, imagp: iBuf.baseAddress!)
                windowed.withUnsafeBytes { rawBytes in
                    let complexPtr = rawBytes.bindMemory(to: DSPComplex.self)
                    vDSP_ctoz(complexPtr.baseAddress!, 2, &split, 1, vDSP_Length(halfSize))
                }
                vDSP_fft_zrip(setup, &split, 1, log2n, FFTDirection(FFT_FORWARD))

                // Normalize & compute magnitudes
                var scale: Float = 1.0 / Float(fftSize)
                vDSP_vsmul(split.realp, 1, &scale, split.realp, 1, vDSP_Length(halfSize))
                vDSP_vsmul(split.imagp, 1, &scale, split.imagp, 1, vDSP_Length(halfSize))
                vDSP_zvabs(&split, 1, &magnitudes, 1, vDSP_Length(halfSize))
            }
        }

        let binHz = sampleRate / Double(fftSize)
        var outBands = [Float](repeating: 0, count: 7)

        // 3. Aggregate 7 logarithmic bands with pink-noise tilt & adaptive per-band AGC
        for b in 0..<7 {
            let edge = bandEdgesHz[b]
            let lowBin = max(1, min(halfSize - 2, Int(floor(edge.low / binHz))))
            let highBin = max(lowBin, min(halfSize - 1, Int(ceil(edge.high / binHz))))
            let count = Float(highBin - lowBin + 1)

            var sumSq: Float = 0
            for k in lowBin...highBin {
                let m = magnitudes[k]
                sumSq += m * m
            }
            let rms = sqrt(sumSq / max(1.0, count)) * pinkTiltWeights[b]
            let db = 20.0 * log10(max(1e-7, rms))

            // Adaptive ceiling: fast rise on loud hits, gentle decay during calm passages
            if db > bandCeilingDb[b] {
                bandCeilingDb[b] += (db - bandCeilingDb[b]) * 0.35
            } else {
                bandCeilingDb[b] = max(-28.0, bandCeilingDb[b] - 0.08)
            }

            if db <= -62.0 {
                outBands[b] = 0.0
            } else {
                let topDb = max(-24.0, bandCeilingDb[b])
                let floorDb = topDb - 30.0
                let rel = max(0.0, min(1.0, (db - floorDb) / 30.0))
                outBands[b] = pow(rel, 1.45)
            }
        }

        // 4. Half-wave rectified low-end spectral-flux kick/beat onset detector (32...200 Hz)
        let fluxLowBin = max(1, min(63, Int(floor(32.0 / binHz))))
        let fluxHighBin = max(fluxLowBin, min(63, Int(ceil(200.0 / binHz))))
        var flux: Float = 0
        for k in fluxLowBin...fluxHighBin {
            let m = magnitudes[k]
            let diff = m - prevLowMags[k]
            if diff > 0 {
                flux += diff
            }
            prevLowMags[k] = m
        }

        var historySum: Float = 0
        for v in fluxHistory { historySum += v }
        let avgFlux = historySum / Float(fluxHistory.count)

        fluxHistory[fluxHistoryIdx] = flux
        fluxHistoryIdx = (fluxHistoryIdx + 1) % fluxHistory.count

        var beatImpulse: Float = 0.0
        if beatCooldownFrames > 0 {
            beatCooldownFrames -= 1
        }
        let threshold = max(0.014, avgFlux * 1.42)
        if flux > threshold && beatCooldownFrames == 0 {
            let ratio = flux / max(0.015, avgFlux)
            beatImpulse = max(0.22, min(1.0, (ratio - 1.12) * 0.62))
            beatCooldownFrames = 5
        }

        return (outBands, beatImpulse)
    }
}

