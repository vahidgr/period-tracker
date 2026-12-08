import Testing
@testable import PeriodCore

@Suite struct RainBeadsTests {
    static let width = 390.0
    static let height = 844.0
    static let frame = 1.0 / 60

    /// Steps the glass at 60 fps for `seconds`.
    func run(_ glass: inout RainBeads, seconds: Double) {
        for _ in 0..<Int((seconds * 60).rounded()) {
            glass.step(Self.frame, width: Self.width, height: Self.height)
        }
    }

    @Test func beadsBelowTheSlideThresholdStayPut() {
        var glass = RainBeads()
        glass.land(x: 120, y: 300, radius: 2, growthRate: 0, dryTime: 4)
        run(&glass, seconds: 3)
        #expect(glass.beads.count == 1)
        #expect(glass.beads.first?.y == 300)
        #expect(glass.beads.first?.isSliding == false)
        #expect(glass.marks.isEmpty)
    }

    @Test func beadsAboveTheThresholdSlideDownAndLeaveMarks() {
        var glass = RainBeads()
        glass.land(x: 120, y: 300, radius: 4.5, growthRate: 0, dryTime: 4)
        run(&glass, seconds: 1)
        #expect((glass.beads.first?.y ?? 0) > 300)
        #expect(glass.beads.first?.isSliding == true)
        #expect(!glass.marks.isEmpty)
    }

    @Test func stillBeadsGrowAtTheirGrowthRate() {
        var glass = RainBeads()
        glass.land(x: 50, y: 200, radius: 2, growthRate: 0.2, dryTime: 4)
        run(&glass, seconds: 1)
        #expect(abs((glass.beads.first?.radius ?? 0) - 2.2) < 1e-9)
    }

    @Test func landingOnABeadMergesIntoIt() {
        var glass = RainBeads()
        glass.land(x: 100, y: 400, radius: 3, growthRate: 0, dryTime: 4)
        glass.land(x: 101, y: 401, radius: 4, growthRate: 0, dryTime: 4)
        #expect(glass.beads.count == 1)
        // Areas add: sqrt(3^2 + 4^2) = 5.
        #expect(abs((glass.beads.first?.radius ?? 0) - 5) < 1e-9)
    }

    @Test func invalidLandingsAreIgnored() {
        var glass = RainBeads()
        glass.land(x: .nan, y: 10, radius: 2, growthRate: 0, dryTime: 4)
        glass.land(x: 10, y: 10, radius: 0, growthRate: 0, dryTime: 4)
        #expect(glass.beads.isEmpty)
    }

    @Test func beadCountIsCapped() {
        var glass = RainBeads()
        for index in 0..<(RainBeads.maxBeads * 2) {
            glass.land(x: Double(index) * 20, y: 300, radius: 2, growthRate: 0, dryTime: 4)
        }
        #expect(glass.beads.count == RainBeads.maxBeads)
    }

    @Test func watermarkCountIsCapped() {
        var glass = RainBeads()
        for index in 0..<40 {
            glass.land(x: 10 + Double(index) * 9, y: 20, radius: 4.5, growthRate: 0, dryTime: 5)
        }
        var peak = 0
        for _ in 0..<120 {
            glass.step(Self.frame, width: Self.width, height: Self.height)
            peak = max(peak, glass.marks.count)
        }
        #expect(peak > 0)
        #expect(peak <= RainBeads.maxMarks)
    }

    @Test func runningBeadLeavesTheGlassAndItsMarksDryOut() {
        var glass = RainBeads()
        glass.land(x: 200, y: 600, radius: 4.5, growthRate: 0, dryTime: 3)
        // The bead runs off the bottom edge in about four seconds.
        run(&glass, seconds: 6)
        #expect(glass.beads.isEmpty)
        #expect(!glass.marks.isEmpty)
        // Every mark is older than its three-second dry time by now.
        run(&glass, seconds: 5)
        #expect(glass.marks.isEmpty)
    }

    @Test func starvedBeadEvaporatesAway() {
        var glass = RainBeads()
        glass.land(x: 60, y: 200, radius: 1.2, growthRate: 0, dryTime: 4)
        run(&glass, seconds: 20)
        #expect(glass.beads.isEmpty)
    }

    @Test func landingFlashFadesOut() {
        var glass = RainBeads()
        glass.land(x: 60, y: 200, radius: 2, growthRate: 0, dryTime: 4)
        run(&glass, seconds: 0.1)
        let early = glass.beads.first?.flash ?? 0
        run(&glass, seconds: 0.3)
        #expect(early > 0.5)
        #expect((glass.beads.first?.flash ?? 1) < 1e-9)
    }
}
