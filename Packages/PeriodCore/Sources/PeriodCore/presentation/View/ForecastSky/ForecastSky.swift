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

/// The full-bleed weather scene behind the main screen. Each weather has its own scene file in `Scenes/`,
/// drawn over the palette gradient. Reduce Motion is respected inside each scene.
struct ForecastSky: View {
    let condition: WeatherCondition
    let isNight: Bool
    /// Non-nil draws every scene as one static frame (Apple Watch Always-On, spec v2.2). Use `frozenAt(alwaysOn:date:)`.
    var frozenAt: Date?

    /// The frame date for a sky: set only while Always-On is on, so the sky stays still on the Watch.
    static func frozenAt(alwaysOn: Bool, date: Date) -> Date? {
        alwaysOn ? date : nil
    }

    /// The scene layer drawn over the gradient for a condition. Pure, so the mapping is unit-tested.
    enum Layer: Hashable {
        case sunny
        case rain
        case thunderstorm
        case redSun
        case noDataMoor
        case none
    }

    static func layer(for condition: WeatherCondition) -> Layer {
        switch condition {
        case .sunny: .sunny
        case .rain: .rain
        case .thunderstorm: .thunderstorm
        case .redSky, .redSkyNight: .redSun
        case .noData: .noDataMoor
        case .clearNight: .none
        }
    }

    var body: some View {
        let palette = condition.palette(isNight: isNight)
        ZStack {
            LinearGradient(colors: [palette.top, palette.bottom], startPoint: .top, endPoint: .bottom)
            scene(palette: palette)
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private func scene(palette: ForecastPalette) -> some View {
        switch Self.layer(for: condition) {
        case .sunny:
            SunnyScene(palette: palette, frozenAt: frozenAt)
        case .rain:
            RainScene(intensity: 0.5, frozenAt: frozenAt)
        case .thunderstorm:
            ThunderstormScene(palette: palette, frozenAt: frozenAt)
        case .redSun:
            RedSunScene(palette: palette, isNight: condition == .redSkyNight, frozenAt: frozenAt)
        case .noDataMoor:
            NoDataMoorScene(isNight: isNight, frozenAt: frozenAt)
        case .none:
            EmptyView()
        }
    }
}
