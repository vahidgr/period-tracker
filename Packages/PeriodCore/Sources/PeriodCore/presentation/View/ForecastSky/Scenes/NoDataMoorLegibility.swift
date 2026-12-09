/// Light limits inside the central text band for the noData moor scene (math-A §4). The band is the shared
/// `SunnyLegibility` band, 0.2...0.8 in both axes. The day band colour must stay no lighter than #656D7D, and star
/// alpha inside the band is capped at 0.25.
enum NoDataMoorLegibility {
    static let dayCeiling = NoDataMoorColor(hex: 0x656D7D)
    static let starAlphaCapInBand = 0.25

    static func isInBand(u: Double, v: Double) -> Bool {
        let x = SunnyMath.clamp01(u)
        let y = SunnyMath.clamp01(v)
        return (SunnyLegibility.bandLow...SunnyLegibility.bandHigh).contains(x)
            && (SunnyLegibility.bandLow...SunnyLegibility.bandHigh).contains(y)
    }

    /// Factor applied to a star's alpha at a unit point: 0.25 inside the band, 1 outside.
    static func starAlphaCap(u: Double, v: Double) -> Double {
        isInBand(u: u, v: v) ? starAlphaCapInBand : 1
    }

    static func isNoLighterThanCeiling(_ colour: NoDataMoorColor) -> Bool {
        colour.luminance <= dayCeiling.luminance + 1e-9
    }

    /// Night pixel at unit (u, v) with one star of `starAlpha` over the sky gradient, after the cap.
    static func nightStarPixel(u: Double, v: Double, starAlpha: Double) -> NoDataMoorColor {
        let sky = NoDataMoorColor.skyGradient(isNight: true, v: SunnyMath.clamp01(v))
        let alpha = min(SunnyMath.clamp01(starAlpha), starAlphaCap(u: u, v: v))
        return sky.covered(by: NoDataMoorColor.star, alpha: alpha)
    }

    /// Worst-case colour of a text-band pixel: the sky gradient, haze, then each layer that can lighten the band in
    /// back-to-front order, with the ridges repainted over them. Each fog bank carries a wisp at its peak alpha
    /// everywhere under its top edge. Tree, tarn, deck and the layers outside the band are darker or sit below the
    /// band, so they are left out, which keeps the bound conservative.
    static func bandColour(u: Double, v: Double, isNight: Bool, time: Double?, frame: NoDataMoorFrame) -> NoDataMoorColor {
        let x = SunnyMath.clamp01(u)
        let y = SunnyMath.clamp01(v)
        let xi = frame.xi(u: x)
        let motion = NoDataMoorMotion.snapshot(time: time, frame: frame)

        var colour = NoDataMoorColor.skyGradient(isNight: isNight, v: y)
        colour = colour.covered(
            by: NoDataMoorTerrain.hazeColour(isNight: isNight),
            alpha: NoDataMoorTerrain.hazeAlpha(isNight: isNight, v: y)
        )
        colour = repaintRidge(.r4, colour: colour, xi: xi, v: y, isNight: isNight)
        for bank in [NoDataMoorFog.Bank.f3, .f2] {
            let spec = NoDataMoorFog.spec(bank)
            let fog = motion.fog[bank] ?? NoDataMoorMotion.FogState(travel: 0, beta: 1)
            let edge = NoDataMoorFog.edge(spec, xi: xi, travel: fog.travel)
            if y >= edge {
                let peak = isNight ? spec.nightPeak : spec.dayPeak
                let fogAlpha = NoDataMoorFog.discretisedAlpha(
                    peak: peak, beta: fog.beta, depth: y - edge, bandDepth: spec.depth
                )
                let bounded = 1 - (1 - fogAlpha) * (1 - NoDataMoorFog.wispPeak)
                colour = colour.covered(by: isNight ? spec.nightColour : spec.dayColour, alpha: bounded)
            }
            colour = repaintRidge(bank == .f3 ? .r3 : .r2, colour: colour, xi: xi, v: y, isNight: isNight)
        }
        return colour
    }

    private static func repaintRidge(
        _ id: NoDataMoorTerrain.RidgeID,
        colour: NoDataMoorColor,
        xi: Double,
        v: Double,
        isNight: Bool
    ) -> NoDataMoorColor {
        guard v >= NoDataMoorTerrain.crest(id, xi: xi) else { return colour }
        return NoDataMoorTerrain.fill(id, isNight: isNight, v: v)
    }
}
