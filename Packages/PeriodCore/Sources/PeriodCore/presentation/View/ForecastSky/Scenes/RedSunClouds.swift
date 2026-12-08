import Foundation

/// Layered clouds for the red sun scene. Each cloud drifts at its own depth, so near clouds move faster and read
/// larger and darker, while far clouds are smaller and take on the sky's haze. Layouts come from a fixed seed.
struct RedSunClouds: Equatable, Sendable {
    enum Kind: Sendable, Equatable {
        case cumulus
        case stratus
    }

    /// A lobe of a cumulus cloud, in cloud-width units from the cloud's centre.
    struct Puff: Sendable, Equatable {
        let x: Double
        let y: Double
        let radius: Double
    }

    /// A horizontal layer of a stratus cloud, in cloud-width units from the cloud's centre.
    struct Band: Sendable, Equatable {
        let y: Double
        let thickness: Double
        let length: Double
        let offset: Double
        let opacity: Double
    }

    struct Cloud: Sendable, Equatable {
        let kind: Kind
        /// 0 is the farthest layer, 1 the nearest.
        let depth: Double
        /// Start of the cloud on the drift loop, 0..<1.
        let anchor: Double
        /// Vertical centre as a share of the height, from the top.
        let centreShare: Double
        /// Width as a share of the canvas width, before the depth scale.
        let widthShare: Double
        /// Lobes of a cumulus. Empty for stratus.
        let puffs: [Puff]
        /// Layers of a stratus. Empty for cumulus.
        let bands: [Band]
    }

    /// A cloud placed on screen. `x` and `y` are the centre in points, and `width` is the width in points.
    struct Placement: Sendable {
        let cloud: Cloud
        let x: Double
        let y: Double
        let width: Double
    }

    /// Clouds sorted from far to near.
    let clouds: [Cloud]

    /// The scene's clouds, from a fixed seed.
    static let standard = make(seed: 0x52ED_5EA1)

    /// Drift speed in points per second. Near clouds move faster.
    static func driftSpeed(depth: Double) -> Double {
        let share = RedSunMath.clamped01(depth)
        return 3 + 22 * share * share
    }

    /// Size factor for a cloud at `depth`: far clouds are smaller.
    static func scale(depth: Double) -> Double {
        0.55 + 0.45 * RedSunMath.clamped01(depth)
    }

    /// Builds the layout from a seed. The same seed always gives the same clouds.
    static func make(seed: UInt64) -> RedSunClouds {
        var random = RedSunRandom(seed: seed)
        let layout: [(kind: Kind, depth: Double, centreShare: Double, widthShare: Double)] = [
            (kind: .stratus, depth: 0.05, centreShare: 0.10, widthShare: 0.55),
            (kind: .cumulus, depth: 0.15, centreShare: 0.30, widthShare: 0.34),
            (kind: .stratus, depth: 0.10, centreShare: 0.44, widthShare: 0.50),
            (kind: .cumulus, depth: 0.45, centreShare: 0.20, widthShare: 0.42),
            (kind: .stratus, depth: 0.55, centreShare: 0.36, widthShare: 0.60),
            (kind: .cumulus, depth: 0.50, centreShare: 0.52, widthShare: 0.38),
            (kind: .cumulus, depth: 0.90, centreShare: 0.28, widthShare: 0.46),
            (kind: .stratus, depth: 0.80, centreShare: 0.66, widthShare: 0.55),
            (kind: .stratus, depth: 0.95, centreShare: 0.60, widthShare: 0.70),
        ]
        let clouds = layout.map { entry -> Cloud in
            let anchor = random.nextUnit()
            var puffs: [Puff] = []
            var bands: [Band] = []
            if entry.kind == .cumulus {
                puffs = cumulusPuffs(&random)
            } else {
                bands = stratusBands(&random)
            }
            return Cloud(
                kind: entry.kind,
                depth: entry.depth,
                anchor: anchor,
                centreShare: entry.centreShare,
                widthShare: entry.widthShare,
                puffs: puffs,
                bands: bands
            )
        }
        return RedSunClouds(clouds: clouds.sorted { $0.depth < $1.depth })
    }

    /// Cloud placements at `time`, drifting with wrap-around. A cloud is fully off-screen when it wraps.
    func placements(at time: Double, width: Double, height: Double) -> [Placement] {
        guard width.isFinite, height.isFinite, width > 0, height > 0 else { return [] }
        let safeTime = time.isFinite ? time : 0
        return clouds.map { cloud -> Placement in
            let cloudWidth = width * cloud.widthShare * Self.scale(depth: cloud.depth)
            let margin = cloudWidth * 0.75
            let loop = width + 2 * margin
            let travelled = cloud.anchor * loop + Self.driftSpeed(depth: cloud.depth) * safeTime
            return Placement(
                cloud: cloud,
                x: RedSunMath.wrapped(travelled, modulus: loop) - margin,
                y: height * cloud.centreShare,
                width: cloudWidth
            )
        }
    }

    /// Share of a disc (the sun) covered by the clouds, 0...1. Only cumulus lobes block light. Far clouds block less.
    static func occlusion(of placements: [Placement], discX: Double, discY: Double, radius: Double) -> Double {
        guard radius > 0, radius.isFinite, discX.isFinite, discY.isFinite else { return 0 }
        var clear = 1.0
        for placement in placements {
            let weight = 0.35 + 0.65 * RedSunMath.clamped01(placement.cloud.depth)
            for puff in placement.cloud.puffs {
                let puffX = placement.x + puff.x * placement.width
                let puffY = placement.y + puff.y * placement.width
                let puffRadius = puff.radius * placement.width
                let dx = puffX - discX
                let dy = puffY - discY
                let distance = (dx * dx + dy * dy).squareRoot()
                let reach = (puffRadius + radius - distance) / radius
                clear *= 1 - RedSunMath.smoothstep(reach) * weight
            }
        }
        return RedSunMath.clamped01(1 - clear)
    }

    private static func cumulusPuffs(_ random: inout RedSunRandom) -> [Puff] {
        let count = 5 + Int(random.nextUnit() * 3)
        return (0..<count).map { index -> Puff in
            let share = Double(index) / Double(count - 1)
            let edge = 2 * abs(share - 0.5)
            let crown = 1 - edge * edge
            let radius = 0.085 + 0.07 * crown + 0.03 * random.nextUnit()
            return Puff(
                x: -0.36 + 0.72 * share + 0.04 * (random.nextUnit() - 0.5),
                y: 0.06 - radius + 0.03 * (random.nextUnit() - 0.5),
                radius: radius
            )
        }
    }

    private static func stratusBands(_ random: inout RedSunRandom) -> [Band] {
        let count = 3 + Int(random.nextUnit() * 2)
        return (0..<count).map { _ -> Band in
            Band(
                y: random.next(in: -0.035...0.035),
                thickness: random.next(in: 0.018...0.05),
                length: random.next(in: 0.55...1.0),
                offset: random.next(in: -0.22...0.22),
                opacity: random.next(in: 0.35...0.8)
            )
        }
    }
}
