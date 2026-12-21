import SwiftUI

/// Photorealistic, serene full-notch Sunrise Horizon inspired by natural atmospheric scattering:
/// - Zero cartoonish ray lines or artificial ridge outlines
/// - Smooth Rayleigh/Mie sky gradients from deep starry midnight -> velvety twilight -> warm peach-gold dawn -> luminous morning light
/// - Soft elliptical horizon haze & feathered solar corona peeking over organic Bezier mountain silhouettes
/// - Soft backlit cloud wisps & natural valley mist between depth layers
struct SunriseHorizonNotchView: View {
    let progress: Double
    let isRunning: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            // When idle at 0%, show a calm golden-twilight preview (~52%) so the horizon looks serene immediately;
            // once the timer starts, smoothly evolve from 0% deep midnight to 100% full golden morning.
            let p: Double = (!isRunning && progress <= 0.001) ? 0.52 : max(0.0, min(1.0, progress))

            return Canvas { ctx, size in
                let w = size.width
                let h = size.height
                guard w > 40, h > 16 else { return }

                // 1. NATURAL RAYLEIGH SKY DOME GRADIENT
                let zenith = colorFrom(skyZenith(p))
                let upper = colorFrom(skyUpper(p))
                let mid = colorFrom(skyMid(p))
                let horizon = colorFrom(skyHorizon(p))

                let skyGrad = Gradient(stops: [
                    .init(color: zenith, location: 0.00),
                    .init(color: upper, location: 0.34),
                    .init(color: mid, location: 0.68),
                    .init(color: horizon, location: 1.00)
                ])
                ctx.fill(
                    Path(CGRect(x: 0, y: 0, width: w, height: h)),
                    with: .linearGradient(skyGrad, startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: h))
                )

                // 2. BROAD HORIZONTAL ATMOSPHERIC SCATTERING (soft elliptical Mie horizon glow, no spiky rays!)
                let sunX = w * 0.74
                let scatterStrength = 0.18 + pow(p, 0.85) * 0.62
                let scatterColor = colorFrom(lerpRGB((0.36, 0.22, 0.38), (1.00, 0.78, 0.48), p))
                let coreScatter = colorFrom(lerpRGB((0.55, 0.30, 0.36), (1.00, 0.94, 0.78), p))

                let wideHaze = Gradient(stops: [
                    .init(color: coreScatter.opacity(0.45 * scatterStrength), location: 0.0),
                    .init(color: scatterColor.opacity(0.26 * scatterStrength), location: 0.38),
                    .init(color: scatterColor.opacity(0.08 * scatterStrength), location: 0.72),
                    .init(color: .clear, location: 1.0)
                ])
                ctx.drawLayer { layer in
                    let r = w * 0.26
                    layer.translateBy(x: sunX, y: h * 0.84)
                    layer.scaleBy(x: 1.9, y: 0.75)
                    layer.fill(
                        Path(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2)),
                        with: .radialGradient(wideHaze, center: .zero, startRadius: 0, endRadius: r)
                    )
                }

                // 3. SUBTLE PINPOINT STARS & SOFT CRESCENT MOON (0% -> 46%, fading organically into dawn light)
                let nightVis = max(0.0, 1.0 - max(0.0, (p - 0.10) / 0.38))
                if nightVis > 0.01 {
                    let stars: [(CGFloat, CGFloat, Double, CGFloat)] = [
                        (0.36, 0.16, 0.3, 1.0), (0.44, 0.28, 1.7, 0.85), (0.51, 0.13, 2.9, 1.15),
                        (0.59, 0.24, 0.8, 0.9), (0.66, 0.15, 3.6, 1.05), (0.76, 0.21, 2.2, 0.85),
                        (0.84, 0.14, 4.3, 1.1), (0.91, 0.26, 1.4, 0.9), (0.62, 0.36, 0.5, 0.8)
                    ]
                    for (nx, ny, phase, sz) in stars {
                        let twinkle = 0.55 + 0.45 * sin(t * 1.6 + phase)
                        let a = nightVis * twinkle * 0.85
                        let sx = nx * w
                        let sy = ny * h
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: sx - sz * 0.5, y: sy - sz * 0.5, width: sz, height: sz)),
                            with: .color(Color(red: 0.94, green: 0.96, blue: 1.0).opacity(a))
                        )
                    }

                    // Soft silver crescent moon
                    let moonX = w * 0.86
                    let moonY = h * (0.26 + CGFloat(p) * 0.24)
                    let moonR: CGFloat = 3.8
                    let moonGlow = Gradient(stops: [
                        .init(color: Color(red: 0.84, green: 0.88, blue: 1.0).opacity(0.20 * nightVis), location: 0.0),
                        .init(color: .clear, location: 1.0)
                    ])
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: moonX - 11, y: moonY - 11, width: 22, height: 22)),
                        with: .radialGradient(moonGlow, center: CGPoint(x: moonX, y: moonY), startRadius: 0, endRadius: 11)
                    )
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: moonX - moonR, y: moonY - moonR, width: moonR * 2, height: moonR * 2)),
                        with: .color(Color(red: 0.96, green: 0.95, blue: 0.90).opacity(nightVis * 0.90))
                    )
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: moonX - moonR + 2.1, y: moonY - moonR - 0.7, width: moonR * 1.85, height: moonR * 1.85)),
                        with: .color(zenith.opacity(nightVis))
                    )
                }

                // 4. SOFT FEATHERED RISING SUN (natural atmospheric corona — zero hard lines or beams!)
                if p > 0.28 {
                    let sunP = min(1.0, (p - 0.28) / 0.72)
                    let sunY = h * (0.94 - CGFloat(sunP) * 0.52)
                    let sunR: CGFloat = 3.6 + CGFloat(sunP) * 2.6

                    // Outer soft atmospheric solar aura
                    let outerR = sunR * 5.8
                    let outerAura = Gradient(stops: [
                        .init(color: Color(red: 1.00, green: 0.96, blue: 0.84).opacity(0.55 * sunP), location: 0.00),
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.48).opacity(0.28 * sunP), location: 0.26),
                        .init(color: Color(red: 0.98, green: 0.56, blue: 0.34).opacity(0.10 * sunP), location: 0.58),
                        .init(color: .clear, location: 1.00)
                    ])
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: sunX - outerR, y: sunY - outerR, width: outerR * 2, height: outerR * 2)),
                        with: .radialGradient(outerAura, center: CGPoint(x: sunX, y: sunY), startRadius: 0, endRadius: outerR)
                    )

                    // Soft feathered solar disc (naturally diffused by horizon air)
                    let discGrad = Gradient(stops: [
                        .init(color: Color(red: 1.00, green: 0.99, blue: 0.92).opacity(min(1.0, sunP * 1.3)), location: 0.0),
                        .init(color: Color(red: 1.00, green: 0.92, blue: 0.72).opacity(min(0.92, sunP * 1.15)), location: 0.62),
                        .init(color: Color(red: 1.00, green: 0.78, blue: 0.46).opacity(0.0), location: 1.0)
                    ])
                    let discR = sunR * 1.45
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: sunX - discR, y: sunY - discR, width: discR * 2, height: discR * 2)),
                        with: .radialGradient(discGrad, center: CGPoint(x: sunX, y: sunY), startRadius: 0, endRadius: discR)
                    )
                }

                // 5. SOFT FEATHERED HIGH-ALTITUDE CLOUD WISPS (lit gently from underneath by dawn light)
                let cloudLit = colorFrom(lerpRGB((0.24, 0.22, 0.38), (1.00, 0.84, 0.68), p))
                let cloudTop = colorFrom(lerpRGB((0.12, 0.13, 0.24), (0.58, 0.50, 0.64), p))
                for i in 0..<4 {
                    let speed = 1.6 + Double(i) * 0.55
                    let baseX = CGFloat(((t * speed + Double(i) * 86.0).truncatingRemainder(dividingBy: Double(w * 0.82)))) + w * 0.20
                    let baseY = h * (0.22 + CGFloat(i % 3) * 0.14)
                    let rx: CGFloat = 22 + CGFloat(i % 2) * 10
                    let ry: CGFloat = 3.2 + CGFloat(i % 2) * 1.1
                    let cloudAlpha = (0.14 + p * 0.22) * (1.0 - Double(i) * 0.12)

                    let wispGrad = Gradient(stops: [
                        .init(color: cloudTop.opacity(cloudAlpha * 0.75), location: 0.0),
                        .init(color: cloudLit.opacity(cloudAlpha), location: 0.55),
                        .init(color: .clear, location: 1.0)
                    ])
                    ctx.drawLayer { layer in
                        layer.translateBy(x: baseX, y: baseY)
                        layer.scaleBy(x: 1.0, y: ry / rx)
                        layer.fill(
                            Path(ellipseIn: CGRect(x: -rx, y: -rx, width: rx * 2, height: rx * 2)),
                            with: .radialGradient(wispGrad, center: .zero, startRadius: 0, endRadius: rx)
                        )
                    }
                }

                // 6. ORGANIC CURVED ALPINE SILHOUETTES WITH SOFT ATMOSPHERIC DEPTH MIST (zero hard lines!)
                let farCol = colorFrom(lerpRGB((0.09, 0.10, 0.20), (0.46, 0.34, 0.42), p))
                let midCol = colorFrom(lerpRGB((0.05, 0.06, 0.13), (0.24, 0.17, 0.24), p))
                let nearCol = colorFrom(lerpRGB((0.02, 0.03, 0.06), (0.08, 0.06, 0.09), p))

                // Far atmospheric hazy mountain silhouette
                ctx.fill(
                    smoothMountainPath(
                        anchors: [
                            (0.00, 0.80), (0.22, 0.70), (0.40, 0.58),
                            (0.56, 0.68), (0.70, 0.54), (0.86, 0.64), (1.00, 0.56)
                        ],
                        w: w, h: h
                    ),
                    with: .color(farCol.opacity(0.78))
                )

                // Soft valley mist pooling gently between far and mid ridges
                let valleyMist = Gradient(stops: [
                    .init(color: .clear, location: 0.0),
                    .init(color: horizon.opacity(0.16 + p * 0.22), location: 0.58),
                    .init(color: .clear, location: 1.0)
                ])
                ctx.fill(
                    Path(CGRect(x: 0, y: h * 0.50, width: w, height: h * 0.42)),
                    with: .linearGradient(valleyMist, startPoint: CGPoint(x: 0, y: h * 0.50), endPoint: CGPoint(x: 0, y: h * 0.92))
                )

                // Mid alpine range
                ctx.fill(
                    smoothMountainPath(
                        anchors: [
                            (0.00, 0.86), (0.28, 0.78), (0.48, 0.66),
                            (0.64, 0.78), (0.82, 0.64), (1.00, 0.72)
                        ],
                        w: w, h: h
                    ),
                    with: .color(midCol.opacity(0.92))
                )

                // Foreground dark valley silhouette
                ctx.fill(
                    smoothMountainPath(
                        anchors: [
                            (0.00, 0.92), (0.34, 0.86), (0.58, 0.82),
                            (0.78, 0.88), (0.94, 0.82), (1.00, 0.85)
                        ],
                        w: w, h: h
                    ),
                    with: .color(nearCol)
                )

                // 7. SOFT FEATHERED BLACK MASK ON LEFT EDGE so timer digits & play button stay razor-crisp
                let leftFade = Gradient(stops: [
                    .init(color: Color.black.opacity(0.95), location: 0.00),
                    .init(color: Color.black.opacity(0.76), location: 0.20),
                    .init(color: Color.black.opacity(0.00), location: 0.44)
                ])
                ctx.fill(
                    Path(CGRect(x: 0, y: 0, width: w, height: h)),
                    with: .linearGradient(leftFade, startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: w, y: 0))
                )
            }
        }
        .allowsHitTesting(false)
    }

    /// Smooth organic quadratic-Bezier mountain ridge silhouette (no jagged zigzag spikes).
    private func smoothMountainPath(anchors: [(CGFloat, CGFloat)], w: CGFloat, h: CGFloat) -> Path {
        var path = Path()
        guard anchors.count >= 2 else { return path }
        let pts = anchors.map { CGPoint(x: $0.0 * w, y: $0.1 * h) }

        path.move(to: CGPoint(x: 0, y: h))
        path.addLine(to: pts[0])
        for i in 1..<pts.count {
            let prev = pts[i - 1]
            let curr = pts[i]
            let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
            path.addQuadCurve(to: mid, control: prev)
        }
        if let last = pts.last {
            path.addLine(to: last)
        }
        path.addLine(to: CGPoint(x: w, y: h))
        path.closeSubpath()
        return path
    }

    // Natural real-world sky palette interpolation (Obsidian Night -> Muted Twilight -> Dusty Rose/Apricot -> Soft Golden Dawn)
    private func skyZenith(_ p: Double) -> (Double, Double, Double) {
        if p < 0.35 {
            return lerpRGB((0.02, 0.03, 0.08), (0.08, 0.09, 0.20), p / 0.35)
        } else if p < 0.70 {
            return lerpRGB((0.08, 0.09, 0.20), (0.16, 0.20, 0.36), (p - 0.35) / 0.35)
        } else {
            return lerpRGB((0.16, 0.20, 0.36), (0.24, 0.42, 0.66), (p - 0.70) / 0.30)
        }
    }

    private func skyUpper(_ p: Double) -> (Double, Double, Double) {
        if p < 0.35 {
            return lerpRGB((0.04, 0.06, 0.14), (0.18, 0.14, 0.28), p / 0.35)
        } else if p < 0.70 {
            return lerpRGB((0.18, 0.14, 0.28), (0.42, 0.30, 0.40), (p - 0.35) / 0.35)
        } else {
            return lerpRGB((0.42, 0.30, 0.40), (0.58, 0.58, 0.68), (p - 0.70) / 0.30)
        }
    }

    private func skyMid(_ p: Double) -> (Double, Double, Double) {
        if p < 0.35 {
            return lerpRGB((0.06, 0.09, 0.20), (0.38, 0.22, 0.34), p / 0.35)
        } else if p < 0.70 {
            return lerpRGB((0.38, 0.22, 0.34), (0.78, 0.46, 0.36), (p - 0.35) / 0.35)
        } else {
            return lerpRGB((0.78, 0.46, 0.36), (0.94, 0.72, 0.52), (p - 0.70) / 0.30)
        }
    }

    private func skyHorizon(_ p: Double) -> (Double, Double, Double) {
        if p < 0.35 {
            return lerpRGB((0.08, 0.11, 0.24), (0.58, 0.32, 0.36), p / 0.35)
        } else if p < 0.70 {
            return lerpRGB((0.58, 0.32, 0.36), (0.96, 0.66, 0.40), (p - 0.35) / 0.35)
        } else {
            return lerpRGB((0.96, 0.66, 0.40), (1.00, 0.90, 0.68), (p - 0.70) / 0.30)
        }
    }

    private func lerpRGB(_ a: (Double, Double, Double), _ b: (Double, Double, Double), _ t: Double) -> (Double, Double, Double) {
        let c = max(0.0, min(1.0, t))
        return (a.0 + (b.0 - a.0) * c, a.1 + (b.1 - a.1) * c, a.2 + (b.2 - a.2) * c)
    }

    private func colorFrom(_ rgb: (Double, Double, Double)) -> Color {
        Color(red: rgb.0, green: rgb.1, blue: rgb.2)
    }
}
