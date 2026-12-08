import Foundation
import SwiftUI

/// The lightning itself: a violet-blue sky cast, the cloud lit from inside along its billows, a bloom where the
/// channel leaves the cloud, the faint stepped leader, and each return stroke with a blurred glow and a bright core.
/// It exists only while a strike runs, so its 30 fps timeline runs only for that moment.
struct ThunderFlashOverlay: View {
    /// A running strike. The bolt Paths are built once, when the strike starts, not on every frame.
    struct Flash {
        let strike: LightningStrike
        let startedAt: Date
        let strokeTrunks: [Path]
        let strokeBranches: [Path]
        /// Leader prefixes, one per leader step, each a longer part of the trunk.
        let leaderPrefixes: [Path]

        init(strike: LightningStrike, startedAt: Date) {
            self.strike = strike
            self.startedAt = startedAt
            strokeTrunks = strike.strokes.map { Flash.path($0.channel.trunk) }
            strokeBranches = strike.strokes.map { Flash.branchPath($0.channel.branches) }
            let trunk = strike.bolt.trunk
            let steps = max(strike.leaderStepTimes.count, 1)
            leaderPrefixes = (1...steps).map { step in
                Flash.path(Array(trunk.prefix(max(2, trunk.count * step / steps))))
            }
        }

        static func path(_ points: [CGPoint]) -> Path {
            var path = Path()
            guard let first = points.first else { return path }
            path.move(to: first)
            path.addLines(Array(points.dropFirst()))
            return path
        }

        static func branchPath(_ branches: [LightningBolt.Branch]) -> Path {
            var path = Path()
            for branch in branches {
                guard let first = branch.points.first else { continue }
                path.move(to: first)
                path.addLines(Array(branch.points.dropFirst()))
            }
            return path
        }
    }

    let flash: Flash
    let layers: [ThunderCloudField.Layer]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Canvas { context, size in
                Self.paint(flash, now: timeline.date, layers: layers, size: size, into: &context)
            }
        }
    }

    private static let skyTop = Color(hex: 0x8E8CFF)
    private static let skyBottom = Color(hex: 0x4A5CD6)
    private static let sheen = Color(hex: 0xDCD2FF)
    private static let halo = Color(hex: 0xA996FF)
    private static let glow = Color(hex: 0x7F66FF)
    private static let core = Color(hex: 0xF7F3FF)

    private static func paint(
        _ flash: Flash, now: Date, layers: [ThunderCloudField.Layer], size: CGSize,
        into context: inout GraphicsContext
    ) {
        let strike = flash.strike
        let time = now.timeIntervalSince(flash.startedAt)
        let level = strike.envelope(at: time)
        guard level > 0.002 else { return }

        let wall = now.timeIntervalSinceReferenceDate
        let bounds = CGRect(origin: .zero, size: size)
        let scale = min(max(size.width / 402, 0.6), 2.0)
        let origin = strike.origin
        let lightRadius = Double(size.width) * 0.55

        // 1. A cold violet-blue cast over the sky.
        context.drawLayer { cast in
            cast.blendMode = .plusLighter
            cast.fill(
                Path(bounds),
                with: .linearGradient(
                    Gradient(colors: [skyTop.opacity(0.24 * level), skyBottom.opacity(0.06 * level)]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: size.height)
                )
            )
        }

        // 2. The cloud lit from inside: each billow catches light by its distance from the strike, and the
        //    farther billows are reached a moment later. Their lit spots follow the drift of their layer.
        context.drawLayer { lit in
            lit.blendMode = .plusLighter
            for layer in layers {
                let drift = ThunderCloudField.drift(layer: layer.index, at: wall)
                for billow in layer.billows {
                    let offsetX = Double(billow.center.x + drift - origin.x)
                    let offsetY = Double(billow.center.y - origin.y)
                    let distance = (offsetX * offsetX + offsetY * offsetY).squareRoot()
                    let delay = min(0.07, distance / 6000)
                    let envelope = strike.envelope(at: time - delay)
                    guard envelope > 0.02 else { continue }
                    let reach = distance / lightRadius
                    let falloff = 0.12 + 0.88 * exp(-reach * reach)
                    let alpha = 0.30 * envelope * falloff * (0.2 + 0.8 * billow.lit)
                    let gradient = Gradient(stops: [
                        Gradient.Stop(color: sheen.opacity(alpha), location: 0),
                        Gradient.Stop(color: sheen.opacity(alpha * 0.4), location: 0.55),
                        Gradient.Stop(color: sheen.opacity(0), location: 1),
                    ])
                    let local = ThunderCloudLayerView.billowSpace(lit, billow: billow, offsetX: drift)
                    local.fill(
                        ThunderCloudLayerView.disc(billow.radius),
                        with: .radialGradient(
                            gradient,
                            center: ThunderCloudLayerView.localHighlight(billow),
                            startRadius: 0,
                            endRadius: billow.radius
                        )
                    )
                }
            }
        }

        // 3. The channel moves with the near layer, so the bolt base stays on the cloud as the cloud drifts.
        var bolt = context
        bolt.translateBy(x: ThunderCloudField.drift(layer: ThunderCloudField.layerCount - 1, at: wall), y: 0)

        bolt.drawLayer { bloom in
            bloom.blendMode = .plusLighter
            bloom.fill(
                Path(bounds),
                with: .radialGradient(
                    Gradient(colors: [halo.opacity(0.32 * level), halo.opacity(0)]),
                    center: origin,
                    startRadius: 0,
                    endRadius: size.width * 0.45
                )
            )
        }

        let revealed = strike.leaderStepsRevealed(at: time)
        if revealed > 0, revealed <= flash.leaderPrefixes.count {
            bolt.stroke(
                flash.leaderPrefixes[revealed - 1],
                with: .color(core.opacity(0.5 * strike.leaderLevel(at: time))),
                style: StrokeStyle(lineWidth: 1.2 * scale, lineCap: .round, lineJoin: .round)
            )
        }

        let levels = strike.strokes.indices.map { strike.strokeLevel($0, at: time) }

        // One blurred pass for the glow of every visible stroke.
        bolt.drawLayer { glowLayer in
            glowLayer.addFilter(.blur(radius: 12 * scale))
            glowLayer.blendMode = .plusLighter
            for index in levels.indices where levels[index] > 0.01 {
                glowLayer.stroke(
                    flash.strokeTrunks[index],
                    with: .color(glow.opacity(0.8 * levels[index])),
                    style: StrokeStyle(lineWidth: 26 * scale, lineCap: .round, lineJoin: .round)
                )
            }
        }

        // Halo, then bright white-violet core, for each stroke. Later strokes are dimmer, so they read as separate.
        for index in levels.indices where levels[index] > 0.01 {
            let a = levels[index]
            bolt.stroke(
                flash.strokeTrunks[index],
                with: .color(halo.opacity(0.55 * a)),
                style: StrokeStyle(lineWidth: 7 * scale, lineCap: .round, lineJoin: .round)
            )
            bolt.stroke(
                flash.strokeBranches[index],
                with: .color(halo.opacity(0.4 * a)),
                style: StrokeStyle(lineWidth: 3 * scale, lineCap: .round, lineJoin: .round)
            )
            bolt.stroke(
                flash.strokeTrunks[index],
                with: .color(core.opacity(a)),
                style: StrokeStyle(lineWidth: 1.9 * scale, lineCap: .round, lineJoin: .round)
            )
            bolt.stroke(
                flash.strokeBranches[index],
                with: .color(core.opacity(0.85 * a)),
                style: StrokeStyle(lineWidth: 0.9 * scale, lineCap: .round, lineJoin: .round)
            )
        }
    }
}
