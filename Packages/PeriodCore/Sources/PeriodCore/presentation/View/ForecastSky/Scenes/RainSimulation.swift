import Foundation

/// Pure, deterministic rain model with no SwiftUI dependency. The view steps it by the real frame time and draws a
/// copy of the result. Positions are in points with y growing downward; the bottom edge is y == height.
struct RainSimulation: Equatable, Sendable {
    /// Visible area in points. A non-positive or non-finite side turns every step into a no-op.
    struct Bounds: Equatable, Sendable {
        var width: Double
        var height: Double

        var isEmpty: Bool {
            !(width.isFinite && height.isFinite && width > 0 && height > 0)
        }
    }

    /// Terminal fall speeds in points per second at the far (depth 0) and near (depth 1) ends of the parallax range.
    struct Configuration: Equatable, Sendable {
        var farSpeed: Double
        var nearSpeed: Double

        /// iPhone: near drops fall at 900 pt/s, from the forecast design spec.
        static let phone = Configuration(farSpeed: 495, nearSpeed: 900)
        /// iPad: 1100 pt/s at the near end.
        static let pad = Configuration(farSpeed: 605, nearSpeed: 1100)
        /// Mac: streaks fall 500 to 800 pt/s.
        static let desktop = Configuration(farSpeed: 500, nearSpeed: 800)

        /// Desktop always uses `.desktop`. Otherwise a screen whose shorter side is at least 600 points counts as iPad.
        static func forBounds(_ bounds: Bounds, isDesktop: Bool) -> Configuration {
            if isDesktop { return .desktop }
            return min(bounds.width, bounds.height) >= 600 ? .pad : .phone
        }
    }

    /// A falling drop. `depth` 0 is far away (small, slow, soft); 1 is near (large, fast, sharp).
    struct Streak: Equatable, Sendable {
        var x: Double
        var y: Double
        var vx: Double
        var vy: Double
        let depth: Double
        let slope: Double
        let terminalSpeed: Double
        let radius: Double
        /// Set when this drop lands on the glass instead of reaching the bottom edge.
        let landing: GlassLanding?
    }

    /// Where a drop lands on the glass and the bead it becomes.
    struct GlassLanding: Equatable, Sendable {
        let y: Double
        let radius: Double
        let growthRate: Double
        let dryTime: Double
    }

    /// A droplet thrown up by an impact. It follows a ballistic arc and bounces on the bottom edge until it dies.
    struct Spray: Equatable, Sendable {
        var x: Double
        var y: Double
        var vx: Double
        var vy: Double
        let radius: Double
        var age: Double
        let lifetime: Double
        var bounces: Int
    }

    /// The splash left by a drop that reached the bottom edge.
    struct Impact: Equatable, Sendable {
        let x: Double
        var age: Double
        /// 0 to 1, from the speed the drop hit at.
        let strength: Double
        let radius: Double
        /// Peak half-width of the crown of water, in points.
        let crownWidth: Double
        /// Peak height of the crown, in points.
        let crownHeight: Double
    }

    static let maxStreaks = 120
    static let maxSprays = 200
    static let maxImpacts = 64
    /// Gravity in points per second squared.
    static let gravity = 1200.0
    /// The longest time applied in one call. A longer gap (backgrounding, a stalled frame) advances this much only.
    static let maxFrameStep = 1.0 / 20.0
    /// Physics runs in substeps no longer than this, so a fast drop cannot skip past the bottom edge.
    static let maxSubStep = 1.0 / 60.0
    /// Seconds for the intensity to ramp from 0 to full, eased in.
    static let rampDuration = 1.5
    /// Average time a drop spends in the air. New drops are spawned to hold the target population.
    static let airborneTime = 1.1
    /// Share of drops that land on the glass instead of reaching the bottom edge.
    static let glassChance = 0.04
    static let impactLifetime = 0.6
    static let flashPerImpact = 0.2
    static let wetFlashDecayRate = 2.8

    private(set) var streaks: [Streak] = []
    private(set) var sprays: [Spray] = []
    private(set) var impacts: [Impact] = []
    private(set) var glass = RainBeads()
    /// Simulated seconds since the scene started, after clamping.
    private(set) var elapsed = 0.0
    /// 0 to 1. Brightness of the wet bottom edge: each impact flashes it, then it decays.
    private(set) var wetFlash = 0.0
    var configuration: Configuration
    private var random: RainRandom
    private var spawnCarry = 0.0

    init(seed: UInt64, configuration: Configuration = .phone) {
        self.configuration = configuration
        random = RainRandom(seed: seed)
    }

    /// Streak population at an intensity: 120 at full intensity, 60 at 0.5, none at 0. Out-of-range values clamp.
    static func streakTarget(intensity: Double) -> Int {
        Int((Double(maxStreaks) * clampedIntensity(intensity)).rounded())
    }

    /// Vertical speed after `dt` under gravity with drag. Gravity pulls the speed up until it levels off at `terminal`.
    /// A zero or negative dt, or a non-positive terminal speed, returns the speed unchanged.
    static func fallSpeed(_ speed: Double, terminal: Double, dt: Double) -> Double {
        guard dt > 0, terminal > 0 else { return speed }
        let ratio = speed / terminal
        return speed + gravity * (1 - ratio * ratio) * dt
    }

    /// Scales an intensity into 0 through 1. NaN counts as no rain.
    static func clampedIntensity(_ value: Double) -> Double {
        value.isNaN ? 0 : min(max(value, 0), 1)
    }

    /// Seed for the static rain frame used by frozen scenes (widgets, Reduce Motion stills). Fixed, so the frame is
    /// the same on every render.
    static let frozenSeed: UInt64 = 0x5EED_F2A1_0000_0001
    /// Simulated seconds advanced before a frozen frame is taken: past `rampDuration`, so the rain is at full strength.
    static let frozenWarmUp = 2.0

    /// A fixed, deterministic rain frame: the same seed, warm-up and step size every time, so the same inputs always
    /// produce the same drops, beads and splashes. No clock is read.
    static func frozenFrame(intensity: Double, bounds: Bounds, configuration: Configuration) -> RainSimulation {
        var rain = RainSimulation(seed: frozenSeed, configuration: configuration)
        let frameTime = 1.0 / 30
        for _ in 0..<Int((frozenWarmUp / frameTime).rounded()) {
            rain.step(dt: frameTime, intensity: intensity, bounds: bounds)
        }
        return rain
    }

    /// 0 to 1 over `rampDuration`, eased in, so rain starts gently when the scene appears.
    var emergence: Double {
        let progress = min(max(elapsed / Self.rampDuration, 0), 1)
        return progress * progress
    }

    /// Advances the rain by `dt` seconds at the given intensity. A zero or negative dt, or empty bounds, changes nothing.
    mutating func step(dt: Double, intensity: Double, bounds: Bounds) {
        guard dt > 0, !bounds.isEmpty else { return }
        let total = min(dt, Self.maxFrameStep)
        elapsed += total
        let level = Self.clampedIntensity(intensity) * emergence
        var remaining = total
        while remaining > 0 {
            let slice = min(remaining, Self.maxSubStep)
            remaining -= slice
            advance(slice, level: level, bounds: bounds)
        }
    }

    private mutating func advance(_ slice: Double, level: Double, bounds: Bounds) {
        spawn(slice, level: level, bounds: bounds)
        moveStreaks(slice, bounds: bounds)
        moveSprays(slice, bounds: bounds)
        for index in impacts.indices {
            impacts[index].age += slice
        }
        impacts.removeAll { $0.age >= Self.impactLifetime }
        glass.step(slice, width: bounds.width, height: bounds.height)
        wetFlash = max(0, wetFlash - slice * Self.wetFlashDecayRate)
    }

    private mutating func spawn(_ slice: Double, level: Double, bounds: Bounds) {
        let target = Self.streakTarget(intensity: level)
        spawnCarry += Double(target) / Self.airborneTime * slice
        while spawnCarry >= 1, streaks.count < target {
            spawnCarry -= 1
            streaks.append(makeStreak(bounds: bounds))
        }
        spawnCarry = min(spawnCarry, 1)
    }

    private mutating func makeStreak(bounds: Bounds) -> Streak {
        // The depth distribution favours small values, so most drops are far away.
        let depth = pow(random.unit(), 1.6)
        let terminal = configuration.farSpeed + (configuration.nearSpeed - configuration.farSpeed) * depth
        let x = random.range(-0.04, 1.04) * bounds.width
        let y = random.range(-90, -6)
        let slope = random.range(0.05, 0.11)
        let startSpeed = 0.2 * terminal
        var landing: GlassLanding?
        if random.chance(Self.glassChance) {
            landing = GlassLanding(
                y: random.range(0.06, 0.9) * bounds.height,
                radius: random.range(1.4, 2.6) + 0.8 * depth,
                growthRate: random.range(0.12, 0.3),
                dryTime: random.range(3, 5)
            )
        }
        return Streak(
            x: x,
            y: y,
            vx: startSpeed * slope,
            vy: startSpeed,
            depth: depth,
            slope: slope,
            terminalSpeed: terminal,
            radius: 0.7 + 1.2 * depth,
            landing: landing
        )
    }

    private mutating func moveStreaks(_ slice: Double, bounds: Bounds) {
        var index = 0
        while index < streaks.count {
            var drop = streaks[index]
            drop.vy = Self.fallSpeed(drop.vy, terminal: drop.terminalSpeed, dt: slice)
            drop.vx = drop.vy * drop.slope
            drop.x += drop.vx * slice
            drop.y += drop.vy * slice

            if let landing = drop.landing, drop.y >= landing.y {
                glass.land(
                    x: drop.x,
                    y: landing.y,
                    radius: landing.radius,
                    growthRate: landing.growthRate,
                    dryTime: landing.dryTime
                )
                streaks.remove(at: index)
            } else if drop.y >= bounds.height {
                splash(drop, bounds: bounds)
                streaks.remove(at: index)
            } else if drop.x < -60 || drop.x > bounds.width + 60 {
                streaks.remove(at: index)
            } else {
                streaks[index] = drop
                index += 1
            }
        }
    }

    /// A drop hits the bottom edge: a crown and ripple, a wet-edge flash, and ballistic spray that bounces and fades.
    private mutating func splash(_ drop: Streak, bounds: Bounds) {
        let strength = min(drop.vy / 1000, 1)
        let x = min(max(drop.x, 0), bounds.width)
        impacts.append(Impact(
            x: x,
            age: 0,
            strength: strength,
            radius: drop.radius,
            crownWidth: 4 + 12 * strength,
            crownHeight: 3 + 9 * strength
        ))
        if impacts.count > Self.maxImpacts {
            impacts.removeFirst(impacts.count - Self.maxImpacts)
        }
        wetFlash = min(1, wetFlash + Self.flashPerImpact * strength)

        let count = 2 + Int(strength * 3) + (random.chance(0.4) ? 1 : 0)
        for _ in 0..<count where sprays.count < Self.maxSprays {
            let up = random.range(160, 460) * (0.45 + 0.55 * strength)
            let sideways = random.range(-240, 240) * (0.4 + 0.6 * strength)
            let radius = random.range(0.7, 1.5)
            let life = random.range(0.5, 0.8)
            sprays.append(Spray(
                x: x,
                y: bounds.height,
                vx: sideways,
                vy: -up,
                radius: radius,
                age: 0,
                lifetime: life,
                bounces: 0
            ))
        }
    }

    private mutating func moveSprays(_ slice: Double, bounds: Bounds) {
        var index = 0
        while index < sprays.count {
            var droplet = sprays[index]
            droplet.vy += Self.gravity * slice
            droplet.x += droplet.vx * slice
            droplet.y += droplet.vy * slice
            droplet.age += slice
            if droplet.y >= bounds.height {
                droplet.y = bounds.height
                if droplet.vy > 0 {
                    droplet.vy = -droplet.vy * 0.32
                    droplet.vx *= 0.6
                    droplet.bounces += 1
                }
            }
            let spent = droplet.age >= droplet.lifetime || droplet.bounces > 2
            let outside = droplet.x < 0 || droplet.x > bounds.width
            if spent || outside {
                sprays.remove(at: index)
            } else {
                sprays[index] = droplet
                index += 1
            }
        }
    }
}
