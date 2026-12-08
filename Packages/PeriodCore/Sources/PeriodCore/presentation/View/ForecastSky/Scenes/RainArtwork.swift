import Foundation
import SwiftUI

/// Draws one frame of the rain model into a Canvas. Layers, back to front: far drops softened by one blur filter,
/// water marks, beads on the glass, near drops, spray, impact crowns and ripples, then the wet-edge flash.
enum RainArtwork {
    private static let dropHex: UInt32 = 0xBFD7F2
    private static let waterHex: UInt32 = 0x0B1626
    private static let shadowHex: UInt32 = 0x0A1424
    private static let sprayHex: UInt32 = 0xE4F0FF
    private static let crownDuration = 0.42
    private static let squashDuration = 0.07

    static func draw(_ rain: RainSimulation, into context: inout GraphicsContext, size: CGSize, opacity: Double) {
        let width = Double(size.width)
        let height = Double(size.height)

        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 1.2))
            for drop in rain.streaks where drop.depth < 0.5 {
                drawDrop(drop, into: &layer, opacity: opacity)
            }
        }
        for mark in rain.glass.marks {
            drawMark(mark, into: &context, opacity: opacity)
        }
        for bead in rain.glass.beads {
            drawBead(bead, into: &context, opacity: opacity)
        }
        for drop in rain.streaks where drop.depth >= 0.5 {
            drawDrop(drop, into: &context, opacity: opacity)
        }
        for droplet in rain.sprays {
            drawSpray(droplet, into: &context, opacity: opacity)
        }
        for impact in rain.impacts {
            drawImpact(impact, height: height, into: &context, opacity: opacity)
        }
        if rain.wetFlash > 0 {
            drawWetEdge(flash: rain.wetFlash, width: width, height: height, into: &context, opacity: opacity)
        }
    }

    /// A falling streak: a long, faint taper for the motion-blur tail, and a shorter, brighter core.
    private static func drawDrop(_ drop: RainSimulation.Streak, into context: inout GraphicsContext, opacity: Double) {
        let speed = (drop.vx * drop.vx + drop.vy * drop.vy).squareRoot()
        guard speed > 0 else { return }
        let length = speed * 0.034
        let ux = drop.vx / speed
        let uy = drop.vy / speed
        let width = 0.9 + 1.7 * drop.depth
        let alpha = (0.22 + 0.5 * drop.depth) * opacity

        let tailX = drop.x - ux * length
        let tailY = drop.y - uy * length
        context.fill(
            taper(drop.x, drop.y, tailX, tailY, headWidth: width * 1.6, tailWidth: width * 0.4),
            with: .color(ink(dropHex, alpha * 0.3))
        )
        let coreX = drop.x - ux * length * 0.5
        let coreY = drop.y - uy * length * 0.5
        context.fill(
            taper(drop.x, drop.y, coreX, coreY, headWidth: width, tailWidth: width * 0.3),
            with: .color(ink(dropHex, alpha))
        )
        if drop.depth > 0.6 {
            // A tiny specular highlight on the leading edge of a near drop.
            context.fill(
                ellipse(drop.x - width * 0.2, drop.y - width * 0.3, 0.7, 0.7),
                with: .color(.white.opacity(0.8 * drop.depth * opacity))
            )
        }
    }

    /// A tapered stroke from a rounded head to a narrower tail.
    private static func taper(
        _ headX: Double, _ headY: Double, _ tailX: Double, _ tailY: Double,
        headWidth: Double, tailWidth: Double
    ) -> Path {
        var path = ellipse(headX, headY, headWidth / 2, headWidth / 2)
        let dx = tailX - headX
        let dy = tailY - headY
        let length = (dx * dx + dy * dy).squareRoot()
        guard length > 0 else { return path }
        // Unit normal to the streak, scaled to the half-width at the head and at the tail.
        let nx = -dy / length
        let ny = dx / length
        let headHalf = headWidth / 2
        let tailHalf = tailWidth / 2
        path.move(to: point(headX + nx * headHalf, headY + ny * headHalf))
        path.addLine(to: point(tailX + nx * tailHalf, tailY + ny * tailHalf))
        path.addLine(to: point(tailX - nx * tailHalf, tailY - ny * tailHalf))
        path.addLine(to: point(headX - nx * headHalf, headY - ny * headHalf))
        path.closeSubpath()
        return path
    }

    /// A water mark: a fading stroke from the bead's trail. It dries out as its wetness falls.
    private static func drawMark(_ mark: RainBeads.WaterMark, into context: inout GraphicsContext, opacity: Double) {
        let wetness = mark.wetness
        guard wetness > 0 else { return }
        var path = Path()
        path.move(to: point(mark.x0, mark.y0))
        path.addLine(to: point(mark.x1, mark.y1))
        let style = StrokeStyle(lineWidth: CGFloat(mark.halfWidth * 2), lineCap: .round)
        context.stroke(path, with: .color(ink(waterHex, 0.28 * wetness * wetness * opacity)), style: style)
    }

    /// A bead of water: a dark underside, a lit refracted body shifted upward, a specular highlight, and an inverted
    /// secondary highlight. A landing bead also flashes a ring.
    private static func drawBead(_ bead: RainBeads.Bead, into context: inout GraphicsContext, opacity: Double) {
        let x = bead.displayX
        let y = bead.y
        let r = bead.radius
        context.fill(ellipse(x, y, r, r), with: .color(ink(shadowHex, 0.34 * opacity)))
        context.fill(ellipse(x, y - r * 0.14, r * 0.82, r * 0.78), with: .color(.white.opacity(0.10 * opacity)))
        context.fill(
            ellipse(x - r * 0.38, y - r * 0.46, r * 0.26, r * 0.15),
            with: .color(.white.opacity(0.85 * opacity))
        )
        context.fill(
            ellipse(x + r * 0.05, y + r * 0.6, r * 0.22, r * 0.08),
            with: .color(.white.opacity(0.35 * opacity))
        )
        if bead.flash > 0 {
            let ring = r * (1.8 + 1.2 * (1 - bead.flash))
            context.stroke(
                ellipse(x, y, ring, ring),
                with: .color(.white.opacity(0.5 * bead.flash * opacity)),
                lineWidth: 0.8
            )
        }
    }

    private static func drawSpray(_ droplet: RainSimulation.Spray, into context: inout GraphicsContext, opacity: Double) {
        let life = max(0, 1 - droplet.age / droplet.lifetime)
        guard life > 0 else { return }
        context.fill(
            ellipse(droplet.x, droplet.y, droplet.radius, droplet.radius),
            with: .color(ink(sprayHex, 0.85 * life * opacity))
        )
    }

    /// An impact: a flattened drop at contact, a crown of water that rises and collapses, and a puddle ripple.
    private static func drawImpact(
        _ impact: RainSimulation.Impact,
        height: Double,
        into context: inout GraphicsContext,
        opacity: Double
    ) {
        if impact.age < squashDuration {
            let squash = 1 - impact.age / squashDuration
            context.fill(
                ellipse(impact.x, height - 1, impact.radius * (1.4 + 0.8 * squash), impact.radius * 0.45),
                with: .color(.white.opacity(0.7 * squash * opacity))
            )
        }

        let crown = min(1, impact.age / crownDuration)
        let spread = impact.crownWidth * (1 - (1 - crown) * (1 - crown))
        let peak = impact.crownHeight * sin(Double.pi * crown)
        var rim = Path()
        rim.move(to: point(impact.x - spread, height))
        rim.addQuadCurve(to: point(impact.x + spread, height), control: point(impact.x, height - 2 * peak))
        context.stroke(
            rim,
            with: .color(.white.opacity(0.55 * (1 - crown) * opacity)),
            style: StrokeStyle(lineWidth: 1.6, lineCap: .round)
        )

        let spreadPhase = min(1, impact.age / RainSimulation.impactLifetime)
        let rippleWidth = impact.crownWidth * 1.6 * spreadPhase.squareRoot() + 1
        context.stroke(
            ellipse(impact.x, height, rippleWidth, 1.2),
            with: .color(.white.opacity(0.4 * (1 - spreadPhase) * opacity)),
            lineWidth: 1
        )
    }

    /// The bottom edge catches the light briefly after impacts, then goes dull again.
    private static func drawWetEdge(
        flash: Double,
        width: Double,
        height: Double,
        into context: inout GraphicsContext,
        opacity: Double
    ) {
        let top = height * 0.8
        let shading = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [.white.opacity(0), .white.opacity(0.14 * flash * opacity)]),
            startPoint: point(0, top),
            endPoint: point(0, height)
        )
        let band = CGRect(x: 0, y: CGFloat(top), width: CGFloat(width), height: CGFloat(height - top))
        context.fill(Path(band), with: shading)
    }

    private static func ellipse(_ centerX: Double, _ centerY: Double, _ radiusX: Double, _ radiusY: Double) -> Path {
        Path(ellipseIn: CGRect(
            x: CGFloat(centerX - radiusX),
            y: CGFloat(centerY - radiusY),
            width: CGFloat(2 * radiusX),
            height: CGFloat(2 * radiusY)
        ))
    }

    private static func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: CGFloat(x), y: CGFloat(y))
    }

    private static func ink(_ hex: UInt32, _ alpha: Double) -> Color {
        Color(hex: hex).opacity(alpha)
    }
}
