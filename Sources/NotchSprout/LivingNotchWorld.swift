import AppKit
import CoreGraphics
import IOKit.ps
import SwiftUI

/// A single realistic firefly with persistent smooth physics and natural bioluminescent glow.
struct RealisticFirefly: Identifiable {
    let id = UUID()
    var x: Double          // Normalized 0.0 ... 1.0 across notch width
    var y: Double          // Normalized 0.0 ... 1.0 across notch height
    var vx: Double         // Smooth slow horizontal drift
    var vy: Double         // Smooth slow vertical drift
    var age: Double = 0.0
    var lifetime: Double   // 5.8 ... 8.2 seconds
    var pulsePhase: Double // Bioluminescent breathing phase
    var pulseRate: Double  // Slow organic glow cadence (~0.38 ... 0.56 Hz)
    var steerPhase: Double // Gentle low-frequency steering angle
    var size: Double       // Subtle size variation
}

/// Ultra-subtle slow air mote for calm thinking pauses (integrated smoothly via dt, never jumps).
struct CalmBreezeMote {
    var x: Double
    var y: Double
    var speed: Double
    var phase: Double
    var alpha: Double
}

enum PowerEventKind {
    case none
    case pluggedIn
    case pluggedOut
}

/// Live macOS hardware, cursor-reactive fluid physics, & typing-flow engine for the Living Notch.
@MainActor
@Observable
final class LivingNotchEnvironment {
    /// Smoothed typing momentum in 0.0 (calm pause) ... 1.0 (active typing)
    var typingActivity: Double = 0.0

    /// Current Mac battery fraction (0.0 ... 1.0)
    var batteryLevel: Double = 1.0

    /// True when plugged into AC power / charging
    var isPluggedIn: Bool = true

    /// True when unplugged and battery is getting low (<= 25%)
    var isLowBattery: Bool {
        !isPluggedIn && batteryLevel <= 0.25
    }

    /// Persistent realistic fireflies
    var fireflies: [RealisticFirefly] = []

    /// Persistent slow calm breeze motes
    var breezeMotes: [CalmBreezeMote] = []

    /// Current charger plug-in / plug-out visual transition
    var powerEvent: PowerEventKind = .none
    var powerEventStartTime: Double = -100.0

    // MARK: - Real 1D Fluid Wave & Magnetic Cursor Simulation
    static let waveCount: Int = 56
    /// Vertical displacement of each coupled fluid column (in points, positive = lifted upward)
    var waveHeights: [Double] = Array(repeating: 0.0, count: 56)
    private var waveVelocities: [Double] = Array(repeating: 0.0, count: 56)

    /// Live cursor proximity to the notch (0.0 = far away, 1.0 = directly over/brushing notch)
    var cursorProximity: Double = 0.0
    /// Normalized cursor horizontal position across the visible notch (0.0 ... 1.0)
    var cursorNormX: Double = 0.5

    /// Closure provided by NotchWindowController to map global cursor coordinates onto the notch
    @ObservationIgnored var panelFrameProvider: (() -> NSRect)?
    /// Latest visible pill width/height updated by NotchTimerView
    @ObservationIgnored var visiblePillWidth: CGFloat = 340
    @ObservationIgnored var visiblePillHeight: CGFloat = 38

    /// User preference toggle (enabled by default)
    var isEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "NotchSprout.LivingWorldEnabled")
        }
    }

    private var physicsTimer: Timer?
    private var batteryTimer: Timer?
    private var hasInitializedPowerState = false
    private var lastPhysicsTick: Double = Date.timeIntervalSinceReferenceDate
    private var lastFireflySpawnTime: Double = -100.0
    private var lastLocalKeyTime: Double = -100.0
    private var lastMousePoint: NSPoint = .zero
    private var hasLastMousePoint = false
    private var typingCheckAccum: Double = 0.0
    nonisolated(unsafe) private var localKeyMonitor: Any?

    init() {
        if UserDefaults.standard.object(forKey: "NotchSprout.LivingWorldEnabled") != nil {
            self.isEnabled = UserDefaults.standard.bool(forKey: "NotchSprout.LivingWorldEnabled")
        }
        seedBreezeMotes()
        refreshBatteryState()
        startMonitors()
    }

    deinit {
        if let localKeyMonitor {
            NSEvent.removeMonitor(localKeyMonitor)
        }
    }

    private func seedBreezeMotes() {
        breezeMotes = [
            CalmBreezeMote(x: 0.14, y: 0.34, speed: 0.022, phase: 0.4, alpha: 0.12),
            CalmBreezeMote(x: 0.46, y: 0.62, speed: 0.018, phase: 2.1, alpha: 0.10),
            CalmBreezeMote(x: 0.78, y: 0.40, speed: 0.025, phase: 4.3, alpha: 0.11)
        ]
    }

    func triggerPluggedInAnimation() {
        powerEvent = .pluggedIn
        powerEventStartTime = Date.timeIntervalSinceReferenceDate
        // Also send a celebratory liquid ripple outward from center!
        injectWaveSplash(normX: 0.5, strength: 13.0, radius: 5)
    }

    func triggerPluggedOutAnimation() {
        powerEvent = .pluggedOut
        powerEventStartTime = Date.timeIntervalSinceReferenceDate
        injectWaveSplash(normX: 0.5, strength: -6.5, radius: 6)
    }

    /// Injects a smooth Gaussian impulse into the 1D fluid wave surface
    func injectWaveSplash(normX: Double, strength: Double, radius: Int = 3) {
        let n = Self.waveCount
        let center = Int((normX * Double(n - 1)).rounded())
        for offset in -radius...radius {
            let idx = center + offset
            guard idx >= 0 && idx < n else { continue }
            let falloff = cos((Double(offset) / Double(radius + 1)) * (.pi * 0.5))
            waveVelocities[idx] += strength * falloff * falloff
        }
    }

    private func startMonitors() {
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.lastLocalKeyTime = Date.timeIntervalSinceReferenceDate
            }
            return event
        }

        // Silky 60 Hz physics step for real-time cursor-reactive liquid aurora + smooth fireflies
        lastPhysicsTick = Date.timeIntervalSinceReferenceDate
        let pTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stepPhysics()
            }
        }
        RunLoop.main.add(pTimer, forMode: .common)
        physicsTimer = pTimer

        // 0.67 Hz real Mac battery & charger detector
        let bTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshBatteryState()
            }
        }
        RunLoop.main.add(bTimer, forMode: .common)
        batteryTimer = bTimer
    }

    private func stepPhysics() {
        let now = Date.timeIntervalSinceReferenceDate
        let dt = min(0.05, max(0.004, now - lastPhysicsTick))
        lastPhysicsTick = now

        guard isEnabled else {
            if !fireflies.isEmpty { fireflies.removeAll() }
            if typingActivity > 0 { typingActivity = 0 }
            return
        }

        // 1. Real-time cursor-reactive fluid impulse & magnetic pull!
        stepCursorFluidPhysics(dt: dt, now: now)

        // 2. Poll privacy-safe typing activity at ~10 Hz
        typingCheckAccum += dt
        if typingCheckAccum >= 0.10 {
            typingCheckAccum = 0.0
            let sysIdle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
            let localIdle = now - lastLocalKeyTime
            let sinceKey = min(sysIdle, localIdle)

            let isActivelyTyping = sinceKey < 1.0
            let targetActivity: Double = isActivelyTyping ? 1.0 : 0.0
            let blendRate = isActivelyTyping ? 0.22 : 0.07
            typingActivity += (targetActivity - typingActivity) * blendRate
            if typingActivity < 0.005 { typingActivity = 0.0 }

            // Spawn realistic fireflies sparingly when typing (max 3 total, at most 1 every 1.6s)
            if isActivelyTyping && fireflies.count < 3 && (now - lastFireflySpawnTime) >= 1.6 {
                spawnRealisticFirefly()
                lastFireflySpawnTime = now
            }
        }

        // 3. Advance existing fireflies smoothly — they NEVER vanish early when you stop typing
        if !fireflies.isEmpty {
            var surviving: [RealisticFirefly] = []
            surviving.reserveCapacity(fireflies.count)
            for var f in fireflies {
                f.age += dt
                if f.age >= f.lifetime { continue }
                let wanderX = sin(f.age * 0.85 + f.steerPhase) * 0.012
                let wanderY = cos(f.age * 1.10 + f.steerPhase * 1.3) * 0.032
                f.vx += (wanderX - f.vx * 0.25) * dt
                f.vy += (wanderY - f.vy * 0.45) * dt
                f.vx = max(-0.045, min(0.055, f.vx))
                f.vy = max(-0.055, min(0.055, f.vy))
                f.x += f.vx * dt
                f.y += f.vy * dt
                if f.y < 0.20 { f.vy += 0.06 * dt }
                if f.y > 0.80 { f.vy -= 0.06 * dt }
                surviving.append(f)
            }
            fireflies = surviving
        }

        // 4. Advance calm breeze motes smoothly via dt
        for i in breezeMotes.indices {
            breezeMotes[i].x += breezeMotes[i].speed * dt
            if breezeMotes[i].x > 1.06 {
                breezeMotes[i].x = -0.06
            }
        }

        if powerEvent != .none && (now - powerEventStartTime) > 2.4 {
            powerEvent = .none
        }
    }

    private func stepCursorFluidPhysics(dt: Double, now: Double) {
        let mouse = NSEvent.mouseLocation
        let mouseDX = hasLastMousePoint ? Double(mouse.x - lastMousePoint.x) : 0.0
        let mouseDY = hasLastMousePoint ? Double(mouse.y - lastMousePoint.y) : 0.0
        lastMousePoint = mouse
        hasLastMousePoint = true

        // Compute mouse position relative to the visible notch pill
        var targetProximity = 0.0
        if let frame = panelFrameProvider?(), frame.width > 10 {
            let pillW = max(180, visiblePillWidth)
            let pillH = max(32, visiblePillHeight)
            let pillMinX = frame.midX - pillW * 0.5
            let pillMaxY = frame.maxY
            let pillMinY = pillMaxY - pillH

            // Horizontal normalized position across pill (with generous magnetic capture halo)
            let nx = Double((mouse.x - pillMinX) / pillW)
            // Vertical distance below the pill bottom (0 when inside or above pill)
            let distY = max(0.0, Double(pillMinY - mouse.y))
            // Horizontal distance outside pill edges (0 when inside pill horizontal span)
            let distX: Double
            if mouse.x < pillMinX {
                distX = Double(pillMinX - mouse.x)
            } else if mouse.x > pillMinX + pillW {
                distX = Double(mouse.x - (pillMinX + pillW))
            } else {
                distX = 0.0
            }

            let totalDist = hypot(distX * 0.85, distY)
            // Magnetic field reaches ~120 pt around the notch!
            if totalDist < 120.0 {
                let rawProx = 1.0 - (totalDist / 120.0)
                targetProximity = rawProx * rawProx * (3.0 - 2.0 * rawProx)
                let clampedX = max(0.0, min(1.0, nx))
                cursorNormX += (clampedX - cursorNormX) * min(1.0, dt * 16.0)

                // Real physical splash proportional to cursor brush speed!
                let speed = hypot(mouseDX, mouseDY)
                if speed > 1.2 {
                    let impulse = min(14.0, speed * 0.36) * targetProximity
                    let sign: Double = mouseDY >= -1.0 ? 1.0 : -0.7
                    injectWaveSplash(normX: clampedX, strength: impulse * sign, radius: 3)
                }

                // Gentle continuous magnetic ferrofluid lift directly under cursor
                let n = Self.waveCount
                let centerIdx = Int((clampedX * Double(n - 1)).rounded())
                for offset in -4...4 {
                    let idx = centerIdx + offset
                    guard idx >= 0 && idx < n else { continue }
                    let bell = cos((Double(offset) / 5.0) * (.pi * 0.5))
                    let pull = 4.2 * targetProximity * bell * bell
                    waveVelocities[idx] += pull * dt * 18.0
                }
            }
        }

        cursorProximity += (targetProximity - cursorProximity) * min(1.0, dt * 8.0)
        if cursorProximity < 0.002 { cursorProximity = 0.0 }

        // 1D Shallow-Water Coupled Spring-Wave Integration (smooth traveling liquid waves!)
        let n = Self.waveCount
        let tension = 0.032
        let damping = 0.055
        let spread = 0.24
        var h = waveHeights
        var v = waveVelocities

        // Soft organic ambient ocean-aurora swell so the fluid always feels subtly alive
        for i in 0..<n {
            let x = Double(i) / Double(n - 1)
            let ambient = sin(now * 1.45 + x * 6.5) * 0.018 + cos(now * 0.95 - x * 4.2) * 0.012
            let force = -tension * h[i] - damping * v[i] + ambient
            v[i] += force * (dt * 60.0)
            h[i] += v[i] * (dt * 60.0)
            // Keep amplitude graceful and physical
            h[i] = max(-14.0, min(16.0, h[i]))
        }

        // Multi-pass neighbor wave propagation so ripples travel fluidly from edge to edge!
        var leftDeltas = Array(repeating: 0.0, count: n)
        var rightDeltas = Array(repeating: 0.0, count: n)
        for _ in 0..<3 {
            for i in 0..<n {
                if i > 0 {
                    leftDeltas[i] = spread * (h[i] - h[i - 1])
                    v[i - 1] += leftDeltas[i] * 0.45
                }
                if i < n - 1 {
                    rightDeltas[i] = spread * (h[i] - h[i + 1])
                    v[i + 1] += rightDeltas[i] * 0.45
                }
            }
            for i in 0..<n {
                if i > 0 { h[i - 1] += leftDeltas[i] * 0.35 }
                if i < n - 1 { h[i + 1] += rightDeltas[i] * 0.35 }
            }
        }

        // Softly pin outer edge columns so waves reflect cleanly off the curved notch walls
        h[0] *= 0.85
        h[n - 1] *= 0.85

        waveHeights = h
        waveVelocities = v
    }

    private func spawnRealisticFirefly() {
        let startX = Double.random(in: 0.24...0.78)
        let startY = Double.random(in: 0.32...0.76)
        let dir: Double = Bool.random() ? 1.0 : -1.0
        let fly = RealisticFirefly(
            x: startX,
            y: startY,
            vx: dir * Double.random(in: 0.018...0.032),
            vy: Double.random(in: -0.022...0.012),
            lifetime: Double.random(in: 5.8...8.2),
            pulsePhase: Double.random(in: 0.0...(2.0 * .pi)),
            pulseRate: Double.random(in: 0.38...0.56),
            steerPhase: Double.random(in: 0.0...(2.0 * .pi)),
            size: Double.random(in: 1.7...2.3)
        )
        fireflies.append(fly)
    }

    private func refreshBatteryState() {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return
        }

        var foundBattery = false
        var newPluggedIn = true
        var newLevel = 1.0

        for source in list {
            guard let desc = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            if let current = desc[kIOPSCurrentCapacityKey as String] as? Double,
               let maxCap = desc[kIOPSMaxCapacityKey as String] as? Double,
               maxCap > 0 {
                foundBattery = true
                newLevel = max(0.0, min(1.0, current / maxCap))
            }
            if let state = desc[kIOPSPowerSourceStateKey as String] as? String {
                newPluggedIn = (state == (kIOPSACPowerValue as String))
            }
        }

        guard foundBattery else { return }

        let wasPluggedIn = isPluggedIn
        batteryLevel = newLevel
        isPluggedIn = newPluggedIn

        if hasInitializedPowerState {
            if !wasPluggedIn && newPluggedIn {
                triggerPluggedInAnimation()
            } else if wasPluggedIn && !newPluggedIn {
                triggerPluggedOutAnimation()
            }
        }
        hasInitializedPowerState = true
    }
}

/// Cursor-Reactive Liquid Aurora Wave + Living Miniature World rendered seamlessly inside the curved black notch.
struct LivingNotchWorldOverlay: View {
    let environment: LivingNotchEnvironment
    let isExpanded: Bool
    let progress: Double
    let isTimerActive: Bool

    var body: some View {
        if environment.isEnabled {
            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let powerElapsed = now - environment.powerEventStartTime
                let prox = environment.cursorProximity
                let cursorX = CGFloat(environment.cursorNormX)

                Canvas { ctx, size in
                    let w = size.width
                    let h = size.height
                    guard w > 40, h > 16 else { return }

                    // =========================================================================
                    // 0. APPLE LIQUID GLASS HOVER SHEEN (BOTTOM LIP ONLY — ZERO BLUE FILL)
                    // Stays pure obsidian black at rest; reveals a silky refractive glass glow
                    // and subtle fluid specular refraction along the bottom edge only on hover!
                    // =========================================================================
                    if prox > 0.015 {
                        let glassAlpha = prox * prox * (3.0 - 2.0 * prox)
                        let spotX = cursorX * w
                        let heights = environment.waveHeights
                        let n = heights.count
                        let stepX = w / CGFloat(max(1, n - 1))
                        let lipH: CGFloat = isExpanded ? 24.0 : 10.0

                        // Subtle fluid-refracted bottom glass glow (strictly confined to the bottom lip!)
                        var lipPath = Path()
                        lipPath.move(to: CGPoint(x: 0, y: h))
                        for i in 0..<n {
                            let x = CGFloat(i) * stepX
                            let waveLift = max(-3.0, min(5.0, CGFloat(heights[i]) * 0.35))
                            let distFromCursor = abs(x - spotX) / max(w * 0.45, 80.0)
                            let localLift = max(0.0, 1.0 - distFromCursor) * (isExpanded ? 6.0 : 3.0) * CGFloat(glassAlpha)
                            let y = max(h - lipH - 6.0, h - lipH * 0.55 - waveLift * CGFloat(glassAlpha) - localLift)
                            if i == 0 {
                                lipPath.addLine(to: CGPoint(x: x, y: y))
                            } else {
                                let prevX = CGFloat(i - 1) * stepX
                                lipPath.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: (prevX + x) * 0.5, y: y))
                            }
                        }
                        lipPath.addLine(to: CGPoint(x: w, y: h))
                        lipPath.closeSubpath()

                        // Neutral Apple Liquid Glass obsidian-to-frosted-white bottom lip reflection
                        ctx.fill(
                            lipPath,
                            with: .linearGradient(
                                Gradient(stops: [
                                    .init(color: Color.white.opacity(0.0), location: 0.0),
                                    .init(color: Color.white.opacity(0.08 * glassAlpha), location: 0.65),
                                    .init(color: Color.white.opacity(0.18 * glassAlpha), location: 1.0)
                                ]),
                                startPoint: CGPoint(x: 0, y: h - lipH - 4.0),
                                endPoint: CGPoint(x: 0, y: h)
                            )
                        )

                        // Cursor-tracking refractive Liquid Glass specular caustic along the bottom lip
                        let causticW: CGFloat = isExpanded ? 150.0 : 96.0
                        let causticH: CGFloat = isExpanded ? 26.0 : 12.0
                        let causticGrad = Gradient(stops: [
                            .init(color: Color.white.opacity(0.30 * glassAlpha), location: 0.0),
                            .init(color: Color(red: 0.92, green: 0.96, blue: 1.0).opacity(0.12 * glassAlpha), location: 0.42),
                            .init(color: Color(red: 1.0, green: 0.95, blue: 0.90).opacity(0.05 * glassAlpha), location: 0.72),
                            .init(color: .clear, location: 1.0)
                        ])
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: spotX - causticW * 0.5, y: h - causticH * 0.65, width: causticW, height: causticH * 1.3)),
                            with: .radialGradient(causticGrad, center: CGPoint(x: spotX, y: h), startRadius: 0, endRadius: causticW * 0.52)
                        )

                        // Razor-crisp Apple Liquid Glass bottom-edge specular rim highlight (follows cursor)
                        let rimCenter = max(0.08, min(0.92, Double(cursorX)))
                        let rimLeft = max(0.0, rimCenter - 0.28)
                        let rimRight = min(1.0, rimCenter + 0.28)
                        let rimGrad = Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: Color.white.opacity(0.06 * glassAlpha), location: rimLeft),
                            .init(color: Color.white.opacity(0.58 * glassAlpha), location: rimCenter),
                            .init(color: Color.white.opacity(0.06 * glassAlpha), location: rimRight),
                            .init(color: .clear, location: 1.0)
                        ])
                        ctx.fill(
                            Path(CGRect(x: 0, y: h - 1.35, width: w, height: 1.35)),
                            with: .linearGradient(rimGrad, startPoint: CGPoint(x: 0, y: h), endPoint: CGPoint(x: w, y: h))
                        )
                    }

                    // =========================================================================
                    // 1. ULTRA-SUBTLE CALM BREEZE MOTES
                    // =========================================================================
                    for mote in environment.breezeMotes {
                        let mx = CGFloat(mote.x) * w
                        let my = CGFloat(mote.y) * h + CGFloat(sin(now * 0.75 + mote.phase)) * (isExpanded ? 3.5 : 1.8)
                        let edgeFade = max(0.0, min(1.0, min(Double(mx) / 30.0, Double(w - mx) / 30.0)))
                        let a = mote.alpha * edgeFade
                        if a > 0.01 {
                            let col = Color(red: 0.78, green: 0.88, blue: 1.0).opacity(a)
                            ctx.fill(Path(ellipseIn: CGRect(x: mx - 1.0, y: my - 1.0, width: 2.0, height: 2.0)), with: .color(col))
                        }
                    }

                    // =========================================================================
                    // 2. REALISTIC BIOLUMINESCENT FIREFLIES (slow, dreamy, gradual fade-out)
                    // =========================================================================
                    for fly in environment.fireflies {
                        let px = CGFloat(fly.x) * w
                        let py = CGFloat(fly.y) * h

                        let fadeIn = min(1.0, fly.age / 1.1)
                        let remaining = fly.lifetime - fly.age
                        let fadeOut = min(1.0, max(0.0, remaining / 2.4))
                        let smoothFadeIn = fadeIn * fadeIn * (3.0 - 2.0 * fadeIn)
                        let smoothFadeOut = fadeOut * fadeOut * (3.0 - 2.0 * fadeOut)
                        let edgeFade = max(0.0, min(1.0, min(Double(px) / 28.0, Double(w - px) / 28.0)))

                        let breath = 0.5 + 0.5 * sin(fly.age * fly.pulseRate * 2.0 * .pi + fly.pulsePhase)
                        let biolum = 0.28 + 0.72 * pow(breath, 1.35)
                        let alpha = smoothFadeIn * smoothFadeOut * edgeFade * biolum
                        guard alpha > 0.015 else { continue }

                        let outerR = CGFloat(fly.size) * (3.8 + CGFloat(breath) * 1.6)
                        let outerGrad = Gradient(stops: [
                            .init(color: Color(red: 0.84, green: 1.00, blue: 0.44).opacity(alpha * 0.42), location: 0.0),
                            .init(color: Color(red: 0.96, green: 0.86, blue: 0.30).opacity(alpha * 0.16), location: 0.48),
                            .init(color: .clear, location: 1.0)
                        ])
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: px - outerR, y: py - outerR, width: outerR * 2, height: outerR * 2)),
                            with: .radialGradient(outerGrad, center: CGPoint(x: px, y: py), startRadius: 0, endRadius: outerR)
                        )

                        let coreR = CGFloat(fly.size) * 0.65
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: px - coreR, y: py - coreR, width: coreR * 2, height: coreR * 2)),
                            with: .color(Color(red: 0.98, green: 1.00, blue: 0.74).opacity(min(1.0, alpha * 1.15)))
                        )
                    }

                    // =========================================================================
                    // 3. TINY LIVING BATTERY LANTERN (when unplugged & battery <= 25%)
                    // =========================================================================
                    if environment.isLowBattery {
                        let battFrac = max(0.05, min(1.0, environment.batteryLevel / 0.25))
                        let flicker = 0.78 + 0.22 * sin(now * 4.2) * cos(now * 2.1)
                        let glowStrength = (0.30 + battFrac * 0.55) * flicker
                        let isCritical = environment.batteryLevel <= 0.12

                        let lx = w - (isExpanded ? 26 : 20)
                        let ly = min(h - 11, 22)
                        let flameColor = isCritical
                            ? Color(red: 1.0, green: 0.34, blue: 0.16)
                            : Color(red: 1.0, green: 0.72, blue: 0.22)

                        let auraR: CGFloat = 7.5 + CGFloat(battFrac) * 4.0
                        let lanternGrad = Gradient(stops: [
                            .init(color: flameColor.opacity(glowStrength * 0.40), location: 0.0),
                            .init(color: .clear, location: 1.0)
                        ])
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: lx - auraR, y: ly - auraR, width: auraR * 2, height: auraR * 2)),
                            with: .radialGradient(lanternGrad, center: CGPoint(x: lx, y: ly), startRadius: 0, endRadius: auraR)
                        )
                        let brass = Color(red: 0.64, green: 0.48, blue: 0.26).opacity(0.85)
                        ctx.fill(Path(CGRect(x: lx - 2.4, y: ly - 4.2, width: 4.8, height: 1.1)), with: .color(brass))
                        ctx.fill(Path(CGRect(x: lx - 2.4, y: ly + 2.8, width: 4.8, height: 1.1)), with: .color(brass))
                        ctx.fill(Path(CGRect(x: lx - 2.0, y: ly - 3.1, width: 0.85, height: 5.9)), with: .color(brass))
                        ctx.fill(Path(CGRect(x: lx + 1.15, y: ly - 3.1, width: 0.85, height: 5.9)), with: .color(brass))
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: lx - 1.1, y: ly - 1.6, width: 2.2, height: 3.4)),
                            with: .color(flameColor.opacity(0.50 + glowStrength * 0.50))
                        )
                    }

                    // =========================================================================
                    // 4. REFINED CHARGER PLUG-IN & PLUG-OUT RIM BREATH
                    // =========================================================================
                    if environment.powerEvent == .pluggedIn && powerElapsed >= 0.0 && powerElapsed <= 2.1 {
                        let p = powerElapsed / 2.1
                        let env = sin(p * .pi)
                        let reach = CGFloat(1.0 - pow(1.0 - min(1.0, p * 1.35), 3.0))
                        let spanW = w * (0.18 + reach * 0.82)
                        let cx = w * 0.5

                        let bloomR = max(w * 0.42, 120)
                        let bloomGrad = Gradient(stops: [
                            .init(color: Color(red: 0.28, green: 0.94, blue: 0.56).opacity(0.24 * env), location: 0.0),
                            .init(color: Color(red: 0.58, green: 1.00, blue: 0.72).opacity(0.08 * env), location: 0.45),
                            .init(color: .clear, location: 1.0)
                        ])
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: cx - bloomR, y: h - bloomR * 0.42, width: bloomR * 2, height: bloomR * 0.84)),
                            with: .radialGradient(bloomGrad, center: CGPoint(x: cx, y: h), startRadius: 0, endRadius: bloomR)
                        )

                        let rimGrad = Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: Color(red: 0.26, green: 0.92, blue: 0.52).opacity(0.85 * env), location: 0.25),
                            .init(color: Color(red: 0.86, green: 1.00, blue: 0.90).opacity(0.95 * env), location: 0.50),
                            .init(color: Color(red: 0.26, green: 0.92, blue: 0.52).opacity(0.85 * env), location: 0.75),
                            .init(color: .clear, location: 1.0)
                        ])
                        ctx.fill(
                            Path(CGRect(x: cx - spanW * 0.5, y: h - 2.0, width: spanW, height: 2.0)),
                            with: .linearGradient(
                                rimGrad,
                                startPoint: CGPoint(x: cx - spanW * 0.5, y: h),
                                endPoint: CGPoint(x: cx + spanW * 0.5, y: h)
                            )
                        )
                    } else if environment.powerEvent == .pluggedOut && powerElapsed >= 0.0 && powerElapsed <= 1.6 {
                        let p = powerElapsed / 1.6
                        let env = sin(p * .pi) * (1.0 - p * 0.35)
                        let contract = CGFloat(1.0 - pow(p, 1.6))
                        let spanW = w * (0.12 + contract * 0.84)
                        let cx = w * 0.5

                        let bloomR = max(w * 0.32, 95)
                        let bloomGrad = Gradient(stops: [
                            .init(color: Color(red: 1.00, green: 0.68, blue: 0.28).opacity(0.18 * env), location: 0.0),
                            .init(color: .clear, location: 1.0)
                        ])
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: cx - bloomR, y: h - bloomR * 0.36, width: bloomR * 2, height: bloomR * 0.72)),
                            with: .radialGradient(bloomGrad, center: CGPoint(x: cx, y: h), startRadius: 0, endRadius: bloomR)
                        )

                        let rimGrad = Gradient(stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: Color(red: 1.00, green: 0.66, blue: 0.26).opacity(0.75 * env), location: 0.50),
                            .init(color: .clear, location: 1.0)
                        ])
                        ctx.fill(
                            Path(CGRect(x: cx - spanW * 0.5, y: h - 1.8, width: spanW, height: 1.8)),
                            with: .linearGradient(
                                rimGrad,
                                startPoint: CGPoint(x: cx - spanW * 0.5, y: h),
                                endPoint: CGPoint(x: cx + spanW * 0.5, y: h)
                            )
                        )
                    }
                }
            }
            .allowsHitTesting(false)
        }
    }
}
