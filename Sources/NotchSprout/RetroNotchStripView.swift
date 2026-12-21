import SwiftUI

enum NotchBarStyle: String, CaseIterable, Identifiable {
    case classic = "Classic"
    case sunrise = "Sunrise"
    case ocean = "Ocean"
    case hearts = "Hearts"
    case cups = "Cups"
    case quest = "Quest"
    case menorah = "Menorah"
    case vine = "Vine"
    case narrowGate = "Gate"
    case scroll = "Scroll"
    case crown = "Crown"
    case david = "David"

    var id: String { rawValue }

    var isCalmChristianDiorama: Bool {
        switch self {
        case .menorah, .vine, .narrowGate, .scroll, .crown:
            return true
        default:
            return false
        }
    }

    var isWideDiorama: Bool {
        self == .david || isCalmChristianDiorama
    }

    var symbol: String {
        switch self {
        case .classic:       return "sparkles"
        case .sunrise:       return "sunrise.fill"
        case .ocean:         return "water.waves"
        case .hearts:        return "heart.fill"
        case .cups:          return "drop.fill"
        case .quest:         return "flag.fill"
        case .menorah:       return "flame.fill"
        case .vine:          return "leaf.fill"
        case .narrowGate:    return "door.left.hand.open"
        case .scroll:        return "scroll.fill"
        case .crown:         return "crown.fill"
        case .david:         return "shield.lefthalf.filled"
        }
    }
}

enum NotchAccentTheme: String, CaseIterable, Identifiable {
    case lime = "Lime"
    case amber = "Amber"
    case cyan = "Cyan"
    case cream = "Cream"
    case rose = "Rose"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .lime:  return Color(red: 0.55, green: 0.91, blue: 0.30)
        case .amber: return Color(red: 0.98, green: 0.76, blue: 0.24)
        case .cyan:  return Color(red: 0.36, green: 0.85, blue: 0.98)
        case .cream: return Color(red: 0.96, green: 0.93, blue: 0.82)
        case .rose:  return Color(red: 0.98, green: 0.44, blue: 0.48)
        }
    }
}

enum TimerFontStyle: String, CaseIterable, Identifiable {
    case pixel = "Pixel"
    case mono = "Mono"
    case rounded = "Rounded"
    case classic = "Classic"

    var id: String { rawValue }
}

enum TimerNumberColor: String, CaseIterable, Identifiable {
    case dynamic = "Dynamic"
    case white = "White"
    case lime = "Lime"
    case amber = "Amber"
    case cyan = "Cyan"
    case cream = "Cream"

    var id: String { rawValue }

    var fixedColor: Color? {
        switch self {
        case .dynamic: return nil
        case .white:   return .white
        case .lime:    return Color(red: 0.55, green: 0.91, blue: 0.30)
        case .amber:   return Color(red: 1.00, green: 0.78, blue: 0.24)
        case .cyan:    return Color(red: 0.38, green: 0.88, blue: 1.00)
        case .cream:   return Color(red: 0.97, green: 0.93, blue: 0.80)
        }
    }

    var swatchColor: Color {
        fixedColor ?? Color(red: 1.0, green: 0.86, blue: 0.24)
    }
}

enum NotchScreenPosition: String, CaseIterable, Identifiable {
    case topCenter = "Top Notch"
    case topLeft = "Top Left"
    case topRight = "Top Right"
    case bottomCenter = "Bottom"
    case bottomLeft = "Bottom Left"
    case bottomRight = "Bottom Right"

    var id: String { rawValue }
}

enum NotchIntroAnimation: Int, CaseIterable {
    case spaceshipWarp = 0
    case synthwaveCar = 1
    case shootingComet = 2
    case pixelPhoenix = 3
    case neonLightning = 4
    case pixelSunrise = 5
}

enum NotchMotivationPhase: Equatable {
    case hidden
    case spaceshipBeam
    case typing
    case slidingOut
}

struct NotchMotivationBannerView: View {
    var viewModel: TimerViewModel

    var body: some View {
        let phase = viewModel.motivationPhase
        let typed = String(viewModel.motivationFullText.prefix(viewModel.motivationTypedCount))

        ZStack {
            if phase == .spaceshipBeam {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    let t = context.date.timeIntervalSinceReferenceDate - viewModel.motivationPhaseStartedAt
                    let p = max(0.0, min(1.0, t / 1.35))

                    Canvas { ctx, size in
                        switch viewModel.motivationIntroStyle {
                        case .spaceshipWarp:
                            drawSpaceshipWarp(ctx: ctx, size: size, t: t, p: p)
                        case .synthwaveCar:
                            drawSynthwaveCar(ctx: ctx, size: size, t: t, p: p)
                        case .shootingComet:
                            drawShootingComet(ctx: ctx, size: size, t: t, p: p)
                        case .pixelPhoenix:
                            drawPixelPhoenix(ctx: ctx, size: size, t: t, p: p)
                        case .neonLightning:
                            drawNeonLightning(ctx: ctx, size: size, t: t, p: p)
                        case .pixelSunrise:
                            drawPixelSunrise(ctx: ctx, size: size, t: t, p: p)
                        }
                    }
                }
                .transition(.opacity)
            } else if phase == .typing || phase == .slidingOut {
                HStack(spacing: 6) {
                    Image(systemName: introBadgeIcon(viewModel.motivationIntroStyle))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.28))

                    HStack(spacing: 1) {
                        Text(typed)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.97, green: 0.94, blue: 0.84))
                            .lineLimit(1)
                            .tracking(0.8)

                        if viewModel.motivationTypedCount < viewModel.motivationFullText.count {
                            Text("|")
                                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                                .foregroundStyle(Color(red: 1.0, green: 0.24, blue: 0.24))
                                .opacity(viewModel.motivationCursorOn ? 1.0 : 0.0)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .offset(x: phase == .slidingOut ? 280 : 0)
                .opacity(phase == .slidingOut ? 0.0 : 1.0)
                .animation(.easeInOut(duration: 0.45), value: phase)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private func introBadgeIcon(_ style: NotchIntroAnimation) -> String {
        switch style {
        case .spaceshipWarp: return "sparkles"
        case .synthwaveCar:  return "car.fill"
        case .shootingComet: return "star.fill"
        case .pixelPhoenix:  return "flame.fill"
        case .neonLightning: return "bolt.fill"
        case .pixelSunrise:  return "sun.horizon.fill"
        }
    }

    private func drawSpaceshipWarp(ctx: GraphicsContext, size: CGSize, t: Double, p: Double) {
        let w = size.width, h = size.height, midY = h * 0.5
        for i in 0..<14 {
            let sx = CGFloat((i * 37 + 13) % max(1, Int(w)))
            let sy = CGFloat((i * 19 + 5) % max(1, Int(h - 4))) + 2
            let twinkle = 0.25 + 0.75 * abs(sin(t * 4.0 + Double(i) * 1.1))
            ctx.fill(Path(CGRect(x: sx, y: sy, width: 1.6, height: 1.6)), with: .color(.white.opacity(twinkle * 0.75)))
        }
        let shipX = -18 + (w + 36) * CGFloat(p)
        let beamStart = max(0, shipX - 95)
        let beamW = max(0, shipX - beamStart)
        if beamW > 2 {
            ctx.fill(
                Path(roundedRect: CGRect(x: beamStart, y: midY - 4.5, width: beamW, height: 9), cornerRadius: 4),
                with: .linearGradient(
                    Gradient(colors: [.clear, Color(red: 0.36, green: 0.85, blue: 0.98).opacity(0.45), Color(red: 1.0, green: 0.86, blue: 0.32).opacity(0.85)]),
                    startPoint: CGPoint(x: beamStart, y: midY), endPoint: CGPoint(x: shipX, y: midY)
                )
            )
        }
        ctx.fill(Path(CGRect(x: shipX - 7, y: midY - 2, width: 5, height: 4)), with: .color(Color(red: 1.0, green: 0.45, blue: 0.18)))
        ctx.fill(Path(CGRect(x: shipX - 2, y: midY - 6, width: 7, height: 3)), with: .color(Color(red: 0.85, green: 0.26, blue: 0.24)))
        ctx.fill(Path(CGRect(x: shipX - 2, y: midY + 3, width: 7, height: 3)), with: .color(Color(red: 0.85, green: 0.26, blue: 0.24)))
        ctx.fill(Path(CGRect(x: shipX - 2, y: midY - 3, width: 13, height: 6)), with: .color(Color(red: 0.95, green: 0.95, blue: 0.92)))
        ctx.fill(Path(CGRect(x: shipX + 11, y: midY - 1.5, width: 4, height: 3)), with: .color(Color(red: 0.98, green: 0.82, blue: 0.28)))
        ctx.fill(Path(CGRect(x: shipX + 4, y: midY - 1.5, width: 4, height: 3)), with: .color(Color(red: 0.36, green: 0.88, blue: 1.0)))
    }

    private func drawSynthwaveCar(ctx: GraphicsContext, size: CGSize, t: Double, p: Double) {
        let w = size.width, h = size.height, roadY = h * 0.76
        ctx.fill(Path(CGRect(x: 0, y: roadY, width: w, height: 1.2)), with: .color(Color(red: 0.55, green: 0.25, blue: 0.85).opacity(0.65)))
        let dashShift = CGFloat((t * 140).truncatingRemainder(dividingBy: 26))
        for x in stride(from: -dashShift, through: w, by: 26) {
            ctx.fill(Path(CGRect(x: x, y: roadY + 3, width: 12, height: 1.5)), with: .color(Color(red: 0.36, green: 0.85, blue: 0.98).opacity(0.55)))
        }
        let carX = -24 + (w + 48) * CGFloat(p)
        let trailStart = max(0, carX - 75)
        ctx.fill(
            Path(CGRect(x: trailStart, y: roadY - 5, width: max(0, carX - trailStart), height: 2.5)),
            with: .linearGradient(Gradient(colors: [.clear, Color(red: 1.0, green: 0.20, blue: 0.32).opacity(0.85)]), startPoint: CGPoint(x: trailStart, y: roadY), endPoint: CGPoint(x: carX, y: roadY))
        )
        var cone = Path()
        cone.move(to: CGPoint(x: carX + 19, y: roadY - 5))
        cone.addLine(to: CGPoint(x: carX + 44, y: roadY - 10))
        cone.addLine(to: CGPoint(x: carX + 44, y: roadY))
        cone.closeSubpath()
        ctx.fill(cone, with: .color(Color(red: 1.0, green: 0.94, blue: 0.65).opacity(0.35)))
        ctx.fill(Path(CGRect(x: carX, y: roadY - 7, width: 20, height: 5)), with: .color(Color(red: 0.96, green: 0.26, blue: 0.48)))
        ctx.fill(Path(CGRect(x: carX + 4, y: roadY - 11, width: 10, height: 4)), with: .color(Color(red: 0.36, green: 0.88, blue: 1.0)))
        ctx.fill(Path(CGRect(x: carX + 2.5, y: roadY - 3, width: 4, height: 4)), with: .color(.white.opacity(0.85)))
        ctx.fill(Path(CGRect(x: carX + 13.5, y: roadY - 3, width: 4, height: 4)), with: .color(.white.opacity(0.85)))
    }

    private func drawShootingComet(ctx: GraphicsContext, size: CGSize, t: Double, p: Double) {
        let w = size.width, h = size.height
        for i in 0..<18 {
            let sx = CGFloat((i * 29 + 7) % max(1, Int(w)))
            let sy = CGFloat((i * 17 + 3) % max(1, Int(h - 4))) + 2
            ctx.fill(Path(CGRect(x: sx, y: sy, width: 1.4, height: 1.4)), with: .color(.white.opacity(0.45)))
        }
        let cx = -15 + (w + 35) * CGFloat(p)
        let cy = h * 0.25 + (h * 0.45) * CGFloat(p)
        var tail = Path()
        tail.move(to: CGPoint(x: cx, y: cy))
        tail.addLine(to: CGPoint(x: cx - 70, y: cy - 12))
        tail.addLine(to: CGPoint(x: cx - 64, y: cy - 4))
        tail.closeSubpath()
        ctx.fill(tail, with: .linearGradient(Gradient(colors: [Color(red: 1.0, green: 0.90, blue: 0.40), Color(red: 0.36, green: 0.86, blue: 1.0).opacity(0.4), .clear]), startPoint: CGPoint(x: cx, y: cy), endPoint: CGPoint(x: cx - 70, y: cy - 10)))
        ctx.fill(Path(ellipseIn: CGRect(x: cx - 4, y: cy - 4, width: 8, height: 8)), with: .color(.white))
        ctx.fill(Path(ellipseIn: CGRect(x: cx - 6, y: cy - 6, width: 12, height: 12)), with: .color(Color(red: 1.0, green: 0.82, blue: 0.26).opacity(0.45)))
    }

    private func drawPixelPhoenix(ctx: GraphicsContext, size: CGSize, t: Double, p: Double) {
        let w = size.width, h = size.height
        let bx = -16 + (w + 32) * CGFloat(p)
        let flap = sin(t * 18.0)
        let by = h * 0.5 + CGFloat(sin(p * .pi * 2.5)) * 4.0
        for e in 1...6 {
            let ex = bx - CGFloat(e * 10)
            let ey = by + CGFloat(sin(t * 9.0 + Double(e))) * 3.0
            let alpha = max(0, 0.85 - Double(e) * 0.13)
            ctx.fill(Path(CGRect(x: ex, y: ey, width: 3.0, height: 2.2)), with: .color(Color(red: 1.0, green: 0.60, blue: 0.16).opacity(alpha)))
        }
        let wingY = by + (flap > 0 ? -5.5 : 2.5)
        ctx.fill(Path(CGRect(x: bx - 3, y: wingY, width: 8, height: 3.5)), with: .color(Color(red: 1.0, green: 0.80, blue: 0.22)))
        ctx.fill(Path(CGRect(x: bx - 2, y: by - 2, width: 10, height: 4.5)), with: .color(Color(red: 0.98, green: 0.40, blue: 0.18)))
        ctx.fill(Path(CGRect(x: bx + 8, y: by - 1, width: 3.5, height: 2.5)), with: .color(Color(red: 1.0, green: 0.92, blue: 0.45)))
    }

    private func drawNeonLightning(ctx: GraphicsContext, size: CGSize, t: Double, p: Double) {
        let w = size.width, h = size.height, midY = h * 0.5
        let headX = w * CGFloat(min(1.0, p * 1.25))
        var bolt = Path()
        bolt.move(to: CGPoint(x: 8, y: midY))
        let segs = 12
        for i in 1...segs {
            let x = 8 + (headX - 8) * CGFloat(i) / CGFloat(segs)
            let jitter = CGFloat(sin(Double(i) * 2.7 + t * 22.0)) * 7.5
            bolt.addLine(to: CGPoint(x: x, y: midY + jitter))
        }
        ctx.stroke(bolt, with: .color(Color(red: 0.36, green: 0.88, blue: 1.0).opacity(0.45)), lineWidth: 5.5)
        ctx.stroke(bolt, with: .color(Color(red: 0.95, green: 0.98, blue: 1.0)), lineWidth: 2.0)
        ctx.fill(Path(ellipseIn: CGRect(x: headX - 4, y: midY - 4, width: 8, height: 8)), with: .color(Color(red: 1.0, green: 0.88, blue: 0.32)))
    }

    private func drawPixelSunrise(ctx: GraphicsContext, size: CGSize, t: Double, p: Double) {
        let w = size.width, h = size.height, horizonY = h * 0.78
        let sunY = horizonY + 8 - CGFloat(p) * 18
        let sunR: CGFloat = 11
        ctx.fill(
            Path(ellipseIn: CGRect(x: w * 0.5 - sunR, y: sunY - sunR, width: sunR * 2, height: sunR * 2)),
            with: .linearGradient(Gradient(colors: [Color(red: 1.0, green: 0.92, blue: 0.38), Color(red: 1.0, green: 0.36, blue: 0.28)]), startPoint: CGPoint(x: w * 0.5, y: sunY - sunR), endPoint: CGPoint(x: w * 0.5, y: sunY + sunR))
        )
        ctx.fill(Path(CGRect(x: w * 0.5 - sunR, y: sunY + 2, width: sunR * 2, height: 1.5)), with: .color(.black))
        ctx.fill(Path(CGRect(x: w * 0.5 - sunR, y: sunY + 5.5, width: sunR * 2, height: 1.5)), with: .color(.black))
        ctx.fill(Path(CGRect(x: 0, y: horizonY, width: w, height: h - horizonY)), with: .color(.black))
        ctx.fill(Path(CGRect(x: 12, y: horizonY, width: w - 24, height: 1.4)), with: .color(Color(red: 1.0, green: 0.62, blue: 0.28).opacity(0.85)))
    }
}

struct RetroNotchStripView: View {
    let style: NotchBarStyle
    let state: TimerViewModel.State
    let progress: Double

    var body: some View {
        if style.isCalmChristianDiorama {
            ChristianNotchStripCanvas(style: style, state: state, progress: progress)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if style == .david {
            DavidGoliathStripCanvas()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: state != .running)) { context in
                let time = context.date.timeIntervalSinceReferenceDate
                let effectiveProgress: Double = {
                    if state == .finished { return 1.0 }
                    if state == .idle { return 0.60 } // Show a clean 3/5 preview when idle
                    return max(0.0, min(1.0, progress))
                }()

                Canvas { ctx, size in
                    switch style {
                    case .hearts:
                        drawPixelHearts(ctx: ctx, size: size, time: time, progress: effectiveProgress)
                    case .cups:
                        drawPixelCups(ctx: ctx, size: size, time: time, progress: effectiveProgress)
                    case .quest:
                        drawPixelMountainQuest(ctx: ctx, size: size, time: time, progress: effectiveProgress)
                    default:
                        break
                    }
                }
                .frame(width: stripWidth, height: 28)
            }
        }
    }

    private var stripWidth: CGFloat {
        if style.isWideDiorama { return 260 }
        switch style {
        case .classic: return 0
        case .hearts:  return 106
        case .cups:    return 106
        case .quest:   return 124
        default:       return 260
        }
    }

    // MARK: - 1. Retro Pixel Hearts (5-heart RPG progress bar)
    private func drawPixelHearts(ctx: GraphicsContext, size: CGSize, time: Double, progress: Double) {
        // 9x8 classic RPG pixel heart matrix: 1 = border/outline, 2 = fill, 3 = specular highlight
        let heartGrid: [[Int]] = [
            [0, 1, 1, 0, 0, 0, 1, 1, 0],
            [1, 3, 2, 1, 0, 1, 2, 2, 1],
            [1, 3, 2, 2, 1, 2, 2, 2, 1],
            [1, 2, 2, 2, 2, 2, 2, 2, 1],
            [0, 1, 2, 2, 2, 2, 2, 1, 0],
            [0, 0, 1, 2, 2, 2, 1, 0, 0],
            [0, 0, 0, 1, 2, 1, 0, 0, 0],
            [0, 0, 0, 0, 1, 0, 0, 0, 0]
        ]

        let count = 5
        let filledCount = min(count, Int((progress * Double(count)).rounded(.down)))
        let activeIndex = (state == .running && filledCount < count) ? filledCount : -1

        // Subtle pixel vertical divider on the left
        ctx.fill(
            Path(CGRect(x: 1, y: 4, width: 1.5, height: size.height - 8)),
            with: .color(Color(red: 0.95, green: 0.92, blue: 0.80).opacity(0.45))
        )

        let px: CGFloat = 1.85
        let heartW = CGFloat(9) * px
        let heartH = CGFloat(8) * px
        let gap: CGFloat = 2.6
        let startX: CGFloat = 8.0
        let baseY = (size.height - heartH) / 2.0

        for i in 0..<count {
            let isFilled = i < filledCount
            let isActive = i == activeIndex
            let pulse = isActive ? (0.5 + 0.5 * sin(time * 5.2)) : 0.0
            let bobY: CGFloat = isActive ? CGFloat(sin(time * 5.2)) * -0.8 : 0.0
            let ox = startX + CGFloat(i) * (heartW + gap)
            let oy = baseY + bobY

            for r in 0..<heartGrid.count {
                for c in 0..<heartGrid[r].count {
                    let cell = heartGrid[r][c]
                    if cell == 0 { continue }

                    let rect = CGRect(x: ox + CGFloat(c) * px, y: oy + CGFloat(r) * px, width: px, height: px)

                    if isFilled {
                        let color: Color
                        switch cell {
                        case 1: color = Color(red: 0.78, green: 0.22, blue: 0.20)
                        case 3: color = Color(red: 1.00, green: 0.76, blue: 0.72)
                        default: color = Color(red: 0.96, green: 0.36, blue: 0.32)
                        }
                        ctx.fill(Path(rect), with: .color(color))
                    } else if isActive {
                        if cell == 1 {
                            ctx.fill(Path(rect), with: .color(Color(red: 0.98, green: 0.94, blue: 0.82).opacity(0.85)))
                        } else {
                            ctx.fill(Path(rect), with: .color(Color(red: 0.96, green: 0.36, blue: 0.32).opacity(0.28 + pulse * 0.45)))
                        }
                    } else {
                        // Crisp hollow pixel heart outline
                        if cell == 1 {
                            ctx.fill(Path(rect), with: .color(Color(red: 0.95, green: 0.91, blue: 0.78).opacity(0.72)))
                        }
                    }
                }
            }
        }
    }

    // MARK: - 2. Realistic Glass Water Cups (5-glass tumbler progress bar)
    private func drawPixelCups(ctx: GraphicsContext, size: CGSize, time: Double, progress: Double) {
        let count = 5
        let exactFill = progress * Double(count)
        let cupW: CGFloat = 16.0
        let cupH: CGFloat = 21.0
        let gap: CGFloat = 4.8
        let totalW = CGFloat(count) * cupW + CGFloat(count - 1) * gap
        let startX = (size.width - totalW) / 2.0
        let topY = (size.height - cupH) / 2.0

        for i in 0..<count {
            let fillLevel = max(0.0, min(1.0, exactFill - Double(i)))
            let isFilled = fillLevel > 0.04
            let x = startX + CGFloat(i) * (cupW + gap)
            let bottomY = topY + cupH - 0.8
            let glassBaseTop = bottomY - 2.2

            // Tapered drinking glass tumbler silhouette
            var glassPath = Path()
            glassPath.move(to: CGPoint(x: x + 1.0, y: topY + 2.0))
            glassPath.addLine(to: CGPoint(x: x + cupW - 1.0, y: topY + 2.0))
            glassPath.addLine(to: CGPoint(x: x + cupW - 2.8, y: bottomY - 1.2))
            glassPath.addQuadCurve(to: CGPoint(x: x + cupW - 4.0, y: bottomY), control: CGPoint(x: x + cupW - 2.9, y: bottomY))
            glassPath.addLine(to: CGPoint(x: x + 4.0, y: bottomY))
            glassPath.addQuadCurve(to: CGPoint(x: x + 2.8, y: bottomY - 1.2), control: CGPoint(x: x + 2.9, y: bottomY))
            glassPath.closeSubpath()

            // Translucent clear glass wall tint
            ctx.fill(
                glassPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.78, green: 0.92, blue: 1.0).opacity(isFilled ? 0.16 : 0.09),
                        Color.white.opacity(0.04),
                        Color(red: 0.78, green: 0.92, blue: 1.0).opacity(isFilled ? 0.14 : 0.07)
                    ]),
                    startPoint: CGPoint(x: x, y: topY),
                    endPoint: CGPoint(x: x + cupW, y: topY)
                )
            )

            // Inner water + thick glass base refraction
            ctx.drawLayer { sub in
                sub.clip(to: glassPath)

                if isFilled {
                    let fillableH = (glassBaseTop - (topY + 4.2))
                    let waterTop = glassBaseTop - CGFloat(fillLevel) * fillableH
                    let wave = (state == .running && fillLevel < 0.99)
                        ? CGFloat(sin(time * 4.2 + Double(i) * 1.4)) * 0.65
                        : 0.0
                    let surfaceY = waterTop + wave

                    // Deep clear water body
                    let waterRect = CGRect(x: x, y: surfaceY, width: cupW, height: bottomY - surfaceY + 1)
                    sub.fill(
                        Path(waterRect),
                        with: .linearGradient(
                            Gradient(colors: [
                                Color(red: 0.44, green: 0.88, blue: 0.99).opacity(0.88),
                                Color(red: 0.18, green: 0.62, blue: 0.92).opacity(0.94),
                                Color(red: 0.11, green: 0.42, blue: 0.78).opacity(0.96)
                            ]),
                            startPoint: CGPoint(x: x, y: surfaceY),
                            endPoint: CGPoint(x: x, y: glassBaseTop)
                        )
                    )

                    // 3D curved water meniscus surface ellipse
                    let meniscusRect = CGRect(x: x + 1.4, y: surfaceY - 1.1, width: cupW - 2.8, height: 2.2)
                    sub.fill(Path(ellipseIn: meniscusRect), with: .color(Color(red: 0.76, green: 0.96, blue: 1.0).opacity(0.85)))
                    sub.stroke(Path(ellipseIn: meniscusRect), with: .color(.white.opacity(0.70)), lineWidth: 0.6)
                }

                // Thick heavy clear glass base at bottom
                let baseRect = CGRect(x: x + 2.4, y: glassBaseTop, width: cupW - 4.8, height: 2.4)
                sub.fill(
                    Path(roundedRect: baseRect, cornerRadius: 0.8),
                    with: .linearGradient(
                        Gradient(colors: [.white.opacity(isFilled ? 0.38 : 0.22), .white.opacity(0.10)]),
                        startPoint: CGPoint(x: x, y: glassBaseTop),
                        endPoint: CGPoint(x: x, y: bottomY)
                    )
                )
            }

            // Crisp vertical glass specular reflection on left wall
            var leftShine = Path()
            leftShine.move(to: CGPoint(x: x + 3.1, y: topY + 4.4))
            leftShine.addLine(to: CGPoint(x: x + 4.0, y: glassBaseTop - 1.0))
            ctx.stroke(leftShine, with: .color(.white.opacity(isFilled ? 0.58 : 0.28)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))

            // Subtle right-wall glass rim highlight
            var rightShine = Path()
            rightShine.move(to: CGPoint(x: x + cupW - 3.1, y: topY + 5.0))
            rightShine.addLine(to: CGPoint(x: x + cupW - 3.8, y: glassBaseTop - 2.0))
            ctx.stroke(rightShine, with: .color(.white.opacity(isFilled ? 0.28 : 0.14)), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))

            // Glass walls outline
            let outlineColor = isFilled ? Color(red: 0.88, green: 0.96, blue: 1.0).opacity(0.88) : Color.white.opacity(0.45)
            ctx.stroke(glassPath, with: .color(outlineColor), lineWidth: 1.1)

            // 3D elliptical glass top rim opening
            let rimRect = CGRect(x: x + 1.0, y: topY + 0.9, width: cupW - 2.0, height: 2.2)
            ctx.stroke(Path(ellipseIn: rimRect), with: .color(Color.white.opacity(isFilled ? 0.92 : 0.55)), lineWidth: 1.0)
        }
    }

    // MARK: - 3. Retro Pixel Mountain Quest (Hiker walking to snow peak & red flag)
    private func drawPixelMountainQuest(ctx: GraphicsContext, size: CGSize, time: Double, progress: Double) {
        let w = size.width
        let h = size.height
        let groundY = h - 3.5

        // 1. Drifting retro pixel cloud
        let cloudDrift = CGFloat((time * 4.5).truncatingRemainder(dividingBy: Double(w + 24))) - 18
        let cx = state == .running ? cloudDrift : w * 0.24
        ctx.fill(Path(CGRect(x: cx, y: 4.5, width: 12, height: 3)), with: .color(Color(red: 0.62, green: 0.68, blue: 0.74).opacity(0.55)))
        ctx.fill(Path(CGRect(x: cx + 3, y: 2.5, width: 6, height: 2.5)), with: .color(Color(red: 0.78, green: 0.84, blue: 0.90).opacity(0.60)))

        // 2. Distant pixel pine silhouettes on left
        let treeXs: [CGFloat] = [10, 17, 24]
        let treeHs: [CGFloat] = [5, 7, 4.5]
        for idx in 0..<treeXs.count {
            let tx = treeXs[idx]
            let th = treeHs[idx]
            var pine = Path()
            pine.move(to: CGPoint(x: tx, y: groundY - th))
            pine.addLine(to: CGPoint(x: tx + 3.5, y: groundY))
            pine.addLine(to: CGPoint(x: tx - 3.5, y: groundY))
            pine.closeSubpath()
            ctx.fill(pine, with: .color(Color(red: 0.22, green: 0.56, blue: 0.26).opacity(0.85)))
        }

        // 3. Snow-capped pixel mountain on the right
        let peakX = w * 0.72
        let peakY: CGFloat = 3.5
        var mountain = Path()
        mountain.move(to: CGPoint(x: w * 0.46, y: groundY))
        mountain.addLine(to: CGPoint(x: peakX, y: peakY))
        mountain.addLine(to: CGPoint(x: w * 0.96, y: groundY))
        mountain.closeSubpath()
        ctx.fill(
            mountain,
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.34, green: 0.48, blue: 0.62),
                    Color(red: 0.20, green: 0.30, blue: 0.42)
                ]),
                startPoint: CGPoint(x: peakX, y: peakY),
                endPoint: CGPoint(x: peakX, y: groundY)
            )
        )

        // Snow cap
        var snow = Path()
        snow.move(to: CGPoint(x: peakX, y: peakY))
        snow.addLine(to: CGPoint(x: peakX + 9, y: peakY + 6.5))
        snow.addLine(to: CGPoint(x: peakX + 3, y: peakY + 5.2))
        snow.addLine(to: CGPoint(x: peakX - 2, y: peakY + 7.2))
        snow.addLine(to: CGPoint(x: peakX - 8.5, y: peakY + 6.2))
        snow.closeSubpath()
        ctx.fill(snow, with: .color(Color(red: 0.94, green: 0.97, blue: 1.0)))

        // 4. Golden trail path + green grass edge
        ctx.fill(Path(CGRect(x: 4, y: groundY, width: w - 8, height: 2.5)), with: .color(Color(red: 0.94, green: 0.76, blue: 0.24)))
        ctx.fill(Path(CGRect(x: 2, y: groundY + 1.2, width: 6, height: 1.5)), with: .color(Color(red: 0.34, green: 0.72, blue: 0.26)))
        ctx.fill(Path(CGRect(x: w - 18, y: groundY - 0.5, width: 14, height: 1.5)), with: .color(Color(red: 0.34, green: 0.72, blue: 0.26)))

        // 5. Fluttering red pixel flag at the right finish line
        let flagX = w - 12.0
        ctx.fill(Path(CGRect(x: flagX, y: 5.0, width: 1.6, height: groundY - 5.0)), with: .color(Color(red: 0.86, green: 0.66, blue: 0.30)))
        let waveTip = state == .running ? CGFloat(sin(time * 7.5)) * 1.1 : 0.0
        var flag = Path()
        flag.move(to: CGPoint(x: flagX + 1.6, y: 5.5))
        flag.addLine(to: CGPoint(x: flagX + 10.5, y: 8.2 + waveTip))
        flag.addLine(to: CGPoint(x: flagX + 1.6, y: 11.2))
        flag.closeSubpath()
        ctx.fill(flag, with: .color(Color(red: 0.94, green: 0.24, blue: 0.22)))

        // 6. Animated pixel backpacker walking along trail according to progress!
        let minHikerX: CGFloat = 10.0
        let maxHikerX: CGFloat = flagX - 11.0
        let hx = minHikerX + (maxHikerX - minHikerX) * CGFloat(progress)
        let stepPhase = state == .running ? sin(time * 9.0) : 0.0
        let bob: CGFloat = state == .running ? abs(CGFloat(stepPhase)) * -1.0 : 0.0
        let hy = groundY - 12.0 + bob

        // Orange backpack
        ctx.fill(Path(CGRect(x: hx - 2.5, y: hy + 4.0, width: 3.0, height: 5.0)), with: .color(Color(red: 0.96, green: 0.45, blue: 0.14)))
        // Orange cap
        ctx.fill(Path(CGRect(x: hx + 0.5, y: hy, width: 5.0, height: 2.2)), with: .color(Color(red: 0.94, green: 0.38, blue: 0.14)))
        ctx.fill(Path(CGRect(x: hx + 4.0, y: hy + 1.2, width: 2.5, height: 1.0)), with: .color(Color(red: 0.94, green: 0.38, blue: 0.14)))
        // Face
        ctx.fill(Path(CGRect(x: hx + 1.0, y: hy + 2.2, width: 4.0, height: 2.8)), with: .color(Color(red: 1.0, green: 0.86, blue: 0.68)))
        // Eye pixel
        ctx.fill(Path(CGRect(x: hx + 3.8, y: hy + 3.0, width: 1.0, height: 1.0)), with: .color(.black))
        // Jacket / torso
        ctx.fill(Path(CGRect(x: hx + 0.5, y: hy + 5.0, width: 4.5, height: 3.6)), with: .color(Color(red: 0.34, green: 0.72, blue: 0.88)))
        // Animated walking legs
        let strideOffset = CGFloat(stepPhase) * 2.0
        ctx.fill(Path(CGRect(x: hx + 1.0 + strideOffset, y: hy + 8.6, width: 1.8, height: 3.4)), with: .color(Color(red: 0.24, green: 0.46, blue: 0.72)))
        ctx.fill(Path(CGRect(x: hx + 3.2 - strideOffset, y: hy + 8.6, width: 1.8, height: 3.4)), with: .color(Color(red: 0.18, green: 0.36, blue: 0.58)))
        // Boots
        ctx.fill(Path(CGRect(x: hx + 1.0 + strideOffset, y: hy + 11.2, width: 2.2, height: 1.2)), with: .color(Color(red: 0.72, green: 0.42, blue: 0.18)))
        ctx.fill(Path(CGRect(x: hx + 3.2 - strideOffset, y: hy + 11.2, width: 2.2, height: 1.2)), with: .color(Color(red: 0.58, green: 0.32, blue: 0.14)))
    }
}
