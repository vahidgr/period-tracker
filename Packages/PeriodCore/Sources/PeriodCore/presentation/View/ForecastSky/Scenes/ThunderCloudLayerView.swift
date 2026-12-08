import SwiftUI

/// One storm-cloud layer, rasterised once by `drawingGroup`. The scene moves it with `offset` for parallax, so drift
/// costs a composite, not a redraw. Equatable, so SwiftUI skips the body on each drift tick.
struct ThunderCloudLayerView: View, Equatable {
    let billows: [ThunderCloudField.Billow]
    let layer: Int
    let size: CGSize
    let palette: ForecastPalette

    var body: some View {
        Canvas { context, _ in
            Self.paint(billows, layer: layer, palette: palette, size: size, into: &context)
        }
        .frame(
            width: size.width + 2 * ThunderCloudField.overscan,
            height: size.height * ThunderCloudField.bandFraction
        )
        .drawingGroup()
    }

    /// A copy of `context` mapped into a billow's own space: origin at its centre, x stretched by its aspect.
    /// One circle with a radial gradient then draws any billow, round or flat.
    static func billowSpace(
        _ context: GraphicsContext, billow: ThunderCloudField.Billow, offsetX: CGFloat
    ) -> GraphicsContext {
        var local = context
        local.translateBy(x: billow.center.x + offsetX, y: billow.center.y)
        local.scaleBy(x: billow.aspect, y: 1)
        return local
    }

    /// A circle of `radius` centred on the origin of billow space.
    static func disc(_ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius))
    }

    /// The billow's lit spot in billow space. Dividing by the aspect undoes the horizontal stretch.
    static func localHighlight(_ billow: ThunderCloudField.Billow) -> CGPoint {
        CGPoint(x: billow.highlight.x / billow.aspect, y: billow.highlight.y)
    }

    private static func paint(
        _ billows: [ThunderCloudField.Billow], layer: Int, palette: ForecastPalette, size: CGSize,
        into context: inout GraphicsContext
    ) {
        let inset = ThunderCloudField.overscan
        let isNear = layer == ThunderCloudField.layerCount - 1
        // Far and middle layers are hazier and lighter; the near layer is the darkest mass.
        let bodyColor = isNear ? palette.top : palette.bottom
        let bodyAlpha: Double = layer == 0 ? 0.72 : (isNear ? 0.96 : 0.9)

        // Storm glow: a faint lit interior behind the billows, from the storm core.
        let frame = CGRect(x: 0, y: 0, width: size.width + 2 * inset, height: size.height)
        let core = CGPoint(x: size.width * 0.5 + inset, y: size.height * 0.22)
        context.fill(
            Path(frame),
            with: .radialGradient(
                Gradient(colors: [palette.glyph.opacity(0.08), palette.glyph.opacity(0)]),
                center: core, startRadius: 0, endRadius: size.width * 0.8
            )
        )

        for billow in billows {
            let local = billowSpace(context, billow: billow, offsetX: inset)
            let radius = billow.radius
            switch billow.tone {
            case .streak:
                local.fill(disc(radius), with: .color(palette.glyph.opacity(0.05 + 0.05 * billow.lit)))
            case .mass, .crest, .scud:
                let isScud = billow.tone == .scud
                let fillColor = isScud ? palette.top : bodyColor
                let fillAlpha = isScud ? 0.95 : bodyAlpha
                let gradient = Gradient(stops: [
                    Gradient.Stop(color: palette.glyph.opacity(rimOpacity(for: billow)), location: 0),
                    Gradient.Stop(color: fillColor.opacity(fillAlpha), location: 0.6),
                    Gradient.Stop(color: fillColor.opacity(0), location: 1),
                ])
                local.fill(
                    disc(radius),
                    with: .radialGradient(
                        gradient, center: localHighlight(billow), startRadius: 0, endRadius: radius
                    )
                )
            }
        }
    }

    /// How bright the lit rim is: crests catch the most light, interior mass a little, scud none.
    private static func rimOpacity(for billow: ThunderCloudField.Billow) -> Double {
        if billow.tone == .crest { return 0.10 + 0.30 * billow.lit }
        if billow.tone == .mass { return 0.03 + 0.12 * billow.lit }
        return 0.02
    }
}
