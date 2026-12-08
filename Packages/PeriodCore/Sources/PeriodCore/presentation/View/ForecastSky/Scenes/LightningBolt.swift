import CoreGraphics
import Foundation

/// Seeded lightning channel geometry in view points. The trunk is midpoint displacement from the cloud base to
/// the terminus, anchored at both ends. Side branches leave the trunk and fork once more. Generated once per strike,
/// never per frame. Pure: CoreGraphics and Foundation only.
struct LightningBolt: Equatable, Sendable {
    /// A side branch. Level 1 leaves the trunk; level 2 leaves a level 1 branch and is drawn thinner.
    struct Branch: Equatable, Sendable {
        let points: [CGPoint]
        let level: Int
    }

    let origin: CGPoint
    let terminus: CGPoint
    /// From the origin (cloud base) down to the terminus.
    let trunk: [CGPoint]
    let branches: [Branch]

    /// True only for finite, non-empty bounds. Zero, negative and non-finite sizes are rejected.
    static func isUsable(_ bounds: CGRect) -> Bool {
        bounds.minX.isFinite && bounds.minY.isFinite && bounds.width.isFinite && bounds.height.isFinite
            && bounds.width > 0 && bounds.height > 0
    }

    /// Returns nil for unusable bounds, non-finite points, or a terminus that is not below the origin.
    static func generate(seed: UInt64, from origin: CGPoint, to terminus: CGPoint, in bounds: CGRect) -> LightningBolt? {
        let coordinates = [origin.x, origin.y, terminus.x, terminus.y]
        guard isUsable(bounds), coordinates.allSatisfy({ $0.isFinite }), terminus.y > origin.y else {
            return nil
        }
        var random = ThunderRandom(seed: seed)
        let dx = terminus.x - origin.x
        let dy = terminus.y - origin.y
        let length = (dx * dx + dy * dy).squareRoot()
        let trunk = displace(
            from: origin, to: terminus, depth: 8, amplitude: length * 0.12, roughness: 0.62,
            bounds: bounds, random: &random
        )
        let branches = makeBranches(
            trunk: trunk, origin: origin, terminus: terminus, bounds: bounds, random: &random
        )
        return LightningBolt(origin: origin, terminus: terminus, trunk: trunk, branches: branches)
    }

    /// The same channel for a later return stroke: interior points nudged sideways, and some branches dropped.
    /// The endpoints never move.
    func jittered(using random: inout ThunderRandom, amount: CGFloat) -> LightningBolt {
        var nudgedTrunk = trunk
        Self.nudge(&nudgedTrunk, amount: amount, random: &random)
        var keptBranches: [Branch] = []
        for branch in branches {
            guard random.chance(0.8) else { continue }
            var points = branch.points
            Self.nudge(&points, amount: amount, random: &random)
            keptBranches.append(Branch(points: points, level: branch.level))
        }
        return LightningBolt(origin: origin, terminus: terminus, trunk: nudgedTrunk, branches: keptBranches)
    }

    private static func nudge(_ points: inout [CGPoint], amount: CGFloat, random: inout ThunderRandom) {
        guard points.count > 2 else { return }
        for index in 1..<(points.count - 1) {
            points[index].x += CGFloat(random.signed()) * amount
        }
    }

    private static func makeBranches(
        trunk: [CGPoint], origin: CGPoint, terminus: CGPoint, bounds: CGRect, random: inout ThunderRandom
    ) -> [Branch] {
        let totalDrop = terminus.y - origin.y
        let maxPrimary = 5 + Int(random.unit() * 5)
        var primaryCount = 0
        var branches: [Branch] = []
        for index in stride(from: 12, to: trunk.count - 12, by: 16) where primaryCount < maxPrimary {
            guard random.chance(0.55) else { continue }
            let start = trunk[index]
            let remaining = terminus.y - start.y
            guard remaining > 0.12 * totalDrop else { continue }
            let angle = random.range(0.35, 0.8)
            let side: Double = random.chance(0.5) ? 1 : -1
            let length = Double(remaining) * random.range(0.28, 0.5)
            let end = clamp(offset(from: start, length: length, angle: angle, side: side), to: bounds)
            let primary = displace(
                from: start, to: end, depth: 5, amplitude: CGFloat(length * 0.10), roughness: 0.6,
                bounds: bounds, random: &random
            )
            branches.append(Branch(points: primary, level: 1))
            primaryCount += 1

            guard random.chance(0.45), primary.count > 4 else { continue }
            let fork = primary[primary.count / 2]
            let forkLength = length * random.range(0.35, 0.55)
            let forkAngle = angle + random.range(0.2, 0.6)
            let forkEnd = clamp(offset(from: fork, length: forkLength, angle: forkAngle, side: side), to: bounds)
            let secondary = displace(
                from: fork, to: forkEnd, depth: 3, amplitude: CGFloat(forkLength * 0.10), roughness: 0.6,
                bounds: bounds, random: &random
            )
            branches.append(Branch(points: secondary, level: 2))
        }
        return branches
    }

    /// Midpoint displacement: each segment gets a midpoint pushed along its normal by a shrinking random amount.
    private static func displace(
        from start: CGPoint, to end: CGPoint, depth: Int, amplitude: CGFloat, roughness: CGFloat,
        bounds: CGRect, random: inout ThunderRandom
    ) -> [CGPoint] {
        var points = [start, end]
        var amount = amplitude
        for _ in 0..<max(depth, 0) {
            var refined: [CGPoint] = []
            refined.reserveCapacity(points.count * 2)
            for index in 0..<(points.count - 1) {
                let a = points[index]
                let b = points[index + 1]
                refined.append(a)
                let dx = b.x - a.x
                let dy = b.y - a.y
                let length = (dx * dx + dy * dy).squareRoot()
                let shift = CGFloat(random.signed()) * amount
                let midX = (a.x + b.x) / 2
                let midY = (a.y + b.y) / 2
                let mid = length > 0
                    ? CGPoint(x: midX - dy / length * shift, y: midY + dx / length * shift)
                    : CGPoint(x: midX, y: midY)
                refined.append(clamp(mid, to: bounds))
            }
            refined.append(points[points.count - 1])
            points = refined
            amount *= roughness
        }
        return points
    }

    private static func offset(from point: CGPoint, length: Double, angle: Double, side: Double) -> CGPoint {
        CGPoint(
            x: point.x + CGFloat(side * length * sin(angle)),
            y: point.y + CGFloat(length * cos(angle))
        )
    }

    private static func clamp(_ point: CGPoint, to bounds: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(point.x, bounds.minX + 1), bounds.maxX - 1),
            y: min(max(point.y, bounds.minY), bounds.maxY)
        )
    }
}
