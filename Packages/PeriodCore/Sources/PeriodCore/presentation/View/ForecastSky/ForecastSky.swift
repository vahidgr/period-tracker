import SwiftUI

/// Fixed colours for one weather scene. Text on every scene is white or near-black, chosen per palette.
struct ForecastPalette: Equatable {
    let top: Color
    let bottom: Color
    let glyph: Color
    /// Fill of the primary button.
    let tint: Color
    /// Label colour on the primary button.
    let label: Color
}

extension Color {
    /// sRGB hex, e.g. 0x1E5FA8.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension WeatherCondition {
    /// Palette from the Forecast design spec (docs/apps/PeriodTracker/design/iphone-forecast.md, section 4).
    func palette(isNight: Bool) -> ForecastPalette {
        switch self {
        case .sunny:
            ForecastPalette(top: Color(hex: 0x1E5FA8), bottom: Color(hex: 0x4C92D0),
                            glyph: Color(hex: 0xFFD66B), tint: Color(hex: 0xFFC24A), label: Color(hex: 0x141414))
        case .clearNight:
            ForecastPalette(top: Color(hex: 0x070B1F), bottom: Color(hex: 0x1B2550),
                            glyph: Color(hex: 0xE8E4D0), tint: Color(hex: 0xB9C4FF), label: Color(hex: 0x0B1030))
        case .rain:
            ForecastPalette(top: Color(hex: 0x3A4558), bottom: Color(hex: 0x5B6B82),
                            glyph: Color(hex: 0xDDE6F2), tint: Color(hex: 0xA9CBEA), label: Color(hex: 0x0D1A26))
        case .thunderstorm:
            ForecastPalette(top: Color(hex: 0x0B0A14), bottom: Color(hex: 0x2A1F3D),
                            glyph: Color(hex: 0xC9C3E0), tint: Color(hex: 0xFFD84D), label: Color(hex: 0x1A1400))
        case .redSky:
            ForecastPalette(top: Color(hex: 0x6B1A2E), bottom: Color(hex: 0xC2452F),
                            glyph: Color(hex: 0xFFD27A), tint: Color(hex: 0xFFB27A), label: Color(hex: 0x1A0A0A))
        case .redSkyNight:
            ForecastPalette(top: Color(hex: 0x12040A), bottom: Color(hex: 0x4A0F1E),
                            glyph: Color(hex: 0xFFE0A8), tint: Color(hex: 0xFF9AA0), label: Color(hex: 0x1A0A0A))
        case .noData:
            isNight
                ? ForecastPalette(top: Color(hex: 0x15181F), bottom: Color(hex: 0x2B303B),
                                  glyph: Color(hex: 0xC9CED8), tint: Color(hex: 0xC9CED8), label: Color(hex: 0x111318))
                : ForecastPalette(top: Color(hex: 0x3B4250), bottom: Color(hex: 0x5A6272),
                                  glyph: Color(hex: 0xC9CED8), tint: Color(hex: 0xC9CED8), label: Color(hex: 0x111318))
        }
    }
}

/// The full-bleed weather scene behind the main screen. Rain falls in rain and thunderstorms;
/// thunderstorms flash every 6 to 14 seconds. Reduce Motion shows the static scene only.
struct ForecastSky: View {
    let condition: WeatherCondition
    let isNight: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var flash = 0.0

    var body: some View {
        let palette = condition.palette(isNight: isNight)
        ZStack {
            LinearGradient(colors: [palette.top, palette.bottom], startPoint: .top, endPoint: .bottom)
            if condition == .redSky || condition == .redSkyNight {
                HorizonGlow(color: Color(hex: condition == .redSky ? 0xFF8A5C : 0xA8283C), breathes: condition == .redSky)
            }
            if !reduceMotion, condition == .rain || condition == .thunderstorm {
                RainLayer(heavy: condition == .thunderstorm)
            }
            Color(hex: 0xCBB8FF)
                .opacity(flash)
                .allowsHitTesting(false)
        }
        .ignoresSafeArea()
        .task(id: condition) {
            guard condition == .thunderstorm, !reduceMotion else { return }
            await flashLoop()
        }
    }

    /// Lightning every 6 to 14 seconds. Stops when the scene changes or the view goes away.
    private func flashLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(Double.random(in: 6...14)))
            guard !Task.isCancelled else { return }
            flash = 0.5
            try? await Task.sleep(for: .milliseconds(120))
            withAnimation(.easeOut(duration: 0.4)) { flash = 0 }
        }
    }
}

/// Warm light pooling at the horizon, as in a sunset. The day glow breathes slowly (opacity 0.30 to 0.40 over 8 s);
/// Reduce Motion keeps it at 0.35. The night glow is static.
private struct HorizonGlow: View {
    let color: Color
    let breathes: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var strength = 0.30

    var body: some View {
        RadialGradient(colors: [color, color.opacity(0)], center: .bottom, startRadius: 0, endRadius: 520)
            .opacity(breathes ? (reduceMotion ? 0.35 : strength) : 0.25)
            .blendMode(.plusLighter)
            .allowsHitTesting(false)
            .onAppear {
                guard breathes, !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) { strength = 0.40 }
            }
    }
}

/// Falling streaks drawn with Canvas. Positions come from a fixed seed, so the layout is the same each run.
private struct RainLayer: View {
    let heavy: Bool

    var body: some View {
        let count = heavy ? 120 : 60
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                for index in 0..<count {
                    let seed = Double(index)
                    let x = fraction(sin(seed * 12.9898) * 43758.5453) * size.width
                    let speed = 0.6 + fraction(sin(seed * 78.233) * 43758.5453) * 0.6
                    let offset = fraction(sin(seed * 37.719) * 12345.678)
                    let y = fraction(offset + time * speed * 0.25) * size.height
                    var streak = Path()
                    streak.move(to: CGPoint(x: x, y: y))
                    streak.addLine(to: CGPoint(x: x - 3, y: y + 14))
                    canvas.stroke(streak, with: .color(Color(hex: 0xBFD7F2).opacity(0.45)), lineWidth: 1.2)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func fraction(_ value: Double) -> Double {
        value - floor(value)
    }
}
