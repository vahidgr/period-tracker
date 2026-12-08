import CoreGraphics

/// Sizes the hero (beaver and ring) so the main screen fits its space without scrolling.
/// Pure math, so the fit rules are testable without SwiftUI.
public struct CycleLayout: Equatable, Sendable {
    /// Largest ring side on any platform.
    public static let maxRingSide: CGFloat = 200
    /// Largest beaver side on any platform.
    public static let maxMascotSide: CGFloat = 160
    /// Share of the hero height the beaver may take when it is shown.
    public static let mascotHeightShare: CGFloat = 0.4
    /// Below this ring side the beaver is hidden, so the ring stays readable.
    public static let minRingSideWithMascot: CGFloat = 140

    /// Whether the beaver is drawn. False when the platform has none or the space is too small.
    public let showsMascot: Bool
    /// Side of the beaver square. 0 when it is hidden.
    public let mascotSide: CGFloat
    /// Side of the ring square.
    public let ringSide: CGFloat

    /// Chooses sizes for a hero region of `size`. `spacing` is the gap between the beaver and the ring.
    /// `mascotAvailable` is false on platforms that cannot show the beaver.
    public static func make(in size: CGSize, spacing: CGFloat, mascotAvailable: Bool) -> CycleLayout {
        let width = max(0, size.width)
        let height = max(0, size.height)
        let ringLimit = min(width, height, maxRingSide)

        guard mascotAvailable else {
            return CycleLayout(showsMascot: false, mascotSide: 0, ringSide: ringLimit)
        }

        let budget = max(0, height - spacing)
        let mascot = min(maxMascotSide, width, budget * mascotHeightShare)
        let ringWithMascot = min(maxRingSide, width, budget - mascot)

        guard ringWithMascot >= minRingSideWithMascot else {
            return CycleLayout(showsMascot: false, mascotSide: 0, ringSide: ringLimit)
        }
        return CycleLayout(showsMascot: true, mascotSide: mascot, ringSide: ringWithMascot)
    }
}
