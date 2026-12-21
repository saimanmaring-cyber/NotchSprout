import AppKit
import Metal
import MetalKit
import SwiftUI

/// Frameless cinematic burning-matchstick streak hero for the PURE tab.
/// Uses a real 60fps Metal GPU volumetric fluid-fire shader (domain-warped 5-octave FBM + blackbody color)
/// so the flame has genuine soft volumetric edges, curling turbulence, blue pyrolysis rim, rising sparks,
/// and natural unclipped firelight — zero box background, zero border, zero cartoon vector triangles.
/// Zero @State properties — driven purely by PureRecoveryStore.
struct PureMatchstickStreakCard: View {
    var store: PureRecoveryStore
    var animations: NotchAnimationDirector? = nil

    private let ivory = Color(red: 0.96, green: 0.91, blue: 0.83)
    private let taupe = Color(red: 0.62, green: 0.56, blue: 0.49)
    private let amber = Color(red: 1.0, green: 0.64, blue: 0.22)

    var body: some View {
        let milestone = store.currentMilestoneInfo
        let secs = store.secondsSinceLastRelapse
        let days = secs / 86400
        let pct = Int((milestone.progress * 100.0).rounded())
        let goalDays = milestone.nextMilestoneDays
        let masked = store.isPrivacyMasked
        let visualProgress = masked ? 0.12 : milestone.progress
        let burnUnitX = max(0.08, min(0.92, visualProgress))

        ZStack {
            // Soft unclipped ambient firelight wash behind the entire hero (no box, no border)
            if !masked {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    let pulse = 0.86 + 0.14 * sin(t * 7.2) * cos(t * 3.4)
                    let sway = sin(t * 4.5) * 0.010
                    RadialGradient(
                        colors: [
                            Color(red: 1.0, green: 0.46, blue: 0.08).opacity(0.22 * pulse),
                            Color(red: 0.88, green: 0.24, blue: 0.03).opacity(0.08 * pulse),
                            .clear
                        ],
                        center: UnitPoint(x: burnUnitX + sway, y: 0.52),
                        startRadius: 4,
                        endRadius: 150
                    )
                    .allowsHitTesting(false)
                }
            }

            VStack(spacing: 1.5) {
                // Top Row: Center serif counter + top-right Day X of Y capsule
                ZStack {
                    VStack(spacing: 1) {
                        if masked {
                            Text("•• Days")
                                .font(.system(size: 19.5, weight: .bold, design: .serif))
                                .foregroundStyle(ivory)
                        } else if days >= 1 {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                if let animations {
                                    SplitFlapTextView(
                                        text: "\(days)",
                                        slotID: "pureDays",
                                        director: animations,
                                        shouldFlipOnChange: (secs > 0 && secs % 3600 == 0),
                                        font: .system(size: 21.5, weight: .bold, design: .serif),
                                        color: ivory
                                    )
                                } else {
                                    Text("\(days)")
                                        .font(.system(size: 21.5, weight: .bold, design: .serif))
                                        .monospacedDigit()
                                        .foregroundStyle(ivory)
                                }
                                Text(days == 1 ? "Day" : "Days")
                                    .font(.system(size: 11.2, weight: .regular, design: .serif))
                                    .foregroundStyle(taupe)
                            }
                        } else {
                            let clockStr = PureRecoveryStore.formatLiveClock(secs)
                            if let animations {
                                SplitFlapTextView(
                                    text: clockStr,
                                    slotID: "pureCounter",
                                    director: animations,
                                    shouldFlipOnChange: (secs > 0 && secs % 3600 == 0),
                                    font: .system(size: 18.5, weight: .bold, design: .serif),
                                    color: ivory
                                )
                            } else {
                                Text(clockStr)
                                    .font(.system(size: 18.5, weight: .bold, design: .serif))
                                    .monospacedDigit()
                                    .foregroundStyle(ivory)
                            }
                        }

                        HStack(spacing: 6) {
                            Rectangle()
                                .fill(taupe.opacity(0.32))
                                .frame(width: 18, height: 0.6)
                            Text("STREAK")
                                .font(.system(size: 6.7, weight: .semibold, design: .rounded))
                                .tracking(2.4)
                                .foregroundStyle(taupe.opacity(0.85))
                            Rectangle()
                                .fill(taupe.opacity(0.32))
                                .frame(width: 18, height: 0.6)
                        }
                    }

                    HStack {
                        Spacer()
                        HStack(spacing: 3.5) {
                            Image(systemName: "calendar")
                                .font(.system(size: 7.3, weight: .semibold))
                                .foregroundStyle(amber.opacity(0.92))
                            Text(masked ? "Day •• of ••" : "Day \(days) of \(goalDays)")
                                .font(.system(size: 7.5, weight: .medium, design: .rounded))
                                .foregroundStyle(ivory.opacity(0.82))
                        }
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 2.8)
                        .background(Color.white.opacity(0.05), in: Capsule())
                        .overlay(Capsule().stroke(taupe.opacity(0.28), lineWidth: 0.6))
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                }
                .frame(height: 32)

                // Matchstick + Real 60fps Metal GPU Volumetric Fire Layer
                ZStack {
                    MatchstickBodyCanvas(
                        progress: visualProgress,
                        isMasked: masked
                    )

                    if !masked {
                        MetalVolumetricFireView(progress: visualProgress)
                    }
                }
                .frame(height: 54)
                .allowsHitTesting(false)

                // Clean Progress Label + Percentage Row
                HStack(alignment: .firstTextBaseline) {
                    Text("Streak Progress")
                        .font(.system(size: 8.0, weight: .medium, design: .rounded))
                        .foregroundStyle(taupe.opacity(0.92))
                    Spacer()
                    Text(masked ? "••%" : "\(pct)%")
                        .font(.system(size: 10.8, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(ivory)
                }
                .padding(.top, -5)

                // Bottom 3-Stat Strip: Current Streak | Best Streak | Goal
                HStack(spacing: 0) {
                    statCell(
                        icon: "flame",
                        value: masked ? "••:••" : PureRecoveryStore.formatLiveClock(secs),
                        label: "Current Streak"
                    )

                    Rectangle()
                        .fill(taupe.opacity(0.22))
                        .frame(width: 0.6, height: 18)

                    statCell(
                        icon: "trophy",
                        value: masked ? "••" : formatBestLabel(store.longestStreakSeconds),
                        label: "Best Streak"
                    )

                    Rectangle()
                        .fill(taupe.opacity(0.22))
                        .frame(width: 0.6, height: 18)

                    statCell(
                        icon: "target",
                        value: masked ? "••" : (goalDays == 1 ? "1 Day" : "\(goalDays) Days"),
                        label: "Goal"
                    )
                }
                .padding(.top, 1)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
        }
    }

    private func statCell(icon: String, value: String, label: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9.8, weight: .medium))
                .foregroundStyle(taupe.opacity(0.90))
            VStack(alignment: .leading, spacing: 0.5) {
                Text(value)
                    .font(.system(size: 8.6, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ivory.opacity(0.94))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(label)
                    .font(.system(size: 6.8, weight: .regular, design: .rounded))
                    .foregroundStyle(taupe.opacity(0.76))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func formatBestLabel(_ totalSeconds: Int) -> String {
        let days = totalSeconds / 86400
        if days >= 1 {
            return days == 1 ? "1 Day" : "\(days) Days"
        }
        return PureRecoveryStore.formatLiveClock(totalSeconds)
    }
}

// MARK: - High-Detail Wooden & Alligator-Skin Charred Matchstick Body

private struct MatchstickBodyCanvas: View {
    let progress: Double
    let isMasked: Bool

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            guard w > 30, h > 20 else { return }

            let stickH: CGFloat = 9.2
            let stickBottomInset: CGFloat = 7.5
            let stickY: CGFloat = h - stickH - stickBottomInset
            let stickMidY: CGFloat = stickY + stickH * 0.5
            let clampedFrac = CGFloat(max(0.08, min(0.92, progress)))
            let burnX: CGFloat = max(20, min(w - 20, w * clampedFrac))

            // 1. Right Side: Rough Alligator-Skin Charred Carbonized Matchstick
            let charPath = buildCharredStickPath(fromX: max(0, burnX - 5), toX: w, y: stickY, height: stickH)
            ctx.fill(
                charPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.16, green: 0.14, blue: 0.125),
                        Color(red: 0.08, green: 0.072, blue: 0.068),
                        Color(red: 0.03, green: 0.026, blue: 0.024)
                    ]),
                    startPoint: CGPoint(x: burnX, y: stickY),
                    endPoint: CGPoint(x: burnX, y: stickY + stickH)
                )
            )

            // Organic cracked carbon chunks
            let charStart = Int(burnX + 2)
            let charEnd = Int(w - 4)
            if charEnd > charStart {
                var xPos = CGFloat(charStart)
                var idx = 0
                while xPos < CGFloat(charEnd) {
                    let h1 = pseudoRand(idx * 13 + 7)
                    let h2 = pseudoRand(idx * 29 + 3)
                    let h3 = pseudoRand(idx * 41 + 11)
                    let chunkW = CGFloat(3.8 + h1 * 5.2)
                    let chunkH = CGFloat(2.0 + h2 * 3.4)
                    let chunkY = stickY + 0.7 + CGFloat(h3) * max(0.5, stickH - chunkH - 1.4)
                    let chunkRect = CGRect(x: xPos, y: chunkY, width: chunkW, height: chunkH)

                    ctx.fill(
                        Path(roundedRect: chunkRect, cornerRadius: 1.3),
                        with: .linearGradient(
                            Gradient(colors: [
                                Color(red: 0.28, green: 0.25, blue: 0.23).opacity(0.36 + 0.24 * h1),
                                Color(red: 0.045, green: 0.04, blue: 0.038).opacity(0.78)
                            ]),
                            startPoint: CGPoint(x: xPos, y: chunkY),
                            endPoint: CGPoint(x: xPos, y: chunkY + chunkH)
                        )
                    )
                    xPos += chunkW * 0.74 + 1.1
                    idx += 1
                }
            }

            // Warm ember crust fading into the dark char right behind the burn collar
            if !isMasked {
                let emberSpan = min(40, w - burnX)
                if emberSpan > 2 {
                    ctx.drawLayer { layer in
                        layer.clip(to: charPath)
                        let emberRect = CGRect(x: burnX - 4, y: stickY - 1, width: emberSpan + 6, height: stickH + 2)
                        layer.fill(
                            Path(emberRect),
                            with: .linearGradient(
                                Gradient(colors: [
                                    Color(red: 1.0, green: 0.36, blue: 0.04).opacity(0.88),
                                    Color(red: 0.78, green: 0.14, blue: 0.02).opacity(0.45),
                                    Color(red: 0.35, green: 0.04, blue: 0.01).opacity(0.14),
                                    .clear
                                ]),
                                startPoint: CGPoint(x: burnX - 2, y: stickMidY),
                                endPoint: CGPoint(x: burnX + emberSpan, y: stickMidY)
                            )
                        )
                    }
                }
            }

            // 2. Left Side: Cylindrical Golden Pine Matchstick with Wood Grain & Firelit Tip
            let woodEndX = burnX + 3.0
            let woodRect = CGRect(x: 0, y: stickY, width: max(8, woodEndX), height: stickH)
            let woodPath = Path(roundedRect: woodRect, cornerRadius: stickH * 0.38)

            ctx.drawLayer { layer in
                layer.clip(to: woodPath)
                layer.fill(
                    woodPath,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(red: 0.98, green: 0.86, blue: 0.54),
                            Color(red: 0.86, green: 0.58, blue: 0.22),
                            Color(red: 0.44, green: 0.22, blue: 0.07)
                        ]),
                        startPoint: CGPoint(x: 0, y: stickY),
                        endPoint: CGPoint(x: 0, y: stickY + stickH)
                    )
                )

                // Subtle wood-grain fibers
                for g in 0..<4 {
                    let gy = stickY + 1.5 + CGFloat(g) * 2.1
                    var grain = Path()
                    grain.move(to: CGPoint(x: 2, y: gy))
                    grain.addLine(to: CGPoint(x: max(4, woodEndX - 5), y: gy + (g % 2 == 0 ? 0.5 : -0.4)))
                    layer.stroke(
                        grain,
                        with: .color(Color(red: 0.36, green: 0.18, blue: 0.04).opacity(0.25)),
                        lineWidth: 0.55
                    )
                }

                // Warm firelight illuminating the wood approaching the flame + dark scorch right at burnX
                let glowW = min(woodEndX, 46)
                layer.fill(
                    Path(CGRect(x: woodEndX - glowW, y: stickY, width: glowW, height: stickH)),
                    with: .linearGradient(
                        Gradient(colors: [
                            .clear,
                            Color(red: 1.0, green: 0.68, blue: 0.14).opacity(0.45),
                            Color(red: 1.0, green: 0.84, blue: 0.32).opacity(0.82),
                            Color(red: 0.42, green: 0.10, blue: 0.02).opacity(0.92)
                        ]),
                        startPoint: CGPoint(x: woodEndX - glowW, y: stickMidY),
                        endPoint: CGPoint(x: woodEndX, y: stickMidY)
                    )
                )

                // Crisp top wood specular highlight
                var spec = Path()
                spec.move(to: CGPoint(x: 3, y: stickY + 1.0))
                spec.addLine(to: CGPoint(x: max(4, woodEndX - 8), y: stickY + 1.0))
                layer.stroke(spec, with: .color(.white.opacity(0.26)), lineWidth: 0.75)
            }
        }
    }

    private func pseudoRand(_ seed: Int) -> Double {
        let s = sin(Double(seed) * 12.9898 + 78.233) * 43758.5453
        return s - floor(s)
    }

    private func buildCharredStickPath(fromX: CGFloat, toX: CGFloat, y: CGFloat, height: CGFloat) -> Path {
        var p = Path()
        let span = max(1, toX - fromX)
        let steps = max(14, Int(span / 5.5))
        let dx = span / CGFloat(steps)

        p.move(to: CGPoint(x: fromX, y: y + 0.5))
        for i in 1...steps {
            let x = fromX + CGFloat(i) * dx
            let jitter = CGFloat(pseudoRand(i * 19 + 3) - 0.5) * 1.9
            p.addLine(to: CGPoint(x: x, y: y + jitter))
        }
        p.addQuadCurve(
            to: CGPoint(x: toX, y: y + height - 0.5),
            control: CGPoint(x: toX + 1.8, y: y + height * 0.5)
        )
        for i in stride(from: steps - 1, through: 0, by: -1) {
            let x = fromX + CGFloat(i) * dx
            let jitter = CGFloat(pseudoRand(i * 23 + 11) - 0.5) * 1.9
            p.addLine(to: CGPoint(x: x, y: y + height + jitter))
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Real 60fps Metal GPU Volumetric Fluid-Fire Shader

private struct FireUniforms {
    var time: Float
    var progress: Float
    var width: Float
    var height: Float
}

private struct MetalVolumetricFireView: NSViewRepresentable {
    let progress: Double

    func makeCoordinator() -> Coordinator {
        Coordinator(progress: Float(progress))
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = MTLCreateSystemDefaultDevice()
        view.delegate = context.coordinator
        view.preferredFramesPerSecond = 60
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.framebufferOnly = true
        view.colorPixelFormat = .bgra8Unorm
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.wantsLayer = true
        view.layer?.isOpaque = false
        view.layer?.backgroundColor = NSColor.clear.cgColor
        context.coordinator.setupMetal(device: view.device)
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.progress = Float(progress)
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        var progress: Float
        private var commandQueue: MTLCommandQueue?
        private var pipelineState: MTLRenderPipelineState?
        private let startTime = CACurrentMediaTime()

        init(progress: Float) {
            self.progress = progress
        }

        func setupMetal(device: MTLDevice?) {
            guard let device else { return }
            commandQueue = device.makeCommandQueue()
            do {
                let library = try device.makeLibrary(source: Self.metalSource, options: nil)
                guard let vert = library.makeFunction(name: "fireVertex"),
                      let frag = library.makeFunction(name: "fireFragment") else { return }

                let desc = MTLRenderPipelineDescriptor()
                desc.vertexFunction = vert
                desc.fragmentFunction = frag
                desc.colorAttachments[0].pixelFormat = .bgra8Unorm
                desc.colorAttachments[0].isBlendingEnabled = true
                desc.colorAttachments[0].rgbBlendOperation = .add
                desc.colorAttachments[0].alphaBlendOperation = .add
                desc.colorAttachments[0].sourceRGBBlendFactor = .one
                desc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
                desc.colorAttachments[0].sourceAlphaBlendFactor = .one
                desc.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha

                pipelineState = try device.makeRenderPipelineState(descriptor: desc)
            } catch {
                pipelineState = nil
            }
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let pipelineState,
                  let commandQueue,
                  let drawable = view.currentDrawable,
                  let passDesc = view.currentRenderPassDescriptor,
                  let cmdBuf = commandQueue.makeCommandBuffer(),
                  let encoder = cmdBuf.makeRenderCommandEncoder(descriptor: passDesc) else { return }

            let bounds = view.bounds
            var uniforms = FireUniforms(
                time: Float(CACurrentMediaTime() - startTime),
                progress: progress,
                width: max(1.0, Float(bounds.width)),
                height: max(1.0, Float(bounds.height))
            )

            encoder.setRenderPipelineState(pipelineState)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<FireUniforms>.stride, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
            encoder.endEncoding()

            cmdBuf.present(drawable)
            cmdBuf.commit()
        }

        /// Real-time 60fps Volumetric Horizontal Matchstick Fire Fragment Shader:
        /// - Domain-warped 5-octave FBM noise rising with buoyancy turbulence
        /// - Physically-inspired blackbody temperature ramp (deep red -> blazing orange -> golden yellow -> incandescent white core)
        /// - Subtle authentic blue-violet pyrolysis collar hugging the burning wood underside
        /// - Pulsing molten coal fissures along the charred wood
        /// - Rising glowing ember sparks & soft additive firelight bloom (zero hard edges, zero box clipping)
        private static let metalSource = """
        #include <metal_stdlib>
        using namespace metal;

        struct VertexOut {
            float4 position [[position]];
            float2 uv;
        };

        struct FireUniforms {
            float time;
            float progress;
            float width;
            float height;
        };

        vertex VertexOut fireVertex(uint vid [[vertex_id]]) {
            const float2 positions[4] = {
                float2(-1.0, -1.0),
                float2( 1.0, -1.0),
                float2(-1.0,  1.0),
                float2( 1.0,  1.0)
            };
            const float2 uvs[4] = {
                float2(0.0, 0.0),
                float2(1.0, 0.0),
                float2(0.0, 1.0),
                float2(1.0, 1.0)
            };
            VertexOut out;
            out.position = float4(positions[vid], 0.0, 1.0);
            out.uv = uvs[vid];
            return out;
        }

        // Smooth 2D value noise + 5-octave FBM
        float hash21(float2 p) {
            p = fract(p * float2(123.34, 456.21));
            p += dot(p, p + 45.32);
            return fract(p.x * p.y);
        }

        float vnoise(float2 p) {
            float2 i = floor(p);
            float2 f = fract(p);
            float2 u = f * f * (3.0 - 2.0 * f);
            float a = hash21(i);
            float b = hash21(i + float2(1.0, 0.0));
            float c = hash21(i + float2(0.0, 1.0));
            float d = hash21(i + float2(1.0, 1.0));
            return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
        }

        float fbm(float2 p) {
            float val = 0.0;
            float amp = 0.52;
            float2x2 rot = float2x2(0.80, -0.60, 0.60, 0.80);
            for (int i = 0; i < 5; i++) {
                val += amp * vnoise(p);
                p = rot * p * 2.04 + float2(1.7, 9.2);
                amp *= 0.5;
            }
            return val;
        }

        // Physically-inspired blackbody fire palette
        float3 blackbodyFire(float temp) {
            float t = clamp(temp, 0.0, 1.25);
            float3 c0 = float3(0.0, 0.0, 0.0);
            float3 c1 = float3(0.72, 0.08, 0.01);  // Deep crimson soot edge
            float3 c2 = float3(1.00, 0.34, 0.02);  // Blazing fire orange
            float3 c3 = float3(1.00, 0.78, 0.14);  // Luminous golden yellow
            float3 c4 = float3(1.00, 0.98, 0.84);  // Incandescent white-gold core

            float3 col = mix(c0, c1, smoothstep(0.04, 0.24, t));
            col = mix(col, c2, smoothstep(0.22, 0.50, t));
            col = mix(col, c3, smoothstep(0.48, 0.78, t));
            col = mix(col, c4, smoothstep(0.76, 1.06, t));
            return col;
        }

        fragment float4 fireFragment(VertexOut in [[stage_in]],
                                     constant FireUniforms &u [[buffer(0)]]) {
            float t = u.time;
            float w = u.width;
            float h = u.height;

            // Match the exact stick geometry in MatchstickBodyCanvas:
            // stickH = 9.2, stickBottomInset = 7.5 => stickCenterY from bottom = 12.1pt
            float stickCenterY = 12.1;
            float clampedFrac = clamp(u.progress, 0.08, 0.92);
            float burnX = clamp(w * clampedFrac, 20.0, w - 20.0);

            // Local point coordinates centered at the wood-to-char burn collar
            // pos.y > 0 goes UP into the air above the matchstick
            float2 pos = float2(in.uv.x * w - burnX, in.uv.y * h - stickCenterY);

            // Soft vignette fade so the shader can NEVER show a clipped box edge
            float edgeFade = smoothstep(0.0, 10.0, in.uv.x * w)
                           * smoothstep(0.0, 10.0, (1.0 - in.uv.x) * w)
                           * smoothstep(0.0, 4.0, in.uv.y * h)
                           * smoothstep(0.0, 8.0, (1.0 - in.uv.y) * h);

            // 1. Domain-warped turbulent rising gas field
            float2 q = float2(pos.x * 0.085, pos.y * 0.058);
            float n1 = fbm(q - float2(0.0, t * 2.45));
            float2 warp = float2((n1 - 0.5) * 0.95, -t * 3.85);
            float n2 = fbm(q * 1.55 + warp);
            float nFine = vnoise(pos * 0.22 - float2(0.0, t * 7.2));

            // Natural gentle air draft + higher-frequency flicker
            float heightNorm = clamp((pos.y + 5.2) / 38.0, 0.0, 1.5);
            float draft = (sin(t * 2.8) * 2.2 + cos(t * 5.9) * 1.1 - 1.5) * pow(heightNorm, 1.45);
            float curlX = (n2 - 0.5) * (4.2 + 16.5 * pow(heightNorm, 1.25));
            float dx = pos.x - draft - curlX;

            // Horizontal matchstick flame envelope:
            // Wide hugging collar around the stick (-5..+5pt), tapering smoothly into a dancing tongue
            float collarProfile = mix(11.5, 1.6, pow(clamp(heightNorm, 0.0, 1.0), 0.68));
            float widthVar = collarProfile * (0.82 + 0.36 * n1);
            float radial = abs(dx) / max(widthVar, 0.8);

            // Smooth wrap around the underside of the matchstick
            float bottomWrap = smoothstep(-6.8, -1.8, pos.y);

            // Turbulent rising flame tip height modulation
            float tipReach = 0.88 + (n2 - 0.42) * 0.52 + (n1 - 0.48) * 0.28 + (nFine - 0.5) * 0.14;
            float verticalMask = 1.0 - smoothstep(0.18, tipReach, heightNorm);

            // Primary flame temperature field
            float coreShape = (1.0 - smoothstep(0.05, 1.12, radial)) * verticalMask * bottomWrap;
            float temp = coreShape * (0.76 + 0.46 * n2 + 0.16 * nFine) * 1.34;

            // Secondary subtle horizontal flamelet licking along the hot charred collar (+4..+13pt)
            float2 pos2 = pos - float2(7.5, -0.5);
            float h2 = clamp((pos2.y + 4.0) / 18.0, 0.0, 1.4);
            float dx2 = pos2.x - (n1 - 0.5) * (4.0 + 7.0 * h2) - 1.2 * h2;
            float r2 = abs(dx2) / max(mix(6.8, 1.0, pow(clamp(h2, 0.0, 1.0), 0.75)), 0.7);
            float v2 = (1.0 - smoothstep(0.12, 0.78 + (n2 - 0.45) * 0.42, h2)) * smoothstep(-5.5, -1.5, pos2.y);
            float temp2 = (1.0 - smoothstep(0.0, 1.1, r2)) * v2 * (0.68 + 0.45 * n1) * 0.92;

            float totalTemp = max(temp, temp2);

            // Convert temperature to luminous blackbody fire color
            float3 fireCol = blackbodyFire(totalTemp);
            float fireAlpha = smoothstep(0.05, 0.48, totalTemp);

            // 2. Subtle authentic blue-violet pyrolysis collar right at the underside of the burning wood
            float blueDist = length(float2((pos.x + 0.5) / 8.5, (pos.y + 3.6) / 2.6));
            float blueRim = exp(-blueDist * blueDist * 2.2) * (0.65 + 0.35 * nFine);
            float3 blueCol = float3(0.20, 0.42, 1.0) * blueRim * 0.34;

            // 3. Pulsing molten ember veins glowing inside the charred wood right behind burnX
            float3 emberCol = float3(0.0);
            if (pos.x > -2.0 && pos.x < 38.0 && abs(pos.y) < 4.8) {
                float along = clamp(pos.x / 36.0, 0.0, 1.0);
                float stickMask = smoothstep(4.8, 2.2, abs(pos.y)) * smoothstep(-2.0, 1.5, pos.x);
                float crackNoise = fbm(float2(pos.x * 0.42, pos.y * 0.55) + float2(0.0, t * 0.15));
                float cracks = smoothstep(0.50, 0.78, crackNoise);
                float pulse = 0.72 + 0.28 * sin(t * 4.8 + pos.x * 0.22);
                float heat = pow(1.0 - along, 1.65) * stickMask * cracks * pulse;
                emberCol = mix(float3(1.0, 0.20, 0.02), float3(1.0, 0.68, 0.14), clamp(heat * 1.4, 0.0, 1.0)) * heat * 1.25;
            }

            // 4. Rising glowing bokeh sparks drifting upward along curl paths
            float3 sparkCol = float3(0.0);
            for (int i = 0; i < 11; i++) {
                float fi = float(i);
                float speed = 0.36 + fmod(fi * 0.17, 0.34);
                float life = fract(t * speed + fi * 0.237);
                float spread = (hash21(float2(fi, 3.1)) - 0.5) * 28.0;
                float sx = spread * pow(life, 0.85) + sin(t * 3.8 + fi * 2.1) * (2.5 + 3.0 * life) - 1.5 * life;
                float sy = 1.0 + life * 41.0;
                float d = length(pos - float2(sx, sy));
                float radius = mix(1.35, 0.45, life);
                float fade = sin(life * 3.14159) * smoothstep(1.0, 0.82, life);
                float glow = exp(-d * d / max(radius * radius * 0.55, 0.12)) * fade;
                float3 sc = mix(float3(1.0, 0.42, 0.06), float3(1.0, 0.88, 0.36), hash21(float2(fi, 9.7)));
                sparkCol += sc * glow * 0.95;
            }

            // 5. Soft unclipped optical bloom around the flame
            float flicker = 0.88 + 0.12 * sin(t * 9.4) * cos(t * 4.3);
            float2 bloomPos = (pos - float2(draft * 0.35, 7.0)) * float2(0.72, 1.0);
            float bloomDist = length(bloomPos);
            float bloom = exp(-bloomDist * 0.055) * 0.34 * flicker;
            float3 bloomCol = float3(1.0, 0.46, 0.08) * bloom;

            // Combine into premultiplied RGBA (luminous fire glows cleanly over dark background)
            float3 rgb = (fireCol * fireAlpha + blueCol + emberCol + sparkCol + bloomCol) * edgeFade;
            float outAlpha = clamp(max(fireAlpha, max(max(rgb.r, rgb.g), rgb.b) * 0.85) * edgeFade, 0.0, 1.0);
            return float4(rgb, outAlpha);
        }
        """
    }
}
