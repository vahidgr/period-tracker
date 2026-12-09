import Foundation
import Testing
@testable import PeriodCore

private func near(_ value: Double, _ target: Double, tolerance: Double = 1e-5) -> Bool {
    abs(value - target) <= tolerance
}

private let iPhone = NoDataMoorFrame(width: 393, height: 852)

@Suite struct NoDataMoorTerrainTests {
    @Test func ridgeWorkedExampleE1MatchesTheSpec() {
        // math-A E1: R2 at u = 0.5 on the 393 × 852 frame gives v = 0.776977.
        let v = NoDataMoorTerrain.crest(.r2, xi: iPhone.xi(u: 0.5))
        #expect(near(v, 0.776977, tolerance: 1e-6))
        #expect(near(v * iPhone.height, 661.98, tolerance: 0.01))
    }

    @Test func ridgeRangesMatchTheTable() {
        let expected: [NoDataMoorTerrain.RidgeID: (top: Double, max: Double)] = [
            .r4: (0.662, 0.698), .r3: (0.700, 0.750), .r2: (0.754, 0.826), .r1: (0.8245, 0.9255),
        ]
        for id in NoDataMoorTerrain.RidgeID.allCases {
            let ridge = NoDataMoorTerrain.ridge(id)
            #expect(near(ridge.topV, expected[id]!.top, tolerance: 1e-4))
            #expect(near(ridge.maxCrestV, expected[id]!.max, tolerance: 1e-4))
            var low = Double.infinity
            var high = -Double.infinity
            for step in 0...4000 {
                let v = NoDataMoorTerrain.crest(ridge, xi: -3 + 6 * Double(step) / 4000)
                low = min(low, v)
                high = max(high, v)
            }
            #expect(low >= ridge.topV - 1e-9)
            #expect(high <= ridge.maxCrestV + 1e-9)
        }
    }

    @Test func crestSlopesStayWithinTheStatedBounds() {
        // Maximum slope is Σ a·2π/λ (O1). Bounds in degrees from math-A §8: 8.9, 15.4, 26.3, 45.1.
        let bounds: [NoDataMoorTerrain.RidgeID: Double] = [.r4: 8.9, .r3: 15.4, .r2: 26.3, .r1: 45.1]
        for id in NoDataMoorTerrain.RidgeID.allCases {
            let ridge = NoDataMoorTerrain.ridge(id)
            let analytic = ridge.terms.reduce(0) { $0 + $1.amplitude * 2 * Double.pi / $1.wavelength }
            #expect(atan(analytic) * 180 / Double.pi <= bounds[id]! + 0.1)
            let h = 1e-6
            var worst = 0.0
            for step in 0...2000 {
                let xi = -2 + 4 * Double(step) / 2000
                let slope = (NoDataMoorTerrain.crest(ridge, xi: xi + h) - NoDataMoorTerrain.crest(ridge, xi: xi)) / h
                worst = max(worst, abs(slope))
            }
            #expect(worst <= analytic + 1e-3)
        }
    }

    @Test func tarnSpanKeepsR2AboveAndR1BelowTheTarn() {
        let frames = [iPhone, NoDataMoorFrame(width: 1366, height: 1024), NoDataMoorFrame(width: 1024, height: 1366)]
        for frame in frames {
            let tarn = NoDataMoorTerrain.tarn(frame: frame)
            let span = tarn.rx / frame.height
            #expect(span <= 0.13 + 1e-12)
            var r2Max = -Double.infinity
            var r1Min = Double.infinity
            for step in 0...400 {
                let xi = -span + 2 * span * Double(step) / 400
                r2Max = max(r2Max, NoDataMoorTerrain.crest(.r2, xi: xi))
                r1Min = min(r1Min, NoDataMoorTerrain.crest(.r1, xi: xi))
            }
            // The spec figure 0.7897 is rounded from the computed maximum 0.78972 at rx/H = 0.13.
            #expect(r2Max <= 0.7898)
            #expect(r1Min >= 0.8927)
        }
    }

    @Test func treeWorkedExampleE3MatchesTheSpec() {
        let tree = NoDataMoorTerrain.tree(frame: iPhone)
        #expect(near(tree.baseV, 0.794464, tolerance: 1e-6))
        #expect(near(tree.trunkTop.x, 285.09, tolerance: 0.01))
        #expect(near(tree.trunkTop.y, 666.88, tolerance: 0.01))
        #expect(near(tree.trunkTop.y, iPhone.height * tree.baseV - 0.011738 * iPhone.height, tolerance: 1e-9))
        #expect(tree.crownDegrees == -10)
        #expect(near(tree.crownWidth, 0.014 * iPhone.height, tolerance: 1e-9))
        #expect(near(tree.crownHeight, 0.008 * iPhone.height, tolerance: 1e-9))
    }

    @Test func tarnGeometryFollowsTheSpec() {
        let tarn = NoDataMoorTerrain.tarn(frame: iPhone)
        #expect(near(tarn.centre.x, 0.30 * 393, tolerance: 1e-9))
        #expect(near(tarn.centre.y, 0.835 * 852, tolerance: 1e-9))
        #expect(near(tarn.rx, 86.46, tolerance: 0.01))
        #expect(near(tarn.ry, 6.39, tolerance: 0.01))
    }

    @Test func hazeRampClampsAtTheHorizonPeak() {
        #expect(NoDataMoorTerrain.hazeAlpha(isNight: false, v: 0.3) == 0)
        #expect(near(NoDataMoorTerrain.hazeAlpha(isNight: false, v: 0.698), 0.24, tolerance: 1e-12))
        #expect(near(NoDataMoorTerrain.hazeAlpha(isNight: true, v: 1), 0.30, tolerance: 1e-12))
    }

    @Test func ridgeFillDarkensTheBottomByTwelvePercent() {
        for id in NoDataMoorTerrain.RidgeID.allCases {
            let ridge = NoDataMoorTerrain.ridge(id)
            for isNight in [false, true] {
                let top = NoDataMoorTerrain.fill(id, isNight: isNight, v: ridge.topV)
                let dark = NoDataMoorTerrain.fill(id, isNight: isNight, v: ridge.darkV + 0.2)
                let base = NoDataMoorTerrain.baseColour(id, isNight: isNight)
                #expect(top == base)
                #expect(near(dark.red, base.red * 0.88, tolerance: 1e-12))
                #expect(near(dark.blue, base.blue * 0.88, tolerance: 1e-12))
            }
        }
    }

    @Test func shadeWithZeroSpanUsesTheDarkEnd() {
        let base = NoDataMoorColor(hex: 0x808080)
        let shaded = NoDataMoorTerrain.shaded(base, topV: 0.7, darkV: 0.7, v: 0.7)
        #expect(abs(shaded.red - base.red * 0.88) < 1e-12)
    }

    @Test func shadeClampsAboveTopAndBeyondDark() {
        let base = NoDataMoorColor(hex: 0x808080)
        #expect(NoDataMoorTerrain.shaded(base, topV: 0.7, darkV: 0.8, v: 0.5) == base)
        let beyond = NoDataMoorTerrain.shaded(base, topV: 0.7, darkV: 0.8, v: 3)
        #expect(abs(beyond.red - base.red * 0.88) < 1e-12)
    }

    @Test func sadPathsStayFiniteForNonFiniteInput() {
        let v = NoDataMoorTerrain.crest(.r4, xi: .nan)
        #expect(v.isFinite)
        #expect(NoDataMoorTerrain.crest(.r4, xi: .infinity).isFinite)
        #expect(NoDataMoorTerrain.hazeAlpha(isNight: false, v: .nan) == 0)
    }
}
