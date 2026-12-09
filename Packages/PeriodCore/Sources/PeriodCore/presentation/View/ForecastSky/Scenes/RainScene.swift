import Foundation
import SwiftUI

/// Rain scene: falling drops with parallax, splashes on the bottom edge, and beads and water marks on the glass.
/// Drawn in a Canvas, driven by TimelineView at 30 fps, and paused when the scene is not active. Reduce Motion shows
/// no rain. Low Power Mode halves the drop count.
///
/// With `frozenAt` set, the scene draws one static frame instead: no TimelineView, no task, no scene phase, no Low
/// Power Mode check, and a fixed seed. The frame depends only on the intensity and the bounds, so it is the same on
/// every render. Reduce Motion still shows no rain.
struct RainScene: View {
    /// 0 is light rain, 1 is heavy rain.
    let intensity: Double
    /// Non-nil selects the static frame. Its value is not read; the frame is fixed (see `RainSimulation.frozenFrame`).
    var frozenAt: Date?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.scenePhase) private var scenePhase
    @State private var driver = RainFrameDriver()

    init(intensity: Double, frozenAt: Date? = nil) {
        self.intensity = intensity
        self.frozenAt = frozenAt
    }

    var body: some View {
        if reduceMotion {
            EmptyView()
        } else if frozenAt != nil {
            frozenBody
        } else {
            liveBody
        }
    }

    private var liveBody: some View {
        let level = intensity * (ProcessInfo.processInfo.isLowPowerModeEnabled ? 0.5 : 1)
        // Increase Contrast draws the drops at full opacity.
        let opacity = contrast == .increased ? 1.0 : 0.8
        return GeometryReader { proxy in
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: scenePhase != .active)) { timeline in
                let bounds = RainSimulation.Bounds(
                    width: Double(proxy.size.width),
                    height: Double(proxy.size.height)
                )
                let frame = driver.frame(
                    at: timeline.date,
                    intensity: level,
                    bounds: bounds,
                    isDesktop: Self.isDesktop
                )
                Canvas { context, size in
                    RainArtwork.draw(frame, into: &context, size: size, opacity: opacity)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var frozenBody: some View {
        // Increase Contrast draws the drops at full opacity.
        let opacity = contrast == .increased ? 1.0 : 0.8
        return GeometryReader { proxy in
            let bounds = RainSimulation.Bounds(
                width: Double(proxy.size.width),
                height: Double(proxy.size.height)
            )
            let frame = RainSimulation.frozenFrame(
                intensity: intensity,
                bounds: bounds,
                configuration: RainSimulation.Configuration.forBounds(bounds, isDesktop: Self.isDesktop)
            )
            Canvas { context, size in
                RainArtwork.draw(frame, into: &context, size: size, opacity: opacity)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Mac streaks use their own fall-speed range.
    private static var isDesktop: Bool {
        #if os(macOS)
        return true
        #else
        return false
        #endif
    }
}
