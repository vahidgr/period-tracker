import Foundation

/// Water on the glass. A drop that lands becomes a bead, beads it touches merge, and a bead that grows past the slide
/// threshold runs down under gravity, leaving a water mark that dries out over a few seconds.
struct RainBeads: Equatable, Sendable {
    /// A bead of water on the glass. Radius is in points; y grows downward.
    struct Bead: Equatable, Sendable {
        var x: Double
        var y: Double
        var radius: Double
        let growthRate: Double
        let dryTime: Double
        /// Zero while the bead sits still; positive once it has started to slide.
        var slideSpeed: Double
        /// Seconds since the drop landed.
        var age: Double
        /// 1 at landing, falling to 0 over `flashDuration`. Drives the specular flash.
        var flash: Double
        /// y where the last water mark ended, so marks are laid every `markSpacing` points.
        var anchorY: Double
        /// Phase of the stick-slip wobble while sliding.
        var wobble: Double

        var isSliding: Bool { slideSpeed > 0 }

        /// Horizontal position including the stick-slip wobble.
        var displayX: Double { isSliding ? x + 0.7 * sin(wobble) : x }
    }

    /// One straight piece of a water mark: fresh at age 0, fully dry at `lifetime`.
    struct WaterMark: Equatable, Sendable {
        let x0: Double
        let y0: Double
        let x1: Double
        let y1: Double
        let halfWidth: Double
        var age: Double
        let lifetime: Double

        /// 1 when fresh, 0 when dry.
        var wetness: Double { max(0, 1 - age / lifetime) }
    }

    static let slideRadius = 3.6
    static let minimumRadius = 1.0
    static let maxRadius = 9.0
    static let maxBeads = 64
    static let maxMarks = 240
    static let markSpacing = 9.0
    static let markHalfWidthRatio = 0.42
    static let slideGravity = 380.0
    static let waterLossRate = 0.3
    static let evaporationStart = 12.0
    static let evaporationRate = 0.05
    static let flashDuration = 0.25

    private(set) var beads: [Bead] = []
    private(set) var marks: [WaterMark] = []

    /// A drop lands at (x, y). It merges into a bead it touches, or starts a new bead. Invalid input is ignored.
    mutating func land(x: Double, y: Double, radius: Double, growthRate: Double, dryTime: Double) {
        guard x.isFinite, y.isFinite, radius > 0 else { return }
        if let index = beads.firstIndex(where: { Self.touches($0, x: x, y: y, radius: radius) }) {
            beads[index].radius = Self.merged(beads[index].radius, radius)
            return
        }
        if beads.count >= Self.maxBeads,
           let smallest = beads.indices.min(by: { beads[$0].radius < beads[$1].radius }) {
            beads.remove(at: smallest)
        }
        beads.append(Bead(
            x: x,
            y: y,
            radius: min(radius, Self.maxRadius),
            growthRate: growthRate,
            dryTime: max(0.5, dryTime),
            slideSpeed: 0,
            age: 0,
            flash: 1,
            anchorY: y,
            wobble: x * 0.37
        ))
    }

    /// Advances the water by `dt` seconds. Beads grow, slide once large enough, shed water as they run, and marks dry.
    mutating func step(_ dt: Double, width: Double, height: Double) {
        guard dt > 0, width > 0, height > 0 else { return }

        for index in marks.indices {
            marks[index].age += dt
        }
        marks.removeAll { $0.age >= $0.lifetime }

        for index in beads.indices {
            beads[index].age += dt
            beads[index].flash = max(0, beads[index].flash - dt / Self.flashDuration)
            if beads[index].isSliding {
                slide(index, dt: dt)
            } else {
                beads[index].radius = min(Self.maxRadius, beads[index].radius + beads[index].growthRate * dt)
                if beads[index].age > Self.evaporationStart {
                    beads[index].radius -= Self.evaporationRate * dt
                }
                if beads[index].radius >= Self.slideRadius {
                    // Starts from rest; gravity takes over in the slide step.
                    beads[index].slideSpeed = 6
                }
            }
        }

        coalesce()
        beads.removeAll { bead in
            bead.radius < Self.minimumRadius
                || bead.y - bead.radius > height
                || bead.x + bead.radius < 0
                || bead.x - bead.radius > width
        }
        if marks.count > Self.maxMarks {
            marks.removeFirst(marks.count - Self.maxMarks)
        }
    }

    /// Gravity with drag toward a terminal speed that rises with size. A sliding bead sheds water and lays marks.
    private mutating func slide(_ index: Int, dt: Double) {
        var bead = beads[index]
        let excess = max(0, bead.radius - Self.slideRadius)
        let terminal = min(160, 40 + 60 * excess)
        let ratio = min(1, bead.slideSpeed / terminal)
        bead.slideSpeed += Self.slideGravity * (1 - bead.slideSpeed / terminal) * dt
        bead.y += bead.slideSpeed * dt
        bead.wobble += 7 * dt
        bead.radius -= Self.waterLossRate * ratio * dt

        if bead.y - bead.anchorY >= Self.markSpacing {
            marks.append(WaterMark(
                x0: bead.x,
                y0: bead.anchorY,
                x1: bead.x,
                y1: bead.y,
                halfWidth: max(0.6, bead.radius * Self.markHalfWidthRatio),
                age: 0,
                lifetime: bead.dryTime
            ))
            bead.anchorY = bead.y
        }
        beads[index] = bead
    }

    /// Overlapping beads merge. The larger one keeps its place and state, and the area is conserved.
    private mutating func coalesce() {
        var index = 0
        while index < beads.count {
            var other = index + 1
            while other < beads.count {
                let a = beads[index]
                let b = beads[other]
                if Self.touches(a, x: b.x, y: b.y, radius: b.radius) {
                    var kept = a.radius >= b.radius ? a : b
                    kept.radius = Self.merged(a.radius, b.radius)
                    beads[index] = kept
                    beads.remove(at: other)
                } else {
                    other += 1
                }
            }
            index += 1
        }
    }

    private static func touches(_ bead: Bead, x: Double, y: Double, radius: Double) -> Bool {
        let dx = bead.x - x
        let dy = bead.y - y
        let reach = bead.radius + radius
        return dx * dx + dy * dy < reach * reach
    }

    private static func merged(_ a: Double, _ b: Double) -> Double {
        min(maxRadius, (a * a + b * b).squareRoot())
    }
}
