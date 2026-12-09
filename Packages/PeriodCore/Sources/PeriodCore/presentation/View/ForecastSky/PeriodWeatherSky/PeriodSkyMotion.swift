import CoreGraphics
import Foundation

/// One pre-computed frame of the period sky: the time it shows and the rain state at that time.
public struct PeriodSkyFrame: Equatable, Sendable {
    public let date: Date
    let rain: RainSimulation

    init(date: Date, rain: RainSimulation) {
        self.date = date
        self.rain = rain
    }
}

/// Animated period sky for widgets. WidgetKit runs no continuous animation, so the motion is computed ahead as
/// timeline entries: each entry is one frame of the same rain model the live scene steps. The frames are fixed by
/// the seed, size, and rate, so the same inputs always give the same loop.
public enum PeriodSkyMotion {
    /// Frames per second of a widget loop. The highest rate that keeps the entry count and memory within the widget
    /// extension's limits for a 6-second loop.
    public static let frameRate = 30.0
    /// Longest loop per timeline, in seconds.
    public static let loopDuration = 6.0

    /// Rain intensity for a condition with a rain scene: 0.5 for rain, 1.0 for thunderstorm, the same values the
    /// static frame uses. Nil for every other condition.
    static func rainIntensity(for condition: WeatherCondition) -> Double? {
        switch condition {
        case .rain: 0.5
        case .thunderstorm: 1.0
        case .sunny, .clearNight, .redSky, .redSkyNight, .noData: nil
        }
    }

    /// The loop for `condition` from `start`: `frameRate` frames per second for `duration` seconds. Empty for a
    /// condition with no rain scene (not a failure). Empty with a logged event for an empty size, a non-finite or
    /// non-positive rate or duration, or a rate above the simulation's largest step (the step would be clamped and the
    /// frame times would drift from the simulated time).
    public static func frames(
        condition: WeatherCondition,
        start: Date,
        size: CGSize,
        isDesktop: Bool,
        frameRate: Double,
        duration: Double,
        observability: any ObservabilityService = OSLogObservabilityService(category: "widget")
    ) -> [PeriodSkyFrame] {
        guard let intensity = rainIntensity(for: condition) else { return [] }
        guard frameRate.isFinite, frameRate > 0 else {
            observability.logError(event: "periodSkyMotion.frames.invalidRate", message: "\(frameRate)")
            return []
        }
        let step = 1 / frameRate
        guard step <= RainSimulation.maxFrameStep else {
            observability.logError(event: "periodSkyMotion.frames.frameRateTooLow", message: "\(frameRate)")
            return []
        }
        guard duration.isFinite, duration > 0 else {
            observability.logError(event: "periodSkyMotion.frames.invalidDuration", message: "\(duration)")
            return []
        }
        let bounds = RainSimulation.Bounds(width: Double(size.width), height: Double(size.height))
        guard !bounds.isEmpty else {
            observability.logError(event: "periodSkyMotion.frames.emptySize", message: "\(size)")
            return []
        }

        var rain = RainSimulation(
            seed: RainSimulation.frozenSeed,
            configuration: RainSimulation.Configuration.forBounds(bounds, isDesktop: isDesktop)
        )
        // Warm-up brings the rain to full strength before the first frame, as the static frame does.
        for _ in 0..<Int((RainSimulation.frozenWarmUp * frameRate).rounded()) {
            rain.step(dt: step, intensity: intensity, bounds: bounds)
        }
        let count = Int((duration * frameRate).rounded(.down))
        var frames: [PeriodSkyFrame] = []
        frames.reserveCapacity(count)
        for index in 0..<count {
            rain.step(dt: step, intensity: intensity, bounds: bounds)
            frames.append(PeriodSkyFrame(date: start.addingTimeInterval(Double(index) * step), rain: rain))
        }
        return frames
    }

    /// The end of the loop that starts at `now`: `loopDuration` later, or the next 00:00, 06:00, or 18:00 if that is
    /// sooner. Ending at a boundary makes the widget reload there, so the scene changes on time.
    public static func loopEnd(from now: Date, calendar: Calendar) -> Date {
        let boundaries = [0, 6, 18].compactMap { hour in
            calendar.nextDate(
                after: now,
                matching: DateComponents(hour: hour, minute: 0, second: 0),
                matchingPolicy: .nextTime
            )
        }
        let full = now.addingTimeInterval(loopDuration)
        return min(full, boundaries.min() ?? full)
    }
}
