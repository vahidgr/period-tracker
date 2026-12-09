import SwiftUI

/// Red sun scene for late periods: a fading red sun, layered clouds, and sandy wind. It draws transparent,
/// full-bleed layers over the palette gradient that `ForecastSky` paints underneath.
///
/// The sun fades on a 10 to 16 second cycle and sinks partway behind the dunes at its dimmest, by at most 0.35 of
/// its radius, so it never fully sets. Clouds drift at three depths and can
/// pass in front of the sun. Under Reduce Motion the sun holds its static strength, the clouds stay where they are,
/// and there is no sand.
struct RedSunScene: View {
    let palette: ForecastPalette
    let isNight: Bool
    /// Non-nil selects the static frame (Always-On): the sun and light hold still.
    let frozenAt: Date?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    /// Reduce Motion, or a static frame, stops all motion.
    private var reduceMotion: Bool { systemReduceMotion || frozenAt != nil }

    init(palette: ForecastPalette, isNight: Bool, frozenAt: Date? = nil) {
        self.palette = palette
        self.isNight = isNight
        self.frozenAt = frozenAt
    }

    var body: some View {
        let animated = !reduceMotion
        let scenePalette = palette
        let sceneIsNight = isNight
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animated)) { timeline in
            let time = animated ? timeline.date.timeIntervalSinceReferenceDate : 0
            Canvas { context, size in
                RedSunPainter(
                    size: size,
                    palette: scenePalette,
                    isNight: sceneIsNight,
                    time: time,
                    animated: animated
                )
                .draw(in: &context)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
