import Foundation
import Testing
@testable import PeriodCore

@Suite struct RedSunCloudsTests {
    /// One cumulus cloud with a single lobe at its centre, so the tests can place the sun against it.
    func singleLobeCloud() -> RedSunClouds {
        let cloud = RedSunClouds.Cloud(
            kind: .cumulus,
            depth: 1,
            anchor: 0,
            centreShare: 0.5,
            widthShare: 0.4,
            puffs: [RedSunClouds.Puff(x: 0, y: 0, radius: 0.2)],
            bands: []
        )
        return RedSunClouds(clouds: [cloud])
    }

    @Test func layoutIsDeterministicForASeed() {
        #expect(RedSunClouds.make(seed: 11) == RedSunClouds.make(seed: 11))
        #expect(RedSunClouds.make(seed: 11) != RedSunClouds.make(seed: 12))
    }

    @Test func standardLayoutHasNineCloudsSortedFarToNear() {
        let clouds = RedSunClouds.standard.clouds
        #expect(clouds.count == 9)
        let depths = clouds.map(\.depth)
        #expect(depths == depths.sorted())
    }

    @Test func cumulusHaveLobesAndStratusHaveLayers() {
        for cloud in RedSunClouds.standard.clouds {
            switch cloud.kind {
            case .cumulus:
                #expect(cloud.puffs.count >= 5)
                #expect(cloud.bands.isEmpty)
            case .stratus:
                #expect(cloud.bands.count >= 3)
                #expect(cloud.puffs.isEmpty)
            }
        }
    }

    @Test func placementsWrapInsideTheDriftLoop() {
        for time in Array(stride(from: -50.0, through: 400.0, by: 3.0)) {
            for placement in RedSunClouds.standard.placements(at: time, width: 390, height: 844) {
                let margin = placement.width * 0.75
                #expect(placement.x >= -margin - 1e-9 && placement.x < 390 + margin)
            }
        }
    }

    @Test func farCloudsDriftSlowerAndAreSmallerThanNearOnes() {
        #expect(RedSunClouds.driftSpeed(depth: 0) < RedSunClouds.driftSpeed(depth: 1))
        #expect(RedSunClouds.driftSpeed(depth: 0.5) > RedSunClouds.driftSpeed(depth: 0.1))
        #expect(RedSunClouds.scale(depth: 0) < RedSunClouds.scale(depth: 1))
    }

    @Test func emptyOrNonFiniteCanvasIsSafe() {
        #expect(RedSunClouds.standard.placements(at: 1, width: 0, height: 800).isEmpty)
        #expect(RedSunClouds.standard.placements(at: 1, width: -10, height: -10).isEmpty)
        #expect(RedSunClouds.standard.placements(at: .nan, width: 390, height: 844).count == 9)
    }

    @Test func stratusOnlyCloudsDoNotOccludeTheSun() {
        let stratusOnly = RedSunClouds(clouds: RedSunClouds.standard.clouds.filter { $0.kind == .stratus })
        let placements = stratusOnly.placements(at: 0, width: 390, height: 844)
        #expect(RedSunClouds.occlusion(of: placements, discX: 195, discY: 650, radius: 80) == 0)
        #expect(RedSunClouds.occlusion(of: [], discX: 0, discY: 0, radius: 10) == 0)
    }

    @Test func cloudCentredOnTheDiscOccludesIt() {
        let clouds = singleLobeCloud()
        let placement = clouds.placements(at: 0, width: 390, height: 844)[0]
        let occlusion = RedSunClouds.occlusion(
            of: [placement], discX: placement.x, discY: placement.y, radius: 60)
        #expect(occlusion > 0.9)
    }

    @Test func cloudEdgeOccludesPartially() {
        let clouds = singleLobeCloud()
        let placement = clouds.placements(at: 0, width: 390, height: 844)[0]
        let lobeRadius = 0.2 * placement.width
        // The disc centre sits lobeRadius + 30 away, and the disc radius is 60, so half the reach is covered.
        let partial = RedSunClouds.occlusion(
            of: [placement], discX: placement.x + lobeRadius + 30, discY: placement.y, radius: 60)
        #expect(abs(partial - 0.5) < 1e-9)
    }

    @Test func occlusionStaysWithinUnitRangeAndIsSafeWithoutARadius() {
        let placements = RedSunClouds.standard.placements(at: 12, width: 390, height: 844)
        for x in Array(stride(from: 0.0, through: 390.0, by: 30.0)) {
            for y in Array(stride(from: 0.0, through: 844.0, by: 60.0)) {
                let value = RedSunClouds.occlusion(of: placements, discX: x, discY: y, radius: 70)
                #expect(value >= 0 && value <= 1)
            }
        }
        #expect(RedSunClouds.occlusion(of: placements, discX: 195, discY: 600, radius: 0) == 0)
        #expect(RedSunClouds.occlusion(of: placements, discX: 195, discY: 600, radius: .nan) == 0)
    }
}
