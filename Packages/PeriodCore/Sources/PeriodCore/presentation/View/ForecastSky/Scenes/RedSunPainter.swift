import Foundation
import SwiftUI

extension RedSunLight.RGB {
    /// The colour at the given opacity.
    func color(_ opacity: Double) -> Color {
        Color(red: red, green: green, blue: blue, opacity: opacity)
    }
}

/// Draws one frame of the red sun scene into a `Canvas`. Back to front: distant clouds, the halo, the sun,
/// light rays, near clouds, the dunes, the dust haze, and the sand. Every layer is transparent and full-bleed.
struct RedSunPainter {
    private let width: Double
    private let height: Double
    private let geometry: RedSunGeometry
    private let isNight: Bool
    private let palette: ForecastPalette
    private let light: RedSunLight
    private let animated: Bool
    private let time: Double
    private let horizonY: Double
    private let sunX: Double
    private let sunY: Double
    private let sunRadius: Double
    /// Light the sun gives this frame: the fade strength, dimmed by clouds in front of the disc.
    private let sunLight: Double
    private let placements: [RedSunClouds.Placement]
    private let sand: SandWind
    private let gust: Double

    init(size: CGSize, palette: ForecastPalette, isNight: Bool, time: Double, animated: Bool) {
        let safeTime = time.isFinite ? time : 0
        let geometry = RedSunGeometry(size: size)
        let fade = RedSunFade()
        let centre = geometry.sunCentre(sink: fade.sink(at: safeTime, reduceMotion: !animated))
        let radius = geometry.sunRadius
        let strength = fade.strength(at: safeTime, reduceMotion: !animated)
        let placements = RedSunClouds.standard.placements(
            at: safeTime, width: geometry.width, height: geometry.height)
        let occlusion = RedSunClouds.occlusion(
            of: placements, discX: Double(centre.x), discY: Double(centre.y), radius: radius)
        let sand = SandWind.forMotion(reduceMotion: !animated)
        let nightScale = isNight ? 0.6 : 1.0

        self.width = geometry.width
        self.height = geometry.height
        self.geometry = geometry
        self.isNight = isNight
        self.palette = palette
        self.light = RedSunLight.forNight(isNight)
        self.animated = animated
        self.time = safeTime
        self.horizonY = geometry.horizonY
        self.sunX = Double(centre.x)
        self.sunY = Double(centre.y)
        self.sunRadius = radius
        self.sunLight = (strength / RedSunFade.strengthRange.upperBound) * (1 - 0.55 * occlusion) * nightScale
        self.placements = placements
        self.sand = sand
        self.gust = sand.gust(at: safeTime)
    }

    func draw(in context: inout GraphicsContext) {
        for placement in placements where placement.cloud.depth < 0.3 {
            drawCloud(placement, in: &context)
        }
        drawHalo(in: &context)
        drawSun(in: &context)
        drawRays(in: &context)
        for placement in placements where placement.cloud.depth >= 0.3 {
            drawCloud(placement, in: &context)
        }
        drawDunes(in: &context)
        drawHaze(in: &context)
        if animated {
            drawSand(in: &context)
        }
    }

    // MARK: Light

    /// A wide red glow along the horizon, plus a warm glow that hugs the disc. Light far from the sun is redder,
    /// as with Rayleigh scattering.
    private func drawHalo(in context: inout GraphicsContext) {
        guard sunLight > 0 else { return }
        glow(&context, centre: point(width / 2, horizonY), radiusX: width * 1.1, radiusY: height * 0.22, stops: [
            stop(0, light.haloRed, 0.30 * sunLight),
            stop(0.45, light.haloRed, 0.14 * sunLight),
            stop(0.8, light.haloDeep, 0.05 * sunLight),
            stop(1, light.haloDeep, 0),
        ])
        glow(&context, centre: sunCentre, radiusX: width * 0.6, radiusY: sunRadius * 2.6, stops: [
            stop(0, light.haloWarm, 0.40 * sunLight),
            stop(0.4, light.haloRed, 0.20 * sunLight),
            stop(1, light.haloRed, 0),
        ])
    }

    /// The disc: deep red-orange at the core, darker at the limb. The corona sits behind it.
    private func drawSun(in context: inout GraphicsContext) {
        guard sunLight > 0, sunRadius > 0 else { return }
        let centre = sunCentre
        glow(&context, centre: centre, radiusX: sunRadius * 1.9, radiusY: sunRadius * 1.9, stops: [
            stop(0, light.corona, 0.50 * sunLight),
            stop(0.5, light.corona, 0.18 * sunLight),
            stop(1, light.corona, 0),
        ])
        let radius = CGFloat(sunRadius)
        context.fill(circle(centre, radius: radius), with: .radialGradient(
            Gradient(stops: [
                stop(0, light.discCore, sunLight),
                stop(0.7, light.discCore, sunLight),
                stop(1, light.discLimb, sunLight),
            ]),
            center: centre,
            startRadius: 0,
            endRadius: radius
        ))
    }

    /// Seven soft shafts fanning up from the sun. They shimmer slowly, and there are none at night.
    private func drawRays(in context: inout GraphicsContext) {
        guard !isNight, sunLight > 0 else { return }
        let rayCount = 7
        for index in 0..<rayCount {
            let share = (Double(index) + 0.5) / Double(rayCount)
            let angle = -Double.pi / 2 + (share - 0.5) * 1.5
            let length = height * (0.62 + 0.05 * Double(index % 4))
            let tipX = sunX + cos(angle) * length
            let tipY = sunY + sin(angle) * length
            let normalX = -sin(angle)
            let normalY = cos(angle)
            let spread = width * 0.035
            let base = spread * 0.25
            var ray = Path()
            ray.move(to: point(sunX + normalX * base, sunY + normalY * base))
            ray.addLine(to: point(tipX + normalX * spread, tipY + normalY * spread))
            ray.addLine(to: point(tipX - normalX * spread, tipY - normalY * spread))
            ray.addLine(to: point(sunX - normalX * base, sunY - normalY * base))
            ray.closeSubpath()
            let shimmer = animated ? 0.85 + 0.15 * sin(time * 0.5 + Double(index) * 1.7) : 1
            let alpha = 0.16 * sunLight * shimmer
            context.fill(ray, with: .linearGradient(
                Gradient(stops: [
                    stop(0, light.rays, alpha),
                    stop(0.55, light.rays, alpha * 0.35),
                    stop(1, light.rays, 0),
                ]),
                startPoint: sunCentre,
                endPoint: point(tipX, tipY)
            ))
        }
    }

    // MARK: Clouds

    private func drawCloud(_ placement: RedSunClouds.Placement, in context: inout GraphicsContext) {
        let cloud = placement.cloud
        let scale = placement.width
        // Far clouds take on the warm haze. Near clouds read darker and more defined.
        let body = RedSunLight.RGB.mix(light.cloudBody, light.rim, 0.4 * (1 - cloud.depth))
        let edge = 0.55 + 0.45 * cloud.depth
        let rimAlpha = edge * (0.5 + 0.5 * sunLight)
        switch cloud.kind {
        case .cumulus:
            // Ember rim on the underside of each lobe, facing the sun.
            for puff in cloud.puffs {
                let x = placement.x + puff.x * scale
                let y = placement.y + puff.y * scale
                let radius = puff.radius * scale
                context.fill(
                    circle(point(x, y + 0.16 * radius), radius: CGFloat(radius)),
                    with: .color(light.rim.color(rimAlpha))
                )
            }
            // Dark, soft body, lit a little from above, so the underside falls into shadow.
            for puff in cloud.puffs {
                let x = placement.x + puff.x * scale
                let y = placement.y + puff.y * scale
                let radius = puff.radius * scale
                let lit = point(x, y - 0.25 * radius)
                let reach = CGFloat(1.3 * radius)
                context.fill(circle(lit, radius: reach), with: .radialGradient(
                    Gradient(stops: [
                        stop(0, light.cloudSheen, edge),
                        stop(0.45, body, edge),
                        stop(0.78, body, 0.9 * edge),
                        stop(1, body, 0),
                    ]),
                    center: lit,
                    startRadius: 0,
                    endRadius: reach
                ))
            }
        case .stratus:
            for band in cloud.bands {
                let length = band.length * scale
                let thickness = max(band.thickness * scale, 1)
                let rect = rectangle(
                    placement.x - length / 2 + band.offset * scale,
                    placement.y + band.y * scale - thickness / 2,
                    length,
                    thickness
                )
                let underside = rect.offsetBy(dx: 0, dy: CGFloat(max(1.2, thickness * 0.35)))
                let corner = CGFloat(thickness / 2)
                context.fill(
                    Path(roundedRect: underside, cornerRadius: corner),
                    with: fade(light.rim, rimAlpha * 0.55, underside)
                )
                context.fill(
                    Path(roundedRect: rect, cornerRadius: corner),
                    with: fade(body, edge * band.opacity, rect)
                )
            }
        }
    }

    // MARK: Ground and haze

    /// The dune silhouette. The sun sinks behind this crest as it fades.
    private func drawDunes(in context: inout GraphicsContext) {
        let steps = 40
        var crest: [CGPoint] = []
        for step in 0...steps {
            let x = width * Double(step) / Double(steps)
            crest.append(point(x, geometry.ridgeY(atX: x)))
        }
        var silhouette = Path()
        silhouette.move(to: point(0, height))
        for vertex in crest {
            silhouette.addLine(to: vertex)
        }
        silhouette.addLine(to: point(width, height))
        silhouette.closeSubpath()
        context.fill(silhouette, with: .linearGradient(
            Gradient(stops: [
                Gradient.Stop(color: palette.top, location: 0),
                Gradient.Stop(color: .black, location: 1),
            ]),
            startPoint: point(0, horizonY - 0.02 * height),
            endPoint: point(0, height)
        ))
        // A thin ember line along the crest, brightest over the sun.
        var ridge = Path()
        ridge.move(to: crest[0])
        for vertex in crest.dropFirst() {
            ridge.addLine(to: vertex)
        }
        context.stroke(ridge, with: .linearGradient(
            Gradient(stops: [
                stop(0, light.rim, 0),
                stop(0.2, light.rim, 0),
                stop(0.5, light.rim, 0.55 * sunLight),
                stop(0.8, light.rim, 0),
                stop(1, light.rim, 0),
            ]),
            startPoint: point(0, 0),
            endPoint: point(width, 0)
        ), style: StrokeStyle(lineWidth: 1.2))
    }

    /// Low dust haze along the horizon. It thickens a little in each gust.
    private func drawHaze(in context: inout GraphicsContext) {
        let top = horizonY - 0.10 * height
        let bottom = min(height, horizonY + 0.04 * height)
        guard bottom > top, width > 0 else { return }
        let amount = 0.22 * (0.8 + 0.2 * gust)
        context.fill(Path(rectangle(0, top, width, bottom - top)), with: .linearGradient(
            Gradient(stops: [
                Gradient.Stop(color: palette.bottom.opacity(0), location: 0),
                Gradient.Stop(color: palette.bottom.opacity(amount), location: 0.75),
                Gradient.Stop(color: palette.bottom.opacity(0.5 * amount), location: 1),
            ]),
            startPoint: point(0, top),
            endPoint: point(0, bottom)
        ))
    }

    // MARK: Sand

    /// Sand streaks in three tints, two weights each: six strokes in all, however many grains there are.
    /// Streak length and opacity follow the gust.
    private func drawSand(in context: inout GraphicsContext) {
        let bandTop = height * 0.42
        let bandHeight = height - bandTop
        guard bandHeight > 0, width > 0 else { return }
        var paths = [Path](repeating: Path(), count: 6)
        for grain in sand.grains {
            let head = sand.position(of: grain, at: time, width: width, height: bandHeight)
            let length = grain.length * (0.55 + 0.45 * gust)
            let tintIndex = min(Int(grain.tint * 3), 2)
            let index = tintIndex * 2 + (grain.opacity > 0.55 ? 1 : 0)
            let y = bandTop + head.y
            paths[index].move(to: point(head.x - length, y))
            paths[index].addLine(to: point(head.x, y))
        }
        let tints = [light.sandDark, light.sandOchre, light.sandTan]
        let nightScale = isNight ? 0.6 : 1.0
        for index in paths.indices {
            let strong = index % 2 == 1
            let alpha = (strong ? 0.5 : 0.28) * (0.6 + 0.4 * gust) * nightScale
            context.stroke(
                paths[index],
                with: .color(tints[index / 2].color(alpha)),
                style: StrokeStyle(lineWidth: strong ? 1.6 : 0.9, lineCap: .round)
            )
        }
    }

    // MARK: Helpers

    private var sunCentre: CGPoint {
        point(sunX, sunY)
    }

    private func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: CGFloat(x), y: CGFloat(y))
    }

    private func rectangle(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect {
        CGRect(x: CGFloat(x), y: CGFloat(y), width: CGFloat(w), height: CGFloat(h))
    }

    private func circle(_ centre: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2))
    }

    private func stop(_ location: Double, _ colour: RedSunLight.RGB, _ alpha: Double) -> Gradient.Stop {
        Gradient.Stop(color: colour.color(alpha), location: CGFloat(location))
    }

    /// Fades a colour in from the left edge of `rect`, holds it, and fades it out at the right edge.
    private func fade(_ colour: RedSunLight.RGB, _ alpha: Double, _ rect: CGRect) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(stops: [
                stop(0, colour, 0),
                stop(0.25, colour, alpha),
                stop(0.75, colour, alpha),
                stop(1, colour, 0),
            ]),
            startPoint: CGPoint(x: rect.minX, y: rect.midY),
            endPoint: CGPoint(x: rect.maxX, y: rect.midY)
        )
    }

    /// A radial glow stretched into an ellipse by scaling the layer vertically.
    private func glow(
        _ context: inout GraphicsContext,
        centre: CGPoint,
        radiusX: Double,
        radiusY: Double,
        stops: [Gradient.Stop]
    ) {
        guard radiusX > 0, radiusY > 0 else { return }
        let radius = CGFloat(radiusX)
        context.drawLayer { layer in
            layer.translateBy(x: centre.x, y: centre.y)
            layer.scaleBy(x: 1, y: CGFloat(radiusY / radiusX))
            layer.fill(
                Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)),
                with: .radialGradient(Gradient(stops: stops), center: .zero, startRadius: 0, endRadius: radius)
            )
        }
    }
}
