import SwiftUI

/// Full-bleed, seamlessly feathered 16-bit SNES/GBA-style Calm Christian Notch Dioramas.
/// Zero nauseous fast-repeating loops: every scene is driven smoothly by real focus progress (0% -> 100%)
/// with calm peripheral-friendly 2D physics (harmonic flames, buoyancy embers, damped-spring breeze,
/// and grounded 16-bit character anatomy).
struct ChristianNotchStripCanvas: View {
    let style: NotchBarStyle
    let state: TimerViewModel.State
    let progress: Double

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
            let now = context.date.timeIntervalSinceReferenceDate
            let effectiveProgress: Double = {
                if state == .finished { return 1.0 }
                if state == .idle { return 0.58 } // Rich mid-session preview when idle
                return max(0.0, min(1.0, progress))
            }()
            let isRunning = (state == .running || state == .idle)

            Canvas { ctx, size in
                ChristianNotchRenderer.draw(
                    style: style,
                    ctx: ctx,
                    size: size,
                    progress: effectiveProgress,
                    elapsed: now,
                    isRunning: isRunning
                )
            }
        }
        .overlay(
            // Seamless black feathering on left and right edges into the MacBook notch
            HStack(spacing: 0) {
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0.0),
                        .init(color: .black.opacity(0.86), location: 0.30),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 34)

                Spacer()

                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .black.opacity(0.86), location: 0.70),
                        .init(color: .black, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 26)
            }
            .allowsHitTesting(false)
        )
        .clipped()
    }
}

// MARK: - 16-Bit Pixel Grid Engine & Hue-Shifted Palettes
private struct PixelStage16 {
    let ctx: GraphicsContext
    let w: CGFloat      // Logical pixel width (grid columns)
    let h: CGFloat      // Logical pixel height (grid rows, fixed at 48)
    let px: CGFloat     // Screen points per logical pixel (1:1 uniform square)

    func p(_ x: Int, _ y: Int, _ color: Color) {
        ctx.fill(
            Path(CGRect(x: CGFloat(x) * px, y: CGFloat(y) * px, width: px + 0.15, height: px + 0.15)),
            with: .color(color)
        )
    }

    func rect(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ color: Color) {
        guard rw > 0 && rh > 0 else { return }
        ctx.fill(
            Path(CGRect(x: CGFloat(x) * px, y: CGFloat(y) * px, width: CGFloat(rw) * px + 0.15, height: CGFloat(rh) * px + 0.15)),
            with: .color(color)
        )
    }

    /// 16-bit checkerboard dithering band for authentic SNES sky/glow gradients without muddy blur
    func ditherBand(x0: Int, x1: Int, y: Int, rows: Int, color: Color) {
        for r in 0..<rows {
            for x in x0..<x1 where ((x + y + r) & 1) == 0 {
                p(x, y + r, color)
            }
        }
    }

    /// Crisp 16-bit pixel ellipse / glow disc
    func pixelDisc(cx: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat, color: Color, dithered: Bool = false) {
        let minX = Int(floor(cx - rx))
        let maxX = Int(ceil(cx + rx))
        let minY = Int(floor(cy - ry))
        let maxY = Int(ceil(cy + ry))
        let invRx = 1.0 / max(0.5, rx)
        let invRy = 1.0 / max(0.5, ry)
        for y in minY...maxY {
            let dy = (CGFloat(y) - cy) * invRy
            let dy2 = dy * dy
            if dy2 > 1.0 { continue }
            for x in minX...maxX {
                if dithered && ((x + y) & 1) != 0 { continue }
                let dx = (CGFloat(x) - cx) * invRx
                if dx * dx + dy2 <= 1.0 {
                    p(x, y, color)
                }
            }
        }
    }

    /// Crisp Bresenham-style 16-bit pixel line
    func pixelLine(x0: Int, y0: Int, x1: Int, y1: Int, _ color: Color, thickness: Int = 1) {
        var x = x0, y = y0
        let dx = abs(x1 - x0), sx = x0 < x1 ? 1 : -1
        let dy = -abs(y1 - y0), sy = y0 < y1 ? 1 : -1
        var err = dx + dy
        while true {
            rect(x, y, thickness, thickness, color)
            if x == x1 && y == y1 { break }
            let e2 = 2 * err
            if e2 >= dy { err += dy; x += sx }
            if e2 <= dx { err += dx; y += sy }
        }
    }

    /// Hand-pixelated 16-bit sprite with optional 1px dark-violet SNES outline
    func sprite(_ rows: [String], x: Int, y: Int, palette: [Character: Color], flipX: Bool = false, outline: Color? = Color(red: 0.10, green: 0.08, blue: 0.15)) {
        let maxCols = rows.map(\.count).max() ?? 0
        if let outCol = outline {
            var occupied = Set<Int>()
            for (r, row) in rows.enumerated() {
                for (c, ch) in row.enumerated() where ch != "." && ch != " " && palette[ch] != nil {
                    let col = flipX ? (maxCols - 1 - c) : c
                    occupied.insert((r << 10) | col)
                }
            }
            for (r, row) in rows.enumerated() {
                for (c, ch) in row.enumerated() where ch != "." && ch != " " && palette[ch] != nil {
                    let col = flipX ? (maxCols - 1 - c) : c
                    let neighbors = [(col - 1, r), (col + 1, r), (col, r - 1), (col, r + 1)]
                    for (nx, ny) in neighbors {
                        if nx < 0 || ny < 0 || !occupied.contains((ny << 10) | nx) {
                            p(x + nx, y + ny, outCol)
                        }
                    }
                }
            }
        }
        for (r, row) in rows.enumerated() {
            for (c, ch) in row.enumerated() {
                guard ch != "." && ch != " ", let col = palette[ch] else { continue }
                let colIdx = flipX ? (maxCols - 1 - c) : c
                p(x + colIdx, y + r, col)
            }
        }
    }

    /// Realistic harmonic 16-bit flame with 4-tone hue-shifted fire ramp + ambient glow
    func drawFlame16(cx: Int, baseY: Int, height: Int, time: Double, phase: Double, glowAlpha: Double = 0.24) {
        guard height >= 2 else { return }
        let sway = sin(time * 2.1 + phase) * 0.65 + sin(time * 3.7 + phase * 1.6) * 0.35
        let tipShift = Int(sway.rounded())
        let midShift = Int((sway * 0.45).rounded())
        let flicker = 0.90 + 0.10 * sin(time * 4.3 + phase * 2.1)

        pixelDisc(cx: CGFloat(cx), cy: CGFloat(baseY - height / 2), rx: CGFloat(height) * 1.9, ry: CGFloat(height) * 1.4, color: Color(red: 0.95, green: 0.42, blue: 0.10).opacity(glowAlpha * 0.45 * flicker), dithered: true)
        pixelDisc(cx: CGFloat(cx), cy: CGFloat(baseY - height / 2), rx: CGFloat(height) * 1.1, ry: CGFloat(height) * 0.9, color: Color(red: 1.00, green: 0.72, blue: 0.22).opacity(glowAlpha * 0.70 * flicker), dithered: false)

        let cOuter  = Color(red: 0.88, green: 0.28, blue: 0.10)
        let cMid    = Color(red: 0.99, green: 0.60, blue: 0.14)
        let cBright = Color(red: 1.00, green: 0.88, blue: 0.34)
        let cCore   = Color(red: 1.00, green: 0.98, blue: 0.82)

        rect(cx - 1, baseY - 1, 3, 2, cOuter)
        p(cx, baseY - 1, cCore)
        p(cx, baseY, cBright)

        if height >= 4 {
            rect(cx - 1 + midShift / 2, baseY - 3, 3, 2, cMid)
            p(cx + midShift / 2, baseY - 2, cBright)
            p(cx + midShift / 2, baseY - 3, cBright)
            p(cx + tipShift, baseY - 4, cOuter)
            if height >= 6 {
                p(cx + midShift, baseY - 4, cMid)
                p(cx + tipShift, baseY - 5, cOuter)
            }
        } else {
            p(cx + tipShift, baseY - 2, cMid)
            p(cx + tipShift, baseY - 3, cOuter)
        }
    }

    /// Buoyancy-driven rising ember particle (deterministic continuous physics)
    func drawBuoyancyEmber(originX: CGFloat, originY: CGFloat, maxRise: CGFloat, time: Double, seed: Double, speed: Double = 0.26) {
        let age = (time * speed + seed).truncatingRemainder(dividingBy: 1.0)
        let y = originY - CGFloat(age * 0.65 + 0.35 * age * age) * maxRise
        let x = originX + CGFloat(sin(age * 5.2 + seed * 11.0)) * 2.6
        let col: Color
        if age < 0.25 {
            col = Color(red: 1.00, green: 0.95, blue: 0.68).opacity(0.95)
        } else if age < 0.60 {
            col = Color(red: 1.00, green: 0.66, blue: 0.20).opacity(0.80)
        } else {
            col = Color(red: 0.85, green: 0.26, blue: 0.12).opacity(max(0.0, (1.0 - age) * 1.8))
        }
        p(Int(x.rounded()), Int(y.rounded()), col)
    }
}

// MARK: - Main Renderer for the 5 Calm 16-Bit Christian Notch Designs
enum ChristianNotchRenderer {
    static func draw(style: NotchBarStyle, ctx: GraphicsContext, size: CGSize, progress: Double, elapsed: Double, isRunning: Bool) {
        guard size.width > 16 && size.height > 12 else { return }

        // Uniform 1:1 16-bit pixel grid: fixed 48 logical rows high, dynamic columns
        let gridH: CGFloat = 48.0
        let px = size.height / gridH
        let gridW = (size.width / px).rounded(.down)
        let s = PixelStage16(ctx: ctx, w: gridW, h: gridH, px: px)
        let t = isRunning ? elapsed : 0.0

        switch style {
        case .menorah:    drawGoldenMenorah(s: s, progress: progress, time: t)
        case .vine:       drawLivingVine(s: s, progress: progress, time: t)
        case .narrowGate: drawNarrowGate(s: s, progress: progress, time: t, isRunning: isRunning)
        case .scroll:     drawScriptureScroll(s: s, progress: progress, time: t)
        case .crown:      drawCrownOfThornsToGold(s: s, progress: progress, time: t)
        default: break
        }
    }

    // MARK: 1. The Golden Menorah (Exodus 25:31)
    private static func drawGoldenMenorah(s: PixelStage16, progress: Double, time: Double) {
        let W = Int(s.w)
        let H = Int(s.h)
        let cx = W / 2
        let baseY = H - 5

        // Transparent pure-black notch background (no boxy backdrop)

        let gOut  = Color(red: 0.18, green: 0.11, blue: 0.08)
        let gDark = Color(red: 0.48, green: 0.30, blue: 0.10)
        let gMid  = Color(red: 0.78, green: 0.56, blue: 0.16)
        let gHi   = Color(red: 0.96, green: 0.80, blue: 0.32)
        let gSpec = Color(red: 1.00, green: 0.95, blue: 0.70)

        let sideLitCount = min(6, Int((progress * 6.0).rounded(.down)))
        let branchOffsets = [-30, -20, -10, 0, 10, 20, 30]
        let litOrder: [Int: Int] = [3: 0, 2: 1, 4: 2, 1: 3, 5: 4, 0: 5, 6: 6]

        let totalLit = 1 + sideLitCount
        let glowBoost = Double(totalLit) / 7.0
        s.pixelDisc(cx: CGFloat(cx), cy: CGFloat(baseY - 22), rx: CGFloat(24 + totalLit * 5), ry: 18, color: Color(red: 0.95, green: 0.55, blue: 0.12).opacity(0.08 + 0.10 * glowBoost), dithered: true)

        s.rect(cx - 13, baseY + 1, 27, 2, Color.black.opacity(0.55))

        s.rect(cx - 11, baseY - 1, 23, 2, gDark)
        s.rect(cx - 10, baseY - 1, 18, 1, gMid)
        s.rect(cx - 9, baseY - 1, 8, 1, gHi)
        s.rect(cx - 8, baseY - 3, 17, 2, gDark)
        s.rect(cx - 7, baseY - 3, 14, 1, gMid)
        s.rect(cx - 6, baseY - 3, 6, 1, gHi)
        s.rect(cx - 5, baseY - 5, 11, 2, gMid)
        s.rect(cx - 4, baseY - 5, 5, 1, gSpec)

        let cupY = baseY - 25
        s.rect(cx - 2, cupY + 2, 5, baseY - cupY - 6, gOut)
        s.rect(cx - 1, cupY + 2, 3, baseY - cupY - 6, gMid)
        s.rect(cx - 1, cupY + 2, 1, baseY - cupY - 6, gHi)
        for knopY in [baseY - 9, baseY - 14, baseY - 19] {
            s.rect(cx - 2, knopY, 5, 2, gDark)
            s.rect(cx - 2, knopY, 3, 1, gHi)
            s.p(cx - 1, knopY, gSpec)
        }

        let radii: [(r: Int, joinY: Int)] = [(30, baseY - 9), (20, baseY - 14), (10, baseY - 19)]
        for pair in radii {
            let r = pair.r
            let archTopY = cupY + 3
            for step in 0...48 {
                let angle = Double(step) / 48.0 * .pi
                let bx = cx + Int((cos(angle) * Double(r)).rounded())
                let arcHeight = Double(pair.joinY - archTopY)
                let by = archTopY + Int((sin(angle) * arcHeight).rounded())
                s.rect(bx - 1, by, 3, 2, gDark)
                s.rect(bx - 1, by, 2, 1, gMid)
                if step % 6 == 0 { s.p(bx, by, gHi) }
            }
            for side in [-1, 1] {
                let sx = cx + side * r
                s.rect(sx - 1, cupY + 1, 3, 4, gDark)
                s.p(sx - 1, cupY + 2, gHi)
                s.p(sx, cupY + 2, gMid)
            }
        }

        for (idx, offset) in branchOffsets.enumerated() {
            let bx = cx + offset
            let isLit = (litOrder[idx] ?? 99) <= sideLitCount
            let isCenter = (idx == 3)
            let thisCupY = isCenter ? cupY - 1 : cupY

            s.rect(bx - 3, thisCupY, 7, 2, gDark)
            s.rect(bx - 2, thisCupY, 5, 1, isLit ? gSpec : gHi)
            s.rect(bx - 2, thisCupY + 2, 5, 1, gMid)
            s.rect(bx - 1, thisCupY + 3, 3, 1, gDark)

            s.p(bx, thisCupY - 1, Color(red: 0.22, green: 0.16, blue: 0.14))

            if isLit {
                s.drawFlame16(
                    cx: bx,
                    baseY: thisCupY - 1,
                    height: isCenter ? 6 : 5,
                    time: time,
                    phase: Double(idx) * 1.15,
                    glowAlpha: isCenter ? 0.28 : 0.22
                )
                s.drawBuoyancyEmber(
                    originX: CGFloat(bx),
                    originY: CGFloat(thisCupY - 6),
                    maxRise: 12,
                    time: time,
                    seed: Double(idx) * 0.17 + 0.05,
                    speed: 0.22
                )
            }
        }

        if totalLit > 0 {
            let refW = 14 + totalLit * 6
            s.rect(cx - refW / 2, baseY + 2, refW, 1, Color(red: 0.96, green: 0.72, blue: 0.24).opacity(0.18 + 0.16 * glowBoost))
        }
    }

    // MARK: 2. The Living Vine (John 15:5)
    private static func drawLivingVine(s: PixelStage16, progress: Double, time: Double) {
        let W = Int(s.w)
        let H = Int(s.h)

        // Transparent pure-black notch background (no boxy backdrop)

        let wOut  = Color(red: 0.12, green: 0.08, blue: 0.09)
        let wDark = Color(red: 0.28, green: 0.18, blue: 0.13)
        let wMid  = Color(red: 0.44, green: 0.29, blue: 0.18)
        let wHi   = Color(red: 0.62, green: 0.44, blue: 0.27)

        let lDark = Color(red: 0.11, green: 0.30, blue: 0.20)
        let lMid  = Color(red: 0.22, green: 0.52, blue: 0.26)
        let lHi   = Color(red: 0.46, green: 0.74, blue: 0.30)
        let lTip  = Color(red: 0.72, green: 0.88, blue: 0.42)

        let gDark = Color(red: 0.20, green: 0.10, blue: 0.28)
        let gMid  = Color(red: 0.42, green: 0.20, blue: 0.54)
        let gHi   = Color(red: 0.64, green: 0.36, blue: 0.78)
        let gSpec = Color(red: 0.86, green: 0.72, blue: 0.96)

        let startX = 10
        let maxSpan = W - 22
        let grownEndX = startX + Int(Double(maxSpan) * (0.22 + 0.78 * progress))

        s.rect(8, 20, W - 16, 1, Color(red: 0.28, green: 0.26, blue: 0.32).opacity(0.45))

        func vineY(at x: Int) -> Int {
            let norm = Double(x - startX) / max(1.0, Double(maxSpan))
            return 21 + Int(sin(norm * .pi * 3.0) * 3.2 + cos(norm * .pi * 6.0) * 1.0)
        }

        s.rect(startX - 3, 21, 5, H - 25, wDark)
        s.rect(startX - 2, 21, 2, H - 25, wMid)
        s.rect(startX - 2, 22, 1, H - 27, wHi)

        for x in startX...grownEndX {
            let y = vineY(at: x)
            let thickness = x < startX + 26 ? 3 : 2
            s.rect(x, y - 1, 1, thickness + 2, wOut)
            s.rect(x, y, 1, thickness, wDark)
            s.p(x, y, wMid)
            if (x % 4) < 2 { s.p(x, y, wHi) }
        }

        func breezeOffset(at x: Int, mass: Double) -> Int {
            let wave = sin(time * 0.95 - Double(x) * 0.055) * 0.65 + sin(time * 1.6 - Double(x) * 0.10) * 0.35
            return Int((wave * (1.4 / mass)).rounded())
        }

        let leafSprite: [String] = [
            "..L..",
            ".LMH.",
            "DMMHL",
            ".DMM.",
            "..D.."
        ]
        let leafPal: [Character: Color] = ["D": lDark, "M": lMid, "H": lHi, "L": lTip]

        let leafCount = 9
        for i in 0..<leafCount {
            let frac = Double(i + 1) / Double(leafCount + 1)
            let lx = startX + Int(Double(maxSpan) * frac)
            guard lx <= grownEndX - 2 else { continue }
            let ly = vineY(at: lx)
            let above = (i % 2 == 0)
            let sway = breezeOffset(at: lx, mass: 0.9)
            let drawY = above ? ly - 6 : ly + 2
            s.sprite(leafSprite, x: lx - 2 + sway, y: drawY, palette: leafPal, flipX: !above, outline: Color(red: 0.06, green: 0.12, blue: 0.09))

            if i % 2 == 0 {
                let tx = lx + 4 + sway
                s.p(tx, ly - 2, lMid)
                s.p(tx + 1, ly - 3, lHi)
                s.p(tx + 2, ly - 2, lMid)
                s.p(tx + 1, ly - 1, lDark)
            }
        }

        let clusterCount = 6
        let ripeClusterSprite: [String] = [
            ".DMDM.",
            "DMHMHD",
            "DSHMHD",
            ".DMHD.",
            "..DHD.",
            "...D.."
        ]
        let youngClusterSprite: [String] = [
            ".DMD.",
            "DMHMD",
            ".DMD.",
            "..D.."
        ]
        let grapePal: [Character: Color] = ["D": gDark, "M": gMid, "H": gHi, "S": gSpec]
        let youngPal: [Character: Color] = ["D": lDark, "M": lMid, "H": lHi]

        for i in 0..<clusterCount {
            let threshold = Double(i) / Double(clusterCount)
            guard progress >= threshold * 0.85 else { continue }
            let frac = 0.12 + Double(i) * (0.76 / Double(clusterCount - 1))
            let gx = startX + Int(Double(maxSpan) * frac)
            guard gx <= grownEndX - 3 else { continue }
            let gy = vineY(at: gx)
            let sway = breezeOffset(at: gx, mass: 1.8)
            let ripeness = (progress - threshold * 0.85) / 0.22

            s.p(gx, gy + 2, wMid)
            s.p(gx + sway / 2, gy + 3, wDark)

            if ripeness >= 0.55 {
                s.sprite(ripeClusterSprite, x: gx - 3 + sway, y: gy + 4, palette: grapePal, outline: Color(red: 0.08, green: 0.05, blue: 0.14))
            } else {
                s.sprite(youngClusterSprite, x: gx - 2 + sway, y: gy + 4, palette: youngPal, outline: Color(red: 0.06, green: 0.12, blue: 0.09))
            }
        }
    }

    // MARK: 3. The Narrow Gate (Matthew 7:14)
    private static func drawNarrowGate(s: PixelStage16, progress: Double, time: Double, isRunning: Bool) {
        let W = Int(s.w)
        let H = Int(s.h)
        let groundY = H - 7
        let gateX = W - 46

        let dawn = progress

        // Transparent pure-black night sky with crescent moon & stars
        let starAlpha = max(0.25, 1.0 - dawn * 0.65)
        let moonX = 34, moonY = 9
        s.pixelDisc(cx: CGFloat(moonX), cy: CGFloat(moonY), rx: 4, ry: 4, color: Color(red: 0.94, green: 0.93, blue: 0.80).opacity(starAlpha))
        s.pixelDisc(cx: CGFloat(moonX + 2), cy: CGFloat(moonY - 1), rx: 3.5, ry: 3.5, color: .black)

        let stars: [(Int, Int)] = [(20, 6), (52, 8), (74, 5), (96, 10), (118, 6), (W - 22, 9)]
        for (i, st) in stars.enumerated() {
            let tw = 0.65 + 0.35 * sin(time * 1.1 + Double(i) * 1.7)
            s.p(st.0, st.1, Color(red: 0.92, green: 0.94, blue: 1.0).opacity(starAlpha * tw))
        }

        let pinePositions: [(x: Int, h: Int)] = [(18, 17), (32, 21), (56, 15), (gateX - 18, 18), (gateX + 22, 20), (W - 14, 16)]
        for (i, pine) in pinePositions.enumerated() {
            let tipSway = Int((sin(time * 0.85 + Double(i) * 1.3) * 0.7).rounded())
            let colDark = Color(red: 0.06, green: 0.13, blue: 0.14)
            let colMid  = Color(red: 0.10, green: 0.21, blue: 0.19)
            for row in 0..<pine.h {
                let halfW = max(0, (row * 5) / max(1, pine.h))
                let shift = row < 4 ? tipSway : 0
                s.rect(pine.x - halfW + shift, groundY - pine.h + row, halfW * 2 + 1, 1, colDark)
                if halfW >= 2 {
                    s.rect(pine.x - halfW + shift + 1, groundY - pine.h + row, halfW, 1, colMid)
                }
            }
        }

        let stOut  = Color(red: 0.10, green: 0.09, blue: 0.14)
        let stDark = Color(red: 0.24, green: 0.23, blue: 0.30)
        let stMid  = Color(red: 0.38, green: 0.37, blue: 0.44)
        let stHi   = Color(red: 0.58, green: 0.56, blue: 0.62)

        let gateGlow = 0.32 + 0.68 * dawn
        s.pixelDisc(cx: CGFloat(gateX), cy: CGFloat(groundY - 12), rx: CGFloat(14 + Int(dawn * 14)), ry: 15, color: Color(red: 1.00, green: 0.82, blue: 0.34).opacity(0.24 * gateGlow), dithered: true)
        s.rect(gateX - 5, groundY - 20, 11, 20, Color(red: 1.00, green: 0.86, blue: 0.44).opacity(0.45 + 0.50 * dawn))
        s.rect(gateX - 3, groundY - 18, 7, 18, Color(red: 1.00, green: 0.96, blue: 0.78).opacity(0.55 + 0.42 * dawn))

        s.rect(gateX - 10, groundY - 24, 5, 24, stOut)
        s.rect(gateX - 9, groundY - 23, 3, 23, stMid)
        s.rect(gateX - 9, groundY - 23, 1, 23, stHi)
        s.rect(gateX + 6, groundY - 24, 5, 24, stOut)
        s.rect(gateX + 7, groundY - 23, 3, 23, stDark)
        s.rect(gateX + 7, groundY - 23, 1, 23, stMid)

        s.rect(gateX - 11, groundY - 26, 23, 3, stOut)
        s.rect(gateX - 10, groundY - 25, 21, 2, stMid)
        s.rect(gateX - 9, groundY - 25, 16, 1, stHi)
        s.rect(gateX - 2, groundY - 27, 5, 4, stHi)
        s.rect(gateX - 1, groundY - 26, 3, 2, Color(red: 0.85, green: 0.78, blue: 0.58))

        for sy in stride(from: groundY - 20, to: groundY, by: 5) {
            s.rect(gateX - 9, sy, 3, 1, stOut)
            s.rect(gateX + 7, sy, 3, 1, stOut)
        }

        s.rect(0, groundY, W, H - groundY, Color(red: 0.12, green: 0.15, blue: 0.14))
        s.rect(0, groundY, W, 3, Color(red: 0.24, green: 0.23, blue: 0.27))
        for cx in stride(from: 4, to: W, by: 7) {
            let lit = cx > gateX - 28 ? 0.16 * dawn : 0.0
            s.rect(cx, groundY, 5, 2, Color(red: 0.34 + lit, green: 0.32 + lit * 0.8, blue: 0.36))
            s.p(cx + 1, groundY, Color(red: 0.48 + lit, green: 0.46 + lit * 0.8, blue: 0.48))
        }

        s.rect(gateX - 10, groundY, 20, 2, Color(red: 1.00, green: 0.86, blue: 0.44).opacity(0.32 * gateGlow))

        let startPilgrimX = 28
        let endPilgrimX = gateX - 20
        let pilgrimX = startPilgrimX + Int(Double(endPilgrimX - startPilgrimX) * progress)
        let breathe = (isRunning && sin(time * 1.4) > 0.72) ? 1 : 0
        let pilgrimTopY = groundY - 21 + breathe

        s.rect(pilgrimX + 2, groundY, 10, 2, Color.black.opacity(0.50))

        let pilgrimRows: [String] = [
            "....hHHh........",
            "...hHHHHh.......",
            "...hHSSSh.......",
            "...hHSESh.......",
            "....hSBSh.......",
            "...cCCCCCc......",
            "..cCCCTCCCc.....",
            "..cC.TTT.CCc....",
            "..cW.TTT..CS....",
            "..SW.TKT..S.....",
            "..cW.TTT........",
            "..cW.tTTt.......",
            "...W.tTTt.......",
            "...W.tTTt.......",
            "...W.tTt........",
            "...W.t.t........",
            "...W.t.t........",
            "...W.L.L........",
            "...WLL.LL.......",
            "...W............",
            "...W............"
        ]

        let pilgrimPal: [Character: Color] = [
            "H": Color(red: 0.24, green: 0.34, blue: 0.56),
            "h": Color(red: 0.14, green: 0.20, blue: 0.36),
            "S": Color(red: 0.92, green: 0.74, blue: 0.58),
            "s": Color(red: 0.72, green: 0.52, blue: 0.38),
            "E": Color(red: 0.14, green: 0.12, blue: 0.18),
            "B": Color(red: 0.36, green: 0.25, blue: 0.18),
            "C": Color(red: 0.30, green: 0.42, blue: 0.64),
            "c": Color(red: 0.16, green: 0.24, blue: 0.42),
            "T": Color(red: 0.54, green: 0.44, blue: 0.34),
            "t": Color(red: 0.36, green: 0.28, blue: 0.22),
            "K": Color(red: 0.78, green: 0.58, blue: 0.24),
            "W": Color(red: 0.56, green: 0.38, blue: 0.20),
            "L": Color(red: 0.26, green: 0.18, blue: 0.14)
        ]
        s.sprite(pilgrimRows, x: pilgrimX, y: pilgrimTopY, palette: pilgrimPal)

        s.rect(pilgrimX + 3, pilgrimTopY + 3, 1, 5, Color(red: 0.66, green: 0.48, blue: 0.26))
        s.p(pilgrimX + 3, pilgrimTopY + 2, Color(red: 0.88, green: 0.72, blue: 0.38))

        let handX = pilgrimX + 11
        let handY = pilgrimTopY + 9
        let swing = Int((sin(time * 1.8) * 0.9).rounded())
        let lx = handX + swing
        let ly = handY + 2

        let lFlicker = 0.88 + 0.12 * sin(time * 3.9)
        s.pixelDisc(cx: CGFloat(lx), cy: CGFloat(ly + 1), rx: 9, ry: 8, color: Color(red: 1.00, green: 0.72, blue: 0.22).opacity(0.22 * lFlicker), dithered: true)
        s.pixelDisc(cx: CGFloat(lx), cy: CGFloat(ly + 1), rx: 4, ry: 4, color: Color(red: 1.00, green: 0.88, blue: 0.42).opacity(0.32 * lFlicker))

        s.p(handX, handY + 1, Color(red: 0.72, green: 0.56, blue: 0.24))
        s.rect(lx - 1, ly, 3, 1, Color(red: 0.52, green: 0.36, blue: 0.16))
        s.rect(lx - 1, ly + 1, 3, 2, Color(red: 1.00, green: 0.86, blue: 0.34))
        s.p(lx, ly + 1, Color(red: 1.00, green: 0.98, blue: 0.82))
        s.rect(lx - 1, ly + 3, 3, 1, Color(red: 0.44, green: 0.30, blue: 0.14))
    }

    // MARK: 4. The Unrolling Scripture Scroll (Psalm 119)
    private static func drawScriptureScroll(s: PixelStage16, progress: Double, time: Double) {
        let W = Int(s.w)
        let H = Int(s.h)
        let cx = W / 2
        let cy = H / 2

        // Transparent pure-black notch background (no boxy backdrop)

        let minHalfW = 12
        let maxHalfW = max(26, (W - 46) / 2)
        let halfW = minHalfW + Int(Double(maxHalfW - minHalfW) * progress)
        let leftX = cx - halfW
        let rightX = cx + halfW
        let scrollTop = cy - 11
        let scrollH = 22

        s.rect(leftX - 5, scrollTop + scrollH + 1, halfW * 2 + 12, 3, Color.black.opacity(0.55))

        let pBright = Color(red: 0.96, green: 0.90, blue: 0.74)
        let pMid    = Color(red: 0.88, green: 0.80, blue: 0.62)
        let pCurl   = Color(red: 0.70, green: 0.59, blue: 0.42)
        let pShadow = Color(red: 0.48, green: 0.38, blue: 0.26)

        s.rect(leftX, scrollTop, halfW * 2, scrollH, pBright)
        s.rect(leftX + 2, scrollTop + 1, max(0, halfW * 2 - 4), 1, Color(red: 0.84, green: 0.64, blue: 0.22))
        s.rect(leftX + 2, scrollTop + scrollH - 2, max(0, halfW * 2 - 4), 1, Color(red: 0.84, green: 0.64, blue: 0.22))

        s.rect(leftX, scrollTop, 4, scrollH, pMid)
        s.rect(leftX, scrollTop, 2, scrollH, pCurl)
        s.rect(leftX, scrollTop, 1, scrollH, pShadow)

        s.rect(rightX - 4, scrollTop, 4, scrollH, pMid)
        s.rect(rightX - 2, scrollTop, 2, scrollH, pCurl)
        s.rect(rightX - 1, scrollTop, 1, scrollH, pShadow)

        let textLeft = leftX + 6
        let textRight = rightX - 6
        if textRight > textLeft + 6 {
            s.rect(textLeft, scrollTop + 4, 4, 4, Color(red: 0.78, green: 0.18, blue: 0.18))
            s.rect(textLeft + 1, scrollTop + 5, 2, 2, Color(red: 0.98, green: 0.84, blue: 0.34))

            let ink = Color(red: 0.28, green: 0.20, blue: 0.14)
            let lineRows = [scrollTop + 5, scrollTop + 9, scrollTop + 13, scrollTop + 17]
            for (idx, ly) in lineRows.enumerated() {
                let startCol = idx == 0 ? textLeft + 6 : textLeft
                var x = startCol
                var wordIdx = idx * 7
                while x < textRight - 3 {
                    let wordLen = 3 + (wordIdx * 5) % 6
                    let drawLen = min(wordLen, textRight - x)
                    if drawLen >= 2 {
                        s.rect(x, ly, drawLen, 1, ink)
                    }
                    x += wordLen + 2
                    wordIdx += 1
                }
            }
        }

        let wDark = Color(red: 0.26, green: 0.14, blue: 0.09)
        let wMid  = Color(red: 0.46, green: 0.26, blue: 0.15)
        let wHi   = Color(red: 0.68, green: 0.44, blue: 0.24)
        let bHi   = Color(red: 0.96, green: 0.80, blue: 0.34)
        let bDark = Color(red: 0.56, green: 0.38, blue: 0.14)

        for sx in [leftX - 3, rightX] {
            s.rect(sx, scrollTop - 1, 4, scrollH + 2, wDark)
            s.rect(sx + 1, scrollTop - 1, 2, scrollH + 2, wMid)
            s.rect(sx + 1, scrollTop, 1, scrollH, wHi)
            s.rect(sx, scrollTop - 4, 4, 3, bDark)
            s.rect(sx + 1, scrollTop - 5, 2, 2, bHi)
            s.rect(sx, scrollTop + scrollH + 1, 4, 3, bDark)
            s.rect(sx + 1, scrollTop + scrollH + 3, 2, 2, bHi)
        }

        let sealX = leftX + 7
        let sealY = scrollTop + scrollH - 3
        if halfW >= 18 {
            s.rect(sealX - 1, sealY + 2, 2, 5, Color(red: 0.64, green: 0.12, blue: 0.16))
            s.rect(sealX + 1, sealY + 2, 2, 4, Color(red: 0.78, green: 0.18, blue: 0.20))
            s.pixelDisc(cx: CGFloat(sealX), cy: CGFloat(sealY), rx: 2.5, ry: 2.5, color: Color(red: 0.76, green: 0.16, blue: 0.18))
            s.p(sealX - 1, sealY - 1, Color(red: 0.96, green: 0.44, blue: 0.42))
        }

        for i in 0..<6 {
            let phase = Double(i) * 1.37
            let mx = cx - 26 + Int(((time * 1.4 + Double(i) * 11.0).truncatingRemainder(dividingBy: 52.0)))
            let my = 8 + Int((sin(time * 0.65 + phase) * 0.5 + 0.5) * Double(H - 16))
            let alpha = 0.28 + 0.35 * (0.5 + 0.5 * sin(time * 1.2 + phase))
            s.p(mx, my, Color(red: 1.00, green: 0.92, blue: 0.62).opacity(alpha))
        }
    }

    // MARK: 5. Crown of Thorns -> Gold (1 Peter 5:4)
    private static func drawCrownOfThornsToGold(s: PixelStage16, progress: Double, time: Double) {
        let W = Int(s.w)
        let H = Int(s.h)
        let cx = W / 2
        let cy = H / 2 + 2

        // Transparent pure-black notch background (no boxy backdrop)

        let pulse = 0.90 + 0.10 * sin(time * 1.6)
        if progress > 0.08 {
            s.pixelDisc(cx: CGFloat(cx), cy: CGFloat(cy), rx: CGFloat(18 + Int(progress * 26)), ry: CGFloat(12 + Int(progress * 10)), color: Color(red: 0.98, green: 0.76, blue: 0.22).opacity(0.18 * progress * pulse), dithered: true)
            s.pixelDisc(cx: CGFloat(cx), cy: CGFloat(cy), rx: CGFloat(12 + Int(progress * 14)), ry: CGFloat(8 + Int(progress * 6)), color: Color(red: 1.00, green: 0.88, blue: 0.44).opacity(0.20 * progress * pulse))
        }

        s.pixelDisc(cx: CGFloat(cx), cy: CGFloat(cy + 11), rx: 28, ry: 3, color: Color.black.opacity(0.55))

        let rx: Double = 28.0
        let ry: Double = 9.0
        let steps = 72

        for i in 0..<steps {
            let ang = (Double(i) / Double(steps)) * .pi * 2.0
            let bx = cx + Int((cos(ang) * rx).rounded())
            let by = cy + Int((sin(ang) * ry).rounded())

            let distFromTop = abs(sin(ang * 0.5 - .pi * 0.25))
            let isGilded = progress >= distFromTop * 0.92

            let braid = Int((sin(ang * 9.0) * 1.2).rounded())
            if isGilded {
                s.rect(bx - 1, by + braid - 1, 3, 3, Color(red: 0.52, green: 0.34, blue: 0.10))
                s.rect(bx - 1, by + braid - 1, 2, 2, Color(red: 0.96, green: 0.78, blue: 0.26))
                if i % 3 == 0 { s.p(bx, by + braid - 1, Color(red: 1.00, green: 0.96, blue: 0.72)) }
            } else {
                s.rect(bx - 1, by + braid - 1, 3, 3, Color(red: 0.16, green: 0.11, blue: 0.12))
                s.rect(bx - 1, by + braid - 1, 2, 2, Color(red: 0.34, green: 0.23, blue: 0.18))
                if i % 4 == 0 { s.p(bx, by + braid - 1, Color(red: 0.48, green: 0.34, blue: 0.25)) }
            }

            if i % 6 == 0 {
                let tx = bx + Int((cos(ang) * 4.2).rounded())
                let ty = by + Int((sin(ang) * 3.5).rounded()) - 1
                let thornCol = isGilded ? Color(red: 1.00, green: 0.86, blue: 0.38) : Color(red: 0.42, green: 0.28, blue: 0.22)
                s.pixelLine(x0: bx, y0: by, x1: tx, y1: ty, thornCol, thickness: 1)
            }
        }

        let blossomCount = 8
        for b in 0..<blossomCount {
            let threshold = Double(b + 1) / Double(blossomCount + 1)
            guard progress >= threshold * 0.90 else { continue }
            let ang = (Double(b) / Double(blossomCount)) * .pi * 2.0 + 0.35
            let fx = cx + Int((cos(ang) * (rx - 1.0)).rounded())
            let fy = cy + Int((sin(ang) * (ry - 0.5)).rounded())

            s.p(fx - 2, fy + 1, Color(red: 0.26, green: 0.56, blue: 0.28))
            s.p(fx + 2, fy + 1, Color(red: 0.36, green: 0.68, blue: 0.32))
            let petal = Color(red: 0.98, green: 0.96, blue: 0.90)
            s.p(fx, fy - 1, petal)
            s.p(fx, fy + 1, petal)
            s.p(fx - 1, fy, petal)
            s.p(fx + 1, fy, petal)
            s.p(fx, fy, Color(red: 1.00, green: 0.82, blue: 0.24))
        }

        if progress > 0.25 {
            for k in 0..<5 {
                s.drawBuoyancyEmber(
                    originX: CGFloat(cx - 22 + k * 11),
                    originY: CGFloat(cy - 4),
                    maxRise: 16,
                    time: time,
                    seed: Double(k) * 0.21 + 0.1,
                    speed: 0.18
                )
            }
        }
    }
}
