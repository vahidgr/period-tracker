import Foundation
import SwiftUI

/// Thunderstorm frame for widgets: the three cloud layers drift to the offset at the frame's time, with one
/// pre-computed rain frame between the far and middle layers. Lightning is not part of the widget loop. Pure over its
/// inputs, so every frame is the same on every render.
struct ThunderstormFrameView: View {
    let palette: ForecastPalette
    let rain: RainSimulation
    /// The frame's time: drives the cloud drift, as the live scene does with the timeline date.
    let time: Date

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let layers = ThunderCloudField.layers(in: size)
            ZStack {
                cloudLayer(layers, index: 0, size: size)
                RainFrameView(rain: rain)
                cloudLayer(layers, index: 1, size: size)
                cloudLayer(layers, index: 2, size: size)
            }
            .frame(width: size.width, height: size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func cloudLayer(_ layers: [ThunderCloudField.Layer], index: Int, size: CGSize) -> some View {
        if let layer = layers.first(where: { $0.index == index }) {
            ThunderCloudLayerView(billows: layer.billows, layer: index, size: size, palette: palette)
                .equatable()
                .offset(x: ThunderCloudField.drift(layer: index, at: time.timeIntervalSinceReferenceDate))
                .frame(width: size.width, height: size.height, alignment: .top)
        }
    }
}
