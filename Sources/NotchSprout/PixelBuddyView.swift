import SwiftUI

enum FocusCompanion: String, CaseIterable, Identifiable {
    case jar = "Jar"
    case candle = "Candle"
    case bloom = "Bloom"
    case drift = "Drift"

    var id: String { rawValue }
}

struct FocusCompanionView: View {
    let companion: FocusCompanion
    let state: TimerViewModel.State
    var progress: Double = 0
    var size: CGFloat = 24

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: state != .running)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            let p = state == .finished ? 1.0 : (state == .idle ? 0.35 : max(0.0, min(1.0, progress)))

            Canvas { ctx, canvasSize in
                switch companion {
                case .jar:
                    drawRealisticWaterJar(ctx: ctx, size: canvasSize, time: time, progress: p)
                case .candle:
                    drawRealisticDrippingCandle(ctx: ctx, size: canvasSize, time: time, progress: p)
                case .bloom:
                    drawRealisticBloomingFlower(ctx: ctx, size: canvasSize, time: time, progress: p)
                case .drift:
                    drawRealisticMelancholyDrift(ctx: ctx, size: canvasSize, time: time, progress: p)
                }
            }
            .frame(width: size, height: size)
        }
    }

    // MARK: - 1. Realistic Clear Glass Water Bottle with Gentle Ripples, Glass Refraction & Micro-Bubbles
    private func drawRealisticWaterJar(ctx: GraphicsContext, size: CGSize, time: Double, progress: Double) {
        let w = size.width
        let h = size.height

        // Soft contact shadow underneath the glass base
        let shadowRect = CGRect(x: w * 0.20, y: h * 0.92, width: w * 0.60, height: h * 0.065)
        ctx.fill(Path(ellipseIn: shadowRect), with: .color(.black.opacity(0.18)))

        // Wooden cork stopper with natural warm shading
        let corkRect = CGRect(x: w * 0.36, y: h * 0.05, width: w * 0.28, height: h * 0.12)
        ctx.fill(
            Path(roundedRect: corkRect, cornerRadius: 2.2),
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.78, green: 0.56, blue: 0.34),
                    Color(red: 0.58, green: 0.39, blue: 0.21),
                    Color(red: 0.42, green: 0.27, blue: 0.14)
                ]),
                startPoint: CGPoint(x: corkRect.minX, y: corkRect.minY),
                endPoint: CGPoint(x: corkRect.maxX, y: corkRect.maxY)
            )
        )

        // Glass neck rim collar
        let rimRect = CGRect(x: w * 0.29, y: h * 0.155, width: w * 0.42, height: h * 0.058)
        ctx.fill(
            Path(roundedRect: rimRect, cornerRadius: 2.2),
            with: .linearGradient(
                Gradient(colors: [.white.opacity(0.55), .white.opacity(0.18), .white.opacity(0.40)]),
                startPoint: CGPoint(x: rimRect.minX, y: rimRect.midY),
                endPoint: CGPoint(x: rimRect.maxX, y: rimRect.midY)
            )
        )

        // Bottle silhouette
        var jarPath = Path()
        jarPath.move(to: CGPoint(x: w * 0.32, y: h * 0.21))
        jarPath.addLine(to: CGPoint(x: w * 0.68, y: h * 0.21))
        jarPath.addLine(to: CGPoint(x: w * 0.68, y: h * 0.28))
        jarPath.addQuadCurve(to: CGPoint(x: w * 0.83, y: h * 0.41), control: CGPoint(x: w * 0.83, y: h * 0.30))
        jarPath.addLine(to: CGPoint(x: w * 0.83, y: h * 0.82))
        jarPath.addQuadCurve(to: CGPoint(x: w * 0.69, y: h * 0.94), control: CGPoint(x: w * 0.83, y: h * 0.94))
        jarPath.addLine(to: CGPoint(x: w * 0.31, y: h * 0.94))
        jarPath.addQuadCurve(to: CGPoint(x: w * 0.17, y: h * 0.82), control: CGPoint(x: w * 0.17, y: h * 0.94))
        jarPath.addLine(to: CGPoint(x: w * 0.17, y: h * 0.41))
        jarPath.addQuadCurve(to: CGPoint(x: w * 0.32, y: h * 0.28), control: CGPoint(x: w * 0.17, y: h * 0.30))
        jarPath.closeSubpath()

        ctx.drawLayer { sub in
            sub.clip(to: jarPath)

            // Clear translucent glass body tint
            sub.fill(
                jarPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.78, green: 0.92, blue: 0.99).opacity(0.18),
                        Color(red: 0.55, green: 0.80, blue: 0.96).opacity(0.08),
                        Color(red: 0.72, green: 0.90, blue: 0.98).opacity(0.16)
                    ]),
                    startPoint: CGPoint(x: w * 0.15, y: 0),
                    endPoint: CGPoint(x: w * 0.85, y: h)
                )
            )

            let fillTop = h * 0.90 - (h * 0.58 * CGFloat(progress))
            // Calm, subtle real-water sway (not choppy)
            let amp: CGFloat = (state == .running) ? max(0.7, h * 0.024) : max(0.25, h * 0.008)

            // Back water layer (soft deeper depth)
            var backWave = Path()
            backWave.move(to: CGPoint(x: 0, y: h))
            backWave.addLine(to: CGPoint(x: 0, y: fillTop))
            for x in stride(from: 0.0, through: Double(w), by: 1.5) {
                let norm = x / Double(w)
                let y = Double(fillTop) + sin(norm * .pi * 1.8 - time * 1.35 + 1.2) * Double(amp * 0.75)
                backWave.addLine(to: CGPoint(x: x, y: y))
            }
            backWave.addLine(to: CGPoint(x: w, y: h))
            backWave.closeSubpath()
            sub.fill(backWave, with: .color(Color(red: 0.10, green: 0.46, blue: 0.80).opacity(0.62)))

            // Front crystal water layer
            var frontWave = Path()
            var meniscus = Path()
            frontWave.move(to: CGPoint(x: 0, y: h))
            for x in stride(from: 0.0, through: Double(w), by: 1.2) {
                let norm = x / Double(w)
                let y = Double(fillTop) + (sin(norm * .pi * 2.0 + time * 1.65) + cos(norm * .pi * 3.0 - time * 1.05) * 0.25) * Double(amp)
                if x == 0.0 {
                    frontWave.addLine(to: CGPoint(x: x, y: y))
                    meniscus.move(to: CGPoint(x: x, y: y))
                } else {
                    frontWave.addLine(to: CGPoint(x: x, y: y))
                    meniscus.addLine(to: CGPoint(x: x, y: y))
                }
            }
            frontWave.addLine(to: CGPoint(x: w, y: h))
            frontWave.closeSubpath()
            sub.fill(
                frontWave,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.42, green: 0.86, blue: 0.99).opacity(0.86),
                        Color(red: 0.16, green: 0.58, blue: 0.90).opacity(0.92),
                        Color(red: 0.09, green: 0.36, blue: 0.72).opacity(0.96)
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: fillTop),
                    endPoint: CGPoint(x: w * 0.5, y: h)
                )
            )

            // Crisp bright water surface meniscus rim
            sub.stroke(meniscus, with: .color(.white.opacity(0.70)), lineWidth: max(0.7, w * 0.025))

            // Delicate, tiny rising micro-bubbles inside the water when running
            if state == .running && progress > 0.14 {
                for i in 0..<3 {
                    let speed = 0.15 + Double(i) * 0.04
                    let cycle = (time * speed + Double(i) * 0.34).truncatingRemainder(dividingBy: 1.0)
                    let bx = w * (0.34 + CGFloat(i) * 0.16) + CGFloat(sin(time * 2.0 + Double(i) * 1.7)) * w * 0.018
                    let by = h * 0.90 - CGFloat(cycle) * max(4, (h * 0.90 - fillTop - 3))
                    if by > fillTop + 2.5 {
                        let br = max(0.75, w * (0.018 + CGFloat(i % 2) * 0.008))
                        let alpha = sin(cycle * .pi) * 0.55
                        sub.stroke(
                            Path(ellipseIn: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2)),
                            with: .color(.white.opacity(alpha)),
                            lineWidth: max(0.5, w * 0.014)
                        )
                    }
                }
            }

            // Thick glass base refraction glow at the bottom
            let baseGlow = CGRect(x: w * 0.22, y: h * 0.87, width: w * 0.56, height: h * 0.06)
            sub.fill(Path(roundedRect: baseGlow, cornerRadius: 3), with: .color(.white.opacity(0.18)))
        }

        // Smooth curved glass specular reflection on left wall
        var leftShine = Path()
        leftShine.move(to: CGPoint(x: w * 0.24, y: h * 0.43))
        leftShine.addLine(to: CGPoint(x: w * 0.24, y: h * 0.79))
        ctx.stroke(leftShine, with: .color(.white.opacity(0.45)), style: StrokeStyle(lineWidth: max(1.1, w * 0.045), lineCap: .round))

        // Subtle secondary right-wall glass rim reflection
        var rightShine = Path()
        rightShine.move(to: CGPoint(x: w * 0.76, y: h * 0.46))
        rightShine.addLine(to: CGPoint(x: w * 0.76, y: h * 0.72))
        ctx.stroke(rightShine, with: .color(.white.opacity(0.20)), style: StrokeStyle(lineWidth: max(0.8, w * 0.025), lineCap: .round))

        // Crisp glass outline
        ctx.stroke(jarPath, with: .color(Color(red: 0.74, green: 0.88, blue: 0.96).opacity(0.78)), lineWidth: max(1.0, w * 0.032))
    }

    // MARK: - 2. Realistic Dripping Wax Candle with Multi-Layer Flickering Flame
    private func drawRealisticDrippingCandle(ctx: GraphicsContext, size: CGSize, time: Double, progress: Double) {
        let w = size.width
        let h = size.height

        // Candle melts down gently as progress advances
        let waxTopY = h * (0.42 + CGFloat(progress) * 0.24)
        let waxBottomY = h * 0.92
        let waxLeft = w * 0.29
        let waxW = w * 0.42
        let waxH = max(h * 0.18, waxBottomY - waxTopY)

        // Warm radial flame glow halo
        let flicker = sin(time * 9.2) * 0.04 + cos(time * 15.6) * 0.025
        let flameCenter = CGPoint(x: w * 0.5 + CGFloat(sin(time * 6.4)) * w * 0.025, y: waxTopY - h * 0.16)
        ctx.fill(
            Path(ellipseIn: CGRect(x: flameCenter.x - w * 0.42, y: flameCenter.y - h * 0.28, width: w * 0.84, height: h * 0.56)),
            with: .radialGradient(
                Gradient(colors: [
                    Color(red: 1.0, green: 0.76, blue: 0.28).opacity(0.42 + flicker),
                    Color(red: 1.0, green: 0.48, blue: 0.12).opacity(0.14),
                    .clear
                ]),
                center: flameCenter,
                startRadius: 1,
                endRadius: w * 0.42
            )
        )

        // Brass/ceramic candle dish at base
        let dishRect = CGRect(x: w * 0.16, y: waxBottomY - h * 0.02, width: w * 0.68, height: h * 0.08)
        ctx.fill(
            Path(roundedRect: dishRect, cornerRadius: 3),
            with: .linearGradient(
                Gradient(colors: [Color(red: 0.62, green: 0.46, blue: 0.30), Color(red: 0.38, green: 0.26, blue: 0.16)]),
                startPoint: CGPoint(x: dishRect.minX, y: dishRect.midY),
                endPoint: CGPoint(x: dishRect.maxX, y: dishRect.midY)
            )
        )

        // Realistic 3D-shaded ivory wax pillar
        let waxRect = CGRect(x: waxLeft, y: waxTopY, width: waxW, height: waxH)
        ctx.fill(
            Path(roundedRect: waxRect, cornerRadius: 3.5),
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.99, green: 0.95, blue: 0.85),
                    Color(red: 0.94, green: 0.86, blue: 0.72),
                    Color(red: 0.82, green: 0.71, blue: 0.56)
                ]),
                startPoint: CGPoint(x: waxRect.minX, y: waxRect.midY),
                endPoint: CGPoint(x: waxRect.maxX, y: waxRect.midY)
            )
        )

        // Glowing molten wax pool on top rim
        let poolRect = CGRect(x: waxLeft + 1, y: waxTopY - h * 0.025, width: waxW - 2, height: h * 0.06)
        ctx.fill(
            Path(ellipseIn: poolRect),
            with: .radialGradient(
                Gradient(colors: [
                    Color(red: 1.0, green: 0.90, blue: 0.58),
                    Color(red: 0.97, green: 0.88, blue: 0.72)
                ]),
                center: CGPoint(x: w * 0.5, y: waxTopY),
                startRadius: 0.5,
                endRadius: waxW * 0.5
            )
        )

        // Animated Realistic Dripping Wax Rivulets sliding down the sides!
        let dripSpecs: [(xFrac: CGFloat, speed: Double, maxLen: CGFloat, phase: Double)] = [
            (0.34, 0.11, 0.34, 0.1),
            (0.54, 0.08, 0.26, 0.55),
            (0.65, 0.13, 0.42, 0.82)
        ]
        for drip in dripSpecs {
            let cycle = (time * drip.speed + drip.phase).truncatingRemainder(dividingBy: 1.0)
            let len = min(waxH - 2, h * drip.maxLen * CGFloat(0.25 + 0.75 * cycle))
            let dx = w * drip.xFrac
            let dripW = max(2.2, w * 0.068)

            // Wax trail
            let trailRect = CGRect(x: dx - dripW / 2, y: waxTopY + 1, width: dripW, height: len)
            ctx.fill(
                Path(roundedRect: trailRect, cornerRadius: dripW * 0.5),
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 1.0, green: 0.97, blue: 0.88),
                        Color(red: 0.93, green: 0.84, blue: 0.68)
                    ]),
                    startPoint: CGPoint(x: dx, y: waxTopY),
                    endPoint: CGPoint(x: dx, y: waxTopY + len)
                )
            )
            // Rounded molten droplet bead at bottom tip of drip
            let beadR = dripW * 0.68
            ctx.fill(
                Path(ellipseIn: CGRect(x: dx - beadR, y: waxTopY + len - beadR * 0.8, width: beadR * 2, height: beadR * 2.1)),
                with: .color(Color(red: 1.0, green: 0.96, blue: 0.84))
            )
        }

        // Charred wick
        ctx.stroke(
            Path { p in
                p.move(to: CGPoint(x: w * 0.5, y: waxTopY))
                p.addLine(to: CGPoint(x: w * 0.5 + CGFloat(sin(time * 4)) * 0.6, y: waxTopY - h * 0.07))
            },
            with: .color(Color(red: 0.18, green: 0.14, blue: 0.12)),
            style: StrokeStyle(lineWidth: max(1.2, w * 0.038), lineCap: .round)
        )

        // Multi-layered Realistic Flickering Flame
        let sway = CGFloat(sin(time * 7.5) * 0.04 + cos(time * 13.0) * 0.02) * w
        let flameBaseY = waxTopY - h * 0.06
        let flameTipY = flameBaseY - h * (0.24 + CGFloat(flicker) * 0.4)

        var outerFlame = Path()
        outerFlame.move(to: CGPoint(x: w * 0.5, y: flameBaseY))
        outerFlame.addCurve(
            to: CGPoint(x: w * 0.5 + sway, y: flameTipY),
            control1: CGPoint(x: w * 0.34, y: flameBaseY - h * 0.05),
            control2: CGPoint(x: w * 0.42 + sway * 0.6, y: flameTipY + h * 0.08)
        )
        outerFlame.addCurve(
            to: CGPoint(x: w * 0.5, y: flameBaseY),
            control1: CGPoint(x: w * 0.58 + sway * 0.6, y: flameTipY + h * 0.08),
            control2: CGPoint(x: w * 0.66, y: flameBaseY - h * 0.05)
        )
        outerFlame.closeSubpath()

        ctx.fill(
            outerFlame,
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 1.0, green: 0.94, blue: 0.55),
                    Color(red: 1.0, green: 0.64, blue: 0.12),
                    Color(red: 0.94, green: 0.34, blue: 0.06)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: flameTipY),
                endPoint: CGPoint(x: w * 0.5, y: flameBaseY)
            )
        )

        // Bright white-gold core + tiny blue flame base
        let coreRect = CGRect(x: w * 0.44 + sway * 0.25, y: flameBaseY - h * 0.13, width: w * 0.12, height: h * 0.11)
        ctx.fill(Path(ellipseIn: coreRect), with: .color(Color(red: 1.0, green: 0.98, blue: 0.85)))
        let blueBase = CGRect(x: w * 0.46, y: flameBaseY - h * 0.045, width: w * 0.08, height: h * 0.045)
        ctx.fill(Path(ellipseIn: blueBase), with: .color(Color(red: 0.30, green: 0.62, blue: 1.0).opacity(0.85)))
    }

    // MARK: - 3. Realistic Painterly Blooming Flower in Terracotta Pot
    private func drawRealisticBloomingFlower(ctx: GraphicsContext, size: CGSize, time: Double, progress: Double) {
        let w = size.width
        let h = size.height
        let sway = CGFloat(sin(time * 2.0)) * w * 0.035

        // Warm terracotta pot with shaded rim
        var pot = Path()
        pot.move(to: CGPoint(x: w * 0.30, y: h * 0.72))
        pot.addLine(to: CGPoint(x: w * 0.70, y: h * 0.72))
        pot.addLine(to: CGPoint(x: w * 0.64, y: h * 0.94))
        pot.addLine(to: CGPoint(x: w * 0.36, y: h * 0.94))
        pot.closeSubpath()
        ctx.fill(
            pot,
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.82, green: 0.44, blue: 0.28),
                    Color(red: 0.66, green: 0.30, blue: 0.18)
                ]),
                startPoint: CGPoint(x: w * 0.30, y: h * 0.82),
                endPoint: CGPoint(x: w * 0.70, y: h * 0.82)
            )
        )
        ctx.fill(
            Path(roundedRect: CGRect(x: w * 0.26, y: h * 0.68, width: w * 0.48, height: h * 0.07), cornerRadius: 2),
            with: .color(Color(red: 0.86, green: 0.48, blue: 0.31))
        )

        // Swaying curved stem
        let bloomCenter = CGPoint(x: w * 0.50 + sway, y: h * (0.48 - CGFloat(progress) * 0.16))
        var stem = Path()
        stem.move(to: CGPoint(x: w * 0.50, y: h * 0.69))
        stem.addQuadCurve(to: bloomCenter, control: CGPoint(x: w * 0.47 + sway * 0.5, y: h * 0.54))
        ctx.stroke(stem, with: .color(Color(red: 0.24, green: 0.60, blue: 0.24)), style: StrokeStyle(lineWidth: max(1.8, w * 0.055), lineCap: .round))

        // Lush pair of leaves
        let leafY = h * 0.58
        var leftLeaf = Path()
        leftLeaf.move(to: CGPoint(x: w * 0.49, y: leafY))
        leftLeaf.addQuadCurve(to: CGPoint(x: w * 0.24 + sway * 0.4, y: leafY - h * 0.08), control: CGPoint(x: w * 0.34, y: leafY - h * 0.12))
        leftLeaf.addQuadCurve(to: CGPoint(x: w * 0.49, y: leafY), control: CGPoint(x: w * 0.36, y: leafY + h * 0.04))
        ctx.fill(leftLeaf, with: .color(Color(red: 0.28, green: 0.68, blue: 0.26)))

        var rightLeaf = Path()
        rightLeaf.move(to: CGPoint(x: w * 0.51, y: leafY - h * 0.03))
        rightLeaf.addQuadCurve(to: CGPoint(x: w * 0.76 + sway * 0.4, y: leafY - h * 0.10), control: CGPoint(x: w * 0.66, y: leafY - h * 0.14))
        rightLeaf.addQuadCurve(to: CGPoint(x: w * 0.51, y: leafY - h * 0.03), control: CGPoint(x: w * 0.64, y: leafY + h * 0.02))
        ctx.fill(rightLeaf, with: .color(Color(red: 0.34, green: 0.74, blue: 0.30)))

        // Multi-layered realistic unfurling flower petals
        let openFactor = CGFloat(0.35 + 0.65 * progress)
        let outerPetalLen = w * 0.25 * openFactor
        let outerPetalW = w * 0.14 * openFactor

        // Outer rose petals (6 petals)
        for i in 0..<6 {
            let ang = Double(i) * (.pi / 3.0) + sin(time * 1.4) * 0.04
            ctx.drawLayer { layer in
                layer.translateBy(x: bloomCenter.x, y: bloomCenter.y)
                layer.rotate(by: .radians(ang))
                let pRect = CGRect(x: -outerPetalW / 2, y: -outerPetalLen, width: outerPetalW, height: outerPetalLen)
                layer.fill(
                    Path(ellipseIn: pRect),
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(red: 0.99, green: 0.62, blue: 0.72),
                            Color(red: 0.88, green: 0.28, blue: 0.46)
                        ]),
                        startPoint: CGPoint(x: 0, y: -outerPetalLen),
                        endPoint: CGPoint(x: 0, y: 0)
                    )
                )
            }
        }

        // Inner soft blush petals (6 offset petals)
        let innerLen = outerPetalLen * 0.72
        let innerW = outerPetalW * 0.78
        for i in 0..<6 {
            let ang = Double(i) * (.pi / 3.0) + (.pi / 6.0)
            ctx.drawLayer { layer in
                layer.translateBy(x: bloomCenter.x, y: bloomCenter.y)
                layer.rotate(by: .radians(ang))
                let pRect = CGRect(x: -innerW / 2, y: -innerLen, width: innerW, height: innerLen)
                layer.fill(
                    Path(ellipseIn: pRect),
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(red: 1.0, green: 0.84, blue: 0.88),
                            Color(red: 0.96, green: 0.46, blue: 0.58)
                        ]),
                        startPoint: CGPoint(x: 0, y: -innerLen),
                        endPoint: CGPoint(x: 0, y: 0)
                    )
                )
            }
        }

        // Golden sunlit stamen center
        let coreR = w * 0.095 * (0.65 + 0.35 * openFactor)
        ctx.fill(
            Path(ellipseIn: CGRect(x: bloomCenter.x - coreR, y: bloomCenter.y - coreR, width: coreR * 2, height: coreR * 2)),
            with: .radialGradient(
                Gradient(colors: [Color(red: 1.0, green: 0.92, blue: 0.44), Color(red: 0.92, green: 0.62, blue: 0.14)]),
                center: bloomCenter,
                startRadius: 0.5,
                endRadius: coreR
            )
        )
    }

    // MARK: - 4. Realistic Melancholy Wind-Blown Character (Drift — NO Circle Outline!)
    private func drawRealisticMelancholyDrift(ctx: GraphicsContext, size: CGSize, time: Double, progress: Double) {
        let w = size.width
        let h = size.height
        let gust = 0.60 + 0.40 * sin(time * 1.15) // Slow melancholy wind swell

        // Soft twilight mist behind figure (NO hard circle border!)
        ctx.fill(
            Path(ellipseIn: CGRect(x: w * 0.05, y: h * 0.08, width: w * 0.90, height: h * 0.78)),
            with: .radialGradient(
                Gradient(colors: [
                    Color(red: 0.52, green: 0.62, blue: 0.80).opacity(0.24),
                    Color(red: 0.32, green: 0.40, blue: 0.58).opacity(0.08),
                    .clear
                ]),
                center: CGPoint(x: w * 0.44, y: h * 0.42),
                startRadius: 1,
                endRadius: w * 0.48
            )
        )

        // Quiet twilight grassy ridge at bottom
        var hill = Path()
        hill.move(to: CGPoint(x: w * 0.04, y: h * 0.92))
        hill.addQuadCurve(to: CGPoint(x: w * 0.96, y: h * 0.92), control: CGPoint(x: w * 0.42, y: h * 0.74))
        hill.addLine(to: CGPoint(x: w * 0.96, y: h * 0.98))
        hill.addLine(to: CGPoint(x: w * 0.04, y: h * 0.98))
        hill.closeSubpath()
        ctx.fill(
            hill,
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.24, green: 0.31, blue: 0.39).opacity(0.9),
                    Color(red: 0.14, green: 0.19, blue: 0.26)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: h * 0.76),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // Fine grass blades bending smoothly in the wind
        for g in 0..<6 {
            let gx = w * (0.14 + CGFloat(g) * 0.14)
            let gy = h * 0.86
            let bend = CGFloat(sin(time * 2.6 + Double(g) * 0.7) * 0.04 + 0.05 * gust) * w
            var blade = Path()
            blade.move(to: CGPoint(x: gx, y: gy))
            blade.addQuadCurve(to: CGPoint(x: gx + bend, y: gy - h * 0.10), control: CGPoint(x: gx + bend * 0.3, y: gy - h * 0.06))
            ctx.stroke(blade, with: .color(Color(red: 0.34, green: 0.46, blue: 0.50).opacity(0.65)), lineWidth: max(0.7, w * 0.02))
        }

        // Finely proportioned lone cloaked figure standing in the breeze
        let figX = w * 0.36
        let footY = h * 0.84
        let cloakWave = CGFloat(sin(time * 2.4) * 0.045 * gust) * w

        // Flowing realistic layered cloak billowing rightward
        var cloak = Path()
        cloak.move(to: CGPoint(x: figX - w * 0.05, y: h * 0.40))
        cloak.addCurve(
            to: CGPoint(x: figX - w * 0.09 + cloakWave * 0.5, y: footY),
            control1: CGPoint(x: figX - w * 0.10, y: h * 0.56),
            control2: CGPoint(x: figX - w * 0.11, y: h * 0.72)
        )
        cloak.addQuadCurve(
            to: CGPoint(x: figX + w * 0.22 + cloakWave * 1.6, y: footY - h * 0.03),
            control: CGPoint(x: figX + w * 0.08 + cloakWave, y: footY + h * 0.02)
        )
        cloak.addCurve(
            to: CGPoint(x: figX + w * 0.06, y: h * 0.40),
            control1: CGPoint(x: figX + w * 0.18 + cloakWave, y: h * 0.66),
            control2: CGPoint(x: figX + w * 0.11 + cloakWave * 0.6, y: h * 0.50)
        )
        cloak.closeSubpath()

        ctx.fill(
            cloak,
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.28, green: 0.36, blue: 0.49),
                    Color(red: 0.17, green: 0.22, blue: 0.33),
                    Color(red: 0.12, green: 0.15, blue: 0.24)
                ]),
                startPoint: CGPoint(x: figX, y: h * 0.38),
                endPoint: CGPoint(x: figX + w * 0.14, y: footY)
            )
        )

        // Subtle pale moonlight rim highlight along left shoulder of cloak
        var rim = Path()
        rim.move(to: CGPoint(x: figX - w * 0.05, y: h * 0.41))
        rim.addQuadCurve(to: CGPoint(x: figX - w * 0.08, y: footY - h * 0.06), control: CGPoint(x: figX - w * 0.10, y: h * 0.60))
        ctx.stroke(rim, with: .color(Color(red: 0.74, green: 0.84, blue: 0.98).opacity(0.38)), lineWidth: max(0.8, w * 0.025))

        // Hooded silhouette head
        let headCenter = CGPoint(x: figX + w * 0.01, y: h * 0.32 + CGFloat(sin(time * 1.5)) * h * 0.008)
        let headR = w * 0.092
        ctx.fill(
            Path(ellipseIn: CGRect(x: headCenter.x - headR, y: headCenter.y - headR, width: headR * 2, height: headR * 2)),
            with: .linearGradient(
                Gradient(colors: [Color(red: 0.30, green: 0.38, blue: 0.52), Color(red: 0.16, green: 0.21, blue: 0.31)]),
                startPoint: CGPoint(x: headCenter.x - headR, y: headCenter.y - headR),
                endPoint: CGPoint(x: headCenter.x + headR, y: headCenter.y + headR)
            )
        )

        // Realistic dual-strand flowing crimson-rose scarf fluttering smoothly in the wind
        for strand in 0..<2 {
            var scarf = Path()
            let startPt = CGPoint(x: figX + w * 0.03, y: h * (0.41 + CGFloat(strand) * 0.025))
            scarf.move(to: startPt)
            let segs = 10
            let lengthFactor = strand == 0 ? 0.50 : 0.38
            for i in 1...segs {
                let frac = Double(i) / Double(segs)
                let sx = startPt.x + CGFloat(frac * lengthFactor) * w
                let wave = sin(time * 3.8 - frac * 4.2 + Double(strand) * 1.1) * Double(w) * 0.048 * frac * gust
                let lift = -frac * Double(h) * (0.04 + Double(strand) * 0.02) * gust
                scarf.addLine(to: CGPoint(x: sx, y: startPt.y + CGFloat(wave + lift)))
            }
            let scarfColor = strand == 0
                ? Color(red: 0.78, green: 0.32, blue: 0.38)
                : Color(red: 0.62, green: 0.24, blue: 0.32).opacity(0.9)
            ctx.stroke(
                scarf,
                with: .color(scarfColor),
                style: StrokeStyle(lineWidth: max(1.6, w * (strand == 0 ? 0.068 : 0.048)), lineCap: .round, lineJoin: .round)
            )
        }

        // Translucent melancholy breeze ribbons gliding across the scene
        for idx in 0..<3 {
            let speed = 0.24 + Double(idx) * 0.08
            let cycle = (time * speed + Double(idx) * 0.35).truncatingRemainder(dividingBy: 1.0)
            let wx = CGFloat(cycle * 1.35 - 0.25) * w
            let wy = h * (0.20 + CGFloat(idx) * 0.22) + CGFloat(sin(time * 1.9 + Double(idx))) * h * 0.025
            let len = w * (0.26 + CGFloat(idx % 2) * 0.12)
            let alpha = sin(cycle * .pi) * 0.32

            var wind = Path()
            wind.move(to: CGPoint(x: wx, y: wy))
            wind.addQuadCurve(to: CGPoint(x: wx + len, y: wy - h * 0.02), control: CGPoint(x: wx + len * 0.5, y: wy - h * 0.06))
            ctx.stroke(wind, with: .color(Color(red: 0.80, green: 0.88, blue: 1.0).opacity(alpha)), style: StrokeStyle(lineWidth: max(0.8, w * 0.024), lineCap: .round))
        }

        // Tumbling autumn leaves carried slowly on the wind
        for i in 0..<4 {
            let cycle = (time * (0.18 + Double(i) * 0.05) + Double(i) * 0.27).truncatingRemainder(dividingBy: 1.0)
            let lx = CGFloat(cycle * 1.25 - 0.12) * w
            let ly = h * (0.22 + CGFloat(i) * 0.16) + CGFloat(sin(cycle * .pi * 3.0 + Double(i))) * h * 0.07
            let alpha = sin(cycle * .pi) * 0.85
            let col = i % 2 == 0
                ? Color(red: 0.86, green: 0.52, blue: 0.26).opacity(alpha)
                : Color(red: 0.76, green: 0.38, blue: 0.30).opacity(alpha)
            ctx.drawLayer { leafCtx in
                leafCtx.translateBy(x: lx, y: ly)
                leafCtx.rotate(by: .radians(time * 2.2 + Double(i)))
                leafCtx.fill(Path(ellipseIn: CGRect(x: -w * 0.036, y: -w * 0.02, width: max(2.2, w * 0.072), height: max(1.4, w * 0.04))), with: .color(col))
            }
        }
    }
}
