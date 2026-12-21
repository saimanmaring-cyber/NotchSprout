import AppKit
import SwiftUI

enum RimCompanionKind: String, CaseIterable, Identifiable {
    case cat = "Cat"
    case owl = "Owl"
    case keeper = "Keeper"
    case off = "Off"

    var id: String { rawValue }
}

/// Crisp, expressive 16-bit companion that physically perches ON the curved bottom edge of your notch:
/// - Body sits right on the black bottom lip while front paws & articulated swaying tail dangle visibly over your desktop
/// - High-contrast outline so it pops cleanly on both bright white webpages and dark apps
/// - Eyes smoothly follow your live mouse cursor across the screen
/// - Curls up to nap with floating z · Z during pauses & breaks; hops joyfully on session completion
/// - 100% click-through so it never blocks a single click
struct NotchEdgeCompanionView: View {
    let kind: RimCompanionKind
    let timerState: TimerViewModel.State
    let isBreakMode: Bool
    let environment: LivingNotchEnvironment

    var body: some View {
        if kind != .off {
            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let isSleeping = (timerState == .paused || isBreakMode)
                let isCelebrating = (timerState == .finished)
                let gaze = computeEyeGaze()

                return Canvas { ctx, size in
                    let px: CGFloat = 2.4
                    let cx = size.width * 0.5
                    let rimY: CGFloat = 22.0
                    let hopY: CGFloat = isCelebrating ? -CGFloat(abs(sin(t * 8.5))) * 6.5 : 0.0
                    let breatheY: CGFloat = CGFloat(sin(t * 2.2)) * 0.55

                    let blinkCycle = t.truncatingRemainder(dividingBy: 4.1)
                    let isBlinking = !isSleeping && (blinkCycle > 3.94 && blinkCycle < 4.07)

                    // Subtle contact shadow right where the companion sits on the notch lip
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: cx - 12, y: rimY - 1.5, width: 24, height: 4.5)),
                        with: .color(.black.opacity(0.45))
                    )

                    switch kind {
                    case .cat:
                        drawRimCat(
                            ctx: ctx,
                            px: px,
                            cx: cx,
                            rimY: rimY + hopY + breatheY,
                            t: t,
                            isSleeping: isSleeping,
                            isBlinking: isBlinking,
                            gaze: gaze
                        )
                    case .owl:
                        drawRimOwl(
                            ctx: ctx,
                            px: px,
                            cx: cx,
                            rimY: rimY + hopY + breatheY,
                            t: t,
                            isSleeping: isSleeping,
                            isBlinking: isBlinking,
                            gaze: gaze
                        )
                    case .keeper:
                        drawRimKeeper(
                            ctx: ctx,
                            px: px,
                            cx: cx,
                            rimY: rimY + hopY + breatheY,
                            t: t,
                            isSleeping: isSleeping,
                            isBlinking: isBlinking,
                            gaze: gaze
                        )
                    case .off:
                        break
                    }

                    // Rising soft sleep bubbles when napping
                    if isSleeping {
                        for i in 0..<2 {
                            let phase = (t * 0.48 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1.0)
                            let zx = cx + 10.0 + CGFloat(sin(phase * 4.0 + Double(i))) * 3.2
                            let zy = rimY - 14.0 - CGFloat(phase) * 15.0
                            let alpha = sin(phase * .pi) * 0.92
                            let label = i == 0 ? "z" : "Z"
                            ctx.draw(
                                Text(label)
                                    .font(.system(size: i == 0 ? 8.5 : 10.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.84, green: 0.92, blue: 1.0).opacity(alpha)),
                                at: CGPoint(x: zx, y: zy)
                            )
                        }
                    }

                    // Warm golden celebration sparkles when session finishes
                    if isCelebrating {
                        for i in 0..<5 {
                            let a = t * 4.2 + Double(i) * (.pi * 0.4)
                            let sx = cx + CGFloat(cos(a)) * 16.0
                            let sy = rimY - 9.0 + CGFloat(sin(a)) * 8.0
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: sx - 1.5, y: sy - 1.5, width: 3.0, height: 3.0)),
                                with: .color(Color(red: 1.0, green: 0.88, blue: 0.36).opacity(0.95))
                            )
                        }
                    }
                }
                .frame(width: 64, height: 46)
            }
            .allowsHitTesting(false)
        }
    }

    private func computeEyeGaze() -> (dx: CGFloat, dy: CGFloat) {
        guard let frame = environment.panelFrameProvider?(), frame.width > 10 else {
            return (0, 0)
        }
        let mouse = NSEvent.mouseLocation
        let anchorX = frame.maxX - 40
        let anchorY = frame.maxY - 38
        let dx = max(-1.0, min(1.0, (mouse.x - anchorX) / 260.0))
        let dy = max(-1.0, min(1.0, (anchorY - mouse.y) / 220.0))
        return (dx, dy)
    }

    // MARK: - 1. Rim-Sitting Ginger-Cream Cat (High-contrast silhouette, swaying tail, dangling paws!)
    private func drawRimCat(
        ctx: GraphicsContext,
        px: CGFloat,
        cx: CGFloat,
        rimY: CGFloat,
        t: Double,
        isSleeping: Bool,
        isBlinking: Bool,
        gaze: (dx: CGFloat, dy: CGFloat)
    ) {
        let outline = Color(red: 0.08, green: 0.06, blue: 0.08)
        let furMain = Color(red: 0.97, green: 0.72, blue: 0.40)     // Warm ginger-apricot
        let furLight = Color(red: 1.00, green: 0.94, blue: 0.84)    // Soft cream chest & paws
        let furStripe = Color(red: 0.78, green: 0.44, blue: 0.20)   // Tabby stripes
        let earInner = Color(red: 0.98, green: 0.62, blue: 0.66)
        let eyeGold = Color(red: 0.42, green: 0.96, blue: 0.58)     // Luminous emerald eyes

        func plot(_ gx: CGFloat, _ gy: CGFloat, _ w: CGFloat = 1, _ h: CGFloat = 1, _ color: Color) {
            ctx.fill(
                Path(CGRect(x: (cx + gx * px).rounded(), y: (rimY + gy * px).rounded(), width: w * px + 0.3, height: h * px + 0.3)),
                with: .color(color)
            )
        }

        if isSleeping {
            // Curled sleeping ginger loaf sitting snugly on the notch lip
            plot(-5.5, -4.5, 11, 5.5, outline)
            plot(-4.5, -3.8, 9, 4.2, furMain)
            plot(-2.5, -3.8, 2, 1.4, furStripe)
            plot(1.0, -3.8, 2, 1.4, furStripe)
            plot(-3.5, -1.2, 4, 1.5, furLight)
            // Tucked ears
            plot(-4.5, -5.2, 2, 1.5, outline)
            plot(-4.0, -4.7, 1.2, 1.0, furMain)
            plot(-1.5, -5.2, 2, 1.5, outline)
            plot(-1.0, -4.7, 1.2, 1.0, furMain)
            // Closed happy sleeping eyes
            plot(-3.5, -2.0, 1.4, 0.7, outline)
            plot(-1.0, -2.0, 1.4, 0.7, outline)
            // Curled tail hanging softly over the lip
            let sway = CGFloat(sin(t * 1.4)) * 0.7
            plot(3.5, -0.5, 2.2, 1.8, outline)
            plot(4.0, 0.0, 1.3, 1.1, furMain)
            plot(4.3 + sway * 0.5, 1.0, 1.8, 2.4, outline)
            plot(4.7 + sway * 0.5, 1.3, 1.0, 1.8, furLight)
            return
        }

        // Articulated fluidly swaying tail hanging BELOW the notch rim!
        for seg in 0..<6 {
            let frac = CGFloat(seg) / 5.0
            let sway = CGFloat(sin(t * 2.8 - Double(seg) * 0.55)) * (0.9 + frac * 1.9)
            let tx: CGFloat = 3.8 + frac * 1.5 + sway
            let ty: CGFloat = -0.3 + CGFloat(seg) * 1.15
            plot(tx - 0.35, ty - 0.35, 2.0, 1.9, outline)
            plot(tx, ty, 1.3, 1.25, seg >= 4 ? furLight : (seg % 2 == 0 ? furMain : furStripe))
        }

        // Body outline + warm ginger torso sitting directly on rim
        plot(-4.5, -4.8, 9.0, 5.4, outline)
        plot(-3.8, -4.2, 7.6, 4.4, furMain)
        plot(-2.2, -2.6, 4.4, 2.8, furLight) // Soft cream belly

        // Dangling front paws hanging BELOW the rim with subtle alternate kick
        let leftKick = CGFloat(max(0.0, sin(t * 2.1))) * 0.55
        let rightKick = CGFloat(max(0.0, sin(t * 2.1 + .pi))) * 0.55
        // Left dangling paw
        plot(-3.3, 0.1 + leftKick, 2.5, 3.0, outline)
        plot(-2.8, 0.4 + leftKick, 1.5, 2.2, furLight)
        // Right dangling paw
        plot(0.8, 0.1 + rightKick, 2.5, 3.0, outline)
        plot(1.3, 0.4 + rightKick, 1.5, 2.2, furLight)

        // Head outline + warm round head
        plot(-4.8, -9.2, 9.6, 5.2, outline)
        plot(-4.1, -8.5, 8.2, 4.0, furMain)
        // Forehead tabby stripes
        plot(-0.6, -8.5, 1.2, 1.3, furStripe)
        plot(-2.3, -8.2, 0.9, 1.0, furStripe)
        plot(1.4, -8.2, 0.9, 1.0, furStripe)
        // Cream muzzle
        plot(-1.8, -5.6, 3.6, 1.2, furLight)
        plot(-0.4, -5.8, 0.9, 0.7, earInner) // Cute pink nose

        // Pointed ears with subtle occasional ear twitch
        let twitch: CGFloat = (t.truncatingRemainder(dividingBy: 5.5) > 5.25) ? 0.55 : 0.0
        // Left ear
        plot(-4.6, -11.0 + twitch, 2.8, 2.4, outline)
        plot(-4.0, -10.3 + twitch, 1.6, 1.6, furMain)
        plot(-3.7, -9.8 + twitch, 0.9, 1.0, earInner)
        // Right ear
        plot(1.8, -11.0, 2.8, 2.4, outline)
        plot(2.4, -10.3, 1.6, 1.6, furMain)
        plot(2.7, -9.8, 0.9, 1.0, earInner)

        // Expressive cursor-tracking emerald eyes
        if isBlinking {
            plot(-2.9, -6.6, 2.0, 0.75, outline)
            plot(0.9, -6.6, 2.0, 0.75, outline)
        } else {
            // Eye whites/irises
            plot(-3.0, -7.4, 2.1, 1.9, eyeGold)
            plot(0.9, -7.4, 2.1, 1.9, eyeGold)
            // Pupils shift smoothly toward mouse cursor
            let gx = gaze.dx * 0.55
            let gy = gaze.dy * 0.40
            plot(-2.3 + gx, -6.9 + gy, 0.9, 1.1, outline)
            plot(1.6 + gx, -6.9 + gy, 0.9, 1.1, outline)
            // Tiny white specular glint
            plot(-2.8, -7.3, 0.55, 0.55, .white)
            plot(1.1, -7.3, 0.55, 0.55, .white)
        }
    }

    // MARK: - 2. Rim-Sitting Snowy-Barn Owl
    private func drawRimOwl(
        ctx: GraphicsContext,
        px: CGFloat,
        cx: CGFloat,
        rimY: CGFloat,
        t: Double,
        isSleeping: Bool,
        isBlinking: Bool,
        gaze: (dx: CGFloat, dy: CGFloat)
    ) {
        let outline = Color(red: 0.08, green: 0.07, blue: 0.09)
        let feather = Color(red: 0.78, green: 0.64, blue: 0.50)
        let belly = Color(red: 0.97, green: 0.93, blue: 0.85)
        let wingCol = Color(red: 0.52, green: 0.39, blue: 0.28)
        let beakGold = Color(red: 1.00, green: 0.74, blue: 0.22)
        let eyeAmber = Color(red: 1.00, green: 0.86, blue: 0.32)

        func plot(_ gx: CGFloat, _ gy: CGFloat, _ w: CGFloat = 1, _ h: CGFloat = 1, _ color: Color) {
            ctx.fill(
                Path(CGRect(x: (cx + gx * px).rounded(), y: (rimY + gy * px).rounded(), width: w * px + 0.3, height: h * px + 0.3)),
                with: .color(color)
            )
        }

        // Round perched owl silhouette
        plot(-4.8, -9.2, 9.6, 9.6, outline)
        plot(-4.1, -8.5, 8.2, 8.2, feather)
        // Creamy spotted belly
        plot(-2.6, -4.4, 5.2, 4.1, belly)
        plot(-1.6, -3.4, 0.8, 0.7, wingCol)
        plot(0.8, -3.4, 0.8, 0.7, wingCol)
        plot(-0.4, -2.0, 0.8, 0.7, wingCol)

        // Soft fluttering wings
        let flutter: CGFloat = isSleeping ? 0 : CGFloat(max(0.0, sin(t * 2.4))) * 0.45
        plot(-4.6 - flutter, -5.2, 1.5, 4.4, wingCol)
        plot(3.1 + flutter, -5.2, 1.5, 4.4, wingCol)

        // Ear tufts
        plot(-4.5, -10.6, 2.3, 1.8, outline)
        plot(-3.9, -10.0, 1.3, 1.2, wingCol)
        plot(2.2, -10.6, 2.3, 1.8, outline)
        plot(2.6, -10.0, 1.3, 1.2, wingCol)

        // Cute golden talons gripping & dangling over the notch lip!
        plot(-2.9, 0.1, 2.1, 2.2, outline)
        plot(-2.5, 0.4, 1.3, 1.6, beakGold)
        plot(0.8, 0.1, 2.1, 2.2, outline)
        plot(1.2, 0.4, 1.3, 1.6, beakGold)

        // Golden beak
        plot(-0.6, -5.6, 1.2, 1.2, beakGold)

        // Big expressive owl eyes
        if isSleeping || isBlinking {
            plot(-3.2, -6.8, 2.3, 0.75, outline)
            plot(0.9, -6.8, 2.3, 0.75, outline)
        } else {
            plot(-3.4, -7.8, 2.6, 2.4, eyeAmber)
            plot(0.8, -7.8, 2.6, 2.4, eyeAmber)
            let gx = gaze.dx * 0.55
            let gy = gaze.dy * 0.42
            plot(-2.5 + gx, -7.1 + gy, 1.0, 1.2, outline)
            plot(1.7 + gx, -7.1 + gy, 1.0, 1.2, outline)
            plot(-3.0, -7.5, 0.6, 0.6, .white)
            plot(1.2, -7.5, 0.6, 0.6, .white)
        }
    }

    // MARK: - 3. Rim-Sitting Pixel Lantern Keeper
    private func drawRimKeeper(
        ctx: GraphicsContext,
        px: CGFloat,
        cx: CGFloat,
        rimY: CGFloat,
        t: Double,
        isSleeping: Bool,
        isBlinking: Bool,
        gaze: (dx: CGFloat, dy: CGFloat)
    ) {
        let outline = Color(red: 0.06, green: 0.06, blue: 0.10)
        let cloak = Color(red: 0.24, green: 0.34, blue: 0.62)
        let cloakHi = Color(red: 0.38, green: 0.52, blue: 0.84)
        let scarf = Color(red: 0.94, green: 0.42, blue: 0.30)
        let boot = Color(red: 0.54, green: 0.34, blue: 0.20)
        let eyeGlow = Color(red: 1.00, green: 0.90, blue: 0.48)

        func plot(_ gx: CGFloat, _ gy: CGFloat, _ w: CGFloat = 1, _ h: CGFloat = 1, _ color: Color) {
            ctx.fill(
                Path(CGRect(x: (cx + gx * px).rounded(), y: (rimY + gy * px).rounded(), width: w * px + 0.3, height: h * px + 0.3)),
                with: .color(color)
            )
        }

        // Hooded cloak
        plot(-4.4, -9.8, 8.8, 10.2, outline)
        plot(-3.7, -9.1, 7.4, 8.8, cloak)
        plot(-2.6, -9.1, 5.2, 1.4, cloakHi)
        // Warm scarf
        plot(-3.7, -4.6, 7.4, 1.3, scarf)
        // Dark hood interior
        plot(-2.6, -7.8, 5.2, 2.8, outline)

        // Glowing eyes peeking from beneath the hood
        if isSleeping || isBlinking {
            plot(-1.8, -6.5, 1.2, 0.6, eyeGlow.opacity(0.45))
            plot(0.6, -6.5, 1.2, 0.6, eyeGlow.opacity(0.45))
        } else {
            let gx = gaze.dx * 0.48
            let gy = gaze.dy * 0.32
            plot(-1.8 + gx, -6.9 + gy, 1.2, 1.2, eyeGlow)
            plot(0.6 + gx, -6.9 + gy, 1.2, 1.2, eyeGlow)
        }

        // Dangling boots swinging cheerfully below the notch rim!
        let kickL = isSleeping ? 0 : CGFloat(sin(t * 2.4)) * 0.65
        let kickR = isSleeping ? 0 : CGFloat(sin(t * 2.4 + .pi)) * 0.65
        plot(-3.0, 0.2 + kickL, 2.3, 3.0, outline)
        plot(-2.5, 0.5 + kickL, 1.4, 2.2, boot)
        plot(0.7, 0.2 + kickR, 2.3, 3.0, outline)
        plot(1.2, 0.5 + kickR, 1.4, 2.2, boot)

        // Warm gently swaying golden lantern hanging beside the keeper!
        let sway = CGFloat(sin(t * 2.0)) * 1.0
        let lx = cx + (5.8 + sway) * px
        let ly = rimY + (-2.4) * px
        let pulse = 0.72 + 0.28 * sin(t * 3.6)

        // Warm atmospheric lantern halo
        let glowGrad = Gradient(stops: [
            .init(color: Color(red: 1.00, green: 0.82, blue: 0.34).opacity(0.48 * pulse), location: 0.0),
            .init(color: Color(red: 1.00, green: 0.58, blue: 0.18).opacity(0.14 * pulse), location: 0.55),
            .init(color: .clear, location: 1.0)
        ])
        ctx.fill(
            Path(ellipseIn: CGRect(x: lx - 11, y: ly - 11, width: 22, height: 22)),
            with: .radialGradient(glowGrad, center: CGPoint(x: lx, y: ly), startRadius: 0, endRadius: 11)
        )
        // Lantern frame & bright flame core
        ctx.fill(Path(CGRect(x: lx - 2.6, y: ly - 3.6, width: 5.2, height: 7.2)), with: .color(outline))
        ctx.fill(Path(CGRect(x: lx - 1.5, y: ly - 2.2, width: 3.0, height: 4.4)), with: .color(Color(red: 1.0, green: 0.92, blue: 0.54)))
    }
}
