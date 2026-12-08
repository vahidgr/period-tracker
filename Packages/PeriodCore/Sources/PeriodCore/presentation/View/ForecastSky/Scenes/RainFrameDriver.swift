import Foundation

/// Holds the rain model for one scene instance and advances it from timeline dates. It is main-actor isolated and is
/// not observable, so stepping it never invalidates the view. Each frame returns an immutable copy to draw.
@MainActor
final class RainFrameDriver {
    private var simulation: RainSimulation
    private var lastDate: Date?

    init(seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        simulation = RainSimulation(seed: seed)
    }

    /// Steps the model by the time since the previous frame and returns the result. A repeated date steps nothing.
    func frame(at date: Date, intensity: Double, bounds: RainSimulation.Bounds, isDesktop: Bool) -> RainSimulation {
        let dt = lastDate.map { date.timeIntervalSince($0) } ?? 0
        lastDate = date
        simulation.configuration = RainSimulation.Configuration.forBounds(bounds, isDesktop: isDesktop)
        simulation.step(dt: dt, intensity: intensity, bounds: bounds)
        return simulation
    }
}
