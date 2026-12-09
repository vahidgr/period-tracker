import Testing
@testable import PeriodCore

@Suite struct RainSimulationTests {
    static let phone = RainSimulation.Bounds(width: 390, height: 844)
    static let frame = 1.0 / 30

    /// Steps the rain at 30 fps for `seconds`, as the view does.
    func run(
        _ rain: inout RainSimulation,
        seconds: Double,
        intensity: Double,
        bounds: RainSimulation.Bounds = RainSimulationTests.phone
    ) {
        for _ in 0..<Int((seconds * 30).rounded()) {
            rain.step(dt: Self.frame, intensity: intensity, bounds: bounds)
        }
    }

    @Test func gravityIncreasesDownwardSpeed() {
        let fromRest = RainSimulation.fallSpeed(0, terminal: 900, dt: 1.0 / 60)
        let fromMoving = RainSimulation.fallSpeed(300, terminal: 900, dt: 1.0 / 60)
        #expect(fromRest > 0)
        #expect(fromMoving > 300)
    }

    @Test func dragLevelsOffAtTheTerminalSpeed() {
        var speed = 0.0
        for _ in 0..<600 {
            speed = RainSimulation.fallSpeed(speed, terminal: 900, dt: 1.0 / 60)
        }
        #expect(abs(speed - 900) < 9)
        // A faster-than-terminal drop is pulled back, not sped up.
        #expect(RainSimulation.fallSpeed(1000, terminal: 900, dt: 1.0 / 60) < 1000)
    }

    @Test func zeroDtLeavesFallSpeedUnchanged() {
        #expect(RainSimulation.fallSpeed(120, terminal: 900, dt: 0) == 120)
    }

    @Test func zeroDtLeavesTheModelUnchanged() {
        var rain = RainSimulation(seed: 4)
        run(&rain, seconds: 1, intensity: 1)
        let before = rain
        rain.step(dt: 0, intensity: 1, bounds: Self.phone)
        #expect(rain == before)
    }

    @Test func intensityZeroSpawnsNothing() {
        var rain = RainSimulation(seed: 1)
        run(&rain, seconds: 5, intensity: 0)
        #expect(rain.streaks.isEmpty)
        #expect(rain.sprays.isEmpty)
        #expect(rain.impacts.isEmpty)
        #expect(rain.glass.beads.isEmpty)
    }

    @Test func nanIntensityIsTreatedAsNoRain() {
        var rain = RainSimulation(seed: 1)
        run(&rain, seconds: 3, intensity: .nan)
        #expect(rain.streaks.isEmpty)
    }

    @Test func streakTargetMatchesTheDesignSpec() {
        // Forecast spec: about 60 streaks for light rain (0.5) and 120 for storms (1.0).
        #expect(RainSimulation.streakTarget(intensity: 0.5) == 60)
        #expect(RainSimulation.streakTarget(intensity: 1) == 120)
        #expect(RainSimulation.streakTarget(intensity: 0) == 0)
        #expect(RainSimulation.streakTarget(intensity: 5) == 120)
        #expect(RainSimulation.streakTarget(intensity: -1) == 0)
        #expect(RainSimulation.streakTarget(intensity: .nan) == 0)
    }

    @Test func rainStartsSparse() {
        var rain = RainSimulation(seed: 12)
        run(&rain, seconds: 0.2, intensity: 1)
        #expect(rain.streaks.count <= 3)
    }

    @Test func emergenceRampsInOverOnePointFiveSeconds() {
        var rain = RainSimulation(seed: 2)
        #expect(rain.emergence == 0)
        // 0.5 s is one third of the ramp, eased in: (1/3)^2 = 1/9.
        run(&rain, seconds: 0.5, intensity: 1)
        #expect(abs(rain.emergence - 1.0 / 9.0) < 1e-9)
        run(&rain, seconds: 1.0, intensity: 1)
        #expect(abs(rain.emergence - 1) < 1e-9)
    }

    @Test func largeFrameGapsAreClamped() {
        var rain = RainSimulation(seed: 13)
        rain.step(dt: 100, intensity: 1, bounds: Self.phone)
        #expect(rain.elapsed == RainSimulation.maxFrameStep)
    }

    @Test func zeroSizeBoundsAreSafe() {
        var rain = RainSimulation(seed: 4)
        rain.step(dt: 1.0 / 30, intensity: 1, bounds: .init(width: 0, height: 0))
        rain.step(dt: 1.0 / 30, intensity: 1, bounds: .init(width: -10, height: 500))
        rain.step(dt: 1.0 / 30, intensity: 1, bounds: .init(width: .nan, height: 500))
        #expect(rain.streaks.isEmpty)
        #expect(rain.elapsed == 0)
    }

    @Test func sameSeedGivesTheSameRain() {
        var first = RainSimulation(seed: 77)
        var second = RainSimulation(seed: 77)
        run(&first, seconds: 5, intensity: 0.5)
        run(&second, seconds: 5, intensity: 0.5)
        #expect(first == second)
    }

    /// The scene now draws at the display rate (120 Hz on ProMotion, 60 Hz otherwise), so rain speed must depend on
    /// elapsed time only, not on how many frames pass.
    @Test func motionIsTheSameAtThirtyAndOneHundredTwentyFramesPerSecond() {
        var slow = RainSimulation(seed: 91)
        var fast = RainSimulation(seed: 91)
        for _ in 0..<90 { slow.step(dt: 1.0 / 30, intensity: 1, bounds: Self.phone) }
        for _ in 0..<360 { fast.step(dt: 1.0 / 120, intensity: 1, bounds: Self.phone) }
        #expect(abs(slow.elapsed - fast.elapsed) < 1e-9)
        #expect(!slow.streaks.isEmpty)
        #expect(abs(slow.streaks.count - fast.streaks.count) <= 4)
        let slowMean = slow.streaks.map(\.y).reduce(0, +) / Double(slow.streaks.count)
        let fastMean = fast.streaks.map(\.y).reduce(0, +) / Double(fast.streaks.count)
        #expect(abs(slowMean - fastMean) < 0.05 * Self.phone.height)
    }

    @Test func populationStaysBounded() {
        var rain = RainSimulation(seed: 21)
        var peakStreaks = 0
        var peakSprays = 0
        var peakImpacts = 0
        var peakBeads = 0
        var peakMarks = 0
        for _ in 0..<600 {
            rain.step(dt: Self.frame, intensity: 1, bounds: Self.phone)
            peakStreaks = max(peakStreaks, rain.streaks.count)
            peakSprays = max(peakSprays, rain.sprays.count)
            peakImpacts = max(peakImpacts, rain.impacts.count)
            peakBeads = max(peakBeads, rain.glass.beads.count)
            peakMarks = max(peakMarks, rain.glass.marks.count)
        }
        #expect(peakStreaks >= 100)
        #expect(peakStreaks <= RainSimulation.maxStreaks)
        #expect(peakSprays <= RainSimulation.maxSprays)
        #expect(peakImpacts <= RainSimulation.maxImpacts)
        #expect(peakBeads <= RainBeads.maxBeads)
        #expect(peakMarks <= RainBeads.maxMarks)
    }

    @Test func dropsReachTheBottomEdgeAndSplash() {
        var rain = RainSimulation(seed: 11)
        var sawSplash = false
        for _ in 0..<90 {
            rain.step(dt: Self.frame, intensity: 1, bounds: Self.phone)
            if !rain.sprays.isEmpty || !rain.impacts.isEmpty {
                sawSplash = true
            }
        }
        #expect(sawSplash)
    }

    @Test func splashParticlesStayInBoundsAndDieOut() {
        var rain = RainSimulation(seed: 3)
        var leftBounds = false
        for _ in 0..<120 {
            rain.step(dt: Self.frame, intensity: 1, bounds: Self.phone)
            for spray in rain.sprays where spray.y > Self.phone.height || spray.x < 0 || spray.x > Self.phone.width {
                leftBounds = true
            }
        }
        #expect(!rain.sprays.isEmpty)
        #expect(!leftBounds)

        // With the rain switched off, the last drops land, the spray bounces and fades, and the wet edge dries.
        run(&rain, seconds: 4, intensity: 0)
        #expect(rain.streaks.isEmpty)
        #expect(rain.sprays.isEmpty)
        #expect(rain.impacts.isEmpty)
        #expect(rain.wetFlash == 0)
    }

    @Test func dropsLandOnTheGlassAsBeads() {
        var rain = RainSimulation(seed: 15)
        var peakBeads = 0
        for _ in 0..<600 {
            rain.step(dt: Self.frame, intensity: 1, bounds: Self.phone)
            peakBeads = max(peakBeads, rain.glass.beads.count)
        }
        #expect(peakBeads > 0)
    }

    @Test func parallaxKeepsSpeedsWithinTheConfiguredRange() {
        var rain = RainSimulation(seed: 31)
        var allWithinRange = true
        var sawNear = false
        var sawFar = false
        for _ in 0..<300 {
            rain.step(dt: Self.frame, intensity: 1, bounds: Self.phone)
            for drop in rain.streaks {
                if drop.terminalSpeed < rain.configuration.farSpeed - 1e-9
                    || drop.terminalSpeed > rain.configuration.nearSpeed + 1e-9 {
                    allWithinRange = false
                }
                if drop.depth > 0.8 { sawNear = true }
                if drop.depth < 0.2 { sawFar = true }
            }
        }
        #expect(allWithinRange)
        #expect(sawNear)
        #expect(sawFar)
    }

    @Test func configurationFollowsTheScreenAndPlatform() {
        let iPhone = RainSimulation.Bounds(width: 390, height: 844)
        let iPad = RainSimulation.Bounds(width: 820, height: 1180)
        let window = RainSimulation.Bounds(width: 360, height: 460)
        #expect(RainSimulation.Configuration.forBounds(iPhone, isDesktop: false) == .phone)
        #expect(RainSimulation.Configuration.forBounds(iPad, isDesktop: false) == .pad)
        #expect(RainSimulation.Configuration.forBounds(window, isDesktop: true) == .desktop)
    }

    @Test func frozenFrameIsDeterministic() {
        let config = RainSimulation.Configuration.phone
        let first = RainSimulation.frozenFrame(intensity: 1, bounds: Self.phone, configuration: config)
        let second = RainSimulation.frozenFrame(intensity: 1, bounds: Self.phone, configuration: config)
        #expect(first == second)
        #expect(!first.streaks.isEmpty)
        #expect(first.elapsed > 0)
    }

    @Test func frozenFrameIsFullyRampedAndDiffersFromAnEarlyFrame() {
        let config = RainSimulation.Configuration.phone
        let frozen = RainSimulation.frozenFrame(intensity: 0.5, bounds: Self.phone, configuration: config)
        #expect(frozen.emergence == 1)
        var early = RainSimulation(seed: RainSimulation.frozenSeed, configuration: config)
        run(&early, seconds: 0.5, intensity: 0.5)
        #expect(early != frozen)
    }

    @Test func frozenFrameWithZeroIntensityHasNoDrops() {
        let frozen = RainSimulation.frozenFrame(intensity: 0, bounds: Self.phone, configuration: .phone)
        #expect(frozen.streaks.isEmpty)
        #expect(frozen.sprays.isEmpty)
        #expect(frozen.impacts.isEmpty)
    }

    @Test func frozenFrameWithEmptyBoundsIsStillEmpty() {
        let empty = RainSimulation.Bounds(width: 0, height: 844)
        let frozen = RainSimulation.frozenFrame(intensity: 1, bounds: empty, configuration: .phone)
        #expect(frozen.streaks.isEmpty)
        #expect(frozen.elapsed == 0)
    }
}
