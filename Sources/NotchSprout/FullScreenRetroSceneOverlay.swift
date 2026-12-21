import SwiftUI

enum NotchRetroScene: String, CaseIterable, Identifiable {
    // 5 Christian Faith Retro Animations (all water/boat scenes removed)
    case davidGoliath = "David & Goliath"
    case mustardSeed = "Mustard Seed"
    case burningBush = "Burning Bush"
    case emptyTomb = "The Empty Tomb"
    case ravenDelivery = "Raven Delivery"

    // 9 Classic Retro Animations
    case giantRobot = "Giant Robot City"
    case blackHole = "Black Hole"
    case dinoEgg = "Dinosaur Egg"
    case rocketLaunch = "Rocket Launch"
    case ghostTrain = "Ghost Train"
    case meteorShower = "Meteor Shower"
    case antArmy = "Ant Army & Sandwich"
    case dragonCastle = "Dragon Castle Attack"
    case snowballMountain = "Rolling Snowball"

    var id: String { rawValue }

    var isChristian: Bool {
        switch self {
        case .davidGoliath, .mustardSeed, .burningBush, .emptyTomb, .ravenDelivery:
            return true
        default:
            return false
        }
    }
}

private struct EpicStage {
    let ctx: GraphicsContext
    let size: CGSize
    let px: CGFloat

    func snap(_ v: CGFloat) -> CGFloat {
        (v / px).rounded() * px
    }

    func block(x: CGFloat, y: CGFloat, w: CGFloat = 1, h: CGFloat = 1, _ color: Color) {
        let r = CGRect(x: snap(x), y: snap(y), width: max(px * 0.5, (w * px).rounded()), height: max(px * 0.5, (h * px).rounded()))
        ctx.fill(Path(r), with: .color(color))
    }

    func fill(_ rect: CGRect, _ color: Color) {
        ctx.fill(Path(rect), with: .color(color))
    }

    /// Crisp 16-bit sprite with optional automatic 1-pixel dark outline so it reads vividly over ANY light or dark Mac desktop!
    func spriteBottomLeft(_ rows: [String], x: CGFloat, bottomY: CGFloat, scale: CGFloat = 1.0, palette: [Character: Color], flipX: Bool = false, outline: Bool = true) {
        let totalH = CGFloat(rows.count) * px * scale
        spriteTopLeft(rows, x: x, y: bottomY - totalH, scale: scale, palette: palette, flipX: flipX, outline: outline)
    }

    func spriteTopLeft(_ rows: [String], x: CGFloat, y: CGFloat, scale: CGFloat = 1.0, palette: [Character: Color], flipX: Bool = false, outline: Bool = true) {
        let u = px * scale
        let baseX = snap(x)
        let baseY = snap(y)
        let maxCols = rows.map(\.count).max() ?? 0
        let outlineCol = Color(red: 0.06, green: 0.06, blue: 0.08).opacity(0.82)

        if outline {
            for (r, row) in rows.enumerated() {
                for (c, ch) in row.enumerated() {
                    guard ch != "." && ch != " ", palette[ch] != nil else { continue }
                    let colIdx = flipX ? (maxCols - 1 - c) : c
                    let ox = baseX + CGFloat(colIdx) * u
                    let oy = baseY + CGFloat(r) * u
                    ctx.fill(Path(CGRect(x: ox - 1.2, y: oy - 1.2, width: u + 2.4, height: u + 2.4)), with: .color(outlineCol))
                }
            }
        }

        for (r, row) in rows.enumerated() {
            for (c, ch) in row.enumerated() {
                guard ch != "." && ch != " ", let col = palette[ch] else { continue }
                let colIdx = flipX ? (maxCols - 1 - c) : c
                let drawRect = CGRect(
                    x: baseX + CGFloat(colIdx) * u,
                    y: baseY + CGFloat(r) * u,
                    width: u + 0.3,
                    height: u + 0.3
                )
                ctx.fill(Path(drawRect), with: .color(col))
            }
        }
    }

    func groundShadow(centerX: CGFloat, groundY: CGFloat, width: CGFloat, opacity: Double = 0.32) {
        ctx.fill(
            Path(ellipseIn: CGRect(x: centerX - width * 0.5, y: groundY - px * 0.6, width: width, height: px * 1.6)),
            with: .color(.black.opacity(opacity))
        )
    }

    func pixelLine(from a: CGPoint, to b: CGPoint, _ color: Color, thickness: CGFloat = 0.85) {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let steps = max(1, Int(hypot(dx, dy) / (px * 0.65)))
        let s = max(1.5, px * thickness)
        for i in 0...steps {
            let f = CGFloat(i) / CGFloat(steps)
            ctx.fill(Path(CGRect(x: snap(a.x + dx * f), y: snap(a.y + dy * f), width: s, height: s)), with: .color(color))
        }
    }
}

private func eOut(_ x: Double) -> Double {
    let c = max(0.0, min(1.0, x))
    return 1.0 - pow(1.0 - c, 3.0)
}

private func eIn(_ x: Double) -> Double {
    let c = max(0.0, min(1.0, x))
    return c * c * c
}

private func eInOut(_ x: Double) -> Double {
    let c = max(0.0, min(1.0, x))
    return -(cos(.pi * c) - 1.0) / 2.0
}

/// 680x172 transparent-desktop panoramic 16-bit retro theater stage.
/// Uses the user's live Mac desktop as the background with 3-act physics-driven pixel stories.
struct NotchRetroDioramaView: View {
    let scene: NotchRetroScene
    let startedAt: Double
    let duration: Double

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = max(0.0, timeline.date.timeIntervalSinceReferenceDate - startedAt)
            let t = min(1.0, elapsed / max(1.0, duration))

            // Smooth global fade in (0..0.08) and fade out (0.90..1.0) so props dissolve cleanly back into desktop
            let sceneAlpha: Double = {
                if t < 0.08 { return eOut(t / 0.08) }
                if t > 0.90 { return max(0.0, 1.0 - eIn((t - 0.90) / 0.10)) }
                return 1.0
            }()

            Canvas { ctx, size in
                let px: CGFloat = 3.0
                let s = EpicStage(ctx: ctx, size: size, px: px)

                if scene.isChristian {
                    ChristianFaithSceneRenderer.draw(scene: scene, ctx: ctx, size: size, t: t, elapsed: elapsed)
                } else {
                    switch scene {
                    case .giantRobot:        drawGiantRobot(s: s, t: t, elapsed: elapsed)
                    case .blackHole:         drawBlackHole(s: s, t: t, elapsed: elapsed)
                    case .dinoEgg:           drawDinoEgg(s: s, t: t, elapsed: elapsed)
                    case .rocketLaunch:      drawRocketLaunch(s: s, t: t, elapsed: elapsed)
                    case .ghostTrain:        drawGhostTrain(s: s, t: t, elapsed: elapsed)
                    case .meteorShower:      drawMeteorShower(s: s, t: t, elapsed: elapsed)
                    case .antArmy:           drawAntArmy(s: s, t: t, elapsed: elapsed)
                    case .dragonCastle:      drawDragonCastle(s: s, t: t, elapsed: elapsed)
                    case .snowballMountain:  drawSnowballMountain(s: s, t: t, elapsed: elapsed)
                    default: break
                    }
                }
            }
            .opacity(sceneAlpha)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: 1. A Giant Robot Walks Through a City
    // Beginning: City skyline rises cleanly at bottom. Middle: Towering mecha walks step-by-step with heavy footstep shake & dust. Ending: Salutes/flashes visor & strides off right.
    private func drawGiantRobot(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px
        let groundY = s.snap(h - px * 4)

        // Heavy footstep micro-shake synchronized with each robot stride impact!
        let walkT = max(0.0, min(1.0, (t - 0.10) / 0.82))
        let strideCycle = (elapsed * 2.1).truncatingRemainder(dividingBy: 1.0)
        let isImpact = (t > 0.14 && t < 0.86) && (strideCycle < 0.14 || (strideCycle > 0.50 && strideCycle < 0.64))
        let shakeY: CGFloat = isImpact ? px * 0.9 : 0

        // Act 1: Crisp retro pixel city skyline grounded along bottom edge (transparent sky = live desktop!)
        let bSpecs: [(CGFloat, CGFloat, CGFloat)] = [
            (36, 46, 54), (108, 56, 82), (192, 42, 62), (268, 60, 96),
            (364, 48, 70), (446, 58, 88), (534, 44, 58), (602, 50, 74)
        ]
        for (idx, b) in bSpecs.enumerated() {
            let bx = s.snap(b.0)
            let bw = s.snap(b.1)
            let bh = s.snap(b.2)
            let by = groundY - bh + shakeY
            s.fill(CGRect(x: bx - 1.5, y: by - 1.5, width: bw + 3, height: bh + 3), Color.black.opacity(0.85))
            s.fill(CGRect(x: bx, y: by, width: bw, height: bh), idx % 2 == 0 ? Color(red: 0.16, green: 0.19, blue: 0.25) : Color(red: 0.21, green: 0.24, blue: 0.32))
            // Glowing pixel windows
            var wy = by + px * 2
            while wy < groundY - px * 4 {
                var wx = bx + px * 2
                while wx < bx + bw - px * 3 {
                    if (Int(wx + wy) + idx) % 3 != 0 {
                        s.block(x: wx, y: wy, w: 1.2, h: 1.4, Color(red: 1.0, green: 0.88, blue: 0.44))
                    }
                    wx += px * 3.5
                }
                wy += px * 4
            }
            // Blinking rooftop beacon
            if idx % 3 == 1 && Int(elapsed * 3) % 2 == 0 {
                s.block(x: bx + bw * 0.5, y: by - px * 1.5, w: 1, h: 1, Color(red: 1.0, green: 0.24, blue: 0.24))
            }
        }

        // Grounded asphalt street strip
        s.fill(CGRect(x: 18, y: groundY + shakeY, width: w - 36, height: px * 2.5), Color(red: 0.12, green: 0.13, blue: 0.16))
        for dx in stride(from: CGFloat(30), to: w - 40, by: px * 9) {
            s.block(x: dx, y: groundY + px + shakeY, w: 3, h: 0.6, Color(red: 0.96, green: 0.84, blue: 0.28).opacity(0.8))
        }

        // Towering 16-bit steel Mecha-Robot walking across the city!
        let rx = -px * 22 + (w + px * 44) * CGFloat(walkT)
        let leftStep = strideCycle < 0.5
        let bodyBob: CGFloat = isImpact ? px : 0
        let robotPal: [Character: Color] = [
            "S": Color(red: 0.62, green: 0.68, blue: 0.76),
            "L": Color(red: 0.84, green: 0.88, blue: 0.94),
            "D": Color(red: 0.34, green: 0.38, blue: 0.46),
            "C": Color(red: 0.24, green: 0.96, blue: 1.0),
            "R": Color(red: 0.92, green: 0.28, blue: 0.24),
            "Y": Color(red: 1.0, green: 0.84, blue: 0.24)
        ]

        s.groundShadow(centerX: rx + px * 13, groundY: groundY + px * 1.2, width: px * 22, opacity: 0.40)

        let robotSprite: [String] = [
            ".....R....R.....",
            "....LLLLLLLL....",
            "...LCCCCCCCCL...",
            "....SSSSSSSS....",
            "..DDLLLLLLLLDD..",
            ".DDSSSYSSSYSSDD.",
            ".DDSSSSSSSSSSDD.",
            leftStep ? ".DD..SSSSSS..DD." : "..DD.SSSSSS.DD..",
            leftStep ? ".RR..DDDDDD..RR." : "..RR.DDDDDD.RR..",
            "....SS....SS....",
            leftStep ? "...SS......SS..." : "....SS....SS....",
            leftStep ? "..DD........DD.." : "....DD....DD....",
            leftStep ? ".RRRR......RRRR." : "...RRRR..RRRR..."
        ]
        s.spriteBottomLeft(robotSprite, x: rx, bottomY: groundY + px * 1.5 + bodyBob, scale: 2.0, palette: robotPal)

        // Heavy footstep dust plumes on impact
        if isImpact {
            let footX = rx + (leftStep ? px * 6 : px * 22)
            for i in -2...2 {
                s.block(x: footX + CGFloat(i) * px * 2.5, y: groundY - px * CGFloat(abs(i) % 2 + 1), w: 2.0, h: 1.8, Color.white.opacity(0.62))
            }
        }
    }

    // MARK: 2. A Black Hole Appears and Sucks in Passing Stars
    // Beginning: Stars drift across desktop; singularity blooms. Middle: True spiral gravity sucks stars into glowing accretion disk. Ending: Supernova collapse & vanish.
    private func drawBlackHole(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px
        let cx = w * 0.50
        let cy = h * 0.50

        // Act 1 (0..0.24): Grow; Act 2 (0.24..0.78): Full pull; Act 3 (0.78..1.0): Collapse with flash
        let holeScale: Double
        if t < 0.24 { holeScale = eOut(t / 0.24) }
        else if t < 0.80 { holeScale = 1.0 + 0.04 * sin(elapsed * 8.0) }
        else { holeScale = max(0.0, 1.0 - eIn((t - 0.80) / 0.20)) }

        // Orbiting / spiraling stars & mini-planets pulled toward (cx, cy) with true Keplerian acceleration!
        let starColors: [Color] = [
            .white,
            Color(red: 1.0, green: 0.92, blue: 0.45),
            Color(red: 0.52, green: 0.92, blue: 1.0),
            Color(red: 1.0, green: 0.58, blue: 0.36),
            Color(red: 0.82, green: 0.62, blue: 1.0)
        ]
        for i in 0..<42 {
            let seed = Double(i) * 1.6180339
            let startR = 110.0 + Double((i * 47) % 220)
            let pullStart = 0.08 + Double(i % 10) * 0.045
            let localPull = max(0.0, min(1.0, (t - pullStart) / 0.64))
            // Exponentially shrinking radius as star spirals in
            let r = startR * pow(1.0 - localPull, 1.55)
            if r < 14.0 && holeScale > 0.2 { continue }
            // Angular speed increases dramatically as r shrinks!
            let angle = seed * 6.28 + elapsed * (0.9 + (1.0 - r / 330.0) * 5.2)
            let col = starColors[i % starColors.count]

            // Motion streak increases as star accelerates near event horizon
            let streakLen = Int(1 + (1.0 - r / 330.0) * 5.0)
            for k in 0..<streakLen {
                let aBack = angle - Double(k) * 0.09
                let tx = cx + CGFloat(cos(aBack) * (r + Double(k) * 2.5))
                let ty = cy + CGFloat(sin(aBack) * (r + Double(k) * 2.5) * 0.44)
                let sz = (i % 6 == 0 && k == 0) ? 1.8 : 1.1
                s.block(x: tx, y: ty, w: sz, h: sz, col.opacity(max(0.15, 1.0 - Double(k) * 0.22)))
            }
        }

        // Swirling glowing accretion disk + jet-black event horizon
        if holeScale > 0.03 {
            let coreR = CGFloat(22.0 * holeScale)
            // Outer violet-amber tilted accretion rings
            for ring in 0..<4 {
                let rx = coreR * (1.85 + CGFloat(ring) * 0.38)
                let ry = coreR * (0.62 + CGFloat(ring) * 0.14)
                let col: Color = ring == 0
                    ? Color(red: 1.0, green: 0.94, blue: 0.65)
                    : (ring == 1 ? Color(red: 1.0, green: 0.58, blue: 0.18) : Color(red: 0.62, green: 0.24, blue: 0.92).opacity(0.65))
                s.ctx.stroke(
                    Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2)),
                    with: .color(col),
                    lineWidth: px * (ring < 2 ? 1.4 : 0.9)
                )
            }
            // Bright photon ring around event horizon
            s.ctx.fill(Path(ellipseIn: CGRect(x: cx - coreR - px, y: cy - coreR - px, width: (coreR + px) * 2, height: (coreR + px) * 2)), with: .color(Color(red: 1.0, green: 0.78, blue: 0.30).opacity(0.85)))
            s.ctx.fill(Path(ellipseIn: CGRect(x: cx - coreR, y: cy - coreR, width: coreR * 2, height: coreR * 2)), with: .color(.black))
        }

        // Act 3: Final pinpoint collapse flash
        if t > 0.86 && t < 0.97 {
            let fu = sin(((t - 0.86) / 0.11) * .pi)
            let len = CGFloat(fu) * px * 16
            s.fill(CGRect(x: cx - len, y: cy - px * 0.5, width: len * 2, height: px), .white.opacity(fu))
            s.fill(CGRect(x: cx - px * 0.5, y: cy - len * 0.6, width: px, height: len * 1.2), Color(red: 0.65, green: 0.92, blue: 1.0).opacity(fu))
        }
    }

    // MARK: 3. A Dinosaur Egg Hatches and a Baby Dinosaur Escapes
    // Beginning: Spotted egg trembles & cracks in twig nest. Middle: Top shell flips off in gravity arc; baby T-Rex pops out & roars. Ending: Baby dino sprints happily off right edge!
    private func drawDinoEgg(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px
        let groundY = s.snap(h - px * 5)
        let nestX = w * 0.30

        // Contact shadow & cozy twig nest grounded firmly on groundY
        s.groundShadow(centerX: nestX, groundY: groundY + px, width: px * 26, opacity: 0.35)
        s.spriteBottomLeft([
            ".BBBBBBBBBBBBBB.",
            "BDDDDDBBBBDDDDDB",
            ".DDDDDDDDDDDDDD."
        ], x: nestX - px * 12, bottomY: groundY + px, scale: 1.5, palette: [
            "B": Color(red: 0.58, green: 0.36, blue: 0.18),
            "D": Color(red: 0.36, green: 0.22, blue: 0.10)
        ])

        let hatched = t >= 0.34
        let eggPal: [Character: Color] = [
            "C": Color(red: 0.96, green: 0.94, blue: 0.84),
            "S": Color(red: 0.82, green: 0.78, blue: 0.66),
            "T": Color(red: 0.24, green: 0.68, blue: 0.56),
            "K": Color(red: 0.12, green: 0.10, blue: 0.10)
        ]

        if !hatched {
            // Act 1: Rhythmic egg wobble & spreading cracks!
            let wobble = t > 0.08 ? CGFloat(sin(elapsed * 26.0)) * px * (t > 0.20 ? 1.5 : 0.7) : 0
            let cracked = t > 0.18
            let eggSprite: [String] = [
                "....CCCC....",
                "..CCCTCCCC..",
                ".CCCCTTCCCC.",
                cracked ? ".CCKCKKCKCC." : ".CCCCCCCCCC.",
                "CCTCCCCCTCCS",
                "CCCCCCCCCCCS",
                ".CCCTCCCCSS.",
                "..SSSSSSSS.."
            ]
            s.spriteBottomLeft(eggSprite, x: nestX - px * 9 + wobble, bottomY: groundY - px * 2, scale: 1.5, palette: eggPal)
        } else {
            // Bottom broken eggshell remains in nest
            s.spriteBottomLeft([
                "C.CC.CC.CC.C",
                "CCTCCCCCTCCS",
                ".CCCTCCCCSS.",
                "..SSSSSSSS.."
            ], x: nestX - px * 9, bottomY: groundY - px * 2, scale: 1.5, palette: eggPal)

            // Top shell cap flips off in a true gravity parabola to the left!
            let capT = min(1.0, (t - 0.34) / 0.26)
            let capX = nestX - px * 9 - CGFloat(capT) * px * 22
            let capY = (groundY - px * 10) - CGFloat(4.0 * capT * (1.0 - capT)) * px * 16 + CGFloat(capT) * px * 10
            s.spriteBottomLeft([
                "....CCCC....",
                "..CCCTCCCC..",
                ".C.CC.CC.CC."
            ], x: capX, bottomY: capY, scale: 1.4, palette: eggPal)

            // Adorable emerald baby T-Rex pops up (0.34..0.52), then dashes off right (0.52..1.0)!
            let runT = t < 0.52 ? 0.0 : eIn((t - 0.52) / 0.48)
            let dinoX = nestX - px * 6 + (w - nestX + px * 28) * CGFloat(runT)
            let hop: CGFloat
            if t < 0.52 {
                let popU = eOut((t - 0.34) / 0.14)
                hop = CGFloat(popU) * px * 3.0
            } else {
                hop = CGFloat(abs(sin(elapsed * 18.0))) * px * 3.5
            }
            let step = Int(elapsed * 14) % 2 == 0

            s.groundShadow(centerX: dinoX + px * 9, groundY: groundY + px, width: px * 14, opacity: 0.30)
            s.spriteBottomLeft([
                "......GGGGGG.",
                ".....GGWKGLLG",
                ".....GGGGGGGG",
                ".....GGGYYYY.",
                "G...GGGGGG...",
                "GG.GGGGGG....",
                ".GGGGGGGG....",
                "..GGGGGG.....",
                step ? "..GG...GG...." : "...GG.GG....."
            ], x: dinoX, bottomY: groundY + px - hop, scale: 1.6, palette: [
                "G": Color(red: 0.26, green: 0.76, blue: 0.34),
                "L": Color(red: 0.56, green: 0.94, blue: 0.44),
                "Y": Color(red: 0.96, green: 0.92, blue: 0.54),
                "W": .white,
                "K": Color(red: 0.08, green: 0.08, blue: 0.10)
            ])
        }
    }

    // MARK: 4. A Rocket Launches and Disappears into Space
    // Beginning: Rocket on gantry pad, ignition smoke billows. Middle: Exponential liftoff with roaring layered flame plume. Ending: Shrinks into gleaming star & twinkles out!
    private func drawRocketLaunch(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px
        let padY = s.snap(h - px * 4)
        let cx = w * 0.50

        // Grounded steel launchpad + red gantry tower
        s.groundShadow(centerX: cx, groundY: padY + px, width: px * 38, opacity: 0.38)
        s.fill(CGRect(x: cx - px * 16, y: padY - px * 2, width: px * 32, height: px * 3), Color(red: 0.34, green: 0.37, blue: 0.44))
        s.fill(CGRect(x: cx - px * 15, y: padY - px * 28, width: px * 3, height: px * 26), Color(red: 0.78, green: 0.24, blue: 0.20))
        // Retracting gantry umbilical arm
        let armRetract = min(1.0, max(0.0, (t - 0.10) / 0.14))
        let armW = px * (10 - CGFloat(armRetract) * 7)
        s.fill(CGRect(x: cx - px * 12, y: padY - px * 20, width: armW, height: px * 1.5), Color(red: 0.58, green: 0.62, blue: 0.70))

        // Exponential rocket liftoff physics (0..0.24 ignition rumble, 0.24..0.82 acceleration into space)
        let launchT = max(0.0, min(1.0, (t - 0.24) / 0.58))
        let liftY = CGFloat(eIn(launchT)) * (h + px * 48)
        let rumbleX: CGFloat = (t > 0.12 && t < 0.45) ? CGFloat(sin(elapsed * 65.0)) * px * 0.8 : 0
        let rocketBottom = padY - px * 2 - liftY

        // Billowing white-gray ignition smoke expanding horizontally across launchpad!
        if t > 0.12 {
            let smokeFade = t > 0.72 ? max(0.0, 1.0 - (t - 0.72) / 0.28) : 1.0
            let spread = min(1.0, (t - 0.12) / 0.45)
            for i in -5...5 {
                let sx = cx + CGFloat(i) * px * (3.5 + CGFloat(spread) * 6.5)
                let sy = padY - px * CGFloat(2 + abs(i) % 3) - CGFloat(spread) * px * 3
                let r = px * CGFloat(3.5 + Double(3 - min(3, abs(i))) * 1.2)
                s.ctx.fill(
                    Path(ellipseIn: CGRect(x: sx - r, y: sy - r * 0.6, width: r * 2, height: r * 1.3)),
                    with: .color(Color.white.opacity(0.68 * smokeFade))
                )
            }
        }

        // Roaring layered exhaust plume + rocket body
        if rocketBottom > -px * 30 {
            if t > 0.14 {
                let fLen = px * CGFloat(6 + sin(elapsed * 42.0) * 2.5 + launchT * 14)
                s.fill(CGRect(x: cx - px * 3.5 + rumbleX, y: rocketBottom, width: px * 7, height: fLen), Color(red: 1.0, green: 0.40, blue: 0.12))
                s.fill(CGRect(x: cx - px * 2.0 + rumbleX, y: rocketBottom, width: px * 4, height: fLen * 0.72), Color(red: 1.0, green: 0.88, blue: 0.26))
                s.fill(CGRect(x: cx - px * 1.0 + rumbleX, y: rocketBottom, width: px * 2, height: fLen * 0.42), .white)
            }

            s.spriteBottomLeft([
                "....RR....",
                "...RRRR...",
                "..WWWWWW..",
                "..WWCCWW..",
                "..WWCCWW..",
                "..WWWWWW..",
                ".RWWSSWWR.",
                "RRWWSSWWRR",
                "RRDDDDDDRR"
            ], x: cx - px * 7.5 + rumbleX, bottomY: rocketBottom, scale: 1.5, palette: [
                "R": Color(red: 0.92, green: 0.24, blue: 0.22),
                "W": Color(red: 0.96, green: 0.96, blue: 0.98),
                "S": Color(red: 0.74, green: 0.78, blue: 0.84),
                "C": Color(red: 0.36, green: 0.88, blue: 1.0),
                "D": Color(red: 0.26, green: 0.28, blue: 0.34)
            ])
        }

        // Act 3: Distant space twinkle flash right where the rocket vanished!
        if t > 0.80 && t < 0.96 {
            let u = sin(((t - 0.80) / 0.16) * .pi)
            let len = CGFloat(u) * px * 9
            s.fill(CGRect(x: cx - len, y: px * 6, width: len * 2, height: px * 0.8), .white.opacity(u))
            s.fill(CGRect(x: cx - px * 0.4, y: px * 6 - len, width: px * 0.8, height: len * 2), Color(red: 0.65, green: 0.94, blue: 1.0).opacity(u))
        }
    }


    // MARK: 6. A Ghost Train Passes Through a Haunted Forest
    // Beginning: Haunted trees & tracks appear, spectral headlight pierces left. Middle: Translucent cyan steam locomotive + 3 carriages chug smoothly across. Ending: Fades into mist!
    private func drawGhostTrain(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px
        let trackY = s.snap(h - px * 4)

        // Haunted forest trees framing background along track
        let treeXs: [CGFloat] = [44, 126, 224, 342, 464, 566, 628]
        for (i, tx) in treeXs.enumerated() {
            let th: CGFloat = CGFloat(24 + (i % 3) * 8) * px
            s.fill(CGRect(x: tx, y: trackY - th, width: px * 3, height: th), Color(red: 0.12, green: 0.10, blue: 0.18).opacity(0.85))
            // Spooky bare/pine branches
            for b in 0..<3 {
                let by = trackY - th * (0.45 + CGFloat(b) * 0.22)
                s.fill(CGRect(x: tx - px * 6, y: by, width: px * 15, height: px * 2.2), Color(red: 0.14, green: 0.16, blue: 0.26).opacity(0.85))
            }
        }

        // Railway track sleepers
        s.fill(CGRect(x: 12, y: trackY, width: w - 24, height: px * 1.2), Color(red: 0.38, green: 0.42, blue: 0.48))
        for sx in stride(from: CGFloat(18), to: w - 20, by: px * 5) {
            s.block(x: sx, y: trackY + px, w: 2, h: 1, Color(red: 0.24, green: 0.18, blue: 0.14))
        }

        // Translucent spectral ghost train gliding smoothly left-to-right!
        let trainX = -px * 80 + (w + px * 165) * CGFloat(t)
        let ghostAlpha = 0.78 + 0.14 * sin(elapsed * 7.0)
        let cyan = Color(red: 0.42, green: 0.96, blue: 1.0).opacity(ghostAlpha)
        let pale = Color(red: 0.84, green: 0.98, blue: 1.0).opacity(ghostAlpha)
        let dark = Color(red: 0.14, green: 0.38, blue: 0.52).opacity(ghostAlpha)

        // Glowing spectral headlight cone ahead of locomotive
        var beam = Path()
        beam.move(to: CGPoint(x: trainX + px * 26, y: trackY - px * 10))
        beam.addLine(to: CGPoint(x: trainX + px * 56, y: trackY - px * 18))
        beam.addLine(to: CGPoint(x: trainX + px * 56, y: trackY - px * 2))
        beam.closeSubpath()
        s.ctx.fill(beam, with: .color(Color(red: 0.55, green: 0.98, blue: 1.0).opacity(0.24)))

        // Puffing spectral smoke rings rising from smokestack
        for i in 0..<5 {
            let age = (elapsed * 1.8 + Double(i) * 0.20).truncatingRemainder(dividingBy: 1.0)
            let smX = trainX + px * 20 - CGFloat(age) * px * 18
            let smY = trackY - px * 18 - CGFloat(age) * px * 14
            let r = px * (2.0 + CGFloat(age) * 3.5)
            s.ctx.fill(Path(ellipseIn: CGRect(x: smX - r, y: smY - r, width: r * 2, height: r * 1.6)), with: .color(pale.opacity((1.0 - age) * 0.55)))
        }

        // Locomotive
        s.spriteBottomLeft([
            ".......CC...",
            ".DDDD..CC...",
            ".DPPDCCCCCC.",
            ".DDDDCCCCCCP",
            "CCCCCCCCCCCC",
            ".OO..OO..OO."
        ], x: trainX, bottomY: trackY, scale: 2.0, palette: ["C": cyan, "P": pale, "D": dark, "O": Color.white.opacity(ghostAlpha)])

        // 3 Spectral passenger carriages linked cleanly behind
        for c in 1...3 {
            let carX = trainX - CGFloat(c) * px * 27
            s.spriteBottomLeft([
                "DDDDDDDDDDD",
                "CPPCPPPCPPC",
                "CCCCCCCCCCC",
                ".OO.....OO."
            ], x: carX, bottomY: trackY, scale: 2.0, palette: ["C": cyan, "P": pale, "D": dark, "O": Color.white.opacity(ghostAlpha)])
            // Coupling bar
            s.fill(CGRect(x: carX + px * 22, y: trackY - px * 3, width: px * 5, height: px), dark)
        }
    }

    // MARK: 7. A Meteor Shower Turns into Shooting Stars
    // Beginning: Fiery orange rocky meteors enter. Middle: Mid-air white-gold ignition flash transforms them into sleek cyan-gold shooting stars. Ending: Stardust settles!
    private func drawMeteorShower(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px

        for i in 0..<9 {
            let launchAt = Double(i) * 0.065
            let localT = (t - launchAt) / 0.55
            if localT < 0 || localT > 1.15 { continue }

            let startX = CGFloat(30 + (i * 78) % Int(w * 0.65))
            let startY = CGFloat(6 + (i * 19) % 34)
            let clamped = min(1.0, localT)
            let mx = startX + CGFloat(clamped) * 280
            let my = startY + CGFloat(clamped * clamped * 0.4 + clamped * 0.6) * (h * 0.72)

            let transformed = localT >= 0.42
            if !transformed {
                // Act 1: Fiery orange-red rocky meteor with smoke trail
                for k in 1...8 {
                    let tx = mx - CGFloat(k) * px * 2.2
                    let ty = my - CGFloat(k) * px * 0.9
                    s.block(x: tx, y: ty, w: 1.5 - CGFloat(k) * 0.12, h: 1.4, k < 4 ? Color(red: 1.0, green: 0.46, blue: 0.12).opacity(0.85) : Color.gray.opacity(0.45))
                }
                s.block(x: mx - px, y: my - px, w: 2.2, h: 2.2, Color(red: 0.48, green: 0.34, blue: 0.28))
                s.block(x: mx, y: my, w: 1.2, h: 1.2, Color(red: 1.0, green: 0.76, blue: 0.24))
            } else {
                // Act 2 & 3: Transformed into dazzling cyan-gold shooting star!
                let fade = localT > 0.85 ? max(0.0, 1.0 - (localT - 0.85) / 0.30) : 1.0
                for k in 1...14 {
                    let frac = Double(k) / 14.0
                    let tx = mx - CGFloat(k) * px * 2.5
                    let ty = my - CGFloat(k) * px * 1.0 + CGFloat(sin(elapsed * 14 + Double(k))) * px * 0.4
                    let col = k < 5 ? Color(red: 1.0, green: 0.96, blue: 0.56) : Color(red: 0.42, green: 0.94, blue: 1.0)
                    s.block(x: tx, y: ty, w: max(0.6, 1.8 * (1.0 - frac)), h: max(0.6, 1.8 * (1.0 - frac)), col.opacity((1.0 - frac) * fade))
                }
                // Transformation flare burst right at localT ~ 0.45
                let burst = localT < 0.56 ? sin(((localT - 0.42) / 0.14) * .pi) : 0.0
                let fl = CGFloat(1.0 + burst * 2.2)
                s.block(x: mx - px * fl * 1.8, y: my - px * 0.3, w: fl * 3.6, h: 0.9, Color(red: 1.0, green: 0.96, blue: 0.65).opacity(fade))
                s.block(x: mx - px * 0.3, y: my - px * fl * 1.8, w: 0.9, h: fl * 3.6, Color(red: 1.0, green: 0.96, blue: 0.65).opacity(fade))
                s.block(x: mx - px * 0.6, y: my - px * 0.6, w: 1.6, h: 1.6, .white.opacity(fade))
            }
        }
    }

    // MARK: 8. A Tiny Army of Ants Steals a Giant Sandwich
    // Beginning: Giant club sandwich sits on desktop; scout ant spots it (!). Middle: Column of 10 marching ants lifts it overhead & marches right. Ending: Marches off right with straggler!
    private func drawAntArmy(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px
        let groundY = s.snap(h - px * 4)

        let baseSandX = w * 0.42
        let liftAmt: CGFloat
        let sandX: CGFloat
        if t < 0.36 {
            liftAmt = 0
            sandX = baseSandX
        } else if t < 0.46 {
            // Heave lift up onto the ants' backs!
            liftAmt = CGFloat(eOut((t - 0.36) / 0.10)) * px * 5.5
            sandX = baseSandX
        } else {
            // Steady coordinated march right-ward with tiny step bob!
            liftAmt = px * 5.5 + CGFloat(abs(sin(elapsed * 12.0))) * px * 0.8
            let marchT = (t - 0.46) / 0.54
            sandX = baseSandX + (w - baseSandX + px * 42) * CGFloat(marchT)
        }

        // Giant delicious layered pixel club sandwich!
        s.groundShadow(centerX: sandX + px * 15, groundY: groundY + px, width: px * 28, opacity: 0.30)
        s.spriteBottomLeft([
            ".......GG.......",
            ".......TT.......",
            ".BBBBBBBBBBBBBB.",
            "BCCCCCCCCCCCCCCB",
            ".LLLLLLLLLLLLLL.",
            ".RRRRRRRRRRRRRR.",
            ".YYYYYYYYYYYYYY.",
            "BCCCCCCCCCCCCCCB",
            ".BBBBBBBBBBBBBB."
        ], x: sandX, bottomY: groundY - liftAmt, scale: 1.8, palette: [
            "G": Color(red: 0.34, green: 0.66, blue: 0.22), // olive
            "T": Color(red: 0.90, green: 0.80, blue: 0.56), // toothpick
            "B": Color(red: 0.68, green: 0.42, blue: 0.18), // crust
            "C": Color(red: 0.96, green: 0.86, blue: 0.64), // bread
            "L": Color(red: 0.30, green: 0.82, blue: 0.28), // lettuce
            "R": Color(red: 0.92, green: 0.22, blue: 0.20), // tomato
            "Y": Color(red: 1.00, green: 0.86, blue: 0.20)  // cheese
        ])

        // Disciplined army of 10 marching ants!
        let stepA = Int(elapsed * 14) % 2 == 0
        let antSprite: [String] = [
            ".A.AA.A",
            stepA ? "A.A..A." : ".A..A.A"
        ]
        let antPal: [Character: Color] = ["A": Color(red: 0.22, green: 0.10, blue: 0.08)]

        for i in 0..<10 {
            let ax: CGFloat
            if t < 0.36 {
                // Marching in from far-left to line up directly beneath the sandwich!
                let arriveT = eOut(min(1.0, (t - Double(i) * 0.02) / 0.24))
                let targetX = baseSandX + CGFloat(i) * px * 2.8
                ax = -px * 8 + (targetX + px * 8) * CGFloat(max(0.0, arriveT))
            } else {
                ax = sandX + CGFloat(i) * px * 2.8
            }
            if ax > -px * 6 && ax < w + px * 10 {
                s.spriteBottomLeft(antSprite, x: ax, bottomY: groundY + px * 0.5, scale: 1.25, palette: antPal)
            }
        }

        // Alert "!" above scout ant when spotting the sandwich
        if t > 0.16 && t < 0.30 {
            s.block(x: baseSandX - px * 2, y: groundY - px * 12, w: 1, h: 3, Color(red: 1.0, green: 0.26, blue: 0.22))
            s.block(x: baseSandX - px * 2, y: groundY - px * 8, w: 1, h: 1, Color(red: 1.0, green: 0.26, blue: 0.22))
        }
    }

    // MARK: 9. A Castle Gets Attacked by Flying Dragons
    // Beginning: Stone medieval castle with fluttering flags; 2 dragons swoop in. Middle: Dragons flap & breathe streaming pixel fireballs; sparks deflect. Ending: Castle flares drive dragons away!
    private func drawDragonCastle(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px
        let groundY = s.snap(h - px * 4)
        let cx = w * 0.50

        // Grounded medieval stone castle with battlements & crimson banners
        s.groundShadow(centerX: cx, groundY: groundY + px, width: px * 46, opacity: 0.36)
        let flagWave = Int(elapsed * 6) % 2 == 0
        s.spriteBottomLeft([
            flagWave ? ".RR............RR." : "..RR............RR",
            ".P..............P.",
            "S.S.S........S.S.S",
            "SSSSS..S..S..SSSSS",
            "SDSSDSSSSSSSSSDSSD",
            "SSSSSSSSSSSSSSSSSS",
            "SSSDSSSDDDDSSSDSSS",
            "SSSSSSDDDDDDSSSSSS",
            "SSSSSSDDDDDDSSSSSS"
        ], x: cx - px * 18, bottomY: groundY + px, scale: 2.0, palette: [
            "R": Color(red: 0.92, green: 0.20, blue: 0.22),
            "P": Color(red: 0.62, green: 0.50, blue: 0.32),
            "S": Color(red: 0.64, green: 0.66, blue: 0.72),
            "D": Color(red: 0.24, green: 0.24, blue: 0.30)
        ])

        // Crimson Dragon swooping from left, breathing fire (0.28..0.68), then banking away!
        let d1X: CGFloat
        let d1Y: CGFloat
        if t < 0.26 {
            let u = eOut(t / 0.26)
            d1X = -px * 20 + (cx - px * 44 + px * 20) * CGFloat(u)
            d1Y = px * 12 + CGFloat(sin(u * .pi)) * px * 10
        } else if t < 0.72 {
            d1X = cx - px * 44 + CGFloat(sin(elapsed * 3.0)) * px * 6
            d1Y = px * 14 + CGFloat(sin(elapsed * 4.5)) * px * 5
        } else {
            let u = eIn((t - 0.72) / 0.28)
            d1X = (cx - px * 44) - CGFloat(u) * (cx + px * 30)
            d1Y = px * 14 - CGFloat(u) * px * 24
        }

        let wingUp = Int(elapsed * 9) % 2 == 0
        let dragonSprite: [String] = [
            wingUp ? "..RR........" : "............",
            wingUp ? ".RRRR....RR." : ".........RR.",
            "RRRRRR..RRYR",
            "..RRRRRRRRRR",
            wingUp ? "....RRRR...." : "..RRRRRRRR..",
            wingUp ? "............" : ".RRRR......."
        ]
        s.spriteTopLeft(dragonSprite, x: d1X, y: d1Y, scale: 1.6, palette: [
            "R": Color(red: 0.88, green: 0.22, blue: 0.18),
            "Y": Color(red: 1.00, green: 0.88, blue: 0.22)
        ])

        // Streaming pixel firebreath toward castle battlements!
        if t >= 0.28 && t <= 0.68 {
            let mouthX = d1X + px * 19
            let mouthY = d1Y + px * 5
            for i in 0..<10 {
                let fT = (elapsed * 3.8 + Double(i) * 0.10).truncatingRemainder(dividingBy: 1.0)
                let fx = mouthX + (cx - px * 10 - mouthX) * CGFloat(fT)
                let fy = mouthY + (groundY - px * 22 - mouthY) * CGFloat(fT) + CGFloat(sin(Double(i) * 2.0 + elapsed * 14)) * px * 1.5
                let col: Color = fT < 0.35 ? .white : (fT < 0.70 ? Color(red: 1.0, green: 0.86, blue: 0.22) : Color(red: 1.0, green: 0.32, blue: 0.12))
                s.block(x: fx, y: fy, w: 1.6 + CGFloat(fT) * 1.2, h: 1.6 + CGFloat(fT) * 1.2, col.opacity(1.0 - fT * 0.4))
            }
        }

        // Second Emerald Dragon circling from right
        let d2X: CGFloat = t < 0.72
            ? (cx + px * 28 + CGFloat(cos(elapsed * 2.6)) * px * 10)
            : (cx + px * 28 + CGFloat(eIn((t - 0.72) / 0.28)) * 260)
        let d2Y: CGFloat = px * 10 + CGFloat(sin(elapsed * 3.8)) * px * 5 - (t > 0.72 ? CGFloat(eIn((t - 0.72) / 0.28)) * px * 22 : 0)
        s.spriteTopLeft(dragonSprite, x: d2X, y: d2Y, scale: 1.5, palette: [
            "R": Color(red: 0.20, green: 0.76, blue: 0.42),
            "Y": Color(red: 1.00, green: 0.90, blue: 0.28)
        ], flipX: true)

        // Act 3: Castle fires golden defense flares at t=0.68..0.82!
        if t >= 0.66 && t <= 0.84 {
            let u = (t - 0.66) / 0.18
            for dir in [-1.0, 1.0] {
                let fx = cx + CGFloat(dir * u * 90)
                let fy = groundY - px * 26 - CGFloat(u * 65)
                s.block(x: fx, y: fy, w: 1.8, h: 1.8, Color(red: 1.0, green: 0.94, blue: 0.45).opacity(1.0 - u))
            }
        }
    }

    // MARK: 10. A Giant Snowball Rolls Down a Mountain
    // Beginning: Snow-capped mountain slope with tiny pines; small snowball loosens at summit. Middle: Accelerates down exact slope line, growing larger & spinning faster! Ending: Bursts into powder cloud!
    private func drawSnowballMountain(s: EpicStage, t: Double, elapsed: Double) {
        let w = s.size.width
        let h = s.size.height
        let px = s.px

        let peakX: CGFloat = 68
        let peakY: CGFloat = 24
        let footX: CGFloat = w - 88
        let footY: CGFloat = h - 14

        // Crisp pixel mountain slope polygon (transparent sky = live desktop!)
        var mtn = Path()
        mtn.move(to: CGPoint(x: peakX, y: peakY))
        mtn.addLine(to: CGPoint(x: footX, y: footY))
        mtn.addLine(to: CGPoint(x: 24, y: footY))
        mtn.closeSubpath()
        s.ctx.fill(mtn, with: .color(Color(red: 0.26, green: 0.34, blue: 0.46).opacity(0.90)))
        s.ctx.stroke(mtn, with: .color(Color.black.opacity(0.75)), lineWidth: 2.0)

        // Bright snowy slope crest line
        s.pixelLine(from: CGPoint(x: peakX, y: peakY), to: CGPoint(x: footX, y: footY), Color(red: 0.94, green: 0.97, blue: 1.0), thickness: 1.4)

        // Tiny evergreen pines anchored along the exact slope line (knocked tumbling as the giant snowball passes!)
        let rollFrac = t < 0.12 ? 0.0 : min(1.0, eIn((t - 0.12) / 0.68))
        for i in 1...4 {
            let treeFrac = Double(i) * 0.20
            let tx = peakX + (footX - peakX) * CGFloat(treeFrac)
            let ty = peakY + (footY - peakY) * CGFloat(treeFrac)
            let hit = rollFrac > treeFrac
            let fly = hit ? min(1.0, (rollFrac - treeFrac) * 4.5) : 0.0
            let ox = tx + CGFloat(fly) * px * 10
            let oy = ty - CGFloat(4.0 * fly * (1.0 - fly)) * px * 12
            if fly < 0.95 {
                s.spriteBottomLeft([
                    "..G..",
                    ".GGG.",
                    "GGGGG",
                    "..B.."
                ], x: ox - px * 2.5, bottomY: oy + px, scale: 1.1, palette: [
                    "G": Color(red: 0.18, green: 0.56, blue: 0.28),
                    "B": Color(red: 0.40, green: 0.24, blue: 0.12)
                ])
            }
        }

        // Giant snowball accelerating down exact slope, growing continuously & visibly rotating!
        if t < 0.82 {
            let sx = peakX + (footX - peakX) * CGFloat(rollFrac)
            let radius = px * CGFloat(2.2 + rollFrac * 9.5)
            // Sit tangent right ON TOP of the mountain slope line!
            let sy = peakY + (footY - peakY) * CGFloat(rollFrac) - radius * 0.85

            // Crisp dark outline + snowy body
            s.ctx.fill(Path(ellipseIn: CGRect(x: sx - radius - 1.5, y: sy - radius - 1.5, width: (radius + 1.5) * 2, height: (radius + 1.5) * 2)), with: .color(.black.opacity(0.82)))
            s.ctx.fill(Path(ellipseIn: CGRect(x: sx - radius, y: sy - radius, width: radius * 2, height: radius * 2)), with: .color(Color(red: 0.95, green: 0.98, blue: 1.0)))

            // Rotating ice-blue snow-swirl spots so rotation speed is physically visible!
            let spin = rollFrac * 18.0
            for k in 0..<3 {
                let a = spin + Double(k) * (2.0 * .pi / 3.0)
                let dotX = sx + CGFloat(cos(a)) * radius * 0.52
                let dotY = sy + CGFloat(sin(a)) * radius * 0.52
                s.block(x: dotX - px * 0.5, y: dotY - px * 0.5, w: 1.3, h: 1.3, Color(red: 0.68, green: 0.84, blue: 0.96))
            }

            // Spraying powder trail behind snowball
            if rollFrac > 0.05 {
                for k in 1...4 {
                    s.block(x: sx - radius - CGFloat(k) * px * 2.2, y: sy + radius * 0.3 - CGFloat(k % 2) * px * 2, w: 1.2, h: 1.2, .white.opacity(0.75 / Double(k)))
                }
            }
        } else {
            // Act 3: Glorious powdery snow-cloud burst at the base of the mountain!
            let bu = (t - 0.82) / 0.18
            for i in 0..<18 {
                let ang = Double(i) * (2.0 * .pi / 18.0)
                let rad = CGFloat(eOut(bu)) * px * CGFloat(14 + (i % 3) * 6)
                let pxX = footX + CGFloat(cos(ang)) * rad
                let pxY = footY - px * 6 + CGFloat(sin(ang)) * rad * 0.65
                s.block(x: pxX, y: pxY, w: 2.0, h: 2.0, Color.white.opacity(max(0.0, 1.0 - bu)))
            }
        }
    }
}
