import CoreGraphics
import Foundation

/// Procedural storm clouds for a cumulonimbus mass: three stacked layers (far, middle, near), each a field of shaded
/// billows. Tower tops come from fBm, so the silhouette is turbulent. Each billow's lit spot leans toward the storm
/// core, so edges catch light from inside. Generated once per size, never per frame. Pure: CoreGraphics and Foundation.
enum ThunderCloudField {
    /// One shaded billow. `highlight` is the offset of the lit spot, toward the storm core, about a third of the radius.
    /// `aspect` stretches the billow horizontally for the flat crown, the flat underside, and the fibres.
    struct Billow: Equatable, Sendable {
        enum Tone: Equatable, Sendable {
            case mass
            case crest
            case scud
            case streak
        }

        let center: CGPoint
        let radius: CGFloat
        let aspect: CGFloat
        let highlight: CGPoint
        /// How strongly the billow catches light, 0...1.
        let lit: Double
        let tone: Tone
    }

    struct Layer: Equatable, Sendable {
        /// 0 is the far layer, 1 the middle, 2 the near layer (the one that owns the bolt base).
        let index: Int
        let billows: [Billow]
    }

    /// Points drawn beyond each screen edge, so parallax drift never exposes a gap.
    static let overscan: CGFloat = 28
    static let layerCount = 3
    /// The clouds occupy the top of the screen. Each layer is rasterised over this fraction of the height only,
    /// which keeps the cached layers small. Every billow ends above it.
    static let bandFraction: CGFloat = 0.6

    private struct Style: Sendable {
        let seed: UInt64
        /// Fraction of the height where the tallest towers reach.
        let topBase: Double
        /// How far the valleys between towers drop, as a fraction of the height.
        let topRelief: Double
        /// Fraction of the height for the underside of the mass.
        let baseLevel: Double
        let baseVariation: Double
        /// Top billow radius as a fraction of the height.
        let billowRadius: Double
    }

    private struct Drift: Sendable {
        let amplitude: Double
        let period: Double
        let phase: Double
    }

    private static let styles: [Style] = [
        Style(seed: 0x3A7F_11C2_9D04_B6E1, topBase: 0.00, topRelief: 0.24, baseLevel: 0.31,
              baseVariation: 0.03, billowRadius: 0.070),
        Style(seed: 0x6C1D_E42A_8B95_0F37, topBase: -0.01, topRelief: 0.30, baseLevel: 0.37,
              baseVariation: 0.035, billowRadius: 0.092),
        Style(seed: 0xB2E4_5F09_17AC_D863, topBase: -0.03, topRelief: 0.33, baseLevel: 0.41,
              baseVariation: 0.04, billowRadius: 0.115),
    ]

    /// Parallax: the near layer moves most. Each amplitude stays within the Forecast spec's plus or minus 6 to 8 points.
    private static let drifts: [Drift] = [
        Drift(amplitude: 3, period: 19, phase: 0.4),
        Drift(amplitude: 5, period: 13, phase: 1.9),
        Drift(amplitude: 8, period: 9, phase: 3.6),
    ]

    /// Three layers of billows for `size`. Returns an empty array for zero, negative or non-finite sizes.
    static func layers(in size: CGSize) -> [Layer] {
        guard isUsable(size) else { return [] }
        return styles.enumerated().map { index, style in
            Layer(index: index, billows: billows(style: style, size: size))
        }
    }

    /// The underside of the near layer at horizontal position `x`. Lightning starts here.
    static func baseY(atX x: CGFloat, in size: CGSize) -> CGFloat {
        guard isUsable(size), x.isFinite else { return 0 }
        let near = styles[layerCount - 1]
        return CGFloat(underY(Double(x / size.width), style: near, height: Double(size.height)))
    }

    /// Horizontal drift of a layer at `time` (seconds, wall clock). Bounded by the layer's amplitude.
    static func drift(layer: Int, at time: Double) -> CGFloat {
        let motion = drifts[min(max(layer, 0), drifts.count - 1)]
        return CGFloat(motion.amplitude * sin(2 * Double.pi * time / motion.period + motion.phase))
    }

    private static func isUsable(_ size: CGSize) -> Bool {
        size.width.isFinite && size.height.isFinite && size.width > 0 && size.height > 0
    }

    private static func billows(style: Style, size: CGSize) -> [Billow] {
        let width = Double(size.width)
        let height = Double(size.height)
        let inset = Double(overscan)
        let coreX = width * 0.5
        let coreY = height * 0.22
        let radius0 = height * style.billowRadius
        var random = ThunderRandom(seed: style.seed)
        var result: [Billow] = []

        // 1. Crown: broad, flattened masses across the top, so the anvil reads as a dome.
        for fraction in [0.12, 0.38, 0.62, 0.88] {
            let x = width * fraction + width * 0.06 * random.signed()
            let y = height * (style.topBase + 0.02) + radius0 * 0.5
            result.append(makeBillow(
                x: x, y: y, radius: radius0 * random.range(1.4, 1.9), aspect: random.range(1.3, 1.8),
                lit: 0.25, tone: .mass, coreX: coreX, coreY: coreY
            ))
        }

        // 2. Interior: a solid body from the crown down to the underside, so the mass has no holes.
        let column = radius0 * 0.7
        var x = -inset
        while x < width + inset {
            let nx = x / width
            let top = topY(nx, style: style, height: height)
            let bottom = underY(nx, style: style, height: height)
            var y = top + radius0 * 0.35
            while y < bottom - radius0 * 0.2 {
                result.append(makeBillow(
                    x: x + column * 0.3 * random.signed(),
                    y: y + radius0 * 0.15 * random.signed(),
                    radius: radius0 * random.range(0.5, 0.75),
                    aspect: 1, lit: random.range(0.05, 0.3), tone: .mass, coreX: coreX, coreY: coreY
                ))
                y += radius0 * random.range(0.42, 0.55)
            }
            x += column * random.range(0.8, 1.15)
        }

        // 3. Crest: the towering top. Each billow has children on its upper arc, and grandchildren on theirs,
        //    so the edge is fractal rather than a smooth curve.
        var crestX = -inset
        while crestX < width + inset {
            let nx = crestX / width
            let detail = ThunderNoise.fbm(x: nx * 4.2, y: 0.5, seed: style.seed, octaves: 3)
            let r = radius0 * (0.55 + 0.9 * detail)
            let cy = topY(nx, style: style, height: height) + r * 0.9
            result.append(makeBillow(
                x: crestX, y: cy, radius: r, aspect: 1, lit: random.range(0.7, 0.95),
                tone: .crest, coreX: coreX, coreY: coreY
            ))
            let childCount = random.chance(0.5) ? 3 : 2
            for _ in 0..<childCount {
                let angle = random.range(-2.65, -0.49)
                let childRadius = r * random.range(0.42, 0.6)
                let reach = r - childRadius * 0.5
                let childX = crestX + cos(angle) * reach
                let childY = cy + sin(angle) * reach
                result.append(makeBillow(
                    x: childX, y: childY, radius: childRadius, aspect: 1, lit: random.range(0.6, 0.9),
                    tone: .crest, coreX: coreX, coreY: coreY
                ))
                for _ in 0..<2 {
                    let spread = angle + random.range(-0.7, 0.7)
                    let grandRadius = childRadius * random.range(0.45, 0.6)
                    let grandReach = childRadius - grandRadius * 0.5
                    result.append(makeBillow(
                        x: childX + cos(spread) * grandReach, y: childY + sin(spread) * grandReach,
                        radius: grandRadius, aspect: 1, lit: random.range(0.5, 0.85),
                        tone: .crest, coreX: coreX, coreY: coreY
                    ))
                }
            }
            crestX += r * random.range(0.5, 0.8)
        }

        // 4. Underside: flattened dark masses along the base, then ragged scud hanging below it.
        var baseX = -inset
        while baseX < width + inset {
            let nx = baseX / width
            result.append(makeBillow(
                x: baseX, y: underY(nx, style: style, height: height) - radius0 * 0.12,
                radius: radius0 * 0.55, aspect: 2.2, lit: 0, tone: .scud, coreX: coreX, coreY: coreY
            ))
            baseX += radius0 * random.range(0.5, 0.8)
        }
        for _ in 0..<22 {
            let sx = random.range(-inset, width + inset)
            let sy = underY(sx / width, style: style, height: height) + height * random.range(-0.01, 0.025)
            result.append(makeBillow(
                x: sx, y: sy, radius: height * random.range(0.012, 0.03),
                aspect: random.range(1.2, 2.4), lit: random.range(0, 0.2),
                tone: .scud, coreX: coreX, coreY: coreY
            ))
        }

        // 5. Fibres: thin horizontal streaks through the crown.
        for _ in 0..<12 {
            let sx = random.range(0, width)
            let sy = topY(sx / width, style: style, height: height) + radius0 * random.range(0.2, 1.4)
            result.append(makeBillow(
                x: sx, y: sy, radius: height * random.range(0.004, 0.009),
                aspect: random.range(6, 11), lit: random.range(0, 1),
                tone: .streak, coreX: coreX, coreY: coreY
            ))
        }
        return result
    }

    private static func topY(_ nx: Double, style: Style, height: Double) -> Double {
        height * (style.topBase + style.topRelief * (1 - dome(nx, seed: style.seed)))
    }

    private static func underY(_ nx: Double, style: Style, height: Double) -> Double {
        let wobble = ThunderNoise.fbm(x: nx * 3.3 + 11, y: 0.5, seed: style.seed &+ 0x5151, octaves: 3)
        return height * (style.baseLevel + style.baseVariation * (wobble - 0.5) * 2)
    }

    /// 1 on a tower, lower in the valleys between towers.
    private static func dome(_ nx: Double, seed: UInt64) -> Double {
        smoothstep(0.30, 0.78, ThunderNoise.fbm(x: nx * 2.6 + 0.37, y: 0.5, seed: seed, octaves: 4))
    }

    private static func smoothstep(_ edge0: Double, _ edge1: Double, _ value: Double) -> Double {
        let t = min(max((value - edge0) / (edge1 - edge0), 0), 1)
        return t * t * (3 - 2 * t)
    }

    private static func makeBillow(
        x: Double, y: Double, radius: Double, aspect: Double, lit: Double,
        tone: Billow.Tone, coreX: Double, coreY: Double
    ) -> Billow {
        let dx = coreX - x
        let dy = coreY - y
        let distance = (dx * dx + dy * dy).squareRoot()
        let spot = distance > 0 ? radius * 0.32 / distance : 0
        return Billow(
            center: CGPoint(x: CGFloat(x), y: CGFloat(y)),
            radius: CGFloat(radius),
            aspect: CGFloat(max(aspect, 1)),
            highlight: CGPoint(x: CGFloat(dx * spot), y: CGFloat(dy * spot)),
            lit: min(max(lit, 0), 1),
            tone: tone
        )
    }
}
