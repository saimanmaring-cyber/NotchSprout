import SwiftUI

/// Full-bleed, seamlessly feathered David vs. Goliath 7-scene animated battlefield
/// using uniform 1:1 scaling so characters and scenery never stretch or distort.
struct DavidGoliathStripCanvas: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let now = context.date.timeIntervalSinceReferenceDate
            let cycleDuration = 28.0
            let p = (now.truncatingRemainder(dividingBy: cycleDuration)) / cycleDuration

            Canvas { ctx, size in
                DavidGoliathBattlefieldRenderer.draw(ctx: ctx, size: size, progress: p, elapsed: now)
            }
        }
        .overlay(
            // Seamless black background blending on left and right ends
            HStack(spacing: 0) {
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0.0),
                        .init(color: .black.opacity(0.88), location: 0.32),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 42)

                Spacer()

                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .black.opacity(0.85), location: 0.68),
                        .init(color: .black, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 28)
            }
            .allowsHitTesting(false)
        )
        .clipped()
    }
}

// MARK: - Movie-Realistic 16-bit/32-bit Gaming Style Battlefield Renderer (Uniform 1:1 Scale)
enum DavidGoliathBattlefieldRenderer {
    private static func clamp(_ x: Double) -> Double { max(0.0, min(1.0, x)) }
    private static func easeOut(_ x: Double) -> Double { 1.0 - pow(1.0 - clamp(x), 3.0) }
    private static func easeIn(_ x: Double) -> Double { let c = clamp(x); return c * c }
    private static func easeInOut(_ x: Double) -> Double {
        let c = clamp(x)
        return -(cos(.pi * c) - 1.0) / 2.0
    }
    private static func seg(_ p: Double, _ start: Double, _ end: Double) -> Double {
        clamp((p - start) / max(0.0001, end - start))
    }

    static func draw(ctx: GraphicsContext, size: CGSize, progress p: Double, elapsed: Double) {
        guard size.width > 12 && size.height > 12 else { return }

        // Uniform 1:1 scaling: h is fixed at 76 logical units; w adapts to actual width (zero stretch!)
        let h: CGFloat = 76.0
        let unit = size.height / h
        let w = size.width / unit

        var scaled = ctx
        scaled.scaleBy(x: unit, y: unit)

        let groundY = h * 0.82
        let state = computeChoreography(p: p, w: w, groundY: groundY, elapsed: elapsed)

        var stage = scaled
        stage.translateBy(x: state.camShakeX, y: state.camShakeY)

        // 1. Atmospheric Daylight Sky + Warm Horizon Glow
        let skyGrad = Gradient(colors: [
            Color(red: 0.10, green: 0.29, blue: 0.56),
            Color(red: 0.24, green: 0.54, blue: 0.82),
            Color(red: 0.58, green: 0.79, blue: 0.93),
            Color(red: 0.92, green: 0.89, blue: 0.78)
        ])
        stage.fill(
            Path(CGRect(x: -8, y: -8, width: w + 16, height: groundY + 12)),
            with: .linearGradient(skyGrad, startPoint: .zero, endPoint: CGPoint(x: 0, y: groundY))
        )

        // 2. Volumetric Drifting Clouds & Valley Birds
        drawCloudsAndBirds(ctx: stage, w: w, h: h, elapsed: elapsed)

        // 3. 3-Layer Parallax Misty Mountains
        drawMountains(ctx: stage, w: w, groundY: groundY)

        // 4. Victory Sunbeams (Scene 7)
        if state.davidVictory > 0.01 {
            drawVictoryRays(ctx: stage, davidX: state.davidX, groundY: groundY, alpha: state.davidVictory)
        }

        // 5. Left Mossy Hillside, Grand Oak Tree, Valley Path & Shimmering Brook
        drawTerrainAndTree(ctx: stage, w: w, h: h, groundY: groundY, elapsed: elapsed, stoneGlint: state.stoneGlint)

        // 6. Philistine Army & Waving Banner (safely positioned at far right 0.81..0.95 w)
        drawPhilistineArmy(ctx: stage, w: w, groundY: groundY, elapsed: elapsed, sceneP: p)

        // 7. Goliath (falls facedown into open valley 0.50..0.65 w, zero collision with army!)
        drawGoliath(ctx: stage, state: state, groundY: groundY, elapsed: elapsed)

        // 8. David (cleanly proportioned shepherd warrior)
        drawDavid(ctx: stage, state: state, groundY: groundY, elapsed: elapsed)

        // 9. Flying Stone, Impact Starburst, Shockwave & Dust/Pebble Particles
        drawEffects(ctx: stage, state: state)

        // 10. Foreground Boulders & Grass Tufts
        drawForegroundDetails(ctx: stage, w: w, groundY: groundY)

        // 11. Realistic Branching Crack Animation on Goliath's Impact + Vanish Before New Loop
        if state.crackProgress > 0.01 {
            drawRealisticCracks(
                ctx: stage,
                origin: CGPoint(x: state.goliathX - 18, y: groundY),
                w: w,
                h: h,
                progress: state.crackProgress,
                vanish: state.vanishProgress
            )
        }

        // Smooth vanish-to-black before new loop & smooth fade-in at start of loop
        let fadeAlpha: Double = {
            if p >= 0.93 {
                return easeInOut(seg(p, 0.93, 0.98))
            } else if p < 0.025 {
                return 1.0 - easeOut(seg(p, 0.0, 0.025))
            }
            return 0.0
        }()
        if fadeAlpha > 0.01 {
            scaled.fill(Path(CGRect(x: -4, y: -4, width: w + 8, height: h + 8)), with: .color(.black.opacity(fadeAlpha)))
        }
    }

    // MARK: - Choreography & Realistic Physics State
    private struct DustParticle {
        var x: CGFloat
        var y: CGFloat
        var vx: CGFloat
        var vy: CGFloat
        var age: Double
        var scale: CGFloat
        var isPebble: Bool = false
    }

    private struct SceneState {
        var davidX: CGFloat
        var davidWalkPhase: Double
        var davidCrouch: Double
        var stoneGlint: Double
        var slingSpinSpeed: Double
        var slingAngle: Double
        var davidFollowThrough: Double
        var davidVictory: Double
        var hasStoneInHand: Bool

        var goliathX: CGFloat
        var goliathWalkPhase: Double
        var goliathStagger: Double      // backward head/torso jolt on forehead strike
        var goliathKneeBuckle: Double   // knees buckle before facedown fall
        var goliathFallAngle: Double    // 0 -> -88 deg (falls facedown toward open valley!)
        var goliathDropY: CGFloat
        var spearThrust: Double
        var spearDropped: Double
        var shieldDropped: Double

        var stoneFlying: Bool
        var stonePos: CGPoint
        var stonePrevPos: CGPoint
        var impactFlash: Double
        var impactPos: CGPoint

        var camShakeX: CGFloat
        var camShakeY: CGFloat
        var crackProgress: Double
        var vanishProgress: Double
        var particles: [DustParticle]
    }

    private static func computeChoreography(p: Double, w: CGFloat, groundY: CGFloat, elapsed: Double) -> SceneState {
        let davidStartX = w * 0.16
        let davidMarkX = w * 0.34
        let goliathStartX = w * 0.72
        let goliathMarkX = w * 0.65

        var davidX = davidMarkX
        var davidWalk = 0.0
        var davidCrouch = 0.0
        var stoneGlint = 0.0
        var slingSpinSpeed = 0.0
        var slingAngle = 0.0
        var davidFollow = 0.0
        var davidVictory = 0.0
        var hasStone = false

        var goliathX = goliathStartX
        var goliathWalk = 0.0
        var goliathStagger = 0.0
        var kneeBuckle = 0.0
        var fallAngle = 0.0
        var dropY: CGFloat = 0.0
        var spearThrust = 0.0
        var spearDropped = 0.0
        var shieldDropped = 0.0

        var stoneFlying = false
        var stonePos = CGPoint.zero
        var stonePrevPos = CGPoint.zero
        var impactFlash = 0.0
        let impactPos = CGPoint(x: goliathMarkX - 3, y: groundY - 40)

        var shakeX: CGFloat = 0
        var shakeY: CGFloat = 0
        var crackProgress = 0.0
        var vanishProgress = 0.0
        var particles: [DustParticle] = []

        if p < 0.14 {
            // Scene 1: David approaches the battlefield
            let u = easeOut(seg(p, 0.0, 0.13))
            davidX = davidStartX + (davidMarkX - davidStartX) * CGFloat(u)
            davidWalk = u * 14.0
            if u < 0.92 {
                let age = (u * 6.0).truncatingRemainder(dividingBy: 1.0)
                particles.append(DustParticle(x: davidX - 5, y: groundY, vx: -8, vy: -4, age: age, scale: 0.7))
            }
        } else if p < 0.28 {
            // Scene 2: Goliath steps forward & slams spear
            let u = easeInOut(seg(p, 0.14, 0.25))
            goliathX = goliathStartX + (goliathMarkX - goliathStartX) * CGFloat(u)
            goliathWalk = u * 4.0 * .pi
            let slamU = seg(p, 0.24, 0.28)
            spearThrust = sin(u * .pi * 2.0) * 0.55 + sin(slamU * .pi) * 0.9
            let step1 = max(0, 1.0 - abs(seg(p, 0.14, 0.28) - 0.30) * 14.0)
            let step2 = max(0, 1.0 - abs(seg(p, 0.14, 0.28) - 0.65) * 14.0)
            let slam = max(0, 1.0 - abs(seg(p, 0.14, 0.28) - 0.85) * 12.0)
            let amp = CGFloat(max(step1, max(step2, slam))) * 1.6
            shakeX = CGFloat(sin(elapsed * 56.0)) * amp
            shakeY = CGFloat(cos(elapsed * 49.0)) * amp
            if slam > 0.1 {
                let age = seg(p, 0.25, 0.28)
                particles.append(DustParticle(x: goliathX - 15, y: groundY, vx: -10, vy: -5, age: age, scale: 1.1))
                particles.append(DustParticle(x: goliathX - 11, y: groundY, vx: 8, vy: -4, age: age, scale: 0.9))
            }
        } else if p < 0.42 {
            // Scene 3: David kneels & picks up a smooth stone
            goliathX = goliathMarkX
            let u = seg(p, 0.28, 0.42)
            if u < 0.35 {
                davidCrouch = easeInOut(u / 0.35)
            } else if u < 0.68 {
                davidCrouch = 1.0
                stoneGlint = sin(((u - 0.35) / 0.33) * .pi)
                hasStone = u > 0.48
            } else {
                davidCrouch = 1.0 - easeInOut((u - 0.68) / 0.32)
                hasStone = true
            }
        } else if p < 0.56 {
            // Scene 4: David swings his sling
            goliathX = goliathMarkX
            hasStone = true
            let u = seg(p, 0.42, 0.56)
            slingSpinSpeed = 0.25 + u * 0.75
            slingAngle = (u * u * 20.0 + u * 6.0) * .pi
        } else if p < 0.70 {
            // Scene 5: The stone flies towards Goliath & strikes his forehead
            goliathX = goliathMarkX
            let u = seg(p, 0.56, 0.70)
            davidFollow = max(0.0, 1.0 - u * 2.5)
            let flightU = clamp(u / 0.66)
            let startPt = CGPoint(x: davidMarkX + 7, y: groundY - 20)
            if flightU < 1.0 {
                stoneFlying = true
                let t = flightU
                let prevT = max(0.0, t - 0.12)
                stonePos = CGPoint(
                    x: startPt.x + (impactPos.x - startPt.x) * CGFloat(t),
                    y: startPt.y + (impactPos.y - startPt.y) * CGFloat(t) - CGFloat(sin(t * .pi)) * 14.0
                )
                stonePrevPos = CGPoint(
                    x: startPt.x + (impactPos.x - startPt.x) * CGFloat(prevT),
                    y: startPt.y + (impactPos.y - startPt.y) * CGFloat(prevT) - CGFloat(sin(prevT * .pi)) * 14.0
                )
            } else {
                let hitU = (u - 0.66) / 0.34
                impactFlash = max(0.0, 1.0 - hitU * 1.15)
                goliathStagger = sin(min(1.0, hitU * 1.4) * .pi * 0.5) * 0.85
            }
        } else if p < 0.85 {
            // Scene 6: Goliath falls facedown into the open valley (0 -> -88 deg)
            goliathX = goliathMarkX
            let u = seg(p, 0.70, 0.85)
            goliathStagger = max(0.0, 0.85 * (1.0 - u * 4.0))

            kneeBuckle = easeOut(clamp(u / 0.26))
            spearDropped = easeIn(clamp(u / 0.38))
            shieldDropped = easeIn(clamp((u - 0.08) / 0.42))

            let fallU = clamp((u - 0.18) / 0.50)
            let gravityFall = fallU * fallU

            var bounce = 0.0
            if u > 0.68 {
                let bU = clamp((u - 0.68) / 0.24)
                bounce = sin(bU * .pi) * 6.0 * (1.0 - bU)
            }
            // Negative angle = falls forward (leftward) facedown into open valley!
            fallAngle = -(gravityFall * 88.0 - bounce)
            dropY = CGFloat(kneeBuckle * 4.5 + gravityFall * 3.5)

            if u > 0.66 {
                let impactAge = (u - 0.66) / 0.34
                crackProgress = easeOut(clamp(impactAge * 1.4))
                let thud = max(0.0, 1.0 - impactAge * 2.8)
                shakeX = CGFloat(sin(elapsed * 65.0)) * CGFloat(thud) * 3.0
                shakeY = CGFloat(cos(elapsed * 58.0)) * CGFloat(thud) * 2.4
                for i in 0..<6 {
                    let spread = CGFloat(i - 3) * 8.0
                    particles.append(DustParticle(
                        x: goliathMarkX - 18 + spread,
                        y: groundY,
                        vx: spread * 1.3,
                        vy: -CGFloat(7 + (i % 3) * 4),
                        age: impactAge,
                        scale: CGFloat(1.2 + Double(i % 2) * 0.5),
                        isPebble: i % 2 == 1
                    ))
                }
            }
        } else {
            // Scene 7: David stands victorious, then cracks widen and scene vanishes before new loop
            goliathX = goliathMarkX
            kneeBuckle = 1.0
            fallAngle = -88.0
            dropY = 8.0
            spearDropped = 1.0
            shieldDropped = 1.0
            crackProgress = 1.0
            let u = seg(p, 0.85, 1.00)
            vanishProgress = easeIn(seg(p, 0.92, 0.98))
            davidVictory = easeOut(min(1.0, u * 2.4)) * (1.0 - vanishProgress)
        }

        return SceneState(
            davidX: davidX,
            davidWalkPhase: davidWalk,
            davidCrouch: davidCrouch,
            stoneGlint: stoneGlint,
            slingSpinSpeed: slingSpinSpeed,
            slingAngle: slingAngle,
            davidFollowThrough: davidFollow,
            davidVictory: davidVictory,
            hasStoneInHand: hasStone,
            goliathX: goliathX,
            goliathWalkPhase: goliathWalk,
            goliathStagger: goliathStagger,
            goliathKneeBuckle: kneeBuckle,
            goliathFallAngle: fallAngle,
            goliathDropY: dropY,
            spearThrust: spearThrust,
            spearDropped: spearDropped,
            shieldDropped: shieldDropped,
            stoneFlying: stoneFlying,
            stonePos: stonePos,
            stonePrevPos: stonePrevPos,
            impactFlash: impactFlash,
            impactPos: impactPos,
            camShakeX: shakeX,
            camShakeY: shakeY,
            crackProgress: crackProgress,
            vanishProgress: vanishProgress,
            particles: particles
        )
    }

    // MARK: - Scenery & Atmosphere
    private static func drawCloudsAndBirds(ctx: GraphicsContext, w: CGFloat, h: CGFloat, elapsed: Double) {
        let drift1 = CGFloat((elapsed * 2.8).truncatingRemainder(dividingBy: Double(w + 120))) - 60
        let drift2 = CGFloat((elapsed * 1.8 + 190).truncatingRemainder(dividingBy: Double(w + 120))) - 60
        let clouds: [(x: CGFloat, y: CGFloat, s: CGFloat)] = [
            (drift1, h * 0.14, 1.0),
            (drift2, h * 0.22, 0.80),
            (w * 0.72 + CGFloat(sin(elapsed * 0.10)) * 10, h * 0.13, 0.92)
        ]
        for c in clouds {
            let cw = 42 * c.s
            let ch = 9 * c.s
            ctx.fill(Path(roundedRect: CGRect(x: c.x, y: c.y, width: cw, height: ch), cornerRadius: 4.5),
                     with: .color(Color(red: 0.90, green: 0.94, blue: 0.98).opacity(0.84)))
            ctx.fill(Path(roundedRect: CGRect(x: c.x + cw * 0.20, y: c.y - ch * 0.45, width: cw * 0.52, height: ch * 0.88), cornerRadius: 4.5),
                     with: .color(Color.white.opacity(0.94)))
            ctx.fill(Path(roundedRect: CGRect(x: c.x + 2, y: c.y + ch * 0.62, width: cw - 4, height: ch * 0.35), cornerRadius: 3),
                     with: .color(Color(red: 0.70, green: 0.80, blue: 0.92).opacity(0.70)))
        }

        // Distant gliding valley birds
        let bx = CGFloat((elapsed * 8.0).truncatingRemainder(dividingBy: Double(w + 60))) - 30
        let by = h * 0.24 + CGFloat(sin(elapsed * 2.2)) * 2.0
        let flap = CGFloat(sin(elapsed * 7.5)) * 1.5
        for i in 0..<2 {
            let ox = bx + CGFloat(i) * 10
            let oy = by + CGFloat(i) * 2.5
            var bird = Path()
            bird.move(to: CGPoint(x: ox - 2.8, y: oy - flap))
            bird.addQuadCurve(to: CGPoint(x: ox, y: oy), control: CGPoint(x: ox - 1.4, y: oy - 1.2))
            bird.addQuadCurve(to: CGPoint(x: ox + 2.8, y: oy - flap), control: CGPoint(x: ox + 1.4, y: oy - 1.2))
            ctx.stroke(bird, with: .color(Color(red: 0.16, green: 0.24, blue: 0.36).opacity(0.55)), lineWidth: 0.9)
        }
    }

    private static func drawMountains(ctx: GraphicsContext, w: CGFloat, groundY: CGFloat) {
        var far = Path()
        far.move(to: CGPoint(x: 0, y: groundY))
        far.addLine(to: CGPoint(x: w * 0.10, y: groundY - 28))
        far.addLine(to: CGPoint(x: w * 0.26, y: groundY - 42))
        far.addLine(to: CGPoint(x: w * 0.42, y: groundY - 18))
        far.addLine(to: CGPoint(x: w * 0.58, y: groundY - 35))
        far.addLine(to: CGPoint(x: w * 0.78, y: groundY - 16))
        far.addLine(to: CGPoint(x: w, y: groundY - 26))
        far.addLine(to: CGPoint(x: w, y: groundY))
        far.closeSubpath()
        ctx.fill(far, with: .linearGradient(
            Gradient(colors: [Color(red: 0.40, green: 0.58, blue: 0.78), Color(red: 0.56, green: 0.72, blue: 0.86).opacity(0.55)]),
            startPoint: CGPoint(x: 0, y: groundY - 42),
            endPoint: CGPoint(x: 0, y: groundY)
        ))

        var mid = Path()
        mid.move(to: CGPoint(x: 0, y: groundY))
        mid.addLine(to: CGPoint(x: w * 0.17, y: groundY - 22))
        mid.addLine(to: CGPoint(x: w * 0.34, y: groundY - 11))
        mid.addLine(to: CGPoint(x: w * 0.51, y: groundY - 25))
        mid.addLine(to: CGPoint(x: w * 0.70, y: groundY - 12))
        mid.addLine(to: CGPoint(x: w, y: groundY - 18))
        mid.addLine(to: CGPoint(x: w, y: groundY))
        mid.closeSubpath()
        ctx.fill(mid, with: .color(Color(red: 0.28, green: 0.44, blue: 0.62).opacity(0.82)))
    }

    private static func drawVictoryRays(ctx: GraphicsContext, davidX: CGFloat, groundY: CGFloat, alpha: Double) {
        for i in -2...2 {
            let spread = CGFloat(i) * 12
            var ray = Path()
            ray.move(to: CGPoint(x: davidX - 6 + spread * 0.25, y: 0))
            ray.addLine(to: CGPoint(x: davidX + 6 + spread * 0.25, y: 0))
            ray.addLine(to: CGPoint(x: davidX + 22 + spread * 1.35, y: groundY))
            ray.addLine(to: CGPoint(x: davidX - 22 + spread * 1.35, y: groundY))
            ray.closeSubpath()
            ctx.fill(ray, with: .linearGradient(
                Gradient(colors: [
                    Color(red: 1.0, green: 0.94, blue: 0.68).opacity(0.28 * alpha),
                    Color(red: 1.0, green: 0.88, blue: 0.50).opacity(0.02 * alpha)
                ]),
                startPoint: CGPoint(x: davidX, y: 0),
                endPoint: CGPoint(x: davidX, y: groundY)
            ))
        }
    }

    private static func drawTerrainAndTree(ctx: GraphicsContext, w: CGFloat, h: CGFloat, groundY: CGFloat, elapsed: Double, stoneGlint: Double) {
        // Left mossy hillside
        var hill = Path()
        hill.move(to: CGPoint(x: 0, y: groundY + 4))
        hill.addLine(to: CGPoint(x: 0, y: groundY - 26))
        hill.addQuadCurve(to: CGPoint(x: w * 0.29, y: groundY), control: CGPoint(x: w * 0.15, y: groundY - 18))
        hill.closeSubpath()
        ctx.fill(hill, with: .linearGradient(
            Gradient(colors: [Color(red: 0.36, green: 0.58, blue: 0.20), Color(red: 0.20, green: 0.38, blue: 0.12)]),
            startPoint: CGPoint(x: 0, y: groundY - 26),
            endPoint: CGPoint(x: w * 0.25, y: groundY)
        ))

        // Grand Oak Tree on Left Hillside
        let treeX = w * 0.12
        let treeBaseY = groundY - 17
        ctx.fill(Path(roundedRect: CGRect(x: treeX - 3, y: treeBaseY - 26, width: 6, height: 27), cornerRadius: 1.5),
                 with: .color(Color(red: 0.30, green: 0.18, blue: 0.09)))
        ctx.fill(Path(roundedRect: CGRect(x: treeX - 1.5, y: treeBaseY - 24, width: 2.5, height: 24), cornerRadius: 1),
                 with: .color(Color(red: 0.45, green: 0.28, blue: 0.14)))
        let sway = CGFloat(sin(elapsed * 1.4)) * 0.8
        ctx.fill(Path(ellipseIn: CGRect(x: treeX - 24 + sway, y: treeBaseY - 48, width: 48, height: 30)),
                 with: .color(Color(red: 0.10, green: 0.26, blue: 0.11)))
        ctx.fill(Path(ellipseIn: CGRect(x: treeX - 19 + sway, y: treeBaseY - 45, width: 38, height: 23)),
                 with: .color(Color(red: 0.19, green: 0.43, blue: 0.17)))
        ctx.fill(Path(ellipseIn: CGRect(x: treeX - 12 + sway, y: treeBaseY - 43, width: 24, height: 13)),
                 with: .color(Color(red: 0.34, green: 0.60, blue: 0.24)))

        // Sunlit Valley of Elah battlefield ground
        let groundGrad = Gradient(colors: [
            Color(red: 0.80, green: 0.66, blue: 0.36),
            Color(red: 0.58, green: 0.45, blue: 0.22),
            Color(red: 0.22, green: 0.16, blue: 0.09)
        ])
        ctx.fill(Path(CGRect(x: 0, y: groundY, width: w, height: h - groundY + 6)),
                 with: .linearGradient(groundGrad, startPoint: CGPoint(x: 0, y: groundY), endPoint: CGPoint(x: 0, y: h)))

        // Shimmering pebble brook where David picks up stones
        ctx.fill(Path(ellipseIn: CGRect(x: w * 0.31, y: groundY + 1.5, width: 28, height: 4.5)),
                 with: .color(Color(red: 0.30, green: 0.52, blue: 0.68).opacity(0.78)))
        for i in 0..<5 {
            let sx = w * 0.32 + CGFloat(i) * 5.0
            let sy = groundY + 2.2 + CGFloat(i % 2) * 1.4
            ctx.fill(Path(ellipseIn: CGRect(x: sx, y: sy, width: 2.5, height: 1.8)),
                     with: .color(Color(red: 0.78, green: 0.80, blue: 0.86)))
        }
        if stoneGlint > 0.05 {
            let gx = w * 0.345
            let gy = groundY + 2.0
            let r = CGFloat(stoneGlint) * 4.0
            ctx.fill(Path(ellipseIn: CGRect(x: gx - r, y: gy - r, width: r * 2, height: r * 2)),
                     with: .color(Color(red: 1.0, green: 0.96, blue: 0.72).opacity(stoneGlint * 0.9)))
        }
    }

    private static func drawPhilistineArmy(ctx: GraphicsContext, w: CGFloat, groundY: CGFloat, elapsed: Double, sceneP: Double) {
        let baseX = w * 0.80
        let poleX = w * 0.92
        ctx.fill(Path(CGRect(x: poleX, y: groundY - 30, width: 1.4, height: 30)),
                 with: .color(Color(red: 0.36, green: 0.24, blue: 0.14)))
        let flap = CGFloat(sin(elapsed * 5.0)) * 1.6
        var banner = Path()
        banner.move(to: CGPoint(x: poleX + 1.4, y: groundY - 29))
        banner.addLine(to: CGPoint(x: poleX + 14, y: groundY - 27 + flap))
        banner.addLine(to: CGPoint(x: poleX + 11, y: groundY - 21 + flap * 0.7))
        banner.addLine(to: CGPoint(x: poleX + 1.4, y: groundY - 20))
        banner.closeSubpath()
        ctx.fill(banner, with: .color(Color(red: 0.80, green: 0.22, blue: 0.15)))

        let retreat = sceneP > 0.85 ? CGFloat((sceneP - 0.85) / 0.15) * 6.0 : 0.0
        let cheerBob = (sceneP > 0.14 && sceneP < 0.28) ? abs(CGFloat(sin(elapsed * 8.0))) * 1.4 : 0.0
        for i in 0..<5 {
            let sx = baseX + CGFloat(i) * 10.0 + retreat
            let sy = groundY - 0.5
            let spearLower: CGFloat = sceneP > 0.85 ? 4.5 : -cheerBob
            // Spear
            ctx.fill(Path(CGRect(x: sx - 2.0, y: sy - 20 + spearLower, width: 1.0, height: 19)),
                     with: .color(Color(red: 0.32, green: 0.25, blue: 0.18)))
            ctx.fill(Path(ellipseIn: CGRect(x: sx - 2.4, y: sy - 22.5 + spearLower, width: 1.8, height: 3.0)),
                     with: .color(Color(red: 0.80, green: 0.84, blue: 0.90)))
            // Soldier body & helm
            ctx.fill(Path(roundedRect: CGRect(x: sx - 1.5, y: sy - 10, width: 4.5, height: 10), cornerRadius: 1),
                     with: .color(Color(red: 0.22, green: 0.20, blue: 0.18)))
            ctx.fill(Path(ellipseIn: CGRect(x: sx - 1.0, y: sy - 14, width: 3.6, height: 3.6)),
                     with: .color(Color(red: 0.58, green: 0.46, blue: 0.24)))
            // Round shield
            ctx.fill(Path(ellipseIn: CGRect(x: sx - 3.0, y: sy - 9, width: 4.5, height: 6.0)),
                     with: .color(Color(red: 0.50, green: 0.36, blue: 0.18)))
        }
    }

    // MARK: - Proportioned Goliath (Uniform 1:1 Scale, Realistic Facedown Fall)
    private static func drawGoliath(ctx: GraphicsContext, state: SceneState, groundY: CGFloat, elapsed: Double) {
        let gx = state.goliathX
        let gy = groundY + state.goliathDropY

        let bronzeDark = Color(red: 0.44, green: 0.28, blue: 0.11)
        let bronzeMid = Color(red: 0.78, green: 0.56, blue: 0.22)
        let bronzeBright = Color(red: 0.98, green: 0.80, blue: 0.38)
        let skin = Color(red: 0.78, green: 0.54, blue: 0.38)
        let crimson = Color(red: 0.84, green: 0.18, blue: 0.16)
        let outline = Color(red: 0.08, green: 0.06, blue: 0.05)

        // Shadow stretches leftward as Goliath falls facedown into the valley
        let fallFrac = CGFloat(abs(state.goliathFallAngle) / 88.0)
        let shadowW = 22.0 + fallFrac * 26.0
        ctx.fill(Path(ellipseIn: CGRect(x: gx - 11 - fallFrac * 24, y: groundY - 1.5, width: shadowW, height: 4.5)),
                 with: .color(Color.black.opacity(0.40)))

        // Independent Dropped Spear (clatters onto open valley dirt)
        if state.spearDropped > 0.05 {
            var spCtx = ctx
            let spPivot = CGPoint(x: gx - 10, y: groundY - 1.5)
            spCtx.translateBy(x: spPivot.x, y: spPivot.y)
            spCtx.rotate(by: .degrees(-state.spearDropped * 85.0))
            spCtx.translateBy(x: -spPivot.x, y: -spPivot.y)
            spCtx.fill(Path(CGRect(x: gx - 11, y: groundY - 46, width: 1.6, height: 44)),
                       with: .color(Color(red: 0.38, green: 0.24, blue: 0.12)))
            spCtx.fill(Path(ellipseIn: CGRect(x: gx - 12, y: groundY - 51, width: 3.6, height: 6.0)),
                       with: .color(Color(red: 0.84, green: 0.88, blue: 0.94)))
        }

        var gCtx = ctx
        let pivot = CGPoint(x: gx, y: groundY - 1.5)
        gCtx.translateBy(x: pivot.x, y: pivot.y)
        let totalAngle = state.goliathFallAngle + state.goliathStagger * 14.0
        gCtx.rotate(by: .degrees(totalAngle))
        gCtx.translateBy(x: -pivot.x, y: -pivot.y)

        let stride1 = CGFloat(sin(state.goliathWalkPhase)) * 3.0
        let stride2 = CGFloat(sin(state.goliathWalkPhase + .pi)) * 3.0
        let bob = CGFloat(abs(sin(state.goliathWalkPhase))) * 1.1
        let kneeDrop = CGFloat(state.goliathKneeBuckle) * 2.5

        // Legs & Bronze Greaves
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 6 + stride1, y: gy - 16 + bob, width: 4.2, height: 15), cornerRadius: 1.2), with: .color(bronzeDark))
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 5.2 + stride1, y: gy - 15 + bob, width: 2.5, height: 13), cornerRadius: 1), with: .color(bronzeMid))
        gCtx.fill(Path(roundedRect: CGRect(x: gx + 1.5 + stride2, y: gy - 16 + bob, width: 4.2, height: 15), cornerRadius: 1.2), with: .color(bronzeDark))
        gCtx.fill(Path(roundedRect: CGRect(x: gx + 2.3 + stride2, y: gy - 15 + bob, width: 2.5, height: 13), cornerRadius: 1), with: .color(bronzeMid))

        // Crimson Armored Skirt & Belt
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 7.5, y: gy - 23 + bob + kneeDrop * 0.3, width: 15, height: 8), cornerRadius: 1.5), with: .color(crimson))
        gCtx.fill(Path(CGRect(x: gx - 7.5, y: gy - 24 + bob + kneeDrop * 0.3, width: 15, height: 2.4)), with: .color(bronzeBright))

        // Sculpted Bronze Scale Chestplate
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 9, y: gy - 38 + bob + kneeDrop * 0.4, width: 18, height: 15), cornerRadius: 3), with: .color(outline))
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 8, y: gy - 37 + bob + kneeDrop * 0.4, width: 16, height: 13), cornerRadius: 2.5), with: .color(bronzeDark))
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 6.5, y: gy - 36 + bob + kneeDrop * 0.4, width: 12, height: 10), cornerRadius: 2), with: .color(bronzeMid))
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 4.5, y: gy - 35 + bob + kneeDrop * 0.4, width: 6, height: 4), cornerRadius: 1.2), with: .color(bronzeBright))

        // Head, Beard & Plumed Bronze Helmet
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 5, y: gy - 45 + bob + kneeDrop * 0.4, width: 9, height: 7.5), cornerRadius: 2), with: .color(skin))
        gCtx.fill(Path(roundedRect: CGRect(x: gx - 5.5, y: gy - 41.5 + bob + kneeDrop * 0.4, width: 7.5, height: 4), cornerRadius: 1.2), with: .color(Color(red: 0.16, green: 0.10, blue: 0.08)))
        // Helmet dome
        gCtx.fill(Path(ellipseIn: CGRect(x: gx - 5.8, y: gy - 48.5 + bob + kneeDrop * 0.4, width: 11, height: 6.5)), with: .color(bronzeMid))
        gCtx.fill(Path(ellipseIn: CGRect(x: gx - 3.5, y: gy - 48.2 + bob + kneeDrop * 0.4, width: 6, height: 2.8)), with: .color(bronzeBright))
        // Red Horsehair Plume
        let plumeWave = CGFloat(sin(elapsed * 4.5)) * 0.9
        var plume = Path()
        plume.move(to: CGPoint(x: gx - 2, y: gy - 48 + bob + kneeDrop * 0.4))
        plume.addQuadCurve(to: CGPoint(x: gx + 9, y: gy - 49 + bob + plumeWave), control: CGPoint(x: gx + 3, y: gy - 54 + bob))
        plume.addQuadCurve(to: CGPoint(x: gx + 1, y: gy - 46 + bob), control: CGPoint(x: gx + 5, y: gy - 47 + bob))
        plume.closeSubpath()
        gCtx.fill(plume, with: .color(crimson))

        // Held Spear
        if state.spearDropped <= 0.05 {
            let spearOffset = CGFloat(state.spearThrust) * -3.0
            gCtx.fill(Path(CGRect(x: gx - 11.5, y: gy - 47 + spearOffset, width: 1.6, height: 45)),
                      with: .color(Color(red: 0.38, green: 0.24, blue: 0.12)))
            gCtx.fill(Path(ellipseIn: CGRect(x: gx - 12.5, y: gy - 52 + spearOffset, width: 3.6, height: 6.0)),
                      with: .color(Color(red: 0.84, green: 0.88, blue: 0.94)))
        }

        // Ornate Round Bronze Shield (detaches & drops onto dirt when defeated)
        let shieldOffsetY = CGFloat(state.shieldDropped) * 12.0
        let shieldX = gx + 1.5 + CGFloat(state.shieldDropped) * 5.0
        let shieldY = gy - 36 + bob - CGFloat(state.spearThrust) * 1.5 + shieldOffsetY
        gCtx.fill(Path(ellipseIn: CGRect(x: shieldX, y: shieldY, width: 15, height: 19)), with: .color(outline))
        gCtx.fill(Path(ellipseIn: CGRect(x: shieldX + 1.2, y: shieldY + 1.2, width: 12.6, height: 16.6)), with: .color(bronzeMid))
        gCtx.fill(Path(ellipseIn: CGRect(x: shieldX + 3.2, y: shieldY + 3.8, width: 8.6, height: 11.4)), with: .color(bronzeDark))
        gCtx.fill(Path(ellipseIn: CGRect(x: shieldX + 5.8, y: shieldY + 7.6, width: 3.4, height: 4.0)), with: .color(bronzeBright))
    }

    // MARK: - Proportioned David (Uniform 1:1 Scale)
    private static func drawDavid(ctx: GraphicsContext, state: SceneState, groundY: CGFloat, elapsed: Double) {
        let dx = state.davidX
        let crouchY = CGFloat(state.davidCrouch) * 7.5
        let walkBob = CGFloat(abs(sin(state.davidWalkPhase))) * 1.0
        let dy = groundY - walkBob + crouchY * 0.42

        ctx.fill(Path(ellipseIn: CGRect(x: dx - 7.5, y: groundY - 1.2, width: 15, height: 3.5)),
                 with: .color(Color.black.opacity(0.36)))

        let crimson = Color(red: 0.84, green: 0.16, blue: 0.16)
        let crimsonDark = Color(red: 0.52, green: 0.08, blue: 0.10)
        let tunic = Color(red: 0.88, green: 0.82, blue: 0.68)
        let tunicShade = Color(red: 0.68, green: 0.60, blue: 0.46)
        let skin = Color(red: 0.92, green: 0.72, blue: 0.56)
        let hair = Color(red: 0.30, green: 0.18, blue: 0.10)

        // Flowing Crimson Cape
        let capeWave = CGFloat(sin(elapsed * (state.slingSpinSpeed > 0 ? 12.0 : 4.2))) * 2.0
        var cape = Path()
        cape.move(to: CGPoint(x: dx - 1.5, y: dy - 16 + crouchY * 0.35))
        cape.addQuadCurve(
            to: CGPoint(x: dx - 14 - CGFloat(state.slingSpinSpeed) * 3.5, y: dy - 5 + capeWave),
            control: CGPoint(x: dx - 8, y: dy - 14 - capeWave * 0.5)
        )
        cape.addLine(to: CGPoint(x: dx - 10, y: dy - 2.5 + capeWave * 0.6))
        cape.addLine(to: CGPoint(x: dx - 0.5, y: dy - 9 + crouchY * 0.25))
        cape.closeSubpath()
        ctx.fill(cape, with: .color(crimsonDark))
        ctx.fill(cape.offsetBy(dx: 0.8, dy: -0.6), with: .color(crimson))

        // Articulated Legs
        let legA = CGFloat(sin(state.davidWalkPhase)) * 2.6
        let legB = CGFloat(sin(state.davidWalkPhase + .pi)) * 2.6
        ctx.fill(Path(roundedRect: CGRect(x: dx - 2.5 + legA, y: dy - 7.5, width: 2.2, height: 7.5), cornerRadius: 0.8), with: .color(skin))
        ctx.fill(Path(roundedRect: CGRect(x: dx + 1.0 + legB, y: dy - 7.5, width: 2.2, height: 7.5), cornerRadius: 0.8), with: .color(skin))

        // Tunic & Belt
        ctx.fill(Path(roundedRect: CGRect(x: dx - 3.6, y: dy - 16.5 + crouchY * 0.28, width: 7.2, height: 10), cornerRadius: 1.5), with: .color(tunicShade))
        ctx.fill(Path(roundedRect: CGRect(x: dx - 2.8, y: dy - 16.2 + crouchY * 0.28, width: 5.6, height: 9.2), cornerRadius: 1.2), with: .color(tunic))
        ctx.fill(Path(CGRect(x: dx - 3.6, y: dy - 11.5 + crouchY * 0.28, width: 7.2, height: 1.4)), with: .color(hair))

        // Head & Brown Hair
        ctx.fill(Path(ellipseIn: CGRect(x: dx - 2.6, y: dy - 22.0 + crouchY * 0.36, width: 5.2, height: 5.5)), with: .color(skin))
        ctx.fill(Path(ellipseIn: CGRect(x: dx - 3.2, y: dy - 23.2 + crouchY * 0.36, width: 6.2, height: 3.4)), with: .color(hair))
        ctx.fill(Path(roundedRect: CGRect(x: dx - 3.4, y: dy - 21.5 + crouchY * 0.36, width: 2.0, height: 3.2), cornerRadius: 0.8), with: .color(hair))

        // Arm + Sling / Stone / Victory Pose
        if state.davidVictory > 0.1 {
            let raise = CGFloat(state.davidVictory) * 7.5
            ctx.fill(Path(roundedRect: CGRect(x: dx + 2.2, y: dy - 15 - raise, width: 2.2, height: 6.5), cornerRadius: 0.8), with: .color(skin))
            ctx.fill(Path(CGRect(x: dx + 3.8, y: dy - 14 - raise, width: 1.0, height: 7.0)), with: .color(Color(red: 0.48, green: 0.30, blue: 0.16)))
        } else if state.davidCrouch > 0.1 {
            ctx.fill(Path(roundedRect: CGRect(x: dx + 2.2, y: dy - 10 + crouchY * 0.45, width: 2.2, height: 6.0), cornerRadius: 0.8), with: .color(skin))
            if state.hasStoneInHand {
                ctx.fill(Path(ellipseIn: CGRect(x: dx + 3.8, y: dy - 4.0 + crouchY * 0.45, width: 2.4, height: 2.4)),
                         with: .color(Color(red: 0.90, green: 0.92, blue: 0.96)))
            }
        } else if state.slingSpinSpeed > 0.01 {
            let hand = CGPoint(x: dx + 4.5, y: dy - 17.5)
            let radius: CGFloat = 9.5
            let sx = hand.x + cos(CGFloat(state.slingAngle)) * radius
            let sy = hand.y + sin(CGFloat(state.slingAngle)) * radius * 0.72

            var arc = Path()
            arc.addArc(center: hand, radius: radius * 0.88, startAngle: .radians(state.slingAngle - 1.8), endAngle: .radians(state.slingAngle), clockwise: false)
            ctx.stroke(arc, with: .color(Color.white.opacity(0.45)), lineWidth: 1.4)

            var cord = Path()
            cord.move(to: hand)
            cord.addLine(to: CGPoint(x: sx, y: sy))
            ctx.stroke(cord, with: .color(Color(red: 0.54, green: 0.34, blue: 0.18)), lineWidth: 1.2)
            ctx.fill(Path(ellipseIn: CGRect(x: sx - 1.8, y: sy - 1.8, width: 3.6, height: 3.6)),
                     with: .color(Color(red: 0.92, green: 0.92, blue: 0.88)))
        } else {
            let follow = CGFloat(state.davidFollowThrough) * 2.5
            ctx.fill(Path(roundedRect: CGRect(x: dx + 2.2 + follow, y: dy - 14.5, width: 2.2, height: 5.5), cornerRadius: 0.8), with: .color(skin))
            var cord = Path()
            cord.move(to: CGPoint(x: dx + 4.2 + follow, y: dy - 13.5))
            cord.addQuadCurve(to: CGPoint(x: dx + 7.5 + follow, y: dy - 8.5), control: CGPoint(x: dx + 6.5 + follow, y: dy - 11.0))
            ctx.stroke(cord, with: .color(Color(red: 0.54, green: 0.34, blue: 0.18)), lineWidth: 1.0)
            if state.hasStoneInHand {
                ctx.fill(Path(ellipseIn: CGRect(x: dx + 6.0, y: dy - 9.5, width: 2.6, height: 2.6)),
                         with: .color(Color(red: 0.88, green: 0.90, blue: 0.94)))
            }
        }
    }

    // MARK: - Flying Stone, Impact Starburst & Dust/Pebble Particles
    private static func drawEffects(ctx: GraphicsContext, state: SceneState) {
        if state.stoneFlying {
            var trail = Path()
            trail.move(to: state.stonePrevPos)
            trail.addLine(to: state.stonePos)
            ctx.stroke(trail, with: .linearGradient(
                Gradient(colors: [.clear, Color(red: 1.0, green: 0.92, blue: 0.62).opacity(0.90)]),
                startPoint: state.stonePrevPos,
                endPoint: state.stonePos
            ), lineWidth: 2.2)

            ctx.fill(Path(ellipseIn: CGRect(x: state.stonePos.x - 1.8, y: state.stonePos.y - 1.8, width: 3.6, height: 3.6)),
                     with: .color(Color(red: 0.98, green: 0.96, blue: 0.88)))
        }

        if state.impactFlash > 0.02 {
            let r = CGFloat(1.0 - state.impactFlash) * 14.0 + 3.0
            ctx.stroke(Path(ellipseIn: CGRect(x: state.impactPos.x - r, y: state.impactPos.y - r, width: r * 2, height: r * 2)),
                       with: .color(Color(red: 1.0, green: 0.90, blue: 0.42).opacity(state.impactFlash)),
                       lineWidth: 1.6)
            ctx.fill(Path(ellipseIn: CGRect(x: state.impactPos.x - 3, y: state.impactPos.y - 3, width: 6, height: 6)),
                     with: .color(Color.white.opacity(state.impactFlash)))
        }

        for pt in state.particles {
            let a = max(0.0, 1.0 - pt.age)
            if pt.isPebble {
                let px = pt.x + pt.vx * CGFloat(pt.age)
                let py = pt.y + pt.vy * CGFloat(pt.age) + CGFloat(pt.age * pt.age) * 16.0
                ctx.fill(Path(ellipseIn: CGRect(x: px, y: py, width: 1.8, height: 1.8)),
                         with: .color(Color(red: 0.46, green: 0.38, blue: 0.28).opacity(a * 0.85)))
            } else {
                let r = CGFloat(3.0 + pt.age * 8.0) * pt.scale
                let px = pt.x + pt.vx * CGFloat(pt.age) * 0.5
                let py = pt.y + pt.vy * CGFloat(pt.age) * 0.4
                ctx.fill(Path(ellipseIn: CGRect(x: px - r, y: py - r * 0.65, width: r * 2, height: r * 1.1)),
                         with: .color(Color(red: 0.84, green: 0.76, blue: 0.58).opacity(a * 0.55)))
            }
        }
    }

    private static func drawForegroundDetails(ctx: GraphicsContext, w: CGFloat, groundY: CGFloat) {
        let rocks: [(x: CGFloat, y: CGFloat, rw: CGFloat, rh: CGFloat)] = [
            (w * 0.16, groundY + 2.5, 16, 8),
            (w * 0.25, groundY + 4.5, 11, 6),
            (w * 0.52, groundY + 4.0, 13, 7),
            (w * 0.83, groundY + 3.0, 15, 8)
        ]
        for r in rocks {
            ctx.fill(Path(ellipseIn: CGRect(x: r.x, y: r.y, width: r.rw, height: r.rh)),
                     with: .color(Color(red: 0.32, green: 0.30, blue: 0.28)))
            ctx.fill(Path(ellipseIn: CGRect(x: r.x + 1.6, y: r.y + 0.8, width: r.rw * 0.65, height: r.rh * 0.45)),
                     with: .color(Color(red: 0.52, green: 0.50, blue: 0.46)))
        }
    }

    // MARK: - Realistic Branching Fracture Cracks & Shatter-Vanish
    private static func drawRealisticCracks(ctx: GraphicsContext, origin: CGPoint, w: CGFloat, h: CGFloat, progress: Double, vanish: Double) {
        // Deterministic jagged fracture branches radiating across the whole notch
        let trunks: [[CGPoint]] = [
            // Up-left across the sky toward David
            [CGPoint(x: 0, y: 0), CGPoint(x: -18, y: -12), CGPoint(x: -42, y: -20), CGPoint(x: -74, y: -35), CGPoint(x: -115, y: -48), CGPoint(x: -165, y: -62)],
            // High up-left
            [CGPoint(x: 0, y: 0), CGPoint(x: -10, y: -18), CGPoint(x: -24, y: -34), CGPoint(x: -38, y: -52), CGPoint(x: -55, y: -66)],
            // Straight up & right over Goliath
            [CGPoint(x: 0, y: 0), CGPoint(x: 8, y: -15), CGPoint(x: 22, y: -32), CGPoint(x: 34, y: -48), CGPoint(x: 52, y: -66)],
            // Far right across the Philistine army
            [CGPoint(x: 0, y: 0), CGPoint(x: 24, y: -8), CGPoint(x: 54, y: -19), CGPoint(x: 88, y: -28), CGPoint(x: 128, y: -44), CGPoint(x: 165, y: -58)],
            // Left along the valley floor
            [CGPoint(x: 0, y: 0), CGPoint(x: -26, y: 3), CGPoint(x: -58, y: -3), CGPoint(x: -95, y: 6), CGPoint(x: -138, y: 12)],
            // Right along the ground
            [CGPoint(x: 0, y: 0), CGPoint(x: 28, y: 4), CGPoint(x: 62, y: 2), CGPoint(x: 98, y: 9), CGPoint(x: 136, y: 14)]
        ]

        let subBranches: [(trunkIdx: Int, nodeIdx: Int, offsets: [CGPoint])] = [
            (0, 2, [CGPoint(x: -12, y: -16), CGPoint(x: -22, y: -34)]),
            (0, 3, [CGPoint(x: -18, y: 12), CGPoint(x: -36, y: 22)]),
            (2, 2, [CGPoint(x: 18, y: -8), CGPoint(x: 34, y: -14)]),
            (3, 2, [CGPoint(x: 14, y: -16), CGPoint(x: 26, y: -32)]),
            (3, 3, [CGPoint(x: 16, y: 12), CGPoint(x: 34, y: 20)])
        ]

        let widen = 1.0 + vanish * 1.4
        let crackAlpha = max(0.0, 1.0 - vanish * 0.45)

        func strokeFracture(_ pts: [CGPoint], prog: Double, baseWidth: CGFloat) {
            guard prog > 0.02, pts.count >= 2 else { return }
            let totalSegs = pts.count - 1
            let exact = prog * Double(totalSegs)
            let fullSegs = Int(exact)
            let frac = CGFloat(exact - Double(fullSegs))

            var path = Path()
            path.move(to: pts[0])
            if fullSegs >= 1 {
                for i in 1...min(fullSegs, totalSegs) {
                    path.addLine(to: pts[i])
                }
            }
            if fullSegs < totalSegs && frac > 0.01 {
                let a = pts[fullSegs]
                let b = pts[fullSegs + 1]
                path.addLine(to: CGPoint(x: a.x + (b.x - a.x) * frac, y: a.y + (b.y - a.y) * frac))
            }

            // 3D fractured crevice: dark inner crack + crisp light bevel highlight
            ctx.stroke(path, with: .color(Color.black.opacity(0.86 * crackAlpha)), style: StrokeStyle(lineWidth: baseWidth * widen, lineCap: .round, lineJoin: .bevel))
            ctx.stroke(path.offsetBy(dx: 0.7, dy: 0.7), with: .color(Color.white.opacity(0.42 * crackAlpha)), style: StrokeStyle(lineWidth: max(0.6, baseWidth * 0.38), lineCap: .round, lineJoin: .bevel))
        }

        for trunk in trunks {
            let worldPts = trunk.map { CGPoint(x: origin.x + $0.x, y: origin.y + $0.y) }
            strokeFracture(worldPts, prog: progress, baseWidth: 1.9)
        }

        if progress > 0.35 {
            let subProg = clamp((progress - 0.35) / 0.65)
            for sub in subBranches {
                let anchor = trunks[sub.trunkIdx][sub.nodeIdx]
                var worldPts = [CGPoint(x: origin.x + anchor.x, y: origin.y + anchor.y)]
                for off in sub.offsets {
                    worldPts.append(CGPoint(x: origin.x + anchor.x + off.x, y: origin.y + anchor.y + off.y))
                }
                strokeFracture(worldPts, prog: subProg, baseWidth: 1.2)
            }
        }

        // Falling dark/lit fracture shards as the notch vanishes away
        if vanish > 0.05 {
            for i in 0..<10 {
                let sx = w * (0.14 + CGFloat(i) * 0.08)
                let sy = h * (0.25 + CGFloat((i * 3) % 5) * 0.10) + CGFloat(vanish * vanish) * 28.0
                let sz = CGFloat(2.5 + Double(i % 3) * 1.4)
                let rot = Angle.degrees(vanish * Double((i % 2 == 0 ? 1 : -1) * 95))
                var shardCtx = ctx
                shardCtx.translateBy(x: sx, y: sy)
                shardCtx.rotate(by: rot)
                shardCtx.fill(Path(CGRect(x: -sz * 0.5, y: -sz * 0.5, width: sz, height: sz * 0.7)),
                              with: .color(Color.black.opacity(0.75 * (1.0 - vanish))))
            }
        }
    }
}
