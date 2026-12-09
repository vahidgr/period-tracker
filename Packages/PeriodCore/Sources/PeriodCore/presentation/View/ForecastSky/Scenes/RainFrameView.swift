import SwiftUI

/// Draws one pre-computed rain frame (see `PeriodSkyMotion`). No timeline, no task, and no scene phase: the widget
/// entry supplies the state. Increase Contrast draws the drops at full opacity, as `RainScene` does.
struct RainFrameView: View {
    let rain: RainSimulation

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let opacity = contrast == .increased ? 1.0 : 0.8
        Canvas { context, size in
            RainArtwork.draw(rain, into: &context, size: size, opacity: opacity)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
