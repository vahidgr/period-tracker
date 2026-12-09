import CoreGraphics

/// Canvas geometry for the noData moor scene, in points (math-A §0). Zero, negative and non-finite sides count as
/// empty, as in `SunnyFrame`, so every derived value stays finite.
struct NoDataMoorFrame: Equatable, Sendable {
    let width: Double
    let height: Double

    init(width: Double, height: Double) {
        self.width = SunnyMath.length(width)
        self.height = SunnyMath.length(height)
    }

    init(size: CGSize) {
        self.init(width: Double(size.width), height: Double(size.height))
    }

    var isEmpty: Bool {
        width == 0 || height == 0
    }

    /// A = W / H. Zero for an empty frame.
    var aspect: Double {
        isEmpty ? 0 : width / height
    }

    /// Phase coordinate ξ = (u − 0.30)·A for a horizontal unit position u. Non-finite u counts as 0.
    func xi(u: Double) -> Double {
        (SunnyMath.finite(u) - 0.30) * aspect
    }

    /// Tree and ground wisps are hidden below 250 pt.
    var showsTree: Bool {
        height >= 250
    }

    var showsGroundWisps: Bool {
        height >= 250
    }

    /// The tarn rim is hidden below 120 pt.
    var showsRim: Bool {
        height >= 120
    }

    /// Ridge polyline step in points: min(3 pt, 0.0036H).
    var ridgeStep: Double {
        min(3, 0.0036 * height)
    }

    /// Fog and wisp edge step in points: min(6 pt, 0.0175H).
    var fogStep: Double {
        min(6, 0.0175 * height)
    }

    /// Sample x positions in points: evenly spaced, at most `step` apart, always including 0 and `width`.
    /// Empty when the frame or the step is not positive and finite. The segment count is capped at 10 000.
    func samples(step: Double) -> [Double] {
        guard !isEmpty, step > 0, step.isFinite else { return [] }
        // Clamp as a Double before converting, so a huge width cannot trap.
        let segments = Int(min(max((width / step).rounded(.up), 1), 10_000))
        return (0...segments).map { width * (Double($0) / Double(segments)) }
    }
}
