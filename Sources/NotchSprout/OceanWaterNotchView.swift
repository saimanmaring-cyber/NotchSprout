import SwiftUI

/// Photorealistic clear ocean water notch theme with exact droplet-to-fill synchronization.
/// Purely time-driven via `TimelineView` + `Canvas` (zero `@State`).
/// - Droplets and water rise are 100% synchronized to the active timer sequence (zero random drops).
/// - Each rhythmic droplet gathers on the top lip, pinches off with lip recoil, accelerates under
///   gravity as a refractive clear glass teardrop, and strikes the water surface.
/// - The ocean water level ONLY rises upon droplet impact, driven by a physical spring-damped
///   volumetric surge, Worthington central rebound jet, splash crown, entrained air bubbles,
///   and travelling Gerstner-style trochoidal ocean swells.
/// - When idle or paused, no droplets fall and the ocean rests calmly at its exact current level.
struct OceanWaterNotchView: View {
    let progress: Double
    let totalSeconds: Int
    let remainingSeconds: Int
    let targetEndDate: Date?
    let state: TimerViewModel.State
    let isExpanded: Bool

    /// Duration of one complete synchronized drop cycle (gather -> fall -> impact -> rise & settle)
    private static let dropCycleSeconds: Double = 2.0
    /// Cycle phase boundaries (0.0 ... 1.0)
    private static let gatherEnd: Double = 0.34
    private static let impactPhase: Double = 0.58

    private var motionScale: Double {
        switch state {
        case .running:  return 1.0
        case .idle:     return 0.45
        case .paused:   return 0.25
        case .finished: return 0.52
        }
    }

    private var waterOpacityMultiplier: Double {
        isExpanded ? 0.58 : 0.94
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: false)) { timeline in
            let now = timeline.date
            Canvas { context, size in
                drawOceanScene(context: &context, size: size, now: now)
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Synchronized Timer & Droplet State

    private enum DropletPhase {
        case none
        case gathering(progress: Double)                  // 0...1 swelling on top lip
        case falling(y: Double, velocityNorm: Double, recoilAge: Double)
        case impacting(age: Double)                       // 0...1 splash, Worthington jet, ripples & rise
    }

    private struct SyncedDropletState {
        let x: Double
        let radius: Double
        let phase: DropletPhase
        let impactAge: Double?                            // 0...1 while surface wave & rise are active
        let cycleIndex: Int
        let synchronizedFillFraction: Double              // 0.08...0.97, steps up ONLY on droplet impact
        let impactSwellLift: Double                       // subtle local volumetric surge at impact
    }

    /// Computes exact 60fps elapsed time & synchronized droplet/fill state from the timer.
    private func computeSyncedState(width: Double, height: Double, now: Date) -> SyncedDropletState {
        let safeTotal = Double(max(1, totalSeconds))

        // 1. Exact continuous elapsed seconds (60fps smooth while running, frozen while paused)
        let exactElapsed: Double
        switch state {
        case .running:
            if let endDate = targetEndDate {
                let rem = max(0.0, endDate.timeIntervalSince(now))
                exactElapsed = min(safeTotal, max(0.0, safeTotal - rem))
            } else {
                exactElapsed = min(safeTotal, max(0.0, progress * safeTotal))
            }
        case .paused:
            exactElapsed = min(safeTotal, max(0.0, Double(totalSeconds - remainingSeconds)))
        case .idle:
            exactElapsed = 0.0
        case .finished:
            exactElapsed = safeTotal
        }

        // 2. Map total session into an exact integer number of synchronized droplets
        let totalDrops = max(1.0, (safeTotal / Self.dropCycleSeconds).rounded())
        let minFill = isExpanded ? 0.08 : 0.10
        // In expanded mode, cap full fill cleanly beneath the compact top header + 5-icon tab bar
        // so the waves never awkwardly slice through the top icons and droplets always have clean drop room.
        let maxFill = isExpanded ? 0.83 : 0.96
        let fillSpan = maxFill - minFill

        // Non-running states: no droplets fall; water rests calmly at exact synchronized level
        if state != .running {
            let staticFrac: Double
            switch state {
            case .idle:
                staticFrac = minFill + 0.06
            case .paused:
                let settledDrops = floor((exactElapsed / safeTotal) * totalDrops)
                staticFrac = minFill + (settledDrops / totalDrops) * fillSpan
            case .finished:
                staticFrac = maxFill
            case .running:
                staticFrac = minFill
            }
            return SyncedDropletState(
                x: width * (isExpanded ? 0.50 : 0.66),
                radius: isExpanded ? 3.5 : 2.6,
                phase: .none,
                impactAge: nil,
                cycleIndex: 0,
                synchronizedFillFraction: staticFrac,
                impactSwellLift: 0.0
            )
        }

        // 3. Running state: lock droplet index and cycle phase directly to exactElapsed
        let continuousDrop = (exactElapsed / safeTotal) * totalDrops
        let completedDrops = min(totalDrops - 1.0, floor(continuousDrop))
        let u = min(1.0, max(0.0, continuousDrop - completedDrops))
        let cycleIndex = Int(completedDrops)

        // Calm, deliberate drop position (subtle predictable sway, never erratic/random)
        let centerNorm = isExpanded ? 0.50 : 0.66
        let swayNorm = sin(Double(cycleIndex) * 0.72) * (isExpanded ? 0.08 : 0.06)
        let dropX = width * (centerNorm + swayNorm)
        let dropRadius = isExpanded ? 3.6 : 2.65

        // Water level BEFORE this droplet lands vs AFTER this droplet lands
        let fillBefore = minFill + (completedDrops / totalDrops) * fillSpan
        let fillAfter = minFill + (min(totalDrops, completedDrops + 1.0) / totalDrops) * fillSpan
        let surfaceBeforeY = height * (1.0 - fillBefore)

        // If the notch is nearly full (surface already touching top lip), finish cleanly with calm swell
        if surfaceBeforeY <= 5.5 {
            return SyncedDropletState(
                x: dropX,
                radius: dropRadius,
                phase: .none,
                impactAge: nil,
                cycleIndex: cycleIndex,
                synchronizedFillFraction: min(maxFill, fillBefore + u * (fillAfter - fillBefore)),
                impactSwellLift: 0.0
            )
        }

        if u < Self.gatherEnd {
            // Phase 1: Gathering meniscus on top lip — water level holds steady waiting for impact!
            let gp = u / Self.gatherEnd
            return SyncedDropletState(
                x: dropX,
                radius: dropRadius,
                phase: .gathering(progress: gp),
                impactAge: nil,
                cycleIndex: cycleIndex,
                synchronizedFillFraction: fillBefore,
                impactSwellLift: 0.0
            )
        } else if u < Self.impactPhase {
            // Phase 2: Pinched off & falling under quadratic gravity — water still holds steady until impact!
            let fallU = (u - Self.gatherEnd) / max(0.001, Self.impactPhase - Self.gatherEnd)
            let startY = dropRadius * 2.2
            let y = startY + max(0.0, surfaceBeforeY - startY) * (fallU * fallU)
            let recoilAge = min(1.0, fallU * 2.6)
            return SyncedDropletState(
                x: dropX,
                radius: dropRadius,
                phase: .falling(y: y, velocityNorm: fallU, recoilAge: recoilAge),
                impactAge: nil,
                cycleIndex: cycleIndex,
                synchronizedFillFraction: fillBefore,
                impactSwellLift: 0.0
            )
        } else {
            // Phase 3: EXACT IMPACT! Water visibly rises from fillBefore -> fillAfter with spring-damped swell!
            let age = (u - Self.impactPhase) / max(0.001, 1.0 - Self.impactPhase)
            // Smooth spring-damped step response: rises promptly on impact with a gentle fluid overshoot
            let riseResponse = 1.0 - exp(-5.8 * age) * cos(age * 4.2)
            let clampedRise = min(1.06, max(0.0, riseResponse))
            let syncedFill = min(maxFill, fillBefore + (fillAfter - fillBefore) * clampedRise)

            // Visible volumetric swell pulse so every single drop clearly lifts & settles the ocean surface
            // (even on 25m/60m timers where each permanent step is sub-pixel)
            let swellEnvelope = sin(min(1.0, age * 1.45) * .pi) * exp(-2.6 * age)
            let swellLift = swellEnvelope * (isExpanded ? 2.6 : 1.55)

            return SyncedDropletState(
                x: dropX,
                radius: dropRadius,
                phase: .impacting(age: age),
                impactAge: age,
                cycleIndex: cycleIndex,
                synchronizedFillFraction: syncedFill,
                impactSwellLift: swellLift
            )
        }
    }

    // MARK: - Scene Rendering

    private func drawOceanScene(context: inout GraphicsContext, size: CGSize, now: Date) {
        let w = size.width
        let h = size.height
        guard w > 4, h > 4 else { return }

        let time = now.timeIntervalSinceReferenceDate
        let t = time * motionScale
        let alphaScale = waterOpacityMultiplier

        let synced = computeSyncedState(width: w, height: h, now: now)
        let baseSurfaceY = h * (1.0 - synced.synchronizedFillFraction) - synced.impactSwellLift

        // 1. Deep dark-ocean ambient backdrop above the waterline
        let fullRect = CGRect(x: 0, y: 0, width: w, height: h)
        let backdropGrad = Gradient(stops: [
            .init(color: Color(red: 0.01, green: 0.04, blue: 0.08).opacity(isExpanded ? 0.24 : 0.44), location: 0.0),
            .init(color: Color(red: 0.02, green: 0.08, blue: 0.14).opacity(isExpanded ? 0.30 : 0.56), location: 1.0),
        ])
        context.fill(
            Path(fullRect),
            with: .linearGradient(backdropGrad, startPoint: .zero, endPoint: CGPoint(x: 0, y: h))
        )

        // 2. Back pelagic ocean swell (deepest sapphire-teal, slowest parallax)
        let backWavePath = makeTrochoidalWavePath(
            width: w,
            height: h,
            baseY: baseSurfaceY - (isExpanded ? 2.6 : 1.4),
            time: t * 0.62 + 1.3,
            ampPrimary: isExpanded ? 3.4 : 1.8,
            ampSecondary: isExpanded ? 1.4 : 0.7,
            freqPrimary: isExpanded ? 1.5 : 1.9,
            synced: synced,
            impactWeight: 0.30
        )
        let backGrad = Gradient(stops: [
            .init(color: Color(red: 0.06, green: 0.44, blue: 0.62).opacity(0.42 * alphaScale), location: 0.0),
            .init(color: Color(red: 0.02, green: 0.24, blue: 0.42).opacity(0.68 * alphaScale), location: 0.52),
            .init(color: Color(red: 0.01, green: 0.10, blue: 0.22).opacity(0.88 * alphaScale), location: 1.0),
        ])
        context.fill(
            backWavePath,
            with: .linearGradient(
                backGrad,
                startPoint: CGPoint(x: 0, y: max(0, baseSurfaceY - 5)),
                endPoint: CGPoint(x: 0, y: h)
            )
        )

        // 3. Middle translucent Mediterranean/Pacific marine teal layer
        let midWavePath = makeTrochoidalWavePath(
            width: w,
            height: h,
            baseY: baseSurfaceY + (isExpanded ? 1.2 : 0.4),
            time: t * 0.94 + 2.9,
            ampPrimary: isExpanded ? 4.2 : 2.2,
            ampSecondary: isExpanded ? 1.7 : 0.85,
            freqPrimary: isExpanded ? 2.0 : 2.5,
            synced: synced,
            impactWeight: 0.68
        )
        let midGrad = Gradient(stops: [
            .init(color: Color(red: 0.22, green: 0.80, blue: 0.90).opacity(0.40 * alphaScale), location: 0.0),
            .init(color: Color(red: 0.04, green: 0.52, blue: 0.74).opacity(0.62 * alphaScale), location: 0.38),
            .init(color: Color(red: 0.01, green: 0.24, blue: 0.44).opacity(0.84 * alphaScale), location: 1.0),
        ])
        context.fill(
            midWavePath,
            with: .linearGradient(
                midGrad,
                startPoint: CGPoint(x: 0, y: max(0, baseSurfaceY - 3)),
                endPoint: CGPoint(x: 0, y: h)
            )
        )

        // 4. Foreground crystal-clear surface layer (Beer-Lambert depth absorption)
        let frontWavePath = makeTrochoidalWavePath(
            width: w,
            height: h,
            baseY: baseSurfaceY + (isExpanded ? 2.8 : 1.1),
            time: t * 1.22,
            ampPrimary: isExpanded ? 3.8 : 2.0,
            ampSecondary: isExpanded ? 1.6 : 0.85,
            freqPrimary: isExpanded ? 2.4 : 2.9,
            synced: synced,
            impactWeight: 1.0
        )
        let frontGrad = Gradient(stops: [
            .init(color: Color(red: 0.56, green: 0.94, blue: 0.98).opacity(0.34 * alphaScale), location: 0.0),
            .init(color: Color(red: 0.08, green: 0.66, blue: 0.84).opacity(0.54 * alphaScale), location: 0.24),
            .init(color: Color(red: 0.02, green: 0.36, blue: 0.58).opacity(0.76 * alphaScale), location: 0.64),
            .init(color: Color(red: 0.01, green: 0.14, blue: 0.30).opacity(0.92 * alphaScale), location: 1.0),
        ])
        context.fill(
            frontWavePath,
            with: .linearGradient(
                frontGrad,
                startPoint: CGPoint(x: 0, y: max(0, baseSurfaceY - 2)),
                endPoint: CGPoint(x: 0, y: h)
            )
        )

        // 5. Underwater refracted caustic rays, entrained impact bubbles & slow ambient micro-bubbles
        context.drawLayer { waterCtx in
            waterCtx.clip(to: midWavePath)
            drawUnderwaterCaustics(
                context: &waterCtx,
                width: w,
                height: h,
                surfaceY: baseSurfaceY,
                time: t,
                alphaScale: alphaScale
            )
            drawAmbientBubbles(
                context: &waterCtx,
                width: w,
                height: h,
                surfaceY: baseSurfaceY,
                time: t,
                alphaScale: alphaScale
            )
            if let impactAge = synced.impactAge {
                drawEntrainedImpactBubbles(
                    context: &waterCtx,
                    x: synced.x,
                    surfaceY: baseSurfaceY,
                    height: h,
                    age: impactAge,
                    seed: synced.cycleIndex,
                    alphaScale: alphaScale
                )
            }
        }

        // 6. Subsurface turquoise glow + razor-thin Fresnel specular meniscus rim
        let frontCrestLine = makeTrochoidalSurfaceLine(
            width: w,
            baseY: baseSurfaceY + (isExpanded ? 2.8 : 1.1),
            time: t * 1.22,
            ampPrimary: isExpanded ? 3.8 : 2.0,
            ampSecondary: isExpanded ? 1.6 : 0.85,
            freqPrimary: isExpanded ? 2.4 : 2.9,
            synced: synced,
            impactWeight: 1.0
        )
        // Soft subsurface scattering glow right beneath the crest
        context.stroke(
            frontCrestLine,
            with: .color(Color(red: 0.40, green: 0.92, blue: 0.98).opacity(0.28 * alphaScale)),
            style: StrokeStyle(lineWidth: isExpanded ? 4.2 : 3.0, lineCap: .round, lineJoin: .round)
        )
        // Crisp bright Fresnel water-air meniscus highlight
        context.stroke(
            frontCrestLine,
            with: .color(Color(red: 0.86, green: 0.99, blue: 1.0).opacity(0.76 * alphaScale)),
            style: StrokeStyle(lineWidth: isExpanded ? 1.25 : 1.0, lineCap: .round, lineJoin: .round)
        )

        let midCrestLine = makeTrochoidalSurfaceLine(
            width: w,
            baseY: baseSurfaceY + (isExpanded ? 1.2 : 0.4),
            time: t * 0.94 + 2.9,
            ampPrimary: isExpanded ? 4.2 : 2.2,
            ampSecondary: isExpanded ? 1.7 : 0.85,
            freqPrimary: isExpanded ? 2.0 : 2.5,
            synced: synced,
            impactWeight: 0.68
        )
        context.stroke(
            midCrestLine,
            with: .color(Color(red: 0.64, green: 0.94, blue: 1.0).opacity(0.30 * alphaScale)),
            style: StrokeStyle(lineWidth: 0.85, lineCap: .round, lineJoin: .round)
        )

        // 7. Synchronized droplet, lip recoil, Worthington jet, splash crown & perspective ripples
        if baseSurfaceY > 5.0 {
            drawSyncedDropletPhase(
                context: &context,
                synced: synced,
                surfaceY: baseSurfaceY,
                alphaScale: alphaScale
            )
        }

        // 8. Subtle legibility scrims so timer digits and expanded controls always stay crisp
        if !isExpanded {
            let leftScrim = Gradient(stops: [
                .init(color: Color.black.opacity(0.42), location: 0.0),
                .init(color: Color.black.opacity(0.18), location: 0.28),
                .init(color: Color.clear, location: 0.48),
            ])
            context.fill(
                Path(fullRect),
                with: .linearGradient(leftScrim, startPoint: .zero, endPoint: CGPoint(x: w, y: 0))
            )
        } else {
            let expandedScrim = Gradient(stops: [
                .init(color: Color.black.opacity(0.36), location: 0.0),
                .init(color: Color.black.opacity(0.14), location: 0.18),
                .init(color: Color.black.opacity(0.08), location: 0.58),
                .init(color: Color.black.opacity(0.18), location: 1.0),
            ])
            context.fill(
                Path(fullRect),
                with: .linearGradient(expandedScrim, startPoint: .zero, endPoint: CGPoint(x: 0, y: h))
            )
        }
    }

    // MARK: - Trochoidal Ocean Wave Geometry (Sharper Crests, Broader Troughs)

    private func waveY(
        x: Double,
        width: Double,
        baseY: Double,
        time: Double,
        ampPrimary: Double,
        ampSecondary: Double,
        freqPrimary: Double,
        synced: SyncedDropletState,
        impactWeight: Double
    ) -> Double {
        let nx = x / max(width, 1.0)

        // Trochoidal shaping: slightly steeper crests & wider calm troughs like real ocean swells
        let raw1 = sin(nx * .pi * 2.0 * freqPrimary + time * 1.35)
        let troch1 = (pow(0.5 + 0.5 * raw1, 1.35) - 0.5) * 2.0 * ampPrimary

        let raw2 = sin(nx * .pi * 2.0 * (freqPrimary * 1.8) - time * 1.95 + 0.8)
        let troch2 = raw2 * ampSecondary

        let capillary = cos(nx * .pi * 2.0 * (freqPrimary * 3.3) + time * 2.8) * (ampSecondary * 0.22)

        // Travelling radial ripple + brief impact depression radiating from the exact droplet hit point
        var rippleOffset = 0.0
        if let age = synced.impactAge {
            let dx = abs(x - synced.x)
            let waveSpeed = isExpanded ? 135.0 : 88.0
            let frontDist = age * waveSpeed

            // Initial sub-surface cavity dip at impact center (first 16% of impact)
            if age < 0.18 && dx < 16.0 {
                let dipEnv = sin((age / 0.18) * .pi) * exp(-dx / 6.5)
                rippleOffset += dipEnv * (isExpanded ? 4.0 : 2.5) * impactWeight
            }

            // Expanding damped travelling wave ring across the entire notch
            let distFromFront = dx - frontDist
            let packetWidth = isExpanded ? 26.0 : 18.0
            let packetEnv = exp(-(distFromFront * distFromFront) / (2.0 * packetWidth * packetWidth))
            let decay = pow(max(0.0, 1.0 - age), 1.15) * exp(-dx / max(45.0, width * 0.45))
            let ringOsc = -cos(distFromFront * 0.24)
            rippleOffset += ringOsc * packetEnv * decay * (isExpanded ? 5.2 : 3.2) * impactWeight
        }

        return baseY + troch1 + troch2 + capillary + rippleOffset
    }

    private func makeTrochoidalWavePath(
        width: Double,
        height: Double,
        baseY: Double,
        time: Double,
        ampPrimary: Double,
        ampSecondary: Double,
        freqPrimary: Double,
        synced: SyncedDropletState,
        impactWeight: Double
    ) -> Path {
        var path = Path()
        let steps = isExpanded ? 76 : 56
        let dx = width / Double(steps)
        let firstY = waveY(
            x: 0, width: width, baseY: baseY, time: time,
            ampPrimary: ampPrimary, ampSecondary: ampSecondary,
            freqPrimary: freqPrimary, synced: synced, impactWeight: impactWeight
        )
        path.move(to: CGPoint(x: 0, y: firstY))
        for i in 1...steps {
            let x = Double(i) * dx
            let y = waveY(
                x: x, width: width, baseY: baseY, time: time,
                ampPrimary: ampPrimary, ampSecondary: ampSecondary,
                freqPrimary: freqPrimary, synced: synced, impactWeight: impactWeight
            )
            path.addLine(to: CGPoint(x: x, y: y))
        }
        path.addLine(to: CGPoint(x: width, y: height + 2))
        path.addLine(to: CGPoint(x: 0, y: height + 2))
        path.closeSubpath()
        return path
    }

    private func makeTrochoidalSurfaceLine(
        width: Double,
        baseY: Double,
        time: Double,
        ampPrimary: Double,
        ampSecondary: Double,
        freqPrimary: Double,
        synced: SyncedDropletState,
        impactWeight: Double
    ) -> Path {
        var path = Path()
        let steps = isExpanded ? 76 : 56
        let dx = width / Double(steps)
        let firstY = waveY(
            x: 0, width: width, baseY: baseY, time: time,
            ampPrimary: ampPrimary, ampSecondary: ampSecondary,
            freqPrimary: freqPrimary, synced: synced, impactWeight: impactWeight
        )
        path.move(to: CGPoint(x: 0, y: firstY))
        for i in 1...steps {
            let x = Double(i) * dx
            let y = waveY(
                x: x, width: width, baseY: baseY, time: time,
                ampPrimary: ampPrimary, ampSecondary: ampSecondary,
                freqPrimary: freqPrimary, synced: synced, impactWeight: impactWeight
            )
            path.addLine(to: CGPoint(x: x, y: y))
        }
        return path
    }

    // MARK: - Underwater Caustics, Ambient Bubbles & Entrained Impact Bubbles

    private func drawUnderwaterCaustics(
        context: inout GraphicsContext,
        width: Double,
        height: Double,
        surfaceY: Double,
        time: Double,
        alphaScale: Double
    ) {
        let waterDepth = max(0, height - surfaceY)
        guard waterDepth > 6 else { return }

        let ribbonCount = isExpanded ? 6 : 4
        for i in 0..<ribbonCount {
            let frac = (Double(i) + 0.5) / Double(ribbonCount)
            let sway = sin(time * 0.72 + Double(i) * 1.85) * (isExpanded ? 22.0 : 11.0)
            let topX = width * frac + sway
            let bottomX = topX + (isExpanded ? 26.0 : 12.0) + cos(time * 0.55 + Double(i)) * 7.0
            let ribbonWidth = isExpanded ? 24.0 : 13.0

            var beam = Path()
            beam.move(to: CGPoint(x: topX - ribbonWidth * 0.30, y: surfaceY))
            beam.addLine(to: CGPoint(x: topX + ribbonWidth * 0.30, y: surfaceY))
            beam.addLine(to: CGPoint(x: bottomX + ribbonWidth * 0.62, y: height))
            beam.addLine(to: CGPoint(x: bottomX - ribbonWidth * 0.62, y: height))
            beam.closeSubpath()

            let shimmer = 0.075 + 0.055 * sin(time * 1.3 + Double(i) * 2.2)
            let grad = Gradient(stops: [
                .init(color: Color(red: 0.68, green: 0.97, blue: 1.0).opacity(shimmer * alphaScale), location: 0.0),
                .init(color: Color(red: 0.24, green: 0.82, blue: 0.94).opacity(shimmer * 0.32 * alphaScale), location: 0.58),
                .init(color: Color.clear, location: 1.0),
            ])
            context.fill(
                beam,
                with: .linearGradient(
                    grad,
                    startPoint: CGPoint(x: topX, y: surfaceY),
                    endPoint: CGPoint(x: bottomX, y: height)
                )
            )
        }
    }

    private func drawAmbientBubbles(
        context: inout GraphicsContext,
        width: Double,
        height: Double,
        surfaceY: Double,
        time: Double,
        alphaScale: Double
    ) {
        let waterDepth = height - surfaceY
        guard waterDepth > 12 else { return }

        let count = isExpanded ? 9 : 5
        for i in 0..<count {
            let seed = Double(i) * 1.732
            let cycle = 5.2 + Double(i % 4) * 1.3
            let prog = (time + seed * 2.4).truncatingRemainder(dividingBy: cycle) / cycle
            let y = height - prog * (waterDepth - 2.0)
            let baseX = width * (0.10 + 0.80 * (Double((i * 37) % 100) / 100.0))
            let wobble = sin(prog * .pi * 3.5 + seed) * (isExpanded ? 3.8 : 1.8)
            let x = baseX + wobble
            let r = (isExpanded ? 1.55 : 1.0) + Double(i % 3) * 0.35

            let fade = sin(prog * .pi)
            let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(Color(red: 0.80, green: 0.98, blue: 1.0).opacity(0.40 * fade * alphaScale)),
                lineWidth: 0.7
            )
            let glint = CGRect(x: x - r * 0.42, y: y - r * 0.42, width: r * 0.40, height: r * 0.40)
            context.fill(
                Path(ellipseIn: glint),
                with: .color(Color.white.opacity(0.65 * fade * alphaScale))
            )
        }
    }

    /// Tiny silver-white air bubbles plunged below the surface on droplet impact, then floating back up.
    private func drawEntrainedImpactBubbles(
        context: inout GraphicsContext,
        x: Double,
        surfaceY: Double,
        height: Double,
        age: Double,
        seed: Int,
        alphaScale: Double
    ) {
        let waterDepth = height - surfaceY
        guard waterDepth > 8, age < 0.92 else { return }

        let maxPlunge = min(waterDepth * 0.65, isExpanded ? 18.0 : 10.0)
        let specs: [(dx: Double, depthMul: Double, r: Double)] = [
            (-3.2, 1.0, 1.35),
            (2.8, 0.82, 1.15),
            (0.4, 0.58, 0.95),
        ]
        for (idx, s) in specs.enumerated() {
            // Plunge down fast in first 25% of age, then float gently back to the surface
            let depthCurve = sin(min(1.0, age / 0.92) * .pi) * pow(1.0 - age, 0.35)
            let bx = x + s.dx * (isExpanded ? 1.35 : 0.85) + sin(age * 9.0 + Double(idx + seed)) * 1.4
            let by = surfaceY + 2.0 + maxPlunge * s.depthMul * depthCurve
            let fade = sin(min(1.0, age / 0.92) * .pi)
            let r = s.r * (isExpanded ? 1.15 : 0.82)

            let rect = CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(Color(red: 0.86, green: 0.99, blue: 1.0).opacity(0.62 * fade * alphaScale)),
                lineWidth: 0.75
            )
            let glint = CGRect(x: bx - r * 0.4, y: by - r * 0.4, width: r * 0.45, height: r * 0.45)
            context.fill(
                Path(ellipseIn: glint),
                with: .color(Color.white.opacity(0.85 * fade * alphaScale))
            )
        }
    }

    // MARK: - Refractive Glass Droplet, Lip Recoil & Impact Splash

    private func drawSyncedDropletPhase(
        context: inout GraphicsContext,
        synced: SyncedDropletState,
        surfaceY: Double,
        alphaScale: Double
    ) {
        switch synced.phase {
        case .none:
            break

        case .gathering(let p):
            drawGatheringMeniscus(
                context: &context,
                x: synced.x,
                radius: synced.radius,
                progress: p,
                alphaScale: alphaScale
            )

        case .falling(let y, let velNorm, let recoilAge):
            // Tiny recoiling residual bead snapping back onto the top lip right after pinch-off
            if recoilAge < 1.0 {
                drawLipRecoilBead(
                    context: &context,
                    x: synced.x,
                    radius: synced.radius,
                    recoilAge: recoilAge,
                    alphaScale: alphaScale
                )
            }
            drawRefractiveTeardrop(
                context: &context,
                x: synced.x,
                y: y,
                radius: synced.radius,
                velocityNorm: velNorm,
                alphaScale: alphaScale
            )

        case .impacting(let age):
            drawImpactSplashAndJet(
                context: &context,
                x: synced.x,
                surfaceY: surfaceY,
                radius: synced.radius,
                age: age,
                seed: synced.cycleIndex,
                alphaScale: alphaScale
            )
        }
    }

    /// Surface-tension bead gathering on the top notch edge, stretching its neck before pinch-off.
    private func drawGatheringMeniscus(
        context: inout GraphicsContext,
        x: Double,
        radius: Double,
        progress p: Double,
        alphaScale: Double
    ) {
        let swell = pow(p, 0.68)
        let r = radius * (0.36 + 0.66 * swell)
        let dropY = r * (0.40 + 1.55 * pow(p, 2.0))
        let neckHalfW = r * max(0.14, 1.08 - p * 0.94)

        var meniscus = Path()
        meniscus.move(to: CGPoint(x: x - r * 1.55, y: 0))
        meniscus.addQuadCurve(
            to: CGPoint(x: x - neckHalfW, y: dropY * 0.56),
            control: CGPoint(x: x - neckHalfW * 1.35, y: 0.35)
        )
        meniscus.addCurve(
            to: CGPoint(x: x, y: dropY + r),
            control1: CGPoint(x: x - r * 1.06, y: dropY + r * 0.45),
            control2: CGPoint(x: x - r * 0.52, y: dropY + r)
        )
        meniscus.addCurve(
            to: CGPoint(x: x + neckHalfW, y: dropY * 0.56),
            control1: CGPoint(x: x + r * 0.52, y: dropY + r),
            control2: CGPoint(x: x + r * 1.06, y: dropY + r * 0.45)
        )
        meniscus.addQuadCurve(
            to: CGPoint(x: x + r * 1.55, y: 0),
            control: CGPoint(x: x + neckHalfW * 1.35, y: 0.35)
        )
        meniscus.closeSubpath()

        // Clear refractive glass fill (luminous focused caustic at the bottom belly)
        let dropGrad = Gradient(stops: [
            .init(color: Color(red: 0.72, green: 0.96, blue: 1.0).opacity(0.32 * alphaScale), location: 0.0),
            .init(color: Color(red: 0.16, green: 0.76, blue: 0.92).opacity(0.58 * alphaScale), location: 0.58),
            .init(color: Color(red: 0.68, green: 0.97, blue: 1.0).opacity(0.88 * alphaScale), location: 0.88),
            .init(color: Color(red: 0.06, green: 0.46, blue: 0.74).opacity(0.76 * alphaScale), location: 1.0),
        ])
        context.fill(
            meniscus,
            with: .linearGradient(dropGrad, startPoint: CGPoint(x: x, y: 0), endPoint: CGPoint(x: x, y: dropY + r))
        )
        context.stroke(
            meniscus,
            with: .color(Color.white.opacity(0.42 * swell * alphaScale)),
            lineWidth: 0.6
        )

        // Bright upper-left specular catch-light
        let glintR = max(0.75, r * 0.34)
        let glintRect = CGRect(x: x - r * 0.48, y: dropY - r * 0.12, width: glintR, height: glintR * 1.35)
        context.fill(
            Path(ellipseIn: glintRect),
            with: .color(Color.white.opacity(0.88 * swell * alphaScale))
        )
    }

    /// Tiny elastic bead recoiling back onto the top lip right after droplet pinch-off.
    private func drawLipRecoilBead(
        context: inout GraphicsContext,
        x: Double,
        radius: Double,
        recoilAge: Double,
        alphaScale: Double
    ) {
        let damp = exp(-4.5 * recoilAge) * abs(cos(recoilAge * 6.5))
        let h = radius * 0.75 * damp
        guard h > 0.3 else { return }
        let halfW = radius * (0.95 + (1.0 - damp) * 0.35)

        var bead = Path()
        bead.move(to: CGPoint(x: x - halfW, y: 0))
        bead.addQuadCurve(to: CGPoint(x: x + halfW, y: 0), control: CGPoint(x: x, y: h * 2.0))
        bead.closeSubpath()
        context.fill(
            bead,
            with: .color(Color(red: 0.62, green: 0.94, blue: 1.0).opacity(0.65 * (1.0 - recoilAge) * alphaScale))
        )
    }

    /// Crystal-clear refractive water teardrop with internal caustic crescent & glass rim.
    private func drawRefractiveTeardrop(
        context: inout GraphicsContext,
        x: Double,
        y: Double,
        radius: Double,
        velocityNorm: Double,
        alphaScale: Double
    ) {
        let stretch = 1.12 + velocityNorm * 1.05
        let wR = radius * (1.0 - velocityNorm * 0.12)
        let tailLen = radius * (1.35 + stretch * 0.82)

        var tear = Path()
        tear.move(to: CGPoint(x: x, y: y - tailLen))
        tear.addCurve(
            to: CGPoint(x: x + wR, y: y + radius * 0.15),
            control1: CGPoint(x: x + wR * 0.24, y: y - tailLen * 0.36),
            control2: CGPoint(x: x + wR * 1.06, y: y - radius * 0.42)
        )
        tear.addCurve(
            to: CGPoint(x: x, y: y + radius * 1.04),
            control1: CGPoint(x: x + wR * 0.94, y: y + radius * 0.80),
            control2: CGPoint(x: x + wR * 0.48, y: y + radius * 1.04)
        )
        tear.addCurve(
            to: CGPoint(x: x - wR, y: y + radius * 0.15),
            control1: CGPoint(x: x - wR * 0.48, y: y + radius * 1.04),
            control2: CGPoint(x: x - wR * 0.94, y: y + radius * 0.80)
        )
        tear.addCurve(
            to: CGPoint(x: x, y: y - tailLen),
            control1: CGPoint(x: x - wR * 1.06, y: y - radius * 0.42),
            control2: CGPoint(x: x - wR * 0.24, y: y - tailLen * 0.36)
        )
        tear.closeSubpath()

        // Translucent lens-like body gradient (dark refracted upper-mid, bright caustic lower belly)
        let grad = Gradient(stops: [
            .init(color: Color(red: 0.78, green: 0.97, blue: 1.0).opacity(0.40 * alphaScale), location: 0.0),
            .init(color: Color(red: 0.12, green: 0.68, blue: 0.88).opacity(0.62 * alphaScale), location: 0.52),
            .init(color: Color(red: 0.72, green: 0.98, blue: 1.0).opacity(0.92 * alphaScale), location: 0.86),
            .init(color: Color(red: 0.06, green: 0.44, blue: 0.72).opacity(0.84 * alphaScale), location: 1.0),
        ])
        context.fill(
            tear,
            with: .linearGradient(grad, startPoint: CGPoint(x: x, y: y - tailLen), endPoint: CGPoint(x: x, y: y + radius))
        )

        // Hairline glass Fresnel rim
        context.stroke(
            tear,
            with: .color(Color.white.opacity(0.52 * alphaScale)),
            lineWidth: 0.65
        )

        // Focused lower-belly caustic crescent (light refracted through the water lens)
        let causticW = wR * 1.05
        let causticH = radius * 0.42
        let causticRect = CGRect(x: x - causticW * 0.5, y: y + radius * 0.46, width: causticW, height: causticH)
        context.fill(
            Path(ellipseIn: causticRect),
            with: .color(Color(red: 0.82, green: 0.99, blue: 1.0).opacity(0.68 * alphaScale))
        )

        // Crisp upper-left specular highlight
        let glintW = max(0.85, wR * 0.42)
        let glintH = glintW * 1.5
        let glintRect = CGRect(x: x - wR * 0.48, y: y - radius * 0.18, width: glintW, height: glintH)
        context.fill(
            Path(ellipseIn: glintRect),
            with: .color(Color.white.opacity(0.94 * alphaScale))
        )
    }

    /// Realistic impact: expanding perspective ripples, splash crown, Worthington central rebound jet & micro-droplets.
    private func drawImpactSplashAndJet(
        context: inout GraphicsContext,
        x: Double,
        surfaceY: Double,
        radius: Double,
        age: Double,
        seed: Int,
        alphaScale: Double
    ) {
        let fade = pow(max(0.0, 1.0 - age), 1.3)

        // 1. Two expanding perspective surface ripples
        for ring in 0..<2 {
            let ringAge = age - Double(ring) * 0.13
            guard ringAge > 0 && ringAge < 0.95 else { continue }
            let ringFade = pow(1.0 - ringAge, 1.45)
            let rx = radius * (1.8 + ringAge * (isExpanded ? 14.0 : 9.5))
            let ry = max(1.1, rx * 0.22)
            let rect = CGRect(x: x - rx, y: surfaceY + 1.0 - ry, width: rx * 2, height: ry * 2)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(Color(red: 0.84, green: 0.99, blue: 1.0).opacity(0.70 * ringFade * alphaScale)),
                lineWidth: max(0.5, 1.3 * ringFade)
            )
        }

        // 2. Translucent splash crown (opens immediately upon impact: 0.00...0.36)
        if age < 0.38 {
            let crownU = age / 0.38
            let crownLift = sin(crownU * .pi) * (isExpanded ? 8.2 : 5.0)
            let crownSpread = radius * (1.2 + crownU * 2.4)
            var crown = Path()
            crown.move(to: CGPoint(x: x - crownSpread, y: surfaceY + 1.0))
            crown.addQuadCurve(
                to: CGPoint(x: x - crownSpread * 0.48, y: surfaceY - crownLift),
                control: CGPoint(x: x - crownSpread * 0.84, y: surfaceY - crownLift * 0.42)
            )
            crown.addQuadCurve(
                to: CGPoint(x: x, y: surfaceY - crownLift * 0.30),
                control: CGPoint(x: x - crownSpread * 0.22, y: surfaceY - crownLift * 0.22)
            )
            crown.addQuadCurve(
                to: CGPoint(x: x + crownSpread * 0.48, y: surfaceY - crownLift),
                control: CGPoint(x: x + crownSpread * 0.22, y: surfaceY - crownLift * 0.22)
            )
            crown.addQuadCurve(
                to: CGPoint(x: x + crownSpread, y: surfaceY + 1.0),
                control: CGPoint(x: x + crownSpread * 0.84, y: surfaceY - crownLift * 0.42)
            )
            context.stroke(
                crown,
                with: .color(Color(red: 0.82, green: 0.98, blue: 1.0).opacity(0.76 * (1.0 - crownU) * alphaScale)),
                style: StrokeStyle(lineWidth: 1.1, lineCap: .round, lineJoin: .round)
            )
        }

        // 3. Worthington central rebound water spire (rises right after crown: 0.16...0.56)
        if age > 0.14 && age < 0.58 {
            let jetU = (age - 0.14) / 0.44
            let jetH = sin(jetU * .pi) * (isExpanded ? 9.5 : 5.8)
            let jetW = radius * 0.48 * (1.0 - jetU * 0.35)

            var spire = Path()
            spire.move(to: CGPoint(x: x - jetW * 1.4, y: surfaceY + 1.0))
            spire.addQuadCurve(
                to: CGPoint(x: x, y: surfaceY - jetH),
                control: CGPoint(x: x - jetW * 0.3, y: surfaceY - jetH * 0.45)
            )
            spire.addQuadCurve(
                to: CGPoint(x: x + jetW * 1.4, y: surfaceY + 1.0),
                control: CGPoint(x: x + jetW * 0.3, y: surfaceY - jetH * 0.45)
            )
            spire.closeSubpath()

            context.fill(
                spire,
                with: .color(Color(red: 0.72, green: 0.96, blue: 1.0).opacity(0.72 * sin(jetU * .pi) * alphaScale))
            )

            // Tiny pearl tip at top of Worthington jet
            let tipR = max(0.75, jetW * 0.68)
            let tipRect = CGRect(x: x - tipR, y: surfaceY - jetH - tipR * 0.7, width: tipR * 2, height: tipR * 2)
            context.fill(
                Path(ellipseIn: tipRect),
                with: .color(Color.white.opacity(0.86 * sin(jetU * .pi) * alphaScale))
            )
        }

        // 4. Ballistic micro-droplets arcing outward under gravity
        if age < 0.68 {
            let microU = age / 0.68
            let gravity = isExpanded ? 36.0 : 23.0
            let specs: [(vx: Double, vy: Double, size: Double)] = [
                (-11.0, 16.0, 1.05),
                (11.6, 17.0, 1.0),
                (-4.8, 19.5, 0.80),
                (5.8, 13.5, 0.76),
            ]
            for (idx, s) in specs.enumerated() {
                let jitter = 0.92 + 0.16 * sin(Double(seed * 3 + idx * 7))
                let vx = s.vx * (isExpanded ? 1.15 : 0.76) * jitter
                let vy = s.vy * (isExpanded ? 1.12 : 0.74) * jitter
                let px = x + vx * microU
                let py = surfaceY - (vy * microU - 0.5 * gravity * microU * microU)
                if py <= surfaceY + 2.0 {
                    let mr = max(0.65, s.size * (1.0 - microU * 0.42))
                    let rect = CGRect(x: px - mr, y: py - mr, width: mr * 2, height: mr * 2)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color(Color(red: 0.86, green: 0.99, blue: 1.0).opacity(0.88 * fade * alphaScale))
                    )
                }
            }
        }
    }
}
