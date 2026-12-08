import CoreGraphics
import Foundation
import Testing
@testable import PeriodCore

@Suite struct ThunderCloudFieldTests {
    static let size = CGSize(width: 402, height: 874)

    @Test func degenerateSizesProduceNoClouds() {
        #expect(ThunderCloudField.layers(in: .zero).isEmpty)
        #expect(ThunderCloudField.layers(in: CGSize(width: -10, height: 300)).isEmpty)
        #expect(ThunderCloudField.layers(in: CGSize(width: 300, height: 0)).isEmpty)
        #expect(ThunderCloudField.baseY(atX: 10, in: .zero) == 0)
    }

    @Test func threeLayersOfBillowsCoverTheTopOfTheScreen() {
        let layers = ThunderCloudField.layers(in: Self.size)
        #expect(layers.map(\.index) == [0, 1, 2])
        for layer in layers {
            #expect(layer.billows.count > 40)
            #expect(layer.billows.contains(where: { $0.center.y - $0.radius < 0 }))
        }
    }

    @Test func layersAreDeterministicForASize() {
        #expect(ThunderCloudField.layers(in: Self.size) == ThunderCloudField.layers(in: Self.size))
    }

    @Test func billowsHaveSaneGeometryAndLight() {
        for layer in ThunderCloudField.layers(in: Self.size) {
            for billow in layer.billows {
                #expect(billow.radius > 0)
                #expect(billow.aspect >= 1)
                #expect(billow.center.x.isFinite && billow.center.y.isFinite)
                #expect(billow.lit >= 0 && billow.lit <= 1)
            }
        }
    }

    @Test func baseLineSitsInTheLowerMiddleOfTheCloudBand() {
        let base = ThunderCloudField.baseY(atX: 200, in: Self.size)
        #expect(base > Self.size.height * 0.3 && base < Self.size.height * 0.5)
        #expect(base == ThunderCloudField.baseY(atX: 200, in: Self.size))
    }

    @Test func driftStaysWithinEachLayersAmplitude() {
        let amplitudes: [CGFloat] = [3, 5, 8]
        for layer in 0..<3 {
            for step in 0..<400 {
                let offset = ThunderCloudField.drift(layer: layer, at: 1_000_000 + Double(step) * 0.37)
                #expect(abs(offset) <= amplitudes[layer] + 0.0001)
            }
        }
    }

    @Test func nearLayerDriftsMoreThanTheFarLayer() {
        var farPeak: CGFloat = 0
        var nearPeak: CGFloat = 0
        for step in 0..<400 {
            let time = Double(step) * 0.05
            farPeak = max(farPeak, abs(ThunderCloudField.drift(layer: 0, at: time)))
            nearPeak = max(nearPeak, abs(ThunderCloudField.drift(layer: 2, at: time)))
        }
        #expect(nearPeak > farPeak)
    }
}

@Suite struct ThunderNoiseTests {
    @Test func valueNoiseStaysWithinZeroAndOne() {
        for seed in 1...5 {
            for step in 0..<400 {
                let x = Double(step) * 0.173 - 20
                let y = Double(step % 17) * 0.91
                let value = ThunderNoise.value(x: x, y: y, seed: UInt64(seed))
                #expect(value >= 0 && value <= 1)
            }
        }
    }

    @Test func fractalNoiseStaysWithinZeroAndOne() {
        for step in 0..<400 {
            let value = ThunderNoise.fbm(x: Double(step) * 0.31, y: Double(step % 11), seed: 77, octaves: 4)
            #expect(value >= 0 && value <= 1)
        }
    }

    @Test func noiseIsDeterministicForASeed() {
        #expect(ThunderNoise.value(x: 3.7, y: 1.2, seed: 11) == ThunderNoise.value(x: 3.7, y: 1.2, seed: 11))
        #expect(
            ThunderNoise.fbm(x: 3.7, y: 1.2, seed: 11, octaves: 4)
                == ThunderNoise.fbm(x: 3.7, y: 1.2, seed: 11, octaves: 4)
        )
    }

    @Test func differentSeedsGiveDifferentNoise() {
        #expect(ThunderNoise.value(x: 3.7, y: 1.2, seed: 11) != ThunderNoise.value(x: 3.7, y: 1.2, seed: 12))
    }

    @Test func nonFiniteInputAndZeroOctavesAreNeutral() {
        #expect(ThunderNoise.value(x: .nan, y: 0, seed: 1) == 0.5)
        #expect(ThunderNoise.value(x: 0, y: .infinity, seed: 1) == 0.5)
        #expect(ThunderNoise.fbm(x: 1, y: 1, seed: 1, octaves: 0) == 0.5)
    }
}
