import SwiftUI

/// Dedicated 16-bit retro pixel renderer for all 11 Christian Faith notch animations.
/// Crafted with clustered pixels, grounded physics, natural biology, and 3-act storytelling.
enum ChristianFaithSceneRenderer {
    private static func eOut(_ x: Double) -> Double {
        let c = max(0.0, min(1.0, x))
        return 1.0 - pow(1.0 - c, 3.0)
    }

    private static func eIn(_ x: Double) -> Double {
        let c = max(0.0, min(1.0, x))
        return c * c * c
    }

    private static func eInOut(_ x: Double) -> Double {
        let c = max(0.0, min(1.0, x))
        return -(cos(.pi * c) - 1.0) / 2.0
    }

    private static func snap(_ v: CGFloat, _ px: CGFloat) -> CGFloat {
        (v / px).rounded() * px
    }

    private static func block(_ ctx: GraphicsContext, _ px: CGFloat, x: CGFloat, y: CGFloat, w: CGFloat = 1, h: CGFloat = 1, _ col: Color) {
        let r = CGRect(x: snap(x, px), y: snap(y, px), width: max(px * 0.5, (w * px).rounded()), height: max(px * 0.5, (h * px).rounded()))
        ctx.fill(Path(r), with: .color(col))
    }

    private static func sprite(_ ctx: GraphicsContext, _ px: CGFloat, _ rows: [String], x: CGFloat, bottomY: CGFloat, scale: CGFloat = 1.0, palette: [Character: Color], flipX: Bool = false) {
        let u = px * scale
        let bx = snap(x, px)
        let by = snap(bottomY - CGFloat(rows.count) * u, px)
        let maxC = rows.map(\.count).max() ?? 0
        for (r, row) in rows.enumerated() {
            for (c, ch) in row.enumerated() {
                guard ch != "." && ch != " ", let col = palette[ch] else { continue }
                let ci = flipX ? (maxC - 1 - c) : c
                ctx.fill(Path(CGRect(x: bx + CGFloat(ci) * u, y: by + CGFloat(r) * u, width: u + 0.3, height: u + 0.3)), with: .color(col))
            }
        }
    }

    static func draw(scene: NotchRetroScene, ctx: GraphicsContext, size: CGSize, t: Double, elapsed: Double) {
        let px: CGFloat = 3.0
        switch scene {
        case .davidGoliath:    drawDavidGoliath(ctx: ctx, size: size, px: px, t: t, elapsed: elapsed)
        case .mustardSeed:     drawMustardSeed(ctx: ctx, size: size, px: px, t: t, elapsed: elapsed)
        case .burningBush:     drawBurningBush(ctx: ctx, size: size, px: px, t: t, elapsed: elapsed)
        case .emptyTomb:       drawEmptyTomb(ctx: ctx, size: size, px: px, t: t, elapsed: elapsed)
        case .ravenDelivery:   drawRavenDelivery(ctx: ctx, size: size, px: px, t: t, elapsed: elapsed)
        default: break
        }
    }

    // MARK: 1. Noah's Rainbow — Rain tapers off, clouds part, 7-color rainbow arches over Noah's Ark + white dove!
    private static func drawNoahsRainbow(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let seaY = snap(h - px * 6, px)
        let cx = w * 0.50

        // Act 2 & 3: Glowing 7-band pixel rainbow arching cleanly behind Noah's Ark
        let rainbowAmt = max(0.0, min(1.0, (t - 0.28) / 0.34))
        if rainbowAmt > 0.01 {
            let colors: [Color] = [
                Color(red: 0.96, green: 0.26, blue: 0.24),
                Color(red: 1.00, green: 0.56, blue: 0.16),
                Color(red: 1.00, green: 0.88, blue: 0.24),
                Color(red: 0.30, green: 0.84, blue: 0.36),
                Color(red: 0.24, green: 0.72, blue: 0.96),
                Color(red: 0.42, green: 0.42, blue: 0.94),
                Color(red: 0.72, green: 0.36, blue: 0.92)
            ]
            for (idx, col) in colors.enumerated() {
                let rad = 118.0 - CGFloat(idx) * px * 2.1
                let arcSteps = Int(Double(44) * rainbowAmt)
                for step in 0...max(0, arcSteps) {
                    let ang = Double.pi + (Double(step) / 44.0) * Double.pi
                    let rx = cx + CGFloat(cos(ang)) * rad * 1.45
                    let ry = seaY + CGFloat(sin(ang)) * rad * 0.92
                    block(ctx, px, x: rx, y: ry, w: 2.0, h: 1.8, col.opacity(0.88))
                }
            }
        }

        // Storm clouds parting cleanly left and right!
        let part = eInOut(max(0.0, min(1.0, (t - 0.18) / 0.38)))
        let cloudSprite = [
            "....CCCCCC....",
            "..CCCCCCCCCC..",
            ".CCDDDDDDDDCC.",
            "DDDDDDDDDDDDDD"
        ]
        let cPal: [Character: Color] = [
            "C": Color(red: 0.44, green: 0.48, blue: 0.58),
            "D": Color(red: 0.24, green: 0.27, blue: 0.36)
        ]
        sprite(ctx, px, cloudSprite, x: cx - px * 28 - CGFloat(part) * 165, bottomY: px * 16, scale: 1.8, palette: cPal)
        sprite(ctx, px, cloudSprite, x: cx + px * 4 + CGFloat(part) * 165, bottomY: px * 16, scale: 1.8, palette: cPal)

        // Act 1: Falling diagonal rain tapering off cleanly
        let rainAlpha = max(0.0, 1.0 - max(0.0, (t - 0.12) / 0.24))
        if rainAlpha > 0.02 {
            for i in 0..<24 {
                let rx = CGFloat((i * 53 + Int(elapsed * 90)) % Int(w))
                let ry = CGFloat((i * 37 + Int(elapsed * 260)) % Int(seaY))
                block(ctx, px, x: rx, y: ry, w: 0.7, h: 2.2, Color(red: 0.62, green: 0.84, blue: 1.0).opacity(rainAlpha * 0.7))
            }
        }

        // Wooden Noah's Ark rocking gently on calming waves
        let bob = CGFloat(sin(elapsed * 2.6)) * px * CGFloat(1.6 - rainbowAmt * 0.9)
        let arkSprite = [
            "......RRRRRRRR......",
            ".....RWWWWWWWWR.....",
            ".....RWYWWYWWYR.....",
            ".BBBBBBBBBBBBBBBBBB.",
            "..BDDDDDDDDDDDDDDB..",
            "...BBBBBBBBBBBBBB...",
            "....DDDDDDDDDDDD...."
        ]
        sprite(ctx, px, arkSprite, x: cx - px * 20, bottomY: seaY + px * 2 + bob, scale: 2.0, palette: [
            "R": Color(red: 0.46, green: 0.26, blue: 0.12),
            "W": Color(red: 0.72, green: 0.48, blue: 0.26),
            "Y": Color(red: 1.0, green: 0.90, blue: 0.45),
            "B": Color(red: 0.58, green: 0.34, blue: 0.16),
            "D": Color(red: 0.36, green: 0.20, blue: 0.09)
        ])

        // Tiny white dove flying out with olive branch in Act 3!
        if t > 0.48 {
            let du = (t - 0.48) / 0.52
            let dx = cx + px * 10 + CGFloat(du) * 190
            let dy = seaY - px * 16 - CGFloat(du) * 58 + CGFloat(sin(elapsed * 9.0)) * px * 2
            let flap = Int(elapsed * 10) % 2 == 0
            sprite(ctx, px, flap ? [".W..W.", "WWWWWW", "..WW.G"] : ["..WW..", "WWWWWW", ".W..WG"], x: dx, bottomY: dy, scale: 1.4, palette: [
                "W": .white,
                "G": Color(red: 0.36, green: 0.86, blue: 0.34)
            ])
        }

        // Calming ocean waves overlapping ark waterline
        for col in stride(from: CGFloat(0), to: w, by: px * 3) {
            let amp = CGFloat(2.2 - rainbowAmt * 1.4)
            let wy = seaY + CGFloat(sin(Double(col / 24) - elapsed * 3.2)) * px * amp
            ctx.fill(Path(CGRect(x: col, y: wy, width: px * 3 + 0.5, height: h - wy)), with: .color(Color(red: 0.08, green: 0.24, blue: 0.44)))
            ctx.fill(Path(CGRect(x: col, y: wy, width: px * 3 + 0.5, height: px)), with: .color(Color(red: 0.34, green: 0.72, blue: 0.94)))
        }
    }

    // MARK: 3. David and Goliath (1 Samuel 17) — Multi-layer Valley of Elah, proportional 16-bit anatomy, true sling & fall physics!
    private static func drawDavidGoliath(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let groundY = snap(h - px * 8, px) // Clean 24pt layered valley floor

        // Subtle damped ground tremor right when Goliath hits the earth (t = 0.74..0.82)
        let landAt = 0.74
        var shakeY: CGFloat = 0
        if t >= landAt && t < landAt + 0.09 {
            let sU = (t - landAt) / 0.09
            shakeY = CGFloat(sin(sU * .pi * 5.0) * (1.0 - sU)) * 2.5
        }

        // --- LAYER 1: Warm Judean Morning Sky (stepped 16-bit bands) ---
        let skyBands: [(CGFloat, Color)] = [
            (0.00, Color(red: 0.16, green: 0.24, blue: 0.42)),
            (0.22, Color(red: 0.28, green: 0.38, blue: 0.56)),
            (0.46, Color(red: 0.56, green: 0.52, blue: 0.52)),
            (0.68, Color(red: 0.84, green: 0.66, blue: 0.44)),
            (0.84, Color(red: 0.94, green: 0.78, blue: 0.52))
        ]
        for i in 0..<skyBands.count {
            let y0 = skyBands[i].0 * groundY
            let y1 = (i + 1 < skyBands.count ? skyBands[i + 1].0 : 1.0) * groundY
            ctx.fill(Path(CGRect(x: 0, y: y0, width: w, height: y1 - y0 + 1)), with: .color(skyBands[i].1))
        }

        // Warm morning sun in upper-left sky + subtle rays
        let sunX = w * 0.36
        let sunY = groundY * 0.30
        block(ctx, px, x: sunX - px * 4, y: sunY - px * 4, w: 8, h: 8, Color(red: 1.0, green: 0.90, blue: 0.60).opacity(0.22))
        block(ctx, px, x: sunX - px * 2.5, y: sunY - px * 2.5, w: 5, h: 5, Color(red: 1.0, green: 0.95, blue: 0.76).opacity(0.88))

        // Slow drifting sunlit clouds
        let cloudDrift = CGFloat(elapsed * 4.5)
        for (cx0, cy0, cw) in [(w * 0.12, px * 6, CGFloat(10)), (w * 0.62, px * 8, CGFloat(12)), (w * 0.86, px * 5, CGFloat(8))] {
            let cx = (cx0 + cloudDrift).truncatingRemainder(dividingBy: w + 60) - 30
            block(ctx, px, x: cx, y: cy0, w: cw, h: 2, Color(red: 0.98, green: 0.92, blue: 0.80).opacity(0.45))
            block(ctx, px, x: cx + px * 2, y: cy0 - px, w: cw - 4, h: 1.5, Color(red: 1.0, green: 0.96, blue: 0.88).opacity(0.55))
        }

        // --- LAYER 2: Distant Valley of Elah Ridges + Israelite (left) & Philistine (right) Camps ---
        // Far muted Judean hills
        for i in 0..<Int(w / (px * 4)) {
            let fx = CGFloat(i) * px * 4
            let nx = fx / w
            // U-shaped valley dipping in the middle, rising into hills on left & right
            let valleyWall = pow(abs(nx - 0.48) * 2.0, 1.5) * 34.0
            let undulation = sin(Double(nx) * 11.0) * 5.0 + cos(Double(nx) * 21.0) * 2.5
            let ridgeH = max(8.0, CGFloat(valleyWall + undulation + 14.0))
            ctx.fill(Path(CGRect(x: fx, y: groundY - ridgeH + shakeY * 0.3, width: px * 4 + 0.5, height: ridgeH)),
                     with: .color(Color(red: 0.54, green: 0.42, blue: 0.34)))
        }
        // Closer sunlit terraced foothills
        for i in 0..<Int(w / (px * 3)) {
            let fx = CGFloat(i) * px * 3
            let nx = fx / w
            let wall = pow(abs(nx - 0.48) * 2.0, 1.7) * 22.0
            let ridgeH = max(4.0, CGFloat(wall + sin(Double(nx) * 16.0 + 1.2) * 3.5 + 6.0))
            ctx.fill(Path(CGRect(x: fx, y: groundY - ridgeH + shakeY * 0.6, width: px * 3 + 0.5, height: ridgeH)),
                     with: .color(Color(red: 0.44, green: 0.33, blue: 0.22)))
        }

        // Tiny distant Israelite tents & fluttering blue-white banner on far-left ridge
        let waveFlag = sin(elapsed * 6.0) > 0 ? px * 0.5 : 0
        for tx in [w * 0.04, w * 0.08] {
            let ty = groundY - px * 8
            block(ctx, px, x: tx, y: ty, w: 3, h: 2, Color(red: 0.82, green: 0.78, blue: 0.68))
            block(ctx, px, x: tx + px, y: ty - px, w: 1, h: 1, Color(red: 0.90, green: 0.86, blue: 0.76))
        }
        block(ctx, px, x: w * 0.065, y: groundY - px * 13, w: 0.6, h: 5, Color(red: 0.36, green: 0.24, blue: 0.14))
        block(ctx, px, x: w * 0.065 + px * 0.6, y: groundY - px * 13 + waveFlag, w: 2.4, h: 1.4, Color(red: 0.24, green: 0.52, blue: 0.88))

        // Tiny distant Philistine tents & crimson banner on far-right ridge
        for tx in [w * 0.90, w * 0.94] {
            let ty = groundY - px * 8
            block(ctx, px, x: tx, y: ty, w: 3, h: 2, Color(red: 0.38, green: 0.20, blue: 0.20))
            block(ctx, px, x: tx + px, y: ty - px, w: 1, h: 1, Color(red: 0.52, green: 0.24, blue: 0.24))
        }
        block(ctx, px, x: w * 0.925, y: groundY - px * 13, w: 0.6, h: 5, Color(red: 0.28, green: 0.20, blue: 0.16))
        block(ctx, px, x: w * 0.925 - px * 2.4, y: groundY - px * 13 - waveFlag, w: 2.4, h: 1.4, Color(red: 0.78, green: 0.18, blue: 0.18))

        // --- LAYER 3: Layered Valley Floor, Dry Brook Pebbles & Desert Grass ---
        let floorY = groundY + shakeY
        ctx.fill(Path(CGRect(x: 0, y: floorY, width: w, height: h - floorY + 6)), with: .color(Color(red: 0.42, green: 0.30, blue: 0.18)))
        ctx.fill(Path(CGRect(x: 0, y: floorY, width: w, height: px * 1.5)), with: .color(Color(red: 0.64, green: 0.49, blue: 0.30)))
        ctx.fill(Path(CGRect(x: 0, y: floorY + px * 4, width: w, height: h - floorY)), with: .color(Color(red: 0.32, green: 0.22, blue: 0.13)))

        // Dry Elah streambed pebbles & small olive-grass tufts across the valley
        for (gx, gyOff) in [(w * 0.14, px * 2), (w * 0.29, px * 3), (w * 0.44, px * 2), (w * 0.60, px * 3), (w * 0.82, px * 2)] {
            block(ctx, px, x: gx, y: floorY + gyOff, w: 2.0, h: 1.0, Color(red: 0.56, green: 0.54, blue: 0.50))
            block(ctx, px, x: gx + px * 0.4, y: floorY + gyOff - px * 0.4, w: 1.0, h: 0.5, Color(red: 0.76, green: 0.74, blue: 0.70))
        }
        for tx in [w * 0.11, w * 0.33, w * 0.64, w * 0.85] {
            block(ctx, px, x: tx, y: floorY - px, w: 1, h: 1.2, Color(red: 0.42, green: 0.48, blue: 0.24))
            block(ctx, px, x: tx + px, y: floorY - px * 1.5, w: 1, h: 1.6, Color(red: 0.52, green: 0.58, blue: 0.30))
        }

        // --- ACT TIMING ---
        let releaseAt = 0.36
        let impactAt  = 0.50
        let staggerEnd = 0.58
        let celebrateAt = 0.78

        let davidX = snap(w * 0.20, px)
        let goliathX = snap(w * 0.72, px)

        // --- LAYER 4: Young Shepherd David (Proportional 16-bit Sprite + 4 Poses, Left Third) ---
        // Grounded contact shadow under David
        block(ctx, px, x: davidX - px * 1.0, y: floorY + px * 0.2, w: 10, h: 1.5, .black.opacity(0.35))

        let davidPal: [Character: Color] = [
            "H": Color(red: 0.36, green: 0.20, blue: 0.10), // Curly brown hair
            "S": Color(red: 0.96, green: 0.78, blue: 0.62), // Skin
            "E": Color(red: 0.18, green: 0.12, blue: 0.08), // Eye
            "T": Color(red: 0.90, green: 0.84, blue: 0.70), // Cream shepherd tunic
            "t": Color(red: 0.74, green: 0.66, blue: 0.52), // Tunic shading
            "B": Color(red: 0.48, green: 0.26, blue: 0.12), // Leather belt & pouch
            "L": Color(red: 0.82, green: 0.62, blue: 0.46), // Legs
            "D": Color(red: 0.32, green: 0.18, blue: 0.10)  // Sandals
        ]

        // 4 distinct poses: windup lean -> release lunge -> poised watch -> victorious arms raised
        let davidRows: [String]
        let davidDrawX: CGFloat
        if t < releaseAt {
            let breathe = Int(elapsed * 6) % 2 == 0
            davidDrawX = davidX - (breathe ? px * 0.5 : 0)
            davidRows = [
                "...HHHH...",
                "..HHSSSH..",
                "..HSSES...",
                "...SSSS...",
                "..TTTTTT.S",
                ".tTTTTTTS.",
                ".S.TTTT...",
                "...BBBB...",
                "..tTTTTB..",
                "..tTTTT...",
                "...LL.LL..",
                "...LL.LL..",
                "..DD...DD."
            ]
        } else if t < impactAt + 0.05 {
            // Dynamic forward throw follow-through lunge!
            davidDrawX = davidX + px * 2
            davidRows = [
                "....HHHH..",
                "...HHSSSH.",
                "...HSSES..",
                "....SSSS..",
                "..TTTTTTTT",
                ".tTTTTTTTS",
                "..tTTTT...",
                "...BBBB...",
                "..tTTTTB..",
                "..tTTTt...",
                "..LL...LL.",
                ".LL.....LL",
                ".DD.....DD"
            ]
        } else if t < celebrateAt {
            // Poised watchful stance
            davidDrawX = davidX + px
            davidRows = [
                "...HHHH...",
                "..HHSSSH..",
                "..HSSES...",
                "...SSSS...",
                "..TTTTTT..",
                ".tTTTTTT..",
                ".S.TTTT.S.",
                "...BBBB...",
                "..tTTTTB..",
                "..tTTTT...",
                "...LL.LL..",
                "...LL.LL..",
                "..DD..DD.."
            ]
        } else {
            // Triumphant praise pose — both arms raised to heaven!
            let hop = sin((t - celebrateAt) * 18.0) > 0.3 ? px : 0
            davidDrawX = davidX + px
            davidRows = [
                "S..HHHH..S",
                "T.HHSSSH.T",
                ".tHSSES.t.",
                "..tSSSS...",
                "...TTTT...",
                "...TTTT...",
                "...BBBB...",
                "..tTTTTB..",
                "..tTTTT...",
                "...LL.LL..",
                "...LL.LL..",
                "..DD..DD.."
            ]
            // Subtle golden victory light beam over David
            ctx.fill(Path(CGRect(x: davidDrawX - px * 2, y: 0, width: px * 16, height: floorY)),
                     with: .color(Color(red: 1.0, green: 0.90, blue: 0.52).opacity(0.09)))
            sprite(ctx, px, davidRows, x: davidDrawX, bottomY: floorY - hop, scale: 1.15, palette: davidPal)
        }
        if t < celebrateAt {
            sprite(ctx, px, davidRows, x: davidDrawX, bottomY: floorY, scale: 1.15, palette: davidPal)
        }

        // --- ACT 1 (0..0.36): Accelerating Centrifugal Sling Spin with Leather Cord & Blur Arc ---
        let handAnchor = CGPoint(x: davidDrawX + px * 11, y: floorY - px * 10)
        if t < releaseAt {
            let accel = 1.0 + (t / releaseAt) * 1.4
            let spinAngle = elapsed * 14.0 * accel
            let radiusX = px * 5.2
            let radiusY = px * 4.2
            let stonePos = CGPoint(
                x: handAnchor.x + CGFloat(cos(spinAngle)) * radiusX,
                y: handAnchor.y - px * 2 + CGFloat(sin(spinAngle)) * radiusY
            )
            // Subtle motion-blur arc showing centrifugal speed
            for trail in 1...3 {
                let ta = spinAngle - Double(trail) * 0.42
                let tx = handAnchor.x + CGFloat(cos(ta)) * radiusX
                let ty = handAnchor.y - px * 2 + CGFloat(sin(ta)) * radiusY
                block(ctx, px, x: tx, y: ty, w: 1.1, h: 1.1, Color(red: 0.96, green: 0.92, blue: 0.80).opacity(0.45 / Double(trail)))
            }
            // Taut leather sling cord
            var cord = Path()
            cord.move(to: handAnchor)
            cord.addLine(to: stonePos)
            ctx.stroke(cord, with: .color(Color(red: 0.62, green: 0.38, blue: 0.18)), lineWidth: 2.0)
            // Smooth grey river stone in leather pouch
            block(ctx, px, x: stonePos.x - px * 0.6, y: stonePos.y - px * 0.6, w: 1.5, h: 1.5, Color(red: 0.84, green: 0.86, blue: 0.90))
        }

        // --- LAYER 5: Towering Armored Philistine Giant Goliath (Right Third, ~84pt Tall) ---
        let goliathPal: [Character: Color] = [
            "C": Color(red: 0.82, green: 0.18, blue: 0.18), // Crimson helmet plume & war cape
            "c": Color(red: 0.56, green: 0.10, blue: 0.12), // Cape shadow
            "G": Color(red: 0.84, green: 0.66, blue: 0.26), // Gleaming bronze helmet & trim
            "g": Color(red: 0.58, green: 0.42, blue: 0.16), // Bronze shadow
            "S": Color(red: 0.88, green: 0.70, blue: 0.54), // Skin
            "K": Color(red: 0.22, green: 0.14, blue: 0.10), // Dark beard & brow
            "A": Color(red: 0.52, green: 0.56, blue: 0.64), // Bronze/iron scale armor
            "a": Color(red: 0.34, green: 0.38, blue: 0.46), // Armor shadow
            "W": Color(red: 0.46, green: 0.30, blue: 0.16), // Spear shaft
            "I": Color(red: 0.86, green: 0.90, blue: 0.96)  // Iron spearhead
        ]

        // Goliath's forehead target coordinates (for exact stone impact!)
        let foreheadPos = CGPoint(x: goliathX + px * 7, y: floorY - px * 22)

        // Standing / Taunting / Staggering / Rotational Gravity Fall / Facedown Grounded
        if t < staggerEnd {
            let isHit = (t >= impactAt)
            let recoilX: CGFloat = isHit ? CGFloat(eOut((t - impactAt) / (staggerEnd - impactAt))) * px * 3.5 : 0
            let breathe = (!isHit && Int(elapsed * 3) % 2 == 0) ? px * 0.4 : 0
            let capeFlutter = Int(elapsed * 6) % 2 == 0

            // Contact shadow under giant's boots
            block(ctx, px, x: goliathX - px * 2 + recoilX, y: floorY + px * 0.2, w: 18, h: 2.0, .black.opacity(0.42))

            // Tall Philistine spear planted in front/beside Goliath (tilts away when hit)
            let spearX = goliathX - px * 2 + recoilX * 1.4
            block(ctx, px, x: spearX, y: floorY - px * 28, w: 1.0, h: 28, Color(red: 0.46, green: 0.30, blue: 0.16))
            block(ctx, px, x: spearX - px * 0.5, y: floorY - px * 31, w: 2.0, h: 3.5, Color(red: 0.86, green: 0.90, blue: 0.96))

            // Towering proportional Goliath sprite (16 cols x 21 rows @ scale 1.25 = ~79pt tall — fits cleanly!)
            let goliathRows: [String] = [
                ".....CCCC.......",
                "....CCGGCC......",
                "....GGGGGG......",
                "...GSSSSSSg.....",
                "...GSKSSKSg.....",
                "....KKKKKK......",
                "..gAAAAAAAAgC...",
                ".gAAaGAAaGAAcC..",
                ".gAAAAAAAAAAcCC.",
                ".gAAaGAAaGAAcCC.",
                ".gAAAAAAAAAAcC..",
                "..gGGGGGGGGgCC..",
                "..aAAAAAAAAaC...",
                "..aAAa..aAAaC...",
                "..aAAa..aAAa....",
                "..gGGg..gGGg....",
                "..gGGg..gGGg....",
                "..KKKK..KKKK...."
            ]
            sprite(ctx, px, goliathRows, x: goliathX + recoilX, bottomY: floorY - breathe, scale: 1.32, palette: goliathPal)

            // Extra fluttering cape edge
            if capeFlutter {
                block(ctx, px, x: goliathX + px * 19 + recoilX, y: floorY - px * 14, w: 2.0, h: 5.0, Color(red: 0.78, green: 0.16, blue: 0.16))
            }

            // Heavy bronze shield on Goliath's front-left arm
            let shieldY = floorY - px * 17 + (isHit ? px * 2 : 0)
            block(ctx, px, x: goliathX - px * 1 + recoilX * 0.6, y: shieldY, w: 4.0, h: 9.0, Color(red: 0.78, green: 0.60, blue: 0.24))
            block(ctx, px, x: goliathX + recoilX * 0.6, y: shieldY + px, w: 2.0, h: 7.0, Color(red: 0.92, green: 0.76, blue: 0.36))
        } else if t < landAt {
            // ACT 3A (0.58..0.74): TRUE ROTATIONAL GRAVITY FALL (facedown toward the valley floor, 1 Samuel 17:49!)
            let fallU = eIn((t - staggerEnd) / (landAt - staggerEnd))
            let angle = -fallU * (.pi * 0.48) // Pivots cleanly from upright (0°) forward onto his face (-86°)
            let pivot = CGPoint(x: goliathX + px * 5, y: floorY)

            // Growing shadow as giant tips forward
            block(ctx, px, x: goliathX - px * 14 * CGFloat(fallU), y: floorY + px * 0.2, w: 18 + 14 * CGFloat(fallU), h: 2.0, .black.opacity(0.42))

            // Dropped bronze shield bouncing onto the ground
            let shX = goliathX - px * 5 - CGFloat(fallU) * px * 5
            let shY = floorY - px * (10.0 * (1.0 - CGFloat(fallU))) - px * 2
            block(ctx, px, x: shX, y: shY, w: 6.0, h: 2.5, Color(red: 0.82, green: 0.64, blue: 0.26))

            // Rotate the Goliath sprite smoothly around his feet pivot!
            var rotatedCtx = ctx
            rotatedCtx.translateBy(x: pivot.x, y: pivot.y)
            rotatedCtx.rotate(by: Angle(radians: angle))
            rotatedCtx.translateBy(x: -pivot.x, y: -pivot.y)
            let fallingRows: [String] = [
                ".....CCCC.......",
                "....CCGGCC......",
                "....GGGGGG......",
                "...GSSSSSSg.....",
                "....KKKKKK......",
                "..gAAAAAAAAgC...",
                ".gAAaGAAaGAAcC..",
                ".gAAAAAAAAAAcCC.",
                "..gGGGGGGGGgCC..",
                "..aAAAAAAAAaC...",
                "..aAAa..aAAa....",
                "..gGGg..gGGg....",
                "..KKKK..KKKK...."
            ]
            sprite(rotatedCtx, px, fallingRows, x: goliathX, bottomY: floorY, scale: 1.32, palette: goliathPal)
        } else {
            // ACT 3B (0.74..1.00): Giant lies facedown on the Valley of Elah + billowing dust cloud + dropped spear & shield!
            let settledU = min(1.0, (t - landAt) / 0.22)
            let fallenX = goliathX - px * 17 // Stays 100% inside the notch frame!

            // Grounded shadow under fallen giant
            block(ctx, px, x: fallenX - px, y: floorY + px * 0.3, w: 28, h: 2.0, .black.opacity(0.45))

            // Dropped spear & bronze shield resting cleanly beside him
            block(ctx, px, x: fallenX - px * 7, y: floorY - px * 1.2, w: 12, h: 1.0, Color(red: 0.46, green: 0.30, blue: 0.16))
            block(ctx, px, x: fallenX - px * 9, y: floorY - px * 1.6, w: 2.5, h: 1.8, Color(red: 0.86, green: 0.90, blue: 0.96))
            block(ctx, px, x: fallenX + px * 6, y: floorY - px * 2.2, w: 6.5, h: 2.2, Color(red: 0.84, green: 0.66, blue: 0.26))

            // Clean proportional facedown Goliath sprite
            sprite(ctx, px, [
                "..CCGGGG..AAAAAAAA..GGGG..",
                ".CGSSKKGGAAAAAAAAAAGGGKKK.",
                "..CCCCggAAAAAAAAAAAAggKKK."
            ], x: fallenX, bottomY: floorY + px * 0.4, scale: 1.30, palette: goliathPal)

            // Billowing warm desert dust cloud expanding and fading cleanly on impact!
            if settledU < 0.95 {
                let fade = 1.0 - settledU
                for i in 0..<7 {
                    let spread = CGFloat(i - 3) * px * (3.2 + CGFloat(settledU) * 3.0)
                    let rise = CGFloat(settledU) * px * CGFloat(4 + (i % 3) * 2)
                    let puffW = CGFloat(2.8 - settledU * 1.0)
                    block(ctx, px,
                          x: fallenX + px * 10 + spread,
                          y: floorY - px * 2 - rise,
                          w: puffW, h: puffW * 0.85,
                          Color(red: 0.88, green: 0.78, blue: 0.62).opacity(0.68 * fade))
                }
            }
        }

        // --- ACT 2 (0.36..0.50): Parabolic Stone Flight with Speed Trail & Ground Tracking Shadow! ---
        if t >= releaseAt && t < impactAt {
            let f = (t - releaseAt) / (impactAt - releaseAt)
            let startPt = CGPoint(x: davidX + px * 14, y: floorY - px * 11)
            let arcHeight = px * 13.0
            let sx = startPt.x + (foreheadPos.x - startPt.x) * CGFloat(f)
            let sy = startPt.y + (foreheadPos.y - startPt.y) * CGFloat(f) - CGFloat(4.0 * f * (1.0 - f)) * arcHeight

            // Ground shadow directly below the flying stone (classic 16-bit depth cue!)
            block(ctx, px, x: sx - px * 0.5, y: floorY + px * 0.4, w: 1.8, h: 0.8, .black.opacity(0.32))

            // 3-step golden-white speed trail
            for step in 1...3 {
                let tf = max(0.0, f - Double(step) * 0.055)
                let tx = startPt.x + (foreheadPos.x - startPt.x) * CGFloat(tf)
                let ty = startPt.y + (foreheadPos.y - startPt.y) * CGFloat(tf) - CGFloat(4.0 * tf * (1.0 - tf)) * arcHeight
                block(ctx, px, x: tx, y: ty, w: 1.3, h: 1.1, Color(red: 1.0, green: 0.94, blue: 0.68).opacity(0.55 / Double(step)))
            }
            // Crisp flying river stone
            block(ctx, px, x: sx - px * 0.6, y: sy - px * 0.6, w: 1.6, h: 1.6, .white)
        }

        // --- IMPACT STARBURST & SHOCKWAVE RING right on Goliath's forehead (0.50..0.59) ---
        if t >= impactAt && t < impactAt + 0.09 {
            let impU = (t - impactAt) / 0.09
            let fade = 1.0 - impU
            let ringR = CGFloat(impU) * px * 7.0
            // Pixel starburst rays
            for angle in stride(from: 0.0, to: 360.0, by: 45.0) {
                let rad = angle * .pi / 180.0
                let rx = foreheadPos.x + CGFloat(cos(rad)) * ringR
                let ry = foreheadPos.y + CGFloat(sin(rad)) * ringR
                block(ctx, px, x: rx, y: ry, w: 1.4, h: 1.4, Color(red: 1.0, green: 0.94, blue: 0.48).opacity(fade))
            }
            block(ctx, px, x: foreheadPos.x - px, y: foreheadPos.y - px, w: 2.5, h: 2.5, .white.opacity(fade))
        }

        // --- ACT 4 (0.78..1.00): Clean Ornamental Golden Victory Banner in Open Top Sky (Zero Collisions!) ---
        if t >= celebrateAt {
            let bU = eOut((t - celebrateAt) / 0.16)
            let maxW: CGFloat = 196
            let bw = CGFloat(bU) * maxW
            let bx = w * 0.5 - bw * 0.5
            let by: CGFloat = px * 4.0
            let bh: CGFloat = px * 7.5

            // Scroll ribbon shadow + golden parchment body + dark bronze trim
            ctx.fill(Path(roundedRect: CGRect(x: bx - 2, y: by + 2, width: bw + 4, height: bh), cornerRadius: 4),
                     with: .color(.black.opacity(0.35)))
            ctx.fill(Path(roundedRect: CGRect(x: bx, y: by, width: bw, height: bh), cornerRadius: 4),
                     with: .color(Color(red: 0.98, green: 0.82, blue: 0.28)))
            ctx.stroke(Path(roundedRect: CGRect(x: bx, y: by, width: bw, height: bh), cornerRadius: 4),
                       with: .color(Color(red: 0.58, green: 0.36, blue: 0.10)), lineWidth: 1.8)

            // Ornamental scroll end-caps
            if bw > 24 {
                block(ctx, px, x: bx - px * 1.2, y: by - px * 0.4, w: 1.4, h: 8.3, Color(red: 0.72, green: 0.48, blue: 0.14))
                block(ctx, px, x: bx + bw - px * 0.2, y: by - px * 0.4, w: 1.4, h: 8.3, Color(red: 0.72, green: 0.48, blue: 0.14))
            }
            if bU > 0.72 {
                ctx.draw(
                    Text("★ VICTORY IN GOD ★")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Color(red: 0.20, green: 0.11, blue: 0.03)),
                    at: CGPoint(x: w * 0.5, y: by + bh * 0.5)
                )
            }
        }
    }

    // MARK: 4. Calming the Storm (Mark 4:35-41) — Violent storm waves & lightning -> golden peace wave -> glassy sea & warm sun!
    private static func drawCalmingStorm(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let seaY = snap(h - px * 7, px)
        let cx = w * 0.50

        let calm = eInOut(max(0.0, min(1.0, (t - 0.36) / 0.30)))

        // Act 1: Lightning flash & dark storm clouds
        if calm < 0.5 && Int(elapsed * 7) % 5 == 0 {
            block(ctx, px, x: cx - px * 26, y: px * 4, w: 1.8, h: 9, Color(red: 1.0, green: 0.96, blue: 0.55))
            block(ctx, px, x: cx - px * 24, y: px * 11, w: 1.8, h: 8, Color(red: 1.0, green: 0.96, blue: 0.55))
        }

        // Act 2 & 3: Warm golden sun shines over the calm boat!
        if calm > 0.25 {
            let sunAlpha = min(1.0, (calm - 0.25) / 0.5)
            let sunCenter = CGPoint(x: w * 0.80, y: px * 10)
            ctx.fill(Path(ellipseIn: CGRect(x: sunCenter.x - px * 6, y: sunCenter.y - px * 6, width: px * 12, height: px * 12)), with: .color(Color(red: 1.0, green: 0.90, blue: 0.34).opacity(sunAlpha)))
            // Soft golden sunbeams
            var ray = Path()
            ray.move(to: sunCenter)
            ray.addLine(to: CGPoint(x: cx - 40, y: seaY))
            ray.addLine(to: CGPoint(x: cx + 70, y: seaY))
            ray.closeSubpath()
            ctx.fill(ray, with: .color(Color(red: 1.0, green: 0.92, blue: 0.45).opacity(sunAlpha * 0.18)))
        }

        // Expanding golden peace ring radiating from the boat at t = 0.36..0.64!
        if t >= 0.36 && t <= 0.66 {
            let pu = (t - 0.36) / 0.30
            let r = CGFloat(eOut(pu)) * 180
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: seaY - px * 8 - r * 0.4, width: r * 2, height: r * 0.8)), with: .color(Color(red: 1.0, green: 0.94, blue: 0.56).opacity(1.0 - pu)), lineWidth: px)
        }

        // Fishing boat riding the exact wave amplitude (rough -> steady calm!)
        let waveAmp = CGFloat(4.8 - calm * 4.2)
        let boatBob = CGFloat(sin(elapsed * 5.2)) * px * waveAmp
        sprite(ctx, px, [
            ".....W....",
            "....WW....",
            "...WWW....",
            "....M.....",
            "BBBBBBBBBB",
            ".DDDDDDDD."
        ], x: cx - px * 10, bottomY: seaY + px * 2 + boatBob, scale: 2.0, palette: [
            "W": Color(red: 0.96, green: 0.94, blue: 0.86),
            "M": Color(red: 0.48, green: 0.28, blue: 0.14),
            "B": Color(red: 0.64, green: 0.38, blue: 0.18),
            "D": Color(red: 0.38, green: 0.22, blue: 0.10)
        ])

        // Waves dynamically flatten from violent storm to peaceful glassy sea!
        for col in stride(from: CGFloat(0), to: w, by: px * 3) {
            let wy = seaY + CGFloat(sin(Double(col / 18) - elapsed * (6.2 - calm * 4.0))) * px * waveAmp
            ctx.fill(Path(CGRect(x: col, y: wy, width: px * 3 + 0.5, height: h - wy)), with: .color(Color(red: 0.06, green: 0.22, blue: 0.42)))
            ctx.fill(Path(CGRect(x: col, y: wy, width: px * 3 + 0.5, height: px)), with: .color(Color(red: 0.40, green: 0.78, blue: 0.96)))
        }
    }

    // MARK: 5. Mustard Seed (Matthew 13:31-32) — Tiny seed drops into soil -> grows into a lush spreading tree -> birds perch!
    private static func drawMustardSeed(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let groundY = snap(h - px * 4, px)
        let cx = w * 0.50

        // Rich garden earth
        ctx.fill(Path(CGRect(x: 0, y: groundY, width: w, height: h - groundY)), with: .color(Color(red: 0.28, green: 0.17, blue: 0.09)))
        ctx.fill(Path(CGRect(x: 0, y: groundY, width: w, height: px)), with: .color(Color(red: 0.22, green: 0.58, blue: 0.20)))

        // Act 1 (0..0.18): Tiny golden mustard seed falls into the soil
        if t < 0.20 {
            let f = eIn(t / 0.18)
            let sy = px * 8 + (groundY - px * 9) * CGFloat(f)
            block(ctx, px, x: cx - px * 0.6, y: sy, w: 1.5, h: 1.5, Color(red: 0.96, green: 0.78, blue: 0.28))
        } else {
            // Act 2 (0.20..0.72): Organic growth from tiny sprout -> sturdy trunk -> wide leafy tree!
            let grow = eOut((t - 0.20) / 0.54)
            let trunkH = CGFloat(grow) * px * 24
            let trunkW = px * CGFloat(1.5 + grow * 3.5)
            ctx.fill(Path(CGRect(x: cx - trunkW * 0.5, y: groundY - trunkH, width: trunkW, height: trunkH)), with: .color(Color(red: 0.48, green: 0.28, blue: 0.14)))

            if grow > 0.28 {
                let cFrac = min(1.0, (grow - 0.28) / 0.72)
                let canopyR = CGFloat(cFrac) * px * 17
                let cy = groundY - trunkH - canopyR * 0.35
                // Clustered 16-bit leafy foliage lobes
                let lobes: [(CGFloat, CGFloat, CGFloat, Color)] = [
                    (-canopyR * 0.65, canopyR * 0.15, canopyR * 0.68, Color(red: 0.16, green: 0.48, blue: 0.18)),
                    ( canopyR * 0.65, canopyR * 0.15, canopyR * 0.68, Color(red: 0.16, green: 0.48, blue: 0.18)),
                    (0, -canopyR * 0.12, canopyR * 0.82, Color(red: 0.28, green: 0.68, blue: 0.24)),
                    (-canopyR * 0.25, -canopyR * 0.32, canopyR * 0.45, Color(red: 0.50, green: 0.86, blue: 0.32))
                ]
                for l in lobes {
                    ctx.fill(Path(ellipseIn: CGRect(x: cx + l.0 - l.2, y: cy + l.1 - l.2 * 0.8, width: l.2 * 2, height: l.2 * 1.6)), with: .color(l.3))
                }
            }

            // Act 3 (0.72..1.0): Two little pixel birds fly in and perch happily in the branches!
            if t > 0.68 {
                let bU = eOut((t - 0.68) / 0.22)
                let b1x = px * 14 + (cx - px * 14 - px * 14) * CGFloat(bU)
                let b1y = px * 8 + (groundY - px * 28 - px * 8) * CGFloat(bU)
                let b2x = w - px * 16 - (w - px * 16 - (cx + px * 10)) * CGFloat(bU)
                let b2y = px * 10 + (groundY - px * 26 - px * 10) * CGFloat(bU)
                let birdCol: [Character: Color] = ["B": Color(red: 0.42, green: 0.86, blue: 1.0), "Y": Color(red: 1.0, green: 0.86, blue: 0.28)]
                sprite(ctx, px, [".BB.", "BBBY", ".BB."], x: b1x, bottomY: b1y, scale: 1.3, palette: birdCol)
                sprite(ctx, px, [".BB.", "BBBY", ".BB."], x: b2x, bottomY: b2y, scale: 1.3, palette: birdCol, flipX: true)
            }
        }
    }

    // MARK: 6. Burning Bush (Exodus 3) — Desert acacia bush ablaze with layered rising flames while green leaves stay unharmed!
    private static func drawBurningBush(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let groundY = snap(h - px * 4, px)
        let cx = w * 0.50

        // Desert sand horizon
        ctx.fill(Path(CGRect(x: 0, y: groundY, width: w, height: h - groundY)), with: .color(Color(red: 0.44, green: 0.30, blue: 0.16)))
        ctx.fill(Path(CGRect(x: 0, y: groundY, width: w, height: px)), with: .color(Color(red: 0.66, green: 0.48, blue: 0.26)))

        // Soft warm holy glow radiating from the bush
        let flameIntensity = min(1.0, t / 0.25)
        let glowR = px * CGFloat(24 + sin(elapsed * 6.0) * 2.5)
        ctx.fill(Path(ellipseIn: CGRect(x: cx - glowR, y: groundY - px * 16 - glowR * 0.7, width: glowR * 2, height: glowR * 1.4)), with: .color(Color(red: 1.0, green: 0.62, blue: 0.14).opacity(0.24 * flameIntensity)))

        // Lush green unharmed desert bush (never burns away!)
        sprite(ctx, px, [
            "....GGGG....",
            "..GGLLLLGG..",
            ".GLLGGGGLLG.",
            "GGGGLLLLGGGG",
            ".GGGGGGGGGG.",
            "....BBBB....",
            "...BBBBBB..."
        ], x: cx - px * 12, bottomY: groundY + px, scale: 2.0, palette: [
            "G": Color(red: 0.18, green: 0.56, blue: 0.20),
            "L": Color(red: 0.40, green: 0.80, blue: 0.28),
            "B": Color(red: 0.42, green: 0.24, blue: 0.12)
        ])

        // Layered organic flickering pixel flames (white-gold core -> amber -> rising orange tips)
        for i in -4...4 {
            let phase = elapsed * (7.5 + Double(abs(i)) * 0.8) + Double(i) * 1.3
            let fH = CGFloat(6 + sin(phase) * 3.5 + Double(4 - abs(i)) * 2.0) * px * CGFloat(flameIntensity)
            let fx = cx + CGFloat(i) * px * 2.6
            let baseY = groundY - px * 7
            block(ctx, px, x: fx, y: baseY - fH, w: 1.8, h: fH / px, Color(red: 1.0, green: 0.42, blue: 0.10).opacity(0.82))
            block(ctx, px, x: fx + px * 0.3, y: baseY - fH * 0.65, w: 1.2, h: (fH * 0.65) / px, Color(red: 1.0, green: 0.84, blue: 0.24).opacity(0.90))
            if abs(i) <= 2 {
                block(ctx, px, x: fx + px * 0.4, y: baseY - fH * 0.35, w: 1.0, h: (fH * 0.35) / px, .white.opacity(0.85))
            }
            // Rising golden spark ember
            let spAge = (elapsed * 1.4 + Double(i + 5) * 0.17).truncatingRemainder(dividingBy: 1.0)
            block(ctx, px, x: fx + CGFloat(sin(phase)) * px, y: baseY - fH - CGFloat(spAge) * px * 12, w: 0.9, h: 0.9, Color(red: 1.0, green: 0.94, blue: 0.48).opacity(1.0 - spAge))
        }
    }

    // MARK: 7. Jonah and the Whale (Jonah 1-2) — Massive shaded blue whale breaches out of sea in true gravity arc & splashes back!
    private static func drawJonahWhale(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let seaY = snap(h - px * 7, px)
        let cx = w * 0.50

        // Breaching trajectory: emerges left-of-center (0.12), peaks at center (0.50), splashes down right (0.86)
        if t >= 0.10 && t <= 0.88 {
            let u = (t - 0.10) / 0.78
            let wx = cx - 140 + CGFloat(u) * 260
            let wy = seaY + px * 6 - CGFloat(4.0 * u * (1.0 - u)) * px * 32

            sprite(ctx, px, [
                ".....BBBBBBBB....",
                "...BBBBBBBBBBBB..",
                "..BBBBBBBBBBBBBB.",
                "T.BBBBBWWKBBBBBBB",
                "TTBBBBBBBBBBBBBBB",
                "..WWWWWWWWWWWWWW."
            ], x: wx - px * 17, bottomY: wy, scale: 2.0, palette: [
                "B": Color(red: 0.18, green: 0.42, blue: 0.68),
                "T": Color(red: 0.14, green: 0.32, blue: 0.54),
                "W": Color(red: 0.86, green: 0.94, blue: 0.98),
                "K": Color(red: 0.08, green: 0.10, blue: 0.14)
            ])

            // Water spout mist at apex!
            if u > 0.25 && u < 0.65 {
                let sp = sin(((u - 0.25) / 0.40) * .pi)
                for dir in [-1.0, 1.0] {
                    block(ctx, px, x: wx + px * 8 + CGFloat(dir * sp) * px * 6, y: wy - px * 13 - CGFloat(sp) * px * 8, w: 1.4, h: 1.4, Color(red: 0.76, green: 0.94, blue: 1.0).opacity(sp))
                }
            }
        }

        // Big splash plumes on breach & reentry!
        if (t > 0.10 && t < 0.28) || (t > 0.76 && t < 0.96) {
            let isEntry = t > 0.5
            let su = isEntry ? (t - 0.76) / 0.20 : (t - 0.10) / 0.18
            let sx = isEntry ? (cx + 120) : (cx - 140)
            for i in -4...4 {
                let dx = CGFloat(i) * px * 4.5 * CGFloat(su)
                let dy = -CGFloat(4.0 * su * (1.0 - su)) * px * 18
                block(ctx, px, x: sx + dx, y: seaY + dy, w: 1.8, h: 1.8, .white.opacity(1.0 - su))
            }
        }

        // Rolling ocean waves in foreground
        for col in stride(from: CGFloat(0), to: w, by: px * 3) {
            let wy = seaY + CGFloat(sin(Double(col / 20) - elapsed * 3.8)) * px * 1.4
            ctx.fill(Path(CGRect(x: col, y: wy, width: px * 3 + 0.5, height: h - wy)), with: .color(Color(red: 0.06, green: 0.20, blue: 0.40)))
            ctx.fill(Path(CGRect(x: col, y: wy, width: px * 3 + 0.5, height: px)), with: .color(Color(red: 0.34, green: 0.72, blue: 0.94)))
        }
    }

    // MARK: 8. Walking on Water (Matthew 14:22-33) — Radiant figure walks calmly across moonlit waves toward rocking boat!
    private static func drawWalkingOnWater(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let seaY = snap(h - px * 6, px)

        // Glowing moon above
        ctx.fill(Path(ellipseIn: CGRect(x: w * 0.16, y: px * 4, width: px * 9, height: px * 9)), with: .color(Color(red: 1.0, green: 0.95, blue: 0.72)))

        // Small wooden boat rocking gently on right
        let boatX = w * 0.72
        let boatBob = CGFloat(sin(elapsed * 3.4)) * px * 1.4
        sprite(ctx, px, [
            "....W.....",
            "...WWW....",
            "....M.....",
            "BBBBBBBBBB",
            ".DDDDDDDD."
        ], x: boatX, bottomY: seaY + px * 2 + boatBob, scale: 1.9, palette: [
            "W": Color(red: 0.96, green: 0.94, blue: 0.86),
            "M": Color(red: 0.46, green: 0.28, blue: 0.14),
            "B": Color(red: 0.62, green: 0.36, blue: 0.18),
            "D": Color(red: 0.36, green: 0.20, blue: 0.10)
        ])

        // Radiant figure walking calmly step-by-step across the exact wave surface!
        let walkX = w * 0.14 + (boatX - w * 0.14 - px * 18) * CGFloat(eInOut(t))
        let waveAtFeet = seaY + CGFloat(sin(Double(walkX / 22) - elapsed * 3.0)) * px * 1.2
        let stepA = Int(elapsed * 5) % 2 == 0

        // Soft golden halo aura around Jesus
        ctx.fill(Path(ellipseIn: CGRect(x: walkX - px * 6, y: waveAtFeet - px * 22, width: px * 24, height: px * 24)), with: .color(Color(red: 1.0, green: 0.92, blue: 0.54).opacity(0.20)))

        sprite(ctx, px, [
            "..HHHH..",
            "..SSSS..",
            ".WWWWWW.",
            ".WWWRWW.",
            ".WWWWWW.",
            ".WWWWWW.",
            stepA ? "..WW.W.." : "...WW..."
        ], x: walkX, bottomY: waveAtFeet, scale: 1.8, palette: [
            "H": Color(red: 0.34, green: 0.20, blue: 0.10),
            "S": Color(red: 0.96, green: 0.78, blue: 0.62),
            "W": Color(red: 0.98, green: 0.98, blue: 0.96),
            "R": Color(red: 0.86, green: 0.28, blue: 0.24)
        ])

        // Delicate glowing ripple right beneath His feet on the water
        let rip = CGFloat((elapsed * 1.8).truncatingRemainder(dividingBy: 1.0))
        ctx.fill(Path(CGRect(x: walkX + px * 5 - rip * px * 8, y: waveAtFeet, width: rip * px * 16, height: px * 0.8)), with: .color(Color(red: 1.0, green: 0.95, blue: 0.65).opacity(Double(1.0 - rip) * 0.85)))

        // Moonlit rippling waves
        for col in stride(from: CGFloat(0), to: w, by: px * 3) {
            let wy = seaY + CGFloat(sin(Double(col / 22) - elapsed * 3.0)) * px * 1.2
            ctx.fill(Path(CGRect(x: col, y: wy, width: px * 3 + 0.5, height: h - wy)), with: .color(Color(red: 0.06, green: 0.18, blue: 0.36)))
            ctx.fill(Path(CGRect(x: col, y: wy, width: px * 3 + 0.5, height: px * 0.9)), with: .color(Color(red: 0.36, green: 0.72, blue: 0.94)))
        }
    }

    // MARK: 9. Miraculous Catch (Luke 5:1-11) — Fishing net fills with shimmering silver fish & grows heavy!
    private static func drawMiraculousCatch(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let seaY = snap(h - px * 11, px)
        let boatX = w * 0.32

        // Fishermen boat (tilts slightly lower as net fills with abundant catch!)
        let catchFull = eOut(max(0.0, min(1.0, (t - 0.20) / 0.55)))
        let boatSink = CGFloat(catchFull) * px * 2.4
        sprite(ctx, px, [
            "..SS..SS..",
            "..TT..RR..",
            "BBBBBBBBBB",
            ".DDDDDDDD."
        ], x: boatX, bottomY: seaY + px * 2 + boatSink, scale: 2.0, palette: [
            "S": Color(red: 0.96, green: 0.78, blue: 0.62),
            "T": Color(red: 0.34, green: 0.66, blue: 0.82),
            "R": Color(red: 0.84, green: 0.36, blue: 0.26),
            "B": Color(red: 0.62, green: 0.36, blue: 0.18),
            "D": Color(red: 0.36, green: 0.20, blue: 0.10)
        ])

        // Blue lake water
        ctx.fill(Path(CGRect(x: 0, y: seaY, width: w, height: h - seaY)), with: .color(Color(red: 0.06, green: 0.20, blue: 0.38).opacity(0.85)))
        ctx.fill(Path(CGRect(x: 0, y: seaY, width: w, height: px)), with: .color(Color(red: 0.34, green: 0.74, blue: 0.96)))

        // Woven fishing net bulging heavier and heavier with silver-blue fish!
        let netLeft = boatX + px * 18
        let netW = px * CGFloat(10 + catchFull * 14)
        let netH = px * CGFloat(5 + catchFull * 7)
        let netRect = CGRect(x: netLeft, y: seaY + px, width: netW, height: netH)
        ctx.stroke(Path(roundedRect: netRect, cornerRadius: 8), with: .color(Color(red: 0.88, green: 0.82, blue: 0.66)), lineWidth: 2)

        // Shimmering fish swimming in & packing the heavy net!
        let fishCount = Int(3 + catchFull * 11)
        for i in 0..<fishCount {
            let fx = netLeft + px * 2 + CGFloat((i * 19) % Int(max(6, netW - px * 5)))
            let fy = seaY + px * 2.5 + CGFloat((i * 13) % Int(max(4, netH - px * 3)))
            let glint = Int(elapsed * 8 + Double(i)) % 3 == 0
            block(ctx, px, x: fx, y: fy, w: 2.0, h: 1.1, glint ? .white : Color(red: 0.56, green: 0.88, blue: 1.0))
        }

        // Incoming school of fish swimming from right toward the net!
        for i in 0..<5 {
            let swimX = w - CGFloat(((elapsed * 75 + Double(i) * 48).truncatingRemainder(dividingBy: Double(w - netLeft))))
            let swimY = seaY + px * CGFloat(2.5 + Double(i % 4) * 2.0)
            if swimX > netLeft + netW {
                block(ctx, px, x: swimX, y: swimY, w: 2.2, h: 1.1, Color(red: 0.62, green: 0.92, blue: 1.0))
            }
        }
    }

    // MARK: 10. The Empty Tomb — Golden sunrise rises, round stone rolls away cleanly, radiant light streams from empty tomb!
    private static func drawEmptyTomb(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let groundY = snap(h - px * 4, px)
        let cx = w * 0.50

        // Act 1 -> 3: Golden sunrise rising behind the hillside!
        let sunRise = eOut(min(1.0, t / 0.55))
        let sunY = groundY - CGFloat(sunRise) * px * 24
        ctx.fill(Path(ellipseIn: CGRect(x: w * 0.76 - px * 10, y: sunY - px * 10, width: px * 20, height: px * 20)), with: .color(Color(red: 1.0, green: 0.84, blue: 0.32).opacity(0.85 * sunRise)))

        // Ground & stone-cut hillside tomb
        ctx.fill(Path(CGRect(x: 0, y: groundY, width: w, height: h - groundY)), with: .color(Color(red: 0.24, green: 0.20, blue: 0.16)))
        ctx.fill(Path(roundedRect: CGRect(x: cx - px * 22, y: groundY - px * 22, width: px * 44, height: px * 22), cornerRadius: 18), with: .color(Color(red: 0.36, green: 0.34, blue: 0.32)))

        // Tomb entrance arch (fills with radiant golden-white light once stone rolls away!)
        let rollU = eInOut(max(0.0, min(1.0, (t - 0.25) / 0.42)))
        let archRect = CGRect(x: cx - px * 8, y: groundY - px * 15, width: px * 16, height: px * 15)
        ctx.fill(Path(roundedRect: archRect, cornerRadius: 8), with: .color(rollU > 0.35 ? Color(red: 1.0, green: 0.96, blue: 0.76) : Color(red: 0.06, green: 0.06, blue: 0.08)))

        // Radiant light beams streaming out of the empty tomb!
        if rollU > 0.35 {
            let lightAmt = (rollU - 0.35) / 0.65
            var ray = Path()
            ray.move(to: CGPoint(x: cx, y: groundY - px * 8))
            ray.addLine(to: CGPoint(x: cx - 140, y: px * 2))
            ray.addLine(to: CGPoint(x: cx + 140, y: px * 2))
            ray.closeSubpath()
            ctx.fill(ray, with: .color(Color(red: 1.0, green: 0.95, blue: 0.62).opacity(0.24 * lightAmt)))
        }

        // Heavy round boulder visibly rolling smoothly sideways to the right!
        let stoneR = px * 8.5
        let stoneX = cx + CGFloat(rollU) * px * 22
        let stoneY = groundY - stoneR
        ctx.fill(Path(ellipseIn: CGRect(x: stoneX - stoneR, y: stoneY - stoneR, width: stoneR * 2, height: stoneR * 2)), with: .color(Color(red: 0.56, green: 0.54, blue: 0.50)))
        // Rotating stone texture dots so rotation is physically visible!
        let spin = rollU * 5.0
        for k in 0..<3 {
            let a = spin + Double(k) * 2.09
            block(ctx, px, x: stoneX + CGFloat(cos(a)) * stoneR * 0.5, y: stoneY + CGFloat(sin(a)) * stoneR * 0.5, w: 1.4, h: 1.4, Color(red: 0.34, green: 0.32, blue: 0.30))
        }
    }

    // MARK: 11. The Raven Delivery Service (1 Kings 17) — Two flapping ravens swoop in carrying bread & drop it beside Elijah!
    private static func drawRavenDelivery(ctx: GraphicsContext, size: CGSize, px: CGFloat, t: Double, elapsed: Double) {
        let w = size.width
        let h = size.height
        let groundY = snap(h - px * 4, px)

        // Desert brook & bank
        ctx.fill(Path(CGRect(x: 0, y: groundY, width: w, height: h - groundY)), with: .color(Color(red: 0.38, green: 0.28, blue: 0.16)))
        ctx.fill(Path(CGRect(x: w * 0.62, y: groundY, width: w * 0.38, height: h - groundY)), with: .color(Color(red: 0.14, green: 0.44, blue: 0.68)))

        // Prophet Elijah seated peacefully beside the brook
        let elijahX = w * 0.52
        sprite(ctx, px, [
            "..WWWW..",
            "..SSSS..",
            ".BBBBBB.",
            ".BBWWBB.",
            ".BBBBBB.",
            "..BBBB.."
        ], x: elijahX, bottomY: groundY + px, scale: 1.8, palette: [
            "W": Color(red: 0.88, green: 0.88, blue: 0.90),
            "S": Color(red: 0.96, green: 0.78, blue: 0.62),
            "B": Color(red: 0.46, green: 0.30, blue: 0.18)
        ])

        // Two ravens swooping in (0..0.46), dropping bread (0.46), banking upward away (0.46..1.0)!
        let dropT = 0.46
        let wingUp = Int(elapsed * 10) % 2 == 0
        let ravenPal: [Character: Color] = [
            "K": Color(red: 0.16, green: 0.18, blue: 0.24),
            "G": Color(red: 0.38, green: 0.42, blue: 0.52),
            "Y": Color(red: 0.94, green: 0.76, blue: 0.28)
        ]
        let ravenRows = wingUp
            ? [".KK..KK.", "KKKGGKKY", "...KK..."]
            : ["...GG...", "KKKGGKKY", ".KK..KK."]

        for idx in 0..<2 {
            let offsetT = Double(idx) * 0.08
            let u = max(0.0, min(1.0, (t - offsetT) / 0.88))
            let rx = -px * 12 + (w + px * 28) * CGFloat(u)
            let swoopY = px * 8 + CGFloat(sin(u * .pi)) * (groundY - px * 26)
            sprite(ctx, px, ravenRows, x: rx, bottomY: swoopY, scale: 1.6, palette: ravenPal)

            // Warm bread loaf carried in beak until dropT, then falls gently onto ground beside Elijah!
            if t < dropT + offsetT {
                block(ctx, px, x: rx + px * 11, y: swoopY - px * 1.5, w: 2.2, h: 1.4, Color(red: 0.88, green: 0.62, blue: 0.28))
            } else {
                let fallU = min(1.0, (t - (dropT + offsetT)) / 0.14)
                let bx = elijahX - px * CGFloat(8 + idx * 5)
                let by = (groundY - px * 14) + CGFloat(eIn(fallU)) * px * 13
                block(ctx, px, x: bx, y: by, w: 2.6, h: 1.6, Color(red: 0.88, green: 0.62, blue: 0.28))
                block(ctx, px, x: bx + px * 0.4, y: by, w: 1.8, h: 0.7, Color(red: 0.98, green: 0.84, blue: 0.52))
            }
        }
    }
}
