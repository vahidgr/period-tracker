import Foundation

/// Layout of the red sun scene in points. The horizon is the crest of the dunes. The sun sits on it and sinks
/// partway behind it as it fades, by at most 0.35 of its radius, so it never fully sets. Pure, so the composition
/// can be checked for any canvas size, including empty ones.
struct RedSunGeometry: Equatable, Sendable {
    /// Dune crest as a share of the height, from the top.
    static let horizonShare = 0.82
    /// Disc radius as a share of the width, capped at a share of the height.
    static let radiusShareOfWidth = 0.20
    static let radiusShareOfHeight = 0.30
    /// Centre height above the crest when fully risen, as a share of the radius.
    static let centreLift = 0.30

    let width: Double
    let height: Double

    init(size: CGSize) {
        self.init(width: Double(size.width), height: Double(size.height))
    }

    /// Negative and non-finite sizes count as zero.
    init(width: Double, height: Double) {
        self.width = width.isFinite ? max(width, 0) : 0
        self.height = height.isFinite ? max(height, 0) : 0
    }

    var horizonY: Double {
        height * Self.horizonShare
    }

    var sunRadius: Double {
        min(width * Self.radiusShareOfWidth, height * Self.radiusShareOfHeight)
    }

    /// Disc centre in points. `sink` is the share of the radius below the risen position, clamped to 0...1.
    func sunCentre(sink: Double) -> CGPoint {
        let share = RedSunMath.clamped01(sink)
        let y = horizonY - sunRadius * Self.centreLift + sunRadius * share
        return CGPoint(x: CGFloat(width / 2), y: CGFloat(y))
    }

    /// Dune crest height in points at `x`: two slow swells, so the crest is never flat.
    func ridgeY(atX x: Double) -> Double {
        guard width > 0 else { return horizonY }
        let swell = height * 0.010 * sin(2 * Double.pi * x / (width * 0.8) + 0.6)
        let ripple = height * 0.006 * sin(2 * Double.pi * x / (width * 0.31) + 2.1)
        return horizonY + swell + ripple
    }
}
