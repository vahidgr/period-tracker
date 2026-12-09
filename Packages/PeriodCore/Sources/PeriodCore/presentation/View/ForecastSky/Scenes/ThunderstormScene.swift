import Foundation
import SwiftUI

/// Thunderstorm scene for period nights: a layered cumulonimbus mass that drifts with parallax, heavy rain
/// (`RainScene`, intensity 1.0) between the far and near layers, and procedural lightning every 6 to 14 seconds.
/// Reduce Motion shows the static clouds only: no drift, no rain, no flashes. Low Power Mode skips new strikes.
/// Strikes stop when the scene phase is not active, and the strike loop is cancelled with the view.
struct ThunderstormScene: View {
    let palette: ForecastPalette
    /// Non-nil selects the static frame: clouds at rest, the frozen rain, and no lightning or strike task.
    let frozenAt: Date?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var flash: ThunderFlashOverlay.Flash?
    @State private var seed = UInt64.random(in: 1...UInt64.max)

    /// Explicit, so the scene keeps an internal `init(palette:)` despite its private state.
    /// A synthesized memberwise init would become private and break the `ForecastSky` call site.
    init(palette: ForecastPalette, frozenAt: Date? = nil) {
        self.palette = palette
        self.frozenAt = frozenAt
    }

    var body: some View {
        if frozenAt != nil {
            frozenBody
        } else {
            liveBody
        }
    }

    /// The static frame: the same three cloud layers at rest and the frozen rain, with no flash overlay.
    /// Reads no scene phase, no Low Power Mode state and no timeline.
    private var frozenBody: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let layers = ThunderCloudField.layers(in: size)
            ZStack {
                staticCloudLayer(layers, index: 0, size: size)
                if !reduceMotion {
                    RainScene(intensity: 1.0, frozenAt: frozenAt)
                }
                staticCloudLayer(layers, index: 1, size: size)
                staticCloudLayer(layers, index: 2, size: size)
            }
            .frame(width: size.width, height: size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// One cloud layer at rest, rasterised once by `ThunderCloudLayerView`. No timer and no drift offset.
    @ViewBuilder
    private func staticCloudLayer(_ layers: [ThunderCloudField.Layer], index: Int, size: CGSize) -> some View {
        if let layer = layers.first(where: { $0.index == index }) {
            ThunderCloudLayerView(billows: layer.billows, layer: index, size: size, palette: palette)
                .equatable()
                .frame(width: size.width, height: size.height, alignment: .top)
        }
    }

    private var liveBody: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let layers = ThunderCloudField.layers(in: size)
            ZStack {
                cloudLayer(layers, index: 0, size: size)
                if !reduceMotion {
                    RainScene(intensity: 1.0)
                }
                cloudLayer(layers, index: 1, size: size)
                cloudLayer(layers, index: 2, size: size)
                if !reduceMotion, let flash {
                    ThunderFlashOverlay(flash: flash, layers: layers)
                }
            }
            .frame(width: size.width, height: size.height)
            .task(id: StrikeKey(isLive: isLive, width: size.width, height: size.height)) {
                guard isLive else { return }
                await runStrikes(in: size)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var isLive: Bool {
        !reduceMotion && scenePhase == .active
    }

    /// One cloud layer. Its 12 fps timer only moves the layer; the layer itself is rasterised once.
    /// Reduce Motion pauses the timer and keeps the layer still.
    @ViewBuilder
    private func cloudLayer(_ layers: [ThunderCloudField.Layer], index: Int, size: CGSize) -> some View {
        if let layer = layers.first(where: { $0.index == index }) {
            TimelineView(.animation(minimumInterval: 1.0 / 12, paused: reduceMotion)) { timeline in
                ThunderCloudLayerView(billows: layer.billows, layer: index, size: size, palette: palette)
                    .equatable()
                    .offset(x: reduceMotion ? 0 : ThunderCloudField.drift(
                        layer: index, at: timeline.date.timeIntervalSinceReferenceDate
                    ))
                    .frame(width: size.width, height: size.height, alignment: .top)
            }
        }
    }

    /// Fires strikes at seeded 6 to 14 second intervals, measured from one strike's start to the next.
    /// Runs until the task is cancelled, which happens when the view disappears or the scene becomes inactive.
    @MainActor
    private func runStrikes(in size: CGSize) async {
        defer { flash = nil }
        let bounds = CGRect(origin: .zero, size: size)
        var schedule = LightningSchedule(seed: seed)
        var wait = schedule.nextInterval()
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled else { return }
            let next = schedule.nextInterval()
            let strikeSeed = schedule.nextStrikeSeed()
            guard !ProcessInfo.processInfo.isLowPowerModeEnabled,
                  let strike = LightningStrike.make(
                      seed: strikeSeed, in: bounds,
                      cloudBaseY: { ThunderCloudField.baseY(atX: $0, in: size) }
                  )
            else {
                wait = next
                continue
            }
            flash = ThunderFlashOverlay.Flash(strike: strike, startedAt: .now)
            try? await Task.sleep(for: .seconds(strike.duration))
            flash = nil
            wait = max(0, next - strike.duration)
        }
    }

    private struct StrikeKey: Equatable {
        let isLive: Bool
        let width: CGFloat
        let height: CGFloat
    }
}
