import AppKit
import SwiftUI

private struct ConfettiPiece: Identifiable {
    let id: Int
    let originX: Double        // 0...1 normalized screen width
    let originY: Double        // starts slightly above top or upper corners
    let vx: Double             // horizontal velocity (pt/s)
    let vy: Double             // initial vertical velocity (pt/s)
    let gravity: Double        // gentle downward terminal speed
    let drag: Double           // air resistance for slow dreamy float
    let swayAmp: Double        // horizontal flutter amplitude
    let swayFreq: Double       // flutter frequency
    let swayPhase: Double
    let spinSpeed: Double      // 2D rotation speed
    let tiltSpeed: Double      // 3D flip speed
    let width: CGFloat
    let height: CGFloat
    let shapeKind: Int         // 0 = thick ribbon, 1 = chunky square, 2 = chunky dot
    let color: Color
    let delay: Double
}

private struct ConfettiOverlayView: View {
    let startTime: Date
    let duration: Double
    let pieces: [ConfettiPiece]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { context in
            let elapsed = max(0, context.date.timeIntervalSince(startTime))
            let fadeDuration = 3.2
            let fadeStart = duration - fadeDuration
            let globalAlpha: Double = elapsed > fadeStart
                ? max(0, 1.0 - (elapsed - fadeStart) / fadeDuration)
                : 1.0

            Canvas { ctx, size in
                guard globalAlpha > 0.005 else { return }

                for p in pieces {
                    let t = elapsed - p.delay
                    guard t >= 0 else { continue }

                    let damped = (1.0 - exp(-p.drag * t)) / max(0.001, p.drag)
                    let baseX = p.originX * size.width + p.vx * damped
                    let swayX = sin(t * p.swayFreq + p.swayPhase) * p.swayAmp * min(1.0, t * 0.75)
                    let x = baseX + swayX

                    let fallVelocity = p.vy * exp(-p.drag * t * 0.75)
                    let y = p.originY * size.height
                        + (p.vy - fallVelocity) / max(0.2, p.drag * 0.75)
                        + p.gravity * t * (1.0 - exp(-0.7 * t))

                    if y > size.height + 80 { continue }

                    let angle = Angle.radians(t * p.spinSpeed + p.swayPhase)
                    let flipScale = max(0.26, abs(cos(t * p.tiltSpeed + p.swayPhase)))
                    let entryAlpha = min(1.0, t / 0.30)

                    ctx.drawLayer { layerCtx in
                        layerCtx.opacity = globalAlpha * entryAlpha
                        layerCtx.translateBy(x: x, y: y)
                        layerCtx.rotate(by: angle)
                        layerCtx.scaleBy(x: 1.0, y: flipScale)

                        let rect = CGRect(
                            x: -p.width / 2,
                            y: -p.height / 2,
                            width: p.width,
                            height: p.height
                        )
                        if p.shapeKind == 2 {
                            layerCtx.fill(Path(ellipseIn: rect), with: .color(p.color))
                        } else {
                            layerCtx.fill(Path(roundedRect: rect, cornerRadius: 3.0), with: .color(p.color))
                        }
                    }
                }
            }
            .ignoresSafeArea()
        }
        .allowsHitTesting(false)
    }
}

@MainActor
final class ConfettiController {
    private var windows: [NSWindow] = []
    private var dismissWorkItem: DispatchWorkItem?

    func trigger(duration: Double = 20.0) {
        dismiss()

        let palette: [Color] = [
            Color(red: 0.20, green: 0.64, blue: 0.22), // Retro Emerald
            Color(red: 0.52, green: 0.86, blue: 0.28), // Pixel Lime
            Color(red: 1.00, green: 0.80, blue: 0.16), // Arcade Gold
            Color(red: 0.97, green: 0.34, blue: 0.32), // Pixel Red
            Color(red: 0.22, green: 0.60, blue: 0.99), // Sky Blue
            Color(red: 0.68, green: 0.42, blue: 0.99), // Retro Violet
            Color(red: 0.16, green: 0.84, blue: 0.76), // Mint Cyan
            Color(red: 1.00, green: 0.56, blue: 0.16), // Warm Orange
            Color(red: 0.99, green: 0.46, blue: 0.74)  // Candy Pink
        ]

        let now = Date()
        let screens = NSScreen.screens.isEmpty ? [NSScreen.main].compactMap { $0 } : NSScreen.screens

        for screen in screens {
            let pieces = makeConfettiPieces(count: 520, palette: palette)
            let view = ConfettiOverlayView(startTime: now, duration: duration, pieces: pieces)
            let hosting = NSHostingView(rootView: view)
            hosting.frame = CGRect(origin: .zero, size: screen.frame.size)

            let win = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            win.isReleasedWhenClosed = false
            win.setFrame(screen.frame, display: true)
            win.isOpaque = false
            win.backgroundColor = .clear
            win.hasShadow = false
            win.ignoresMouseEvents = true
            win.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
            win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            win.contentView = hosting
            win.orderFrontRegardless()
            windows.append(win)
        }

        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor [weak self] in
                self?.dismiss()
            }
        }
        dismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.25, execute: work)
    }

    func dismiss() {
        dismissWorkItem?.cancel()
        dismissWorkItem = nil
        let toDismiss = windows
        windows.removeAll()
        for win in toDismiss {
            win.orderOut(nil)
            win.contentView = nil
        }
    }

    private func makeConfettiPieces(count: Int, palette: [Color]) -> [ConfettiPiece] {
        (0..<count).map { i in
            let mode = i % 4
            let originX: Double
            let originY: Double
            let vx: Double
            let vy: Double
            let delay: Double

            if mode == 0 || mode == 1 {
                // Continuous thick waves drifting from the top across the first 12 seconds
                originX = Double.random(in: 0.01...0.99)
                originY = Double.random(in: -0.14...(-0.02))
                vx = Double.random(in: -48...48)
                vy = Double.random(in: 24...85)
                delay = Double.random(in: 0.0...12.0)
            } else if mode == 2 {
                // Left corner thick burst waves
                originX = Double.random(in: 0.0...0.06)
                originY = Double.random(in: 0.04...0.28)
                vx = Double.random(in: 170...480)
                vy = Double.random(in: -150...50)
                delay = Double.random(in: 0.0...8.5)
            } else {
                // Right corner thick burst waves
                originX = Double.random(in: 0.94...1.0)
                originY = Double.random(in: 0.04...0.28)
                vx = Double.random(in: -480...(-170))
                vy = Double.random(in: -150...50)
                delay = Double.random(in: 0.0...8.5)
            }

            let shapeKind = (i % 6 == 0) ? 2 : ((i % 3 == 0) ? 1 : 0)
            let w: CGFloat
            let h: CGFloat
            switch shapeKind {
            case 2: // Extra chunky dot
                w = CGFloat.random(in: 12...18)
                h = w
            case 1: // Extra chunky square
                w = CGFloat.random(in: 13...20)
                h = CGFloat.random(in: 13...19)
            default: // Extra thick wide ribbon
                w = CGFloat.random(in: 16...28)
                h = CGFloat.random(in: 9.0...15.0)
            }

            return ConfettiPiece(
                id: i,
                originX: originX,
                originY: originY,
                vx: vx,
                vy: vy,
                gravity: Double.random(in: 75...145),
                drag: Double.random(in: 0.95...1.75),
                swayAmp: Double.random(in: 30...74),
                swayFreq: Double.random(in: 1.1...2.6),
                swayPhase: Double.random(in: 0...(Double.pi * 2)),
                spinSpeed: Double.random(in: -2.6...2.6),
                tiltSpeed: Double.random(in: 1.4...3.8),
                width: w,
                height: h,
                shapeKind: shapeKind,
                color: palette[i % palette.count],
                delay: delay
            )
        }
    }
}
