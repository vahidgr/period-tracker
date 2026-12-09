import Foundation
import Testing
@testable import PeriodCore

private func approximately(_ value: Double, _ target: Double, tolerance: Double = 1e-9) -> Bool {
    abs(value - target) <= tolerance
}

@Suite struct SunnyOpticsTests {
    @Test func bloomIsFullAtTheSunAndFadesToNothingAtItsRadius() {
        let radius = 100.0
        #expect(approximately(SunnyOptics.bloomAlpha(distance: 0, radius: radius), 1))
        #expect(SunnyOptics.bloomAlpha(distance: radius, radius: radius) == 0)
        #expect(SunnyOptics.bloomAlpha(distance: radius * 3, radius: radius) == 0)
    }

    @Test func bloomFallsOffMonotonically() {
        let radius = 100.0
        var previous = 1.0
        var rises = 0
        for step in 0...100 {
            let alpha = SunnyOptics.bloomAlpha(distance: Double(step), radius: radius)
            if alpha > previous + 1e-12 { rises += 1 }
            previous = alpha
        }
        #expect(rises == 0)
    }

    @Test func bloomIgnoresNonFiniteDistancesAndEmptyRadii() {
        #expect(SunnyOptics.bloomAlpha(distance: .nan, radius: 100) == 0)
        #expect(SunnyOptics.bloomAlpha(distance: 5, radius: 0) == 0)
        #expect(SunnyOptics.bloomAlpha(distance: 5, radius: -10) == 0)
        #expect(SunnyOptics.bloomAlpha(distance: 5, radius: .infinity) == 0)
    }

    @Test func falloffHandlesNoStopsAndClampsItsInput() {
        #expect(SunnyOptics.falloff([], at: 0.5) == 0)
        #expect(approximately(SunnyOptics.falloff(SunnyOptics.bloomStops, at: -3), 1))
        #expect(SunnyOptics.falloff(SunnyOptics.bloomStops, at: 9) == 0)
    }

    @Test func bloomStaysBelowTheTextBudgetAtTheNearestBandPoint() {
        let sizes: [(width: Double, height: Double)] = [
            (402, 874), (874, 402), (1024, 1366), (507, 1366), (375, 667), (198, 242), (300, 300),
        ]
        var overBudget = 0
        for size in sizes {
            let budget = SunnyOptics.bloomAlphaAtBand(for: SunnyFrame(width: size.width, height: size.height))
            if budget > 0.05 { overBudget += 1 }
        }
        #expect(overBudget == 0)
    }

    @Test func bloomBudgetIsZeroForAnEmptyFrame() {
        #expect(SunnyOptics.bloomAlphaAtBand(for: SunnyFrame(width: 0, height: 874)) == 0)
    }

    @Test func sunSitsOutsideTheCentralBandInsideTheFrame() {
        let sun = SunnyOptics.sunUnit
        #expect(sun.x > SunnyLegibility.bandHigh || sun.y < SunnyLegibility.bandLow)
        #expect(sun.x >= 0 && sun.x <= 1 && sun.y >= 0 && sun.y <= 1)
    }

    @Test func frameReportsItsShorterSideAndDiagonal() {
        let frame = SunnyFrame(width: 3, height: 4)
        #expect(frame.shorter == 3)
        #expect(approximately(frame.diagonal, 5))
        #expect(frame.isEmpty == false)
    }

    @Test func frameTreatsZeroNegativeAndNonFiniteSidesAsEmpty() {
        let negative = SunnyFrame(width: -5, height: 300)
        #expect(negative.width == 0)
        #expect(negative.isEmpty)
        let broken = SunnyFrame(width: .nan, height: .infinity)
        #expect(broken.width == 0 && broken.height == 0)
        #expect(broken.shorter == 0)
        #expect(broken.diagonal == 0)
    }

    @Test func unitPointsStayInsideTheFrameForAnySize() {
        let sizes: [(width: Double, height: Double)] = [
            (0, 0), (1, 1), (402, 874), (874, 402), (1024, 1366), (1_000_000, 3),
        ]
        let samples = [0.0, 0.25, 0.5, 0.75, 1.0]
        var outside = 0
        for size in sizes {
            let frame = SunnyFrame(width: size.width, height: size.height)
            for x in samples {
                for y in samples {
                    let p = frame.point(SunnyPoint(x: x, y: y))
                    if p.x < 0 || p.x > frame.width || p.y < 0 || p.y > frame.height { outside += 1 }
                }
            }
        }
        #expect(outside == 0)
    }

    @Test func nonFiniteUnitPointsMapToTheOrigin() {
        let frame = SunnyFrame(width: 402, height: 874)
        let p = frame.point(SunnyPoint(x: .nan, y: .infinity))
        #expect(p.x == 0 && p.y == 0)
    }

    @Test func raysAreCappedDeterministicAndWithinTheirLimits() {
        #expect(SunnyOptics.rays(seed: 1, count: -2).isEmpty)
        #expect(SunnyOptics.rays(seed: 1, count: 50).count == SunnyOptics.maxRays)
        #expect(SunnyOptics.rays(seed: 8, count: 7) == SunnyOptics.rays(seed: 8, count: 7))
        var outOfLimits = 0
        for ray in SunnyOptics.rays(seed: 8, count: SunnyOptics.maxRays) {
            let inFan = abs(ray.angle - 3 * Double.pi / 4) <= 0.5 + 1e-9
            let inReach = (0.34...0.40).contains(ray.reach)
            let inStrength = (0.05...0.07).contains(ray.strength)
            let inWidth = (0.02...0.045).contains(ray.halfWidth)
            if !(inFan && inReach && inStrength && inWidth) { outOfLimits += 1 }
        }
        #expect(outOfLimits == 0)
    }

    @Test func rayLightInsideTheBandStaysSmall() {
        // The nearest band point is 0.1 of the diagonal from the sun, so a ray's alpha there is at most
        // strength * (1 - 0.1 / reach).
        var overBudget = 0
        for ray in SunnyOptics.rays(seed: 8, count: SunnyOptics.maxRays) {
            let inBand = ray.strength * max(0, 1 - 0.1 / ray.reach)
            if inBand > 0.05 { overBudget += 1 }
        }
        #expect(overBudget == 0)
    }

    @Test func rayRotationHoldsStillUnderReduceMotionAndTurnsSlowlyOtherwise() {
        for time in [0.0, 1.0, 500.0, 9_000_000] {
            #expect(SunnyOptics.rayRotation(time: time, reduceMotion: true) == 0)
        }
        #expect(SunnyOptics.rayRotation(time: 0, reduceMotion: false) == 0)
        let later = SunnyOptics.rayRotation(time: 10, reduceMotion: false)
        #expect(later > 0 && later < 2 * Double.pi)
        var outOfRange = 0
        for step in 0..<500 {
            let value = SunnyOptics.rayRotation(time: Double(step) * 7.3, reduceMotion: false)
            if value < 0 || value >= 2 * Double.pi { outOfRange += 1 }
        }
        #expect(outOfRange == 0)
    }

    @Test func coronaPulseBreathesBetweenNinetyFourAndOneHundredPercent() {
        var outside = 0
        var lowest = 1.0
        for step in 0..<700 {
            let value = SunnyOptics.coronaPulse(time: Double(step) * 0.1, reduceMotion: false)
            lowest = min(lowest, value)
            if value < 0.94 - 1e-9 || value > 1 + 1e-9 { outside += 1 }
        }
        #expect(outside == 0)
        #expect(lowest < 0.95)
        #expect(approximately(SunnyOptics.coronaPulse(time: 3, reduceMotion: true), 1))
    }

    @Test func lensGhostsSitOnScreenAndKeepTheirLightOutsideTheBand() {
        let ghosts = SunnyFlares.ghosts(seed: 2)
        #expect(ghosts.count == SunnyFlares.chainTargets.count * SunnyFlares.chainSteps.count)
        #expect(ghosts == SunnyFlares.ghosts(seed: 2))
        var outside = 0
        var inBandCount = 0
        var inBandUncapped = 0
        var outsideDimmed = 0
        for ghost in ghosts {
            let c = ghost.centre
            let inBand = (SunnyLegibility.bandLow...SunnyLegibility.bandHigh).contains(c.x)
                && (SunnyLegibility.bandLow...SunnyLegibility.bandHigh).contains(c.y)
            if !((0...1).contains(c.x) && (0...1).contains(c.y)) { outside += 1 }
            if inBand {
                inBandCount += 1
                if SunnyFlares.alpha(of: ghost) > SunnyLegibility.centreLiftCap + 1e-9 { inBandUncapped += 1 }
            } else if SunnyFlares.alpha(of: ghost) < 0.5 * ghost.strength {
                outsideDimmed += 1
            }
        }
        #expect(outside == 0)
        #expect(outsideDimmed == 0)
        #expect(inBandCount > 0)
        #expect(inBandUncapped == 0)
    }

    /// Signed cross product of (point - sun) and (frame centre - sun). Zero when the point lies on the optical axis.
    private func offAxis(_ point: SunnyPoint) -> Double {
        let sun = SunnyOptics.sunUnit
        let centre = SunnyPoint(x: 0.5, y: 0.5)
        return (point.x - sun.x) * (centre.y - sun.y) - (point.y - sun.y) * (centre.x - sun.x)
    }

    @Test func everyLensGhostLiesOnTheOpticalAxisThroughTheCentreAndTheSun() {
        for target in SunnyFlares.chainTargets {
            #expect(approximately(offAxis(target), 0, tolerance: 1e-12))
        }
        for ghost in SunnyFlares.ghosts(seed: 2) {
            #expect(approximately(offAxis(ghost.centre), 0, tolerance: 1e-12))
        }
        for ghost in SunnyFlares.ghosts(seed: 99) {
            #expect(approximately(offAxis(ghost.centre), 0, tolerance: 1e-12))
        }
    }

    @Test func offAxisGhostFailsTheAxisCheck() {
        let stray = SunnyFlareGhost(centre: SunnyPoint(x: 0, y: 0), radius: 0.03, strength: 0.5)
        #expect(abs(offAxis(stray.centre)) > 0.01)
    }

    @Test func firstChainGhostLiesOnTheLineFromTheSunToItsCorner() {
        let first = SunnyFlares.ghosts(seed: 2)[0]
        let target = SunnyFlares.chainTargets[0]
        let step = SunnyFlares.chainSteps[0]
        let expectedX = SunnyOptics.sunUnit.x + step * (target.x - SunnyOptics.sunUnit.x)
        let expectedY = SunnyOptics.sunUnit.y + step * (target.y - SunnyOptics.sunUnit.y)
        #expect(approximately(first.centre.x, expectedX))
        #expect(approximately(first.centre.y, expectedY))
    }

    @Test func ghostSizesAndStrengthsStayInTheirRanges() {
        for ghost in SunnyFlares.ghosts(seed: 2) {
            #expect((0.02...0.04).contains(ghost.radius))
            #expect((0.3...0.6).contains(ghost.strength))
        }
    }

    @Test func ghostInsideTheBandIsCutToTheCentreCap() {
        let ghost = SunnyFlareGhost(centre: SunnyPoint(x: 0.5, y: 0.5), radius: 0.03, strength: 1)
        #expect(SunnyFlares.alpha(of: ghost) <= SunnyLegibility.centreLiftCap + 1e-9)
    }

    @Test func ghostOutsideTheBandKeepsItsFullStrengthInTheCorner() {
        let ghost = SunnyFlareGhost(centre: SunnyPoint(x: 1, y: 1), radius: 0.03, strength: 0.5)
        #expect(approximately(SunnyFlares.alpha(of: ghost), 0.5))
    }
}
