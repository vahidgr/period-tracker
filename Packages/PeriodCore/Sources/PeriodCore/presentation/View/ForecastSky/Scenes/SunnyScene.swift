import SwiftUI

/// Sunny day scene: bright sunlight on glass.
/// A sun sits high in the top-right corner with a bloom, a corona that breathes, a slow fan of god rays, a horizontal
/// streak, and lens ghosts along the top and right edges. Specular glints and caustic light sweep across the glass in
/// irregular bursts. Every layer is transparent, and light is held back inside the central text band.
/// Reduce Motion draws one still frame: the sun, bloom, streak, ghosts and veil, with no glints and no ray rotation.
struct SunnyScene: View {
    let palette: ForecastPalette
    /// Non-nil selects the static frame (Always-On): no timeline, no moving glints, rays or corona pulse.
    let frozenAt: Date?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    /// Reduce Motion, or a static frame, stops all motion.
    private var reduceMotion: Bool { systemReduceMotion || frozenAt != nil }
    private let glints: [SunnyGlint]
    private let rays: [SunnyRay]
    private let ghosts: [SunnyFlareGhost]

    /// The layout is fixed by `seed`, so every appearance of the scene looks the same.
    init(palette: ForecastPalette, frozenAt: Date? = nil, seed: UInt64 = 0x53_554E_4E59) {
        self.palette = palette
        self.frozenAt = frozenAt
        glints = SunnyGlintLayout.glints(seed: seed, count: 10)
        rays = SunnyOptics.rays(seed: seed, count: 7)
        ghosts = SunnyFlares.ghosts(seed: seed)
    }

    var body: some View {
        ZStack {
            Canvas { context, size in
                drawStatic(&context, size: size)
            }
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
                Canvas { context, size in
                    let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                    drawMoving(&context, size: size, time: time)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Veil, bloom, sun disc, streak and ghosts. Nothing here depends on time, so it is drawn once per size.
    private func drawStatic(_ context: inout GraphicsContext, size: CGSize) {
        let frame = SunnyFrame(size: size)
        guard !frame.isEmpty else { return }
        let sun = cg(frame.point(SunnyOptics.sunUnit))

        // Veil: a black radial layer that darkens the sky under the text band and fades toward the edges.
        let veil = SunnyLegibility.veilOpacity
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
            Gradient(stops: [
                Gradient.Stop(color: .black.opacity(veil), location: 0),
                Gradient.Stop(color: .black.opacity(veil), location: CGFloat(SunnyLegibility.veilPlateau)),
                Gradient.Stop(color: .black.opacity(0), location: 1),
            ]),
            center: cg(frame.point(SunnyPoint(x: 0.5, y: 0.5))),
            startRadius: 0,
            endRadius: CGFloat(max(frame.width, frame.height))
        ))

        var light = context
        light.blendMode = .plusLighter

        // Bloom and the sun disc.
        let bloom = CGFloat(frame.shorter * SunnyOptics.bloomRadius)
        light.fill(Path(square(around: sun, radius: bloom)), with: .radialGradient(
            stops(SunnyOptics.bloomStops, color: palette.glyph),
            center: sun,
            startRadius: 0,
            endRadius: bloom
        ))
        let disc = CGFloat(frame.shorter * SunnyOptics.discRadius)
        light.fill(circle(sun, disc), with: .radialGradient(
            Gradient(stops: [
                .init(color: .white, location: 0),
                .init(color: palette.glyph, location: 0.55),
                .init(color: palette.glyph.opacity(0), location: 1),
            ]),
            center: sun,
            startRadius: 0,
            endRadius: disc
        ))

        // Anamorphic streak through the sun, fading to nothing toward both edges.
        let thickness = max(1.5, frame.shorter * 0.004)
        let streak = CGRect(x: 0, y: sun.y - CGFloat(thickness) / 2, width: size.width, height: CGFloat(thickness))
        let sunFraction = CGFloat(SunnyOptics.sunUnit.x)
        light.fill(Path(streak), with: .linearGradient(
            Gradient(stops: [
                .init(color: .white.opacity(0), location: 0),
                .init(color: .white.opacity(0.05), location: sunFraction * 0.5),
                .init(color: .white.opacity(0.35), location: sunFraction),
                .init(color: .white.opacity(0.06), location: min(0.98, sunFraction + 0.08)),
                .init(color: .white.opacity(0), location: 1),
            ]),
            startPoint: CGPoint(x: 0, y: sun.y),
            endPoint: CGPoint(x: size.width, y: sun.y)
        ))

        // Lens ghosts with chromatic rims: red on the inside, blue on the outside.
        for ghost in ghosts {
            let alpha = SunnyFlares.alpha(of: ghost)
            guard alpha > 0 else { continue }
            let centre = cg(frame.point(ghost.centre))
            let radius = CGFloat(frame.shorter * ghost.radius)
            light.fill(circle(centre, radius), with: .radialGradient(
                Gradient(stops: [
                    .init(color: .white.opacity(0.10 * alpha), location: 0),
                    .init(color: .white.opacity(0.30 * alpha), location: 0.85),
                    .init(color: .white.opacity(0), location: 1),
                ]),
                center: centre,
                startRadius: 0,
                endRadius: radius
            ))
            let rim = max(1, radius * 0.05)
            light.stroke(circle(centre, radius * 0.96), with: .color(.red.opacity(0.25 * alpha)), lineWidth: rim)
            light.stroke(circle(centre, radius), with: .color(.green.opacity(0.18 * alpha)), lineWidth: rim)
            light.stroke(circle(centre, radius * 1.04), with: .color(.blue.opacity(0.25 * alpha)), lineWidth: rim)
        }
    }

    /// Rays, corona and glints. Drawn every frame at 30 fps, with a fixed number of primitives.
    private func drawMoving(_ context: inout GraphicsContext, size: CGSize, time: Double) {
        let frame = SunnyFrame(size: size)
        guard !frame.isEmpty else { return }
        let sun = cg(frame.point(SunnyOptics.sunUnit))

        drawRays(&context, frame: frame, sun: sun, time: time)

        var light = context
        light.blendMode = .plusLighter

        let pulse = SunnyOptics.coronaPulse(time: time, reduceMotion: reduceMotion)
        let corona = CGFloat(frame.shorter * SunnyOptics.coronaRadius)
        light.fill(circle(sun, corona), with: .radialGradient(
            Gradient(stops: [
                .init(color: palette.glyph.opacity(0.08 * pulse), location: 0),
                .init(color: palette.glyph.opacity(0), location: 1),
            ]),
            center: sun,
            startRadius: 0,
            endRadius: corona
        ))

        for glint in glints {
            let strength = glint.brightness(at: time, reduceMotion: reduceMotion)
            guard strength > 0 else { continue }
            drawGlint(glint, at: frame.point(glint.centre(at: time)), strength: strength, frame: frame, in: &light)
        }
    }

    /// Soft wedges from the sun toward the lower left, turning slowly about it.
    private func drawRays(_ context: inout GraphicsContext, frame: SunnyFrame, sun: CGPoint, time: Double) {
        let turn = SunnyOptics.rayRotation(time: time, reduceMotion: reduceMotion)
        for ray in rays {
            let angle = ray.angle + turn
            let reach = frame.diagonal * ray.reach
            let left = CGPoint(
                x: sun.x + CGFloat(reach * cos(angle - ray.halfWidth)),
                y: sun.y + CGFloat(reach * sin(angle - ray.halfWidth))
            )
            let right = CGPoint(
                x: sun.x + CGFloat(reach * cos(angle + ray.halfWidth)),
                y: sun.y + CGFloat(reach * sin(angle + ray.halfWidth))
            )
            var beam = Path()
            beam.move(to: sun)
            beam.addLine(to: left)
            beam.addLine(to: right)
            beam.closeSubpath()
            let middle = CGPoint(x: (left.x + right.x) / 2, y: (left.y + right.y) / 2)
            context.fill(beam, with: .linearGradient(
                Gradient(stops: [
                    .init(color: .white.opacity(ray.strength), location: 0),
                    .init(color: .white.opacity(0), location: 1),
                ]),
                startPoint: sun,
                endPoint: middle
            ))
        }
    }

    /// A specular glint is a horizontally stretched bright patch. A caustic cell is a softer, warmer, rounder one.
    private func drawGlint(
        _ glint: SunnyGlint,
        at point: SunnyPoint,
        strength: Double,
        frame: SunnyFrame,
        in context: inout GraphicsContext
    ) {
        let radius = CGFloat(frame.shorter * glint.radius)
        let stretch: CGFloat = glint.isCaustic ? 1.4 : 2.2
        let tone = glint.isCaustic ? Color(red: 1, green: 0.95, blue: 0.78) : Color.white
        let alpha = glint.isCaustic ? 0.6 * strength : strength
        var patch = context
        patch.translateBy(x: CGFloat(point.x), y: CGFloat(point.y))
        patch.scaleBy(x: stretch, y: 1)
        patch.fill(
            Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: tone.opacity(alpha), location: 0),
                    .init(color: tone.opacity(alpha * 0.3), location: 0.4),
                    .init(color: tone.opacity(0), location: 1),
                ]),
                center: .zero,
                startRadius: 0,
                endRadius: radius
            )
        )
    }

    private func cg(_ point: SunnyPoint) -> CGPoint {
        CGPoint(x: CGFloat(point.x), y: CGFloat(point.y))
    }

    private func circle(_ centre: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: square(around: centre, radius: radius))
    }

    private func square(around centre: CGPoint, radius: CGFloat) -> CGRect {
        CGRect(x: centre.x - radius, y: centre.y - radius, width: 2 * radius, height: 2 * radius)
    }

    private func stops(_ profile: [SunnyStop], color: Color) -> Gradient {
        Gradient(stops: profile.map { stop in
            Gradient.Stop(color: color.opacity(stop.alpha), location: CGFloat(stop.fraction))
        })
    }
}
