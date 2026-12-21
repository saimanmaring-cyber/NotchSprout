import AppKit
import CoreGraphics
import CoreText
import Foundation

// MARK: - Math & Easing
func clamp(_ x: Double, _ lo: Double = 0, _ hi: Double = 1) -> Double {
    min(hi, max(lo, x))
}
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
    a + (b - a) * t
}
func easeOutCubic(_ t: Double) -> Double {
    let x = clamp(t)
    return 1 - pow(1 - x, 3)
}
func easeInOutCubic(_ t: Double) -> Double {
    let x = clamp(t)
    return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
}
func springOut(_ t: Double) -> Double {
    let x = clamp(t)
    if x == 0 || x == 1 { return x }
    return 1 - exp(-6.5 * x) * cos(8.5 * x) * 0.35 - exp(-7.5 * x) * 0.65
}
func fadeWindow(_ t: Double, start: Double, end: Double, fadeIn: Double = 0.5, fadeOut: Double = 0.5) -> Double {
    if t < start || t > end { return 0 }
    let a = fadeIn > 0 ? easeOutCubic((t - start) / fadeIn) : 1
    let b = fadeOut > 0 ? easeOutCubic((end - t) / fadeOut) : 1
    return min(a, b)
}

// MARK: - Asset Loading & Exact Real Notch Cropping
func loadCGImage(_ path: String) -> CGImage {
    guard let img = NSImage(contentsOfFile: path),
          let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        fatalError("Failed to load image: \(path)")
    }
    return cg
}

/// Crops a captured real NotchSprout PNG to its exact inner notch body (removing any offscreen yellow corner halo)
func cropExact(_ img: CGImage, x: Int, y: Int, w: Int, h: Int) -> CGImage {
    let rect = CGRect(x: x, y: y, width: w, height: h)
    guard let cropped = img.cropping(to: rect) else {
        fatalError("Crop failed for rect \(rect)")
    }
    return cropped
}

/// Draws a rounded-bottom notch clipping path (flat top flush with MacBook bezel, smooth rounded bottom corners)
func notchPath(rect: CGRect, bottomRadius: CGFloat) -> CGPath {
    let p = CGMutablePath()
    let r = min(bottomRadius, rect.width / 2, rect.height / 2)
    // CoreGraphics y-up: top is maxY, bottom is minY
    p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
    p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
    p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + r))
    p.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY),
             tangent2End: CGPoint(x: rect.maxX - r, y: rect.minY), radius: r)
    p.addLine(to: CGPoint(x: rect.minX + r, y: rect.minY))
    p.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY),
             tangent2End: CGPoint(x: rect.minX, y: rect.minY + r), radius: r)
    p.closeSubpath()
    return p
}

func roundedRectPath(rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

// MARK: - Text Drawing (Native SF Pro / SF Mono)
func drawText(
    _ ctx: CGContext,
    _ text: String,
    at center: CGPoint,
    fontSize: CGFloat,
    weight: NSFont.Weight = .bold,
    monospaced: Bool = false,
    color: CGColor,
    alpha: CGFloat = 1.0,
    letterSpacing: CGFloat = -0.5
) {
    guard alpha > 0.005 else { return }
    let font: NSFont = monospaced
        ? NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: weight)
        : NSFont.systemFont(ofSize: fontSize, weight: weight)
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: NSColor(cgColor: color)?.withAlphaComponent(alpha) ?? NSColor.white.withAlphaComponent(alpha),
        .kern: letterSpacing
    ]
    let attrStr = NSAttributedString(string: text, attributes: attrs)
    let line = CTLineCreateWithAttributedString(attrStr)
    let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)

    ctx.saveGState()
    ctx.textMatrix = .identity
    ctx.textPosition = CGPoint(
        x: center.x - bounds.width / 2 - bounds.origin.x,
        y: center.y - bounds.height / 2 - bounds.origin.y
    )
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func drawRadialGlow(_ ctx: CGContext, center: CGPoint, radius: CGFloat, r: CGFloat, g: CGFloat, b: CGFloat, alpha: CGFloat) {
    guard alpha > 0.002 else { return }
    let cs = CGColorSpaceCreateDeviceRGB()
    let colors = [
        CGColor(colorSpace: cs, components: [r, g, b, alpha])!,
        CGColor(colorSpace: cs, components: [r, g, b, alpha * 0.35])!,
        CGColor(colorSpace: cs, components: [r, g, b, 0.0])!
    ] as CFArray
    let locs: [CGFloat] = [0.0, 0.42, 1.0]
    guard let grad = CGGradient(colorsSpace: cs, colors: colors, locations: locs) else { return }
    ctx.saveGState()
    ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    ctx.restoreGState()
}

// MARK: - Clean Real Notch Asset Compositor
struct NotchAssets {
    let collapsed: CGImage      // Exact real collapsed notch pill
    let expandedFocus: CGImage  // Exact real Hardware Deck
    let coachNudge: CGImage     // Exact real Accountability Coach banner
    let breakMode: CGImage      // Exact real Clean Break Guard
    let pureTab: CGImage        // Exact real PURE Streak & 7-Day Trend
    let appIcon: CGImage        // Real NotchSprout AppIcon.icns
}

func loadAssets(baseDir: String) -> NotchAssets {
    let cap = "\(baseDir)/LaunchVideo/captures"
    let rawCollapsed = loadCGImage("\(cap)/01_collapsed_running.png")
    let rawFocus = loadCGImage("\(cap)/02_expanded_focus.png")
    let rawCoach = loadCGImage("\(cap)/03_coach_nudge.png")
    let rawBreak = loadCGImage("\(cap)/04_break_mode.png")
    let rawPure = loadCGImage("\(cap)/06_pure_tab.png")

    // Exact crops inside the clean black notch body (zero offscreen yellow edge halo)
    let collapsed = cropExact(rawCollapsed, x: 44, y: 0, w: 752, h: 84)
    let expandedFocus = cropExact(rawFocus, x: 84, y: 0, w: 1072, h: 834)
    let coachNudge = cropExact(rawCoach, x: 84, y: 0, w: 872, h: 178)
    let breakMode = cropExact(rawBreak, x: 84, y: 0, w: 1072, h: 834)
    let pureTab = cropExact(rawPure, x: 84, y: 0, w: 1072, h: 834)

    let iconImg = NSImage(contentsOfFile: "\(baseDir)/NotchSprout.app/Contents/Resources/AppIcon.icns")!
    let iconRect = CGRect(x: 0, y: 0, width: 512, height: 512)
    let appIcon = iconImg.cgImage(forProposedRect: nil, context: nil, hints: nil)!
    _ = iconRect

    return NotchAssets(
        collapsed: collapsed,
        expandedFocus: expandedFocus,
        coachNudge: coachNudge,
        breakMode: breakMode,
        pureTab: pureTab,
        appIcon: appIcon
    )
}

/// Draws one of the real expanded notch captures with clean rounded-bottom clipping, subtle rim glow,
/// and live animated replacements for the 2 offscreen-unavailable SwiftUI elements (live timer & streak bar).
func drawRealNotchImage(
    _ ctx: CGContext,
    image: CGImage,
    in rect: CGRect,
    bottomRadius: CGFloat,
    rimColor: (CGFloat, CGFloat, CGFloat, CGFloat),
    alpha: CGFloat = 1.0,
    liveTimerText: String? = nil,
    liveTimerColor: CGColor? = nil,
    showAudioBars: Bool = false,
    showPureBar: Bool = false,
    time: Double = 0
) {
    guard alpha > 0.005 else { return }
    let cs = CGColorSpaceCreateDeviceRGB()

    ctx.saveGState()
    ctx.setAlpha(alpha)

    // Soft studio drop shadow behind real notch
    ctx.saveGState()
    let shadowPath = notchPath(rect: rect, bottomRadius: bottomRadius)
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 48,
                  color: CGColor(colorSpace: cs, components: [0, 0, 0, 0.82])!)
    ctx.setFillColor(CGColor(colorSpace: cs, components: [0.02, 0.02, 0.025, 1.0])!)
    ctx.addPath(shadowPath)
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to exact notch silhouette & draw real captured UI
    ctx.saveGState()
    let clipPath = notchPath(rect: rect, bottomRadius: bottomRadius)
    ctx.addPath(clipPath)
    ctx.clip()
    ctx.interpolationQuality = .high
    ctx.draw(image, in: rect)

    // Scale helpers from 1072x834 cropped coordinates (top-down -> CoreGraphics y-up)
    let sx = rect.width / 1072.0
    let sy = rect.height / 834.0

    // Live ticking center timer slot (replaces ImageRenderer offscreen numericText placeholder cleanly)
    if let timerText = liveTimerText, let timerCol = liveTimerColor {
        let patchRect = CGRect(
            x: rect.minX + (570 - 84) * sx,
            y: rect.maxY - 252 * sy,
            width: 206 * sx,
            height: 86 * sy
        )
        ctx.setFillColor(CGColor(colorSpace: cs, components: [0.082, 0.084, 0.090, 1.0])!)
        ctx.addPath(roundedRectPath(rect: patchRect, radius: 10 * sx))
        ctx.fillPath()

        drawText(
            ctx,
            timerText,
            at: CGPoint(x: patchRect.midX, y: patchRect.midY + 2 * sy),
            fontSize: 44 * sx,
            weight: .bold,
            monospaced: true,
            color: timerCol,
            alpha: 1.0,
            letterSpacing: 1.0
        )
    }

    // Subtle live pulsing equalizer bars on the Study Music strip when focusing
    if showAudioBars {
        let barBaseX = rect.minX + (200 - 84) * sx
        let barBaseY = rect.maxY - 378 * sy
        let barW = 10.5 * sx
        let gap = 5.0 * sx
        for i in 0..<7 {
            let wave = 0.25 + 0.75 * abs(sin(time * 4.2 + Double(i) * 0.85))
            let bh = CGFloat(wave) * 28.0 * sy
            let bRect = CGRect(x: barBaseX + CGFloat(i) * (barW + gap), y: barBaseY, width: barW, height: bh)
            ctx.setFillColor(CGColor(colorSpace: cs, components: [0.46, 0.92, 0.58, 0.92])!)
            ctx.addPath(roundedRectPath(rect: bRect, radius: 3 * sx))
            ctx.fillPath()
        }
    }

    // Glowing PURE matchstick streak bar (replaces ImageRenderer offscreen metal/canvas placeholder cleanly)
    if showPureBar {
        let barBox = CGRect(
            x: rect.minX + (116 - 84) * sx,
            y: rect.maxY - 362 * sy,
            width: 1008 * sx,
            height: 114 * sy
        )
        ctx.setFillColor(CGColor(colorSpace: cs, components: [0.055, 0.058, 0.064, 1.0])!)
        ctx.fill(barBox)

        // Draw 18 sleek glowing vertical matchstick capsules (12 lit emerald-mint, 6 unlit)
        let count = 18
        let totalW = barBox.width - 70 * sx
        let step = totalW / CGFloat(count)
        let stickW = step * 0.44
        let stickH = 62 * sy
        let startX = barBox.minX + 35 * sx
        let midY = barBox.midY - 6 * sy
        for i in 0..<count {
            let lit = i < 12
            let pulse = lit ? CGFloat(0.85 + 0.15 * sin(time * 3.0 + Double(i) * 0.4)) : 1.0
            let sRect = CGRect(x: startX + CGFloat(i) * step, y: midY - stickH / 2, width: stickW, height: stickH)
            if lit {
                ctx.setFillColor(CGColor(colorSpace: cs, components: [0.36, 0.90, 0.62, 0.88 * pulse])!)
            } else {
                ctx.setFillColor(CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.09])!)
            }
            ctx.addPath(roundedRectPath(rect: sRect, radius: stickW / 2))
            ctx.fillPath()
        }
    }
    ctx.restoreGState()

    // Crisp rim stroke around notch silhouette
    ctx.setStrokeColor(CGColor(colorSpace: cs, components: [rimColor.0, rimColor.1, rimColor.2, rimColor.3])!)
    ctx.setLineWidth(1.6)
    ctx.addPath(notchPath(rect: rect, bottomRadius: bottomRadius))
    ctx.strokePath()

    ctx.restoreGState()
}

// MARK: - Sleek MacBook Pro Display Frame
func drawMacBookFrame(_ ctx: CGContext, screenRect: CGRect, alpha: CGFloat, accentR: CGFloat, accentG: CGFloat, accentB: CGFloat) {
    guard alpha > 0.005 else { return }
    let cs = CGColorSpaceCreateDeviceRGB()
    ctx.saveGState()
    ctx.setAlpha(alpha)

    // Outer titanium bezel
    let bezelRect = screenRect.insetBy(dx: -12, dy: -12)
    ctx.setFillColor(CGColor(colorSpace: cs, components: [0.09, 0.095, 0.105, 1.0])!)
    ctx.addPath(roundedRectPath(rect: bezelRect, radius: 26))
    ctx.fillPath()
    ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1, 1, 1, 0.14])!)
    ctx.setLineWidth(1.4)
    ctx.addPath(roundedRectPath(rect: bezelRect, radius: 26))
    ctx.strokePath()

    // Inner macOS wallpaper canvas (deep obsidian midnight gradient)
    ctx.saveGState()
    ctx.addPath(roundedRectPath(rect: screenRect, radius: 16))
    ctx.clip()

    let bgColors = [
        CGColor(colorSpace: cs, components: [0.06, 0.075, 0.105, 1.0])!,
        CGColor(colorSpace: cs, components: [0.03, 0.035, 0.05, 1.0])!
    ] as CFArray
    if let g = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0, 1]) {
        ctx.drawLinearGradient(g,
                               start: CGPoint(x: screenRect.midX, y: screenRect.maxY),
                               end: CGPoint(x: screenRect.midX, y: screenRect.minY),
                               options: [])
    }

    // Soft ambient wallpaper orb matching scene mood
    drawRadialGlow(ctx,
                   center: CGPoint(x: screenRect.midX, y: screenRect.maxY - 120),
                   radius: 520,
                   r: accentR, g: accentG, b: accentB, alpha: 0.16)

    // Subtle macOS menu bar strip at top of screen
    let menuBarH: CGFloat = 34
    let menuBarRect = CGRect(x: screenRect.minX, y: screenRect.maxY - menuBarH, width: screenRect.width, height: menuBarH)
    ctx.setFillColor(CGColor(colorSpace: cs, components: [0, 0, 0, 0.36])!)
    ctx.fill(menuBarRect)

    // Minimal menu bar text left & right
    let whiteCol = CGColor(colorSpace: cs, components: [1, 1, 1, 0.65])!
    drawText(ctx, "Finder   File   Edit   View", at: CGPoint(x: screenRect.minX + 128, y: menuBarRect.midY), fontSize: 13, weight: .medium, color: whiteCol, alpha: 0.65, letterSpacing: 0.1)
    drawText(ctx, "Sat Dec 12   9:12 PM", at: CGPoint(x: screenRect.maxX - 96, y: menuBarRect.midY), fontSize: 13, weight: .medium, color: whiteCol, alpha: 0.65, letterSpacing: 0.1)

    ctx.restoreGState()
    ctx.restoreGState()
}

// MARK: - Feature Pill Badge
func drawFeaturePill(_ ctx: CGContext, title: String, center: CGPoint, accent: (CGFloat, CGFloat, CGFloat), alpha: CGFloat) {
    guard alpha > 0.005 else { return }
    let cs = CGColorSpaceCreateDeviceRGB()
    let w: CGFloat = 246
    let h: CGFloat = 46
    let r = CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h)

    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.setFillColor(CGColor(colorSpace: cs, components: [0.09, 0.10, 0.12, 0.92])!)
    ctx.addPath(roundedRectPath(rect: r, radius: 23))
    ctx.fillPath()
    ctx.setStrokeColor(CGColor(colorSpace: cs, components: [accent.0, accent.1, accent.2, 0.45])!)
    ctx.setLineWidth(1.2)
    ctx.addPath(roundedRectPath(rect: r, radius: 23))
    ctx.strokePath()

    // Glowing dot
    let dot = CGRect(x: r.minX + 18, y: r.midY - 4.5, width: 9, height: 9)
    ctx.setFillColor(CGColor(colorSpace: cs, components: [accent.0, accent.1, accent.2, 1.0])!)
    ctx.fillEllipse(in: dot)

    let white = CGColor(colorSpace: cs, components: [0.95, 0.97, 1.0, 1.0])!
    drawText(ctx, title, at: CGPoint(x: r.midX + 10, y: r.midY), fontSize: 16, weight: .semibold, color: white, alpha: 1.0, letterSpacing: -0.2)
    ctx.restoreGState()
}

// MARK: - Main Frame Renderer (1920x1080 @ 60fps, 46.0s)
let baseDir = FileManager.default.currentDirectoryPath
let outVideo = "\(baseDir)/NotchSprout_Launch_Video.mp4"
let width = 1920
let height = 1080
let fps = 60
let duration = 46.0
let totalFrames = Int(duration * Double(fps))

let assets = loadAssets(baseDir: baseDir)
let cs = CGColorSpaceCreateDeviceRGB()
let whiteColor = CGColor(colorSpace: cs, components: [0.98, 0.985, 1.0, 1.0])!
let subColor = CGColor(colorSpace: cs, components: [0.68, 0.72, 0.78, 1.0])!
let limeColor = CGColor(colorSpace: cs, components: [0.55, 0.92, 0.42, 1.0])!
let cyanColor = CGColor(colorSpace: cs, components: [0.42, 0.86, 0.98, 1.0])!
let amberColor = CGColor(colorSpace: cs, components: [1.0, 0.72, 0.28, 1.0])!

// Spawn ffmpeg to encode raw RGBA frames directly to crisp H.264 MP4
let ff = Process()
ff.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/ffmpeg")
ff.arguments = [
    "-y",
    "-f", "rawvideo",
    "-vcodec", "rawvideo",
    "-pix_fmt", "rgba",
    "-s", "\(width)x\(height)",
    "-r", "\(fps)",
    "-i", "-",
    "-c:v", "libx264",
    "-preset", "medium",
    "-crf", "16",
    "-pix_fmt", "yuv420p",
    "-movflags", "+faststart",
    outVideo
]
let pipe = Pipe()
ff.standardInput = pipe
ff.standardError = FileHandle.nullDevice
try ff.run()

let bytesPerRow = width * 4
let frameBytes = bytesPerRow * height
let buffer = UnsafeMutableRawPointer.allocate(byteCount: frameBytes, alignment: 16)
defer { buffer.deallocate() }

guard let ctx = CGContext(
    data: buffer,
    width: width,
    height: height,
    bitsPerComponent: 8,
    bytesPerRow: bytesPerRow,
    space: cs,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("Failed to create CGContext")
}

let fh = pipe.fileHandleForWriting

for frame in 0..<totalFrames {
    let t = Double(frame) / Double(fps)

    // Clear studio obsidian background
    ctx.setFillColor(CGColor(colorSpace: cs, components: [0.025, 0.028, 0.036, 1.0])!)
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

    // Ambient scene spotlight color smoothly transitions across chapters
    var spotR: CGFloat = 0.42, spotG: CGFloat = 0.88, spotB: CGFloat = 0.56
    if t >= 19.2 && t < 27.5 {
        spotR = 1.0; spotG = 0.68; spotB = 0.22 // Warm Coach Amber
    } else if t >= 27.5 && t < 34.5 {
        spotR = 0.36; spotG = 0.82; spotB = 0.98 // Serene Break Cyan
    } else if t >= 34.5 && t < 41.0 {
        spotR = 0.34; spotG = 0.90; spotB = 0.64 // PURE Mint
    }

    drawRadialGlow(ctx, center: CGPoint(x: 960, y: 740), radius: 760, r: spotR, g: spotG, b: spotB, alpha: 0.14)

    // Standard MacBook display frame rect (scenes 1..6)
    let macFade = fadeWindow(t, start: 0.2, end: 41.4, fadeIn: 0.8, fadeOut: 0.7)
    let baseScreen = CGRect(x: 260, y: 215, width: 1400, height: 790)

    // Subtle cinematic zoom on Scene 3 (11.5 - 19.5s)
    var zoom: CGFloat = 1.0
    if t >= 11.5 && t <= 19.5 {
        let zIn = easeInOutCubic((t - 11.5) / 1.0)
        let zOut = t > 18.3 ? (1.0 - easeInOutCubic((t - 18.3) / 1.0)) : 1.0
        zoom = 1.0 + 0.08 * CGFloat(min(zIn, zOut))
    }

    if macFade > 0.005 {
        ctx.saveGState()
        // Zoom anchored near the top notch center
        let anchor = CGPoint(x: 960, y: baseScreen.maxY - 120)
        ctx.translateBy(x: anchor.x, y: anchor.y)
        ctx.scaleBy(x: zoom, y: zoom)
        ctx.translateBy(x: -anchor.x, y: -anchor.y)

        drawMacBookFrame(ctx, screenRect: baseScreen, alpha: CGFloat(macFade), accentR: spotR, accentG: spotG, accentB: spotB)

        let topY = baseScreen.maxY

        // SCENE 1 (0.0 - 5.8s): Empty black notch awakens -> real collapsed NotchSprout pill
        if t < 6.1 {
            let emptyAlpha = t < 2.6 ? fadeWindow(t, start: 0.4, end: 3.1, fadeIn: 0.6, fadeOut: 0.5) : 0.0
            if emptyAlpha > 0.01 {
                let emptyRect = CGRect(x: 960 - 120, y: topY - 40, width: 240, height: 40)
                ctx.saveGState()
                ctx.setAlpha(CGFloat(emptyAlpha))
                ctx.setFillColor(CGColor(colorSpace: cs, components: [0, 0, 0, 1])!)
                ctx.addPath(notchPath(rect: emptyRect, bottomRadius: 14))
                ctx.fillPath()
                ctx.restoreGState()
            }

            let pillAlpha = fadeWindow(t, start: 2.4, end: 6.1, fadeIn: 0.6, fadeOut: 0.35)
            if pillAlpha > 0.01 {
                let pScale = CGFloat(lerp(0.86, 1.0, springOut((t - 2.4) / 0.7)))
                let pw: CGFloat = 460 * pScale
                let ph: CGFloat = 52 * pScale
                let pRect = CGRect(x: 960 - pw / 2, y: topY - ph, width: pw, height: ph)
                drawRadialGlow(ctx, center: CGPoint(x: 960, y: topY - 26), radius: 220, r: 0.48, g: 0.92, b: 0.52, alpha: 0.22 * CGFloat(pillAlpha))
                drawRealNotchImage(ctx, image: assets.collapsed, in: pRect, bottomRadius: 16, rimColor: (1, 1, 1, 0.16), alpha: CGFloat(pillAlpha))
            }
        }

        // SCENES 2 & 3 (5.8 - 19.6s): Real Expanded NotchSprout Hardware Deck with live ticking timer & music equalizer
        if t >= 5.7 && t <= 19.7 {
            let a = fadeWindow(t, start: 5.7, end: 19.7, fadeIn: 0.45, fadeOut: 0.45)
            let pop = springOut((t - 5.7) / 0.75)
            let w: CGFloat = CGFloat(lerp(460, 740, pop))
            let h: CGFloat = CGFloat(lerp(56, 555, pop))
            let nRect = CGRect(x: 960 - w / 2, y: topY - h, width: w, height: h)

            // Live ticking seconds from 18:42 down
            let secsElapsed = Int(max(0, t - 6.0))
            let rem = max(0, 18 * 60 + 42 - secsElapsed)
            let timerStr = String(format: "%02d:%02d", rem / 60, rem % 60)

            drawRealNotchImage(
                ctx,
                image: assets.expandedFocus,
                in: nRect,
                bottomRadius: 26,
                rimColor: (1.0, 1.0, 1.0, 0.15),
                alpha: CGFloat(a),
                liveTimerText: pop > 0.85 ? timerStr : nil,
                liveTimerColor: whiteColor,
                showAudioBars: pop > 0.85 && t >= 12.0,
                time: t
            )
        }

        // SCENE 4 (19.5 - 27.6s): Real Accountability Coach Amber Nudge dropping from the notch
        if t >= 19.4 && t <= 27.6 {
            let a = fadeWindow(t, start: 19.4, end: 27.6, fadeIn: 0.45, fadeOut: 0.45)
            let drop = springOut((t - 19.4) / 0.75)
            let w: CGFloat = 680
            let h: CGFloat = CGFloat(lerp(60, 136, drop))
            let nRect = CGRect(x: 960 - w / 2, y: topY - h, width: w, height: h)
            let pulse = CGFloat(0.65 + 0.25 * sin(t * 4.0))

            drawRadialGlow(ctx, center: CGPoint(x: 960, y: topY - 70), radius: 340, r: 1.0, g: 0.68, b: 0.20, alpha: 0.25 * CGFloat(a))
            drawRealNotchImage(
                ctx,
                image: assets.coachNudge,
                in: nRect,
                bottomRadius: 22,
                rimColor: (1.0, 0.70, 0.24, pulse),
                alpha: CGFloat(a)
            )
        }

        // SCENE 5 (27.4 - 34.6s): Real Clean Break Guard / Memory Lock-In inside expanded notch
        if t >= 27.4 && t <= 34.6 {
            let a = fadeWindow(t, start: 27.4, end: 34.6, fadeIn: 0.45, fadeOut: 0.45)
            let pop = springOut((t - 27.4) / 0.70)
            let w: CGFloat = CGFloat(lerp(640, 740, pop))
            let h: CGFloat = CGFloat(lerp(180, 555, pop))
            let nRect = CGRect(x: 960 - w / 2, y: topY - h, width: w, height: h)

            let bRem = max(0, 4 * 60 + 25 - Int(max(0, t - 27.5)))
            let bStr = String(format: "%02d:%02d", bRem / 60, bRem % 60)

            drawRealNotchImage(
                ctx,
                image: assets.breakMode,
                in: nRect,
                bottomRadius: 26,
                rimColor: (0.40, 0.85, 0.98, 0.35),
                alpha: CGFloat(a),
                liveTimerText: pop > 0.85 ? bStr : nil,
                liveTimerColor: cyanColor,
                time: t
            )
        }

        // SCENE 6 (34.4 - 41.3s): Real PURE Streak & 7-Day Trend inside expanded notch
        if t >= 34.4 && t <= 41.3 {
            let a = fadeWindow(t, start: 34.4, end: 41.3, fadeIn: 0.45, fadeOut: 0.55)
            let slideX = CGFloat(lerp(42, 0, easeOutCubic((t - 34.4) / 0.55)))
            let w: CGFloat = 740
            let h: CGFloat = 555
            let nRect = CGRect(x: 960 - w / 2 + slideX, y: topY - h, width: w, height: h)

            drawRealNotchImage(
                ctx,
                image: assets.pureTab,
                in: nRect,
                bottomRadius: 26,
                rimColor: (0.38, 0.90, 0.62, 0.30),
                alpha: CGFloat(a),
                showPureBar: true,
                time: t
            )
        }

        ctx.restoreGState()
    }

    // Floating Feature Pills during Scene 3 (12.2 - 19.0s)
    if t >= 12.2 && t <= 19.2 {
        let p1 = fadeWindow(t, start: 12.2, end: 19.0, fadeIn: 0.45, fadeOut: 0.45)
        let p2 = fadeWindow(t, start: 13.6, end: 19.0, fadeIn: 0.45, fadeOut: 0.45)
        let p3 = fadeWindow(t, start: 15.0, end: 19.0, fadeIn: 0.45, fadeOut: 0.45)
        drawFeaturePill(ctx, title: "Live Focus Timer", center: CGPoint(x: 245, y: 690), accent: (0.55, 0.92, 0.38), alpha: CGFloat(p1))
        drawFeaturePill(ctx, title: "Built-In Study Music", center: CGPoint(x: 1675, y: 690), accent: (0.42, 0.86, 0.98), alpha: CGFloat(p2))
        drawFeaturePill(ctx, title: "Tactile Hardware Deck", center: CGPoint(x: 245, y: 580), accent: (0.98, 0.70, 0.26), alpha: CGFloat(p3))
    }

    // Kinetic Apple-Keynote Captions at the bottom below the MacBook display
    struct Caption { let start: Double; let end: Double; let title: String; let sub: String; let accent: CGColor }
    let captions: [Caption] = [
        Caption(start: 0.5,  end: 5.6,  title: "Your Mac's notch. Reimagined.",       sub: "Turn unused space into your quietest focus partner.", accent: whiteColor),
        Caption(start: 5.9,  end: 11.4, title: "Meet NotchSprout",                     sub: "One click opens a complete study studio right inside your notch.", accent: limeColor),
        Caption(start: 11.7, end: 19.3, title: "Timer. Layouts. Study Music.",         sub: "Everything you need for deep work — without leaving your screen.", accent: whiteColor),
        Caption(start: 19.6, end: 27.3, title: "Accountability Coach & Shield",        sub: "Spots distracting sites and gently brings you back to your flow.", accent: amberColor),
        Caption(start: 27.6, end: 34.3, title: "Clean Break Guard",                    sub: "Protects your eyes and makes sure every break is real rest.", accent: cyanColor),
        Caption(start: 34.6, end: 40.9, title: "Track Progress. Build Your Streak.",   sub: "Daily focus analytics and PURE streak tracking at a glance.", accent: limeColor)
    ]

    for cap in captions {
        let a = fadeWindow(t, start: cap.start, end: cap.end, fadeIn: 0.45, fadeOut: 0.4)
        if a > 0.005 {
            let rise = CGFloat(lerp(-14, 0, easeOutCubic((t - cap.start) / 0.5)))
            drawText(ctx, cap.title, at: CGPoint(x: 960, y: 126 + rise), fontSize: 44, weight: .bold, color: cap.accent, alpha: CGFloat(a), letterSpacing: -1.0)
            drawText(ctx, cap.sub,   at: CGPoint(x: 960, y: 74 + rise),  fontSize: 22, weight: .regular, color: subColor, alpha: CGFloat(a) * 0.92, letterSpacing: -0.2)
        }
    }

    // SCENE 7 (41.0 - 46.0s): Grand Finale Logo Reveal with Real AppIcon.icns
    if t >= 41.0 {
        let finA = fadeWindow(t, start: 41.0, end: 46.0, fadeIn: 0.7, fadeOut: 0.8)
        let pop = springOut((t - 41.0) / 0.85)
        let iconSize: CGFloat = CGFloat(lerp(150, 196, pop))
        let iconRect = CGRect(x: 960 - iconSize / 2, y: 615 - iconSize / 2, width: iconSize, height: iconSize)

        drawRadialGlow(ctx, center: CGPoint(x: 960, y: 615), radius: 380, r: 0.44, g: 0.90, b: 0.64, alpha: 0.24 * CGFloat(finA))

        ctx.saveGState()
        ctx.setAlpha(CGFloat(finA))
        ctx.interpolationQuality = .high
        ctx.draw(assets.appIcon, in: iconRect)
        ctx.restoreGState()

        let rise = CGFloat(lerp(-16, 0, easeOutCubic((t - 41.3) / 0.6)))
        drawText(ctx, "NotchSprout", at: CGPoint(x: 960, y: 442 + rise), fontSize: 68, weight: .bold, color: whiteColor, alpha: CGFloat(finA), letterSpacing: -1.8)
        drawText(ctx, "Deep focus, right at the top of your screen.", at: CGPoint(x: 960, y: 374 + rise), fontSize: 28, weight: .medium, color: subColor, alpha: CGFloat(finA), letterSpacing: -0.3)
        drawText(ctx, "Built for macOS", at: CGPoint(x: 960, y: 312 + rise), fontSize: 18, weight: .semibold, color: limeColor, alpha: CGFloat(finA) * 0.85, letterSpacing: 1.4)
    }

    let data = Data(bytesNoCopy: buffer, count: frameBytes, deallocator: .none)
    fh.write(data)
}

fh.closeFile()
ff.waitUntilExit()
if ff.terminationStatus == 0 {
    print("SUCCESS: Rendered \(outVideo) (\(totalFrames) frames @ \(fps)fps)")
} else {
    fatalError("FFmpeg exited with code \(ff.terminationStatus)")
}
