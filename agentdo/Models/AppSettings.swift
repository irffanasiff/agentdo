import SwiftUI
#if os(macOS)
import AppKit
#endif

enum AppSettingKey {
    static let appearance = "theme.appearance"
    static let backgroundIndex = "theme.backgroundIndex"
    static let fontDesign = "theme.fontDesign"
    static let fontSize = "theme.fontSize"
    static let cornerRadius = "theme.cornerRadius"
    static let rowShowsStatus = "rowProperties.status"
    static let rowShowsPriority = "rowProperties.priority"
    static let rowShowsSession = "rowProperties.session"
    static let rowShowsAgents = "rowProperties.agents"
    static let rowShowsArea = "rowProperties.area"
    static let rowShowsLabels = "rowProperties.labels"
    static let rowShowsUpdatedAt = "rowProperties.updatedAt"
    static let rowShowsID = "rowProperties.id"
}

enum TodoRowPropertyDefaults {
    static let status = true
    static let priority = true
    static let session = true
    static let agents = true
    static let area = false
    static let labels = false
    static let updatedAt = false
    static let id = false
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system:
            "System"
        case .light:
            "Light"
        case .dark:
            "Dark"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system:
            nil
        case .light:
            .light
        case .dark:
            .dark
        }
    }

    func effectiveColorScheme(fallback: ColorScheme) -> ColorScheme {
        preferredColorScheme ?? fallback
    }

    #if os(macOS)
    var nsAppearance: NSAppearance? {
        switch self {
        case .system:
            nil
        case .light:
            NSAppearance(named: .aqua)
        case .dark:
            NSAppearance(named: .darkAqua)
        }
    }
    #endif
}

enum AppFontDesign: String, CaseIterable, Identifiable {
    case rounded
    case system
    case monospaced

    var id: String { rawValue }

    var label: String {
        switch self {
        case .rounded:
            "Rounded"
        case .system:
            "System"
        case .monospaced:
            "Monospaced"
        }
    }

    var design: Font.Design {
        switch self {
        case .rounded:
            .rounded
        case .system:
            .default
        case .monospaced:
            .monospaced
        }
    }
}

struct AppBackground: Identifiable {
    let id: Int
    let name: String
    let darkColor: Color
    let lightColor: Color
    let darkOverlayOpacity: Double
    let lightOverlayOpacity: Double

    var color: Color {
        darkColor
    }

    func color(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? darkColor : lightColor
    }

    func overlayOpacity(for colorScheme: ColorScheme) -> Double {
        colorScheme == .dark ? darkOverlayOpacity : lightOverlayOpacity
    }
}

enum AppTheme {
    static let defaultAppearance = AppAppearance.dark
    static let defaultBackgroundIndex = 0
    static let defaultFontDesign = AppFontDesign.rounded
    static let defaultFontSize = 13.2
    static let defaultCornerRadius = 16.0

    static let backgrounds = [
        AppBackground(id: 0, name: "Carbon", darkColor: Color(red: 0.02, green: 0.02, blue: 0.02), lightColor: Color(red: 0.93, green: 0.93, blue: 0.91), darkOverlayOpacity: 0.18, lightOverlayOpacity: 0.12),
        AppBackground(id: 1, name: "Ink", darkColor: Color(red: 0.06, green: 0.07, blue: 0.13), lightColor: Color(red: 0.90, green: 0.92, blue: 0.97), darkOverlayOpacity: 0.20, lightOverlayOpacity: 0.12),
        AppBackground(id: 2, name: "Pine", darkColor: Color(red: 0.03, green: 0.12, blue: 0.10), lightColor: Color(red: 0.86, green: 0.94, blue: 0.91), darkOverlayOpacity: 0.22, lightOverlayOpacity: 0.12),
        AppBackground(id: 3, name: "Plum", darkColor: Color(red: 0.14, green: 0.08, blue: 0.12), lightColor: Color(red: 0.96, green: 0.88, blue: 0.92), darkOverlayOpacity: 0.24, lightOverlayOpacity: 0.12),
        AppBackground(id: 4, name: "Mist", darkColor: Color(red: 0.58, green: 0.75, blue: 0.85), lightColor: Color(red: 0.74, green: 0.86, blue: 0.92), darkOverlayOpacity: 0.58, lightOverlayOpacity: 0.18),
        AppBackground(id: 5, name: "Bloom", darkColor: Color(red: 0.76, green: 0.49, blue: 0.62), lightColor: Color(red: 0.94, green: 0.76, blue: 0.84), darkOverlayOpacity: 0.55, lightOverlayOpacity: 0.18),
        AppBackground(id: 6, name: "Sage", darkColor: Color(red: 0.56, green: 0.66, blue: 0.45), lightColor: Color(red: 0.78, green: 0.86, blue: 0.66), darkOverlayOpacity: 0.54, lightOverlayOpacity: 0.18),
        AppBackground(id: 7, name: "Linen", darkColor: Color(red: 0.69, green: 0.64, blue: 0.56), lightColor: Color(red: 0.86, green: 0.82, blue: 0.75), darkOverlayOpacity: 0.58, lightOverlayOpacity: 0.18)
    ]

    static func appearance(for rawValue: String) -> AppAppearance {
        AppAppearance(rawValue: rawValue) ?? defaultAppearance
    }

    static func background(for index: Int) -> AppBackground {
        backgrounds.first { $0.id == index } ?? backgrounds[defaultBackgroundIndex]
    }

    static func windowBackground(
        for index: Int,
        colorScheme: ColorScheme,
        extraDimOpacity: Double = 0
    ) -> some View {
        let background = background(for: index)
        return Rectangle()
            .fill(background.color(for: colorScheme))
            .overlay(.ultraThinMaterial)
            .overlay(backgroundOverlayColor(for: colorScheme).opacity(background.overlayOpacity(for: colorScheme) + extraDimOpacity))
    }

    static func preferredColorScheme(for rawValue: String) -> ColorScheme? {
        appearance(for: rawValue).preferredColorScheme
    }

    static func effectiveColorScheme(for rawValue: String, fallback: ColorScheme) -> ColorScheme {
        appearance(for: rawValue).effectiveColorScheme(fallback: fallback)
    }

    static func backgroundOverlayColor(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? .black : .white
    }

    static func surfaceFill(for colorScheme: ColorScheme, darkOpacity: Double = 0.08, lightOpacity: Double = 0.08) -> Color {
        colorScheme == .dark ? Color.white.opacity(darkOpacity) : Color.black.opacity(lightOpacity)
    }

    static func separatorFill(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }

    static func selectionStroke(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color.white.opacity(0.92) : Color.black.opacity(0.76)
    }

    static func subtleIconColor(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color.white.opacity(0.5) : Color.black.opacity(0.44)
    }

    #if os(macOS)
    static func nsAppearance(for rawValue: String) -> NSAppearance? {
        appearance(for: rawValue).nsAppearance
    }
    #endif

    static func fontDesign(for rawValue: String) -> AppFontDesign {
        AppFontDesign(rawValue: rawValue) ?? defaultFontDesign
    }

    static func font(size: Double, weight: Font.Weight, designRawValue: String) -> Font {
        .system(
            size: clampedFontSize(size),
            weight: lighterWeight(than: weight),
            design: fontDesign(for: designRawValue).design
        )
    }

    private static func lighterWeight(than weight: Font.Weight) -> Font.Weight {
        if weight == .black {
            return .heavy
        } else if weight == .heavy {
            return .bold
        } else if weight == .bold {
            return .semibold
        } else if weight == .semibold {
            return .medium
        } else if weight == .medium {
            return .regular
        } else if weight == .regular {
            return .light
        } else if weight == .light {
            return .thin
        } else if weight == .thin {
            return .ultraLight
        } else {
            return weight
        }
    }

    static func clampedFontSize(_ value: Double) -> CGFloat {
        CGFloat(min(max(value, 11), 18))
    }

    static func clampedCornerRadius(_ value: Double) -> CGFloat {
        CGFloat(min(max(value, 8), 28))
    }

    static func storedCornerRadius(from defaults: UserDefaults = .standard) -> CGFloat {
        let value = defaults.object(forKey: AppSettingKey.cornerRadius) as? Double ?? defaultCornerRadius
        return clampedCornerRadius(value)
    }
}
