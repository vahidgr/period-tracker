import CoreGraphics
import SwiftUI

/// Draws the noData moor scene into one Canvas, back to front (math-A §2). The palette gradient is layer 0 and is
/// drawn by `ForecastSky`, so this painter draws layers 1 to 12. Every path comes from the pure geometry types, so
/// the frozen frame (nil time) is the same on every call.
enum NoDataMoorPainter {
    static func draw(_ context: inout GraphicsContext, size: CGSize, isNight: Bool, time: Double?) {
        let frame = NoDataMoorFrame(size: size)
        guard !frame.isEmpty else { return }
        let motion = NoDataMoorMotion.snapshot(time: time, frame: frame)
        let wisps = NoDataMoorFog.wisps()

        if isNight {
            drawStars(&context, frame: frame, time: time)
        }
        drawDeck(&context, frame: frame, motion: motion, isNight: isNight)
        drawHaze(&context, frame: frame, isNight: isNight)
        drawRidge(.r4, context: &context, frame: frame, isNight: isNight)
        drawBank(.f3, context: &context, frame: frame, motion: motion, wisps: wisps, isNight: isNight)
        drawRidge(.r3, context: &context, frame: frame, isNight: isNight)
        drawBank(.f2, context: &context, frame: frame, motion: motion, wisps: wisps, isNight: isNight)
        drawRidge(.r2, context: &context, frame: frame, isNight: isNight)
        if frame.showsTree {
            drawTree(&context, frame: frame, isNight: isNight)
        }
        drawTarn(&context, frame: frame, motion: motion, isNight: isNight)
        drawBank(.f1, context: &context, frame: frame, motion: motion, wisps: wisps, isNight: isNight)
        drawRidge(.r1, context: &context, frame: frame, isNight: isNight)
        if frame.showsGroundWisps {
            drawGroundWisps(&context, frame: frame, motion: motion, isNight: isNight)
        }
    }

    // MARK: Sky

    /// Alpha a star is drawn with: its twinkle, capped at 0.25 inside the text band (math-A §1.10).
    static func drawnStarAlpha(_ star: ForecastStarField.Star, time: Double?) -> Double {
        min(ForecastStarField.alpha(of: star, time: time), NoDataMoorLegibility.starAlphaCap(u: star.u, v: star.v))
    }

    private static func drawStars(_ context: inout GraphicsContext, frame: NoDataMoorFrame, time: Double?) {
        let stars = ForecastStarField.stars(count: ForecastStarField.count(width: frame.width, height: frame.height))
        for star in stars {
            let alpha = drawnStarAlpha(star, time: time)
            guard alpha > 0 else { continue }
            let r = star.radius
            let centre = CGPoint(x: star.u * frame.width, y: star.v * frame.height)
            context.fill(
                Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: 2 * r, height: 2 * r)),
                with: .color(color(NoDataMoorColor.star, opacity: alpha))
            )
        }
    }

    /// Stratus (day) or broken (night) deck. Drawn in table order, each element at every visible copy.
    private static func drawDeck(
        _ context: inout GraphicsContext,
        frame: NoDataMoorFrame,
        motion: NoDataMoorMotion.Snapshot,
        isNight: Bool
    ) {
        for element in NoDataMoorDeck.elements {
            let colour: NoDataMoorColor
            let peak: Double
            if isNight {
                colour = NoDataMoorColor.deckNight
                peak = 0.35
            } else if element.isDark {
                colour = NoDataMoorColor.deckDarkDay
                peak = 0.08
            } else {
                colour = NoDataMoorColor.star
                peak = 0.05
            }
            let width = element.widthW * frame.width
            let height = element.heightH * frame.height
            let cy = element.vCentre * frame.height
            for cx in NoDataMoorDeck.copyCentres(element, frame: frame, offset: motion.deckOffset) {
                drawSoftEllipse(&context, centre: CGPoint(x: cx, y: cy), length: width, thickness: height,
                                colour: colour, peak: peak)
            }
        }
    }

    /// Horizon airlight (day) or skyglow (night): a full-bleed rectangle whose alpha ramps from 0.45H to 0.68H.
    private static func drawHaze(_ context: inout GraphicsContext, frame: NoDataMoorFrame, isNight: Bool) {
        let colour = NoDataMoorTerrain.hazeColour(isNight: isNight)
        let stops = [0.0, 0.45, 0.68, 1.0].map { v in
            Gradient.Stop(
                color: color(colour, opacity: NoDataMoorTerrain.hazeAlpha(isNight: isNight, v: v)),
                location: CGFloat(v)
            )
        }
        context.fill(
            Path(CGRect(x: 0, y: 0, width: frame.width, height: frame.height)),
            with: .linearGradient(
                Gradient(stops: stops),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: frame.height)
            )
        )
    }

    // MARK: Terrain

    /// A ridge as a filled polyline down to the bottom edge, shaded from its top to its dark end.
    private static func drawRidge(
        _ id: NoDataMoorTerrain.RidgeID,
        context: inout GraphicsContext,
        frame: NoDataMoorFrame,
        isNight: Bool
    ) {
        let ridge = NoDataMoorTerrain.ridge(id)
        let xs = frame.samples(step: frame.ridgeStep)
        guard !xs.isEmpty else { return }
        var path = Path()
        for (index, x) in xs.enumerated() {
            let v = NoDataMoorTerrain.crest(ridge, xi: frame.xi(u: x / frame.width))
            let point = CGPoint(x: x, y: frame.height * v)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.addLine(to: CGPoint(x: frame.width, y: frame.height))
        path.addLine(to: CGPoint(x: 0, y: frame.height))
        path.closeSubpath()
        let top = NoDataMoorTerrain.fill(id, isNight: isNight, v: ridge.topV)
        let dark = NoDataMoorTerrain.fill(id, isNight: isNight, v: ridge.darkV)
        context.fill(path, with: .linearGradient(
            Gradient(stops: [
                .init(color: color(top), location: 0),
                .init(color: color(dark), location: 1),
            ]),
            startPoint: CGPoint(x: 0, y: frame.height * ridge.topV),
            endPoint: CGPoint(x: 0, y: frame.height * ridge.darkV)
        ))
    }

    /// The tree on R2: a trunk stroke and a rotated crown, in the R2 colour at its base.
    private static func drawTree(_ context: inout GraphicsContext, frame: NoDataMoorFrame, isNight: Bool) {
        let tree = NoDataMoorTerrain.tree(frame: frame)
        let colour = color(NoDataMoorTerrain.fill(.r2, isNight: isNight, v: tree.baseV))
        var trunk = Path()
        trunk.move(to: cg(tree.trunkBottom))
        trunk.addLine(to: cg(tree.trunkTop))
        context.stroke(trunk, with: .color(colour), lineWidth: 1)

        var crown = context
        crown.translateBy(x: CGFloat(tree.trunkTop.x), y: CGFloat(tree.trunkTop.y))
        crown.rotate(by: .degrees(tree.crownDegrees))
        let w = CGFloat(tree.crownWidth)
        let h = CGFloat(tree.crownHeight)
        crown.fill(Path(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h)), with: .color(colour))
    }

    /// Tarn body, then its far-half rim, and on day frames the cat's-paw clipped to the body.
    private static func drawTarn(
        _ context: inout GraphicsContext,
        frame: NoDataMoorFrame,
        motion: NoDataMoorMotion.Snapshot,
        isNight: Bool
    ) {
        let tarn = NoDataMoorTerrain.tarn(frame: frame)
        let body = CGRect(
            x: tarn.centre.x - tarn.rx, y: tarn.centre.y - tarn.ry,
            width: 2 * tarn.rx, height: 2 * tarn.ry
        )
        context.fill(Path(ellipseIn: body), with: .color(color(isNight ? NoDataMoorColor.tarnNight : NoDataMoorColor.tarnDay)))

        if frame.showsRim {
            var rim = Path()
            let steps = 48
            for step in 0...steps {
                let theta = Double.pi + Double.pi * Double(step) / Double(steps)
                let point = CGPoint(
                    x: tarn.centre.x + tarn.rx * cos(theta),
                    y: tarn.centre.y + tarn.ry * sin(theta)
                )
                if step == 0 {
                    rim.move(to: point)
                } else {
                    rim.addLine(to: point)
                }
            }
            context.stroke(rim, with: .color(color(isNight ? NoDataMoorColor.rimNight : NoDataMoorColor.rimDay, opacity: 0.5)),
                           lineWidth: 1)
        }

        if !isNight, motion.catsPaw.alpha > 0 {
            var clipped = context
            clipped.clip(to: Path(ellipseIn: body))
            let x = tarn.centre.x + tarn.rx * (-1.35 + 2.7 * motion.catsPaw.progress)
            let rx = 0.35 * tarn.rx
            let ry = 0.25 * tarn.ry
            clipped.fill(
                Path(ellipseIn: CGRect(x: x - rx, y: tarn.centre.y - ry, width: 2 * rx, height: 2 * ry)),
                with: .color(color(NoDataMoorColor.catsPaw, opacity: motion.catsPaw.alpha))
            )
        }
    }

    // MARK: Fog

    /// One bank: eight stacked regions for the gradient (math-A §1.2), then its wisps clipped to the bank.
    private static func drawBank(
        _ bank: NoDataMoorFog.Bank,
        context: inout GraphicsContext,
        frame: NoDataMoorFrame,
        motion: NoDataMoorMotion.Snapshot,
        wisps: [NoDataMoorFog.Wisp],
        isNight: Bool
    ) {
        let spec = NoDataMoorFog.spec(bank)
        let fog = motion.fog[bank] ?? NoDataMoorMotion.FogState(travel: 0, beta: 1)
        let peak = isNight ? spec.nightPeak : spec.dayPeak
        let colour = isNight ? spec.nightColour : spec.dayColour

        for level in 1...NoDataMoorFog.levels {
            let alpha = NoDataMoorFog.regionAlpha(peak: peak, beta: fog.beta, level: level)
            let offset = spec.depth * (Double(level) - 0.5) / Double(NoDataMoorFog.levels)
            let path = edgePath(frame: frame, spec: spec, travel: fog.travel, offset: offset)
            context.fill(path, with: .color(color(colour, opacity: alpha)))
        }

        var clipped = context
        clipped.clip(to: edgePath(frame: frame, spec: spec, travel: fog.travel, offset: 0))
        for wisp in wisps where wisp.bank == bank {
            let length = frame.height * wisp.lengthRatio
            let thickness = frame.height * wisp.thicknessRatio
            let x = NoDataMoorFog.driftCentreX(
                u0: wisp.u0, length: length, width: frame.width, drift: fog.travel * frame.height
            )
            drawSoftEllipse(
                &clipped,
                centre: CGPoint(x: x, y: frame.height * wisp.centreV),
                length: length,
                thickness: thickness,
                colour: colour,
                peak: NoDataMoorFog.wispPeak
            )
        }
    }

    /// Two ground wisps at the bottom edge (math-A §1.4).
    private static func drawGroundWisps(
        _ context: inout GraphicsContext,
        frame: NoDataMoorFrame,
        motion: NoDataMoorMotion.Snapshot,
        isNight: Bool
    ) {
        let colour = isNight ? NoDataMoorFog.groundNightColour : NoDataMoorFog.groundDayColour
        let basePeak = isNight ? NoDataMoorFog.groundNightPeak : NoDataMoorFog.groundDayPeak
        let length = frame.height * NoDataMoorFog.groundLength
        let thickness = frame.height * NoDataMoorFog.groundThickness
        for wisp in NoDataMoorFog.groundWisps() {
            let x = NoDataMoorFog.driftCentreX(
                u0: wisp.u0, length: length, width: frame.width, drift: motion.ground.travel * frame.height
            )
            drawSoftEllipse(
                &context,
                centre: CGPoint(x: x, y: frame.height * wisp.centreV),
                length: length,
                thickness: thickness,
                colour: colour,
                peak: basePeak * motion.ground.beta
            )
        }
    }

    /// The bank's top edge shifted down by `offset` (unit height), closed to the bottom edge of the frame.
    private static func edgePath(frame: NoDataMoorFrame, spec: NoDataMoorFog.Spec, travel: Double, offset: Double) -> Path {
        var path = Path()
        let xs = frame.samples(step: frame.fogStep)
        for (index, x) in xs.enumerated() {
            let edge = NoDataMoorFog.edge(spec, xi: frame.xi(u: x / frame.width), travel: travel)
            let point = CGPoint(x: x, y: frame.height * (edge + offset))
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.addLine(to: CGPoint(x: frame.width, y: frame.height))
        path.addLine(to: CGPoint(x: 0, y: frame.height))
        path.closeSubpath()
        return path
    }

    // MARK: Shared shapes

    /// A soft ellipse with the §1.6 profile: a circle of radius T/2 scaled to length L horizontally.
    private static func drawSoftEllipse(
        _ context: inout GraphicsContext,
        centre: CGPoint,
        length: Double,
        thickness: Double,
        colour: NoDataMoorColor,
        peak: Double
    ) {
        guard thickness > 0, length > 0 else { return }
        var layer = context
        layer.translateBy(x: centre.x, y: centre.y)
        layer.scaleBy(x: CGFloat(length / thickness), y: 1)
        let r = CGFloat(thickness / 2)
        let stops = NoDataMoorFog.softProfileStops.map { stop in
            Gradient.Stop(color: color(colour, opacity: peak * stop.factor), location: CGFloat(stop.location))
        }
        layer.fill(
            Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)),
            with: .radialGradient(Gradient(stops: stops), center: .zero, startRadius: 0, endRadius: r)
        )
    }

    private static func cg(_ point: SunnyPoint) -> CGPoint {
        CGPoint(x: point.x, y: point.y)
    }

    private static func color(_ colour: NoDataMoorColor, opacity: Double = 1) -> Color {
        Color(red: colour.red, green: colour.green, blue: colour.blue, opacity: SunnyMath.clamp01(opacity))
    }
}
