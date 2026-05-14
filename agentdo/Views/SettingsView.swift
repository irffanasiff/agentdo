import SwiftUI

private enum SettingsTab: String, CaseIterable, Identifiable {
    case theme = "Theme"
    case shortcuts = "Shortcuts"
    case icon = "Icon"
    case about = "About"

    var id: Self { self }

    var systemImage: String {
        switch self {
        case .theme:
            "paintpalette"
        case .shortcuts:
            "command"
        case .icon:
            "app"
        case .about:
            "info.circle"
        }
    }
}

enum SettingsMetric {
    static let windowWidth: CGFloat = 610
    static let windowHeight: CGFloat = 520
    static let tabWidth: CGFloat = 44
    static let tabHeight: CGFloat = 34
    static let contentTopPadding: CGFloat = 42
    static let labelWidth: CGFloat = 96
    static let shortcutLabelWidth: CGFloat = 250
    static let controlWidth: CGFloat = 194
    static let resetWidth: CGFloat = 88
}

struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: SettingsTab = .theme
    @AppStorage(AppSettingKey.appearance) private var appearanceRawValue = AppTheme.defaultAppearance.rawValue
    @AppStorage(AppSettingKey.backgroundIndex) private var backgroundIndex = AppTheme.defaultBackgroundIndex
    @AppStorage(AppSettingKey.fontDesign) private var fontDesignRawValue = AppTheme.defaultFontDesign.rawValue
    @AppStorage(AppSettingKey.fontSize) private var fontSize = AppTheme.defaultFontSize
    @AppStorage(AppSettingKey.cornerRadius) private var cornerRadius = AppTheme.defaultCornerRadius

    var body: some View {
        ZStack {
            AppTheme.windowBackground(
                for: backgroundIndex,
                colorScheme: effectiveColorScheme,
                extraDimOpacity: 0.12
            )
                .ignoresSafeArea()

            #if os(macOS)
            SettingsWindowConfigurator(
                cornerRadius: AppTheme.clampedCornerRadius(cornerRadius),
                appearanceRawValue: appearanceRawValue
            )
                .frame(width: 0, height: 0)
            #endif

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .toolbar { settingsToolbar }
        #if os(macOS)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        #else
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        #endif
        .preferredColorScheme(preferredColorScheme)
        .tint(.blue)
        .frame(
            minWidth: SettingsMetric.windowWidth,
            idealWidth: SettingsMetric.windowWidth,
            maxWidth: SettingsMetric.windowWidth,
            minHeight: SettingsMetric.windowHeight,
            idealHeight: SettingsMetric.windowHeight,
            maxHeight: SettingsMetric.windowHeight
        )
    }

    @ToolbarContentBuilder
    private var settingsToolbar: some ToolbarContent {
        ToolbarSpacer(.flexible)

        ToolbarItemGroup {
            ForEach(SettingsTab.allCases) { tab in
                SettingsToolbarTabButton(
                    tab: tab,
                    isSelected: selectedTab == tab
                ) {
                    withAnimation(.bouncy(duration: 0.28, extraBounce: 0.08)) {
                        selectedTab = tab
                    }
                }
            }
        }

        ToolbarSpacer(.flexible)
    }

    @ViewBuilder
    private var content: some View {
        switch selectedTab {
        case .theme:
            themeContent
        case .shortcuts:
            shortcutsContent
        case .icon:
            iconContent
        case .about:
            aboutContent
        }
    }

    private var themeContent: some View {
        VStack(alignment: .leading, spacing: 26) {
            settingRow(label: "Appearance") {
                Picker("Appearance", selection: $appearanceRawValue) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Text(appearance.label).tag(appearance.rawValue)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: SettingsMetric.controlWidth)

                resetButton {
                    appearanceRawValue = AppTheme.defaultAppearance.rawValue
                }
            }

            settingRow(label: "Background") {
                HStack(spacing: 10) {
                    ForEach(AppTheme.backgrounds) { background in
                        Button {
                            withAnimation(.bouncy(duration: 0.24, extraBounce: 0.06)) {
                                backgroundIndex = background.id
                            }
                        } label: {
                            Circle()
                                .fill(background.color(for: effectiveColorScheme))
                                .frame(width: 24, height: 24)
                                .overlay {
                                    if backgroundIndex == background.id {
                                        Circle()
                                            .stroke(AppTheme.selectionStroke(for: effectiveColorScheme), lineWidth: 4)
                                            .padding(4)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(background.name)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    AppTheme.surfaceFill(for: effectiveColorScheme, darkOpacity: 0.12, lightOpacity: 0.09),
                    in: Capsule()
                )
            }

            settingRow(label: "Font") {
                Picker("Font", selection: $fontDesignRawValue) {
                    ForEach(AppFontDesign.allCases) { design in
                        Text(design.label).tag(design.rawValue)
                    }
                }
                .labelsHidden()
                .frame(width: SettingsMetric.controlWidth)

                resetButton {
                    fontDesignRawValue = AppTheme.defaultFontDesign.rawValue
                }
            }

            sliderRow(label: "Font Size", value: $fontSize, range: 11...18, suffix: "pt") {
                fontSize = AppTheme.defaultFontSize
            }

            sliderRow(label: "Radius", value: $cornerRadius, range: 8...28, suffix: "px") {
                cornerRadius = AppTheme.defaultCornerRadius
            }
        }
        .padding(.top, SettingsMetric.contentTopPadding)
    }

    private var shortcutsContent: some View {
        VStack(alignment: .leading, spacing: 24) {
            shortcutControlRow(label: "Global Hotkey") {
                ShortcutKeys(["⌃", "⌥", "Space"])
            }

            VStack(alignment: .leading, spacing: 14) {
                shortcutLine("Complete selected", keys: ["⌘", "↩"])
                shortcutLine("Delete selected", keys: ["⌘", "⌫"])
                shortcutLine("New row below", keys: ["↩"])
                shortcutLine("Navigate", keys: ["↑", "↓"])
                shortcutLine("Select multiple", keys: ["⇧", "↑", "↓"])
                shortcutLine("Jump to top or bottom", keys: ["⌘", "↑", "↓"])
                shortcutLine("Show settings", keys: ["⌘", ","])
            }
            .padding(.top, 2)
        }
        .padding(.top, SettingsMetric.contentTopPadding)
    }

    private var iconContent: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 54, weight: .semibold))
                .foregroundStyle(.green)
                .symbolRenderingMode(.hierarchical)

            Text("Current icon")
                .font(settingsFont(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var aboutContent: some View {
        VStack(spacing: 12) {
            Text("AgentDo")
                .font(settingsFont(size: 18, weight: .semibold))

            Text("Local Codex/Pocket todo viewer")
                .font(settingsFont(size: 13, weight: .medium))
                .foregroundStyle(.secondary)

            Text("JSON stays local. Codex remains the writer.")
                .font(settingsFont(size: 12, weight: .medium))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func settingRow<Content: View>(
        label: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 18) {
            Text(label)
                .font(settingsFont(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: SettingsMetric.labelWidth, alignment: .trailing)

            content()
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func sliderRow(
        label: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        suffix: String,
        reset: @escaping () -> Void
    ) -> some View {
        settingRow(label: label) {
            Slider(value: value, in: range)
                .frame(width: 142)

            Text("\(Int(value.wrappedValue)) \(suffix)")
                .font(settingsFont(size: 12, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, alignment: .leading)

            resetButton(action: reset)
        }
    }

    private func resetButton(action: @escaping () -> Void) -> some View {
        Button("Reset", action: action)
            .font(settingsFont(size: 12, weight: .semibold))
            .buttonStyle(.bordered)
            .controlSize(.small)
            .frame(width: SettingsMetric.resetWidth)
    }

    private func shortcutLine(_ title: String, keys: [String]) -> some View {
        HStack(spacing: 16) {
            Text(title)
                .font(settingsFont(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: SettingsMetric.shortcutLabelWidth, alignment: .trailing)

            ShortcutKeys(keys)
        }
    }

    @ViewBuilder
    private func shortcutControlRow<Content: View>(
        label: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 16) {
            Text(label)
                .font(settingsFont(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: SettingsMetric.shortcutLabelWidth, alignment: .trailing)

            content()
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func settingsFont(size: Double, weight: Font.Weight) -> Font {
        AppTheme.font(size: size, weight: weight, designRawValue: fontDesignRawValue)
    }

    private var preferredColorScheme: ColorScheme? {
        AppTheme.preferredColorScheme(for: appearanceRawValue)
    }

    private var effectiveColorScheme: ColorScheme {
        AppTheme.effectiveColorScheme(for: appearanceRawValue, fallback: colorScheme)
    }
}

private struct SettingsToolbarTabButton: View {
    let tab: SettingsTab
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            Image(systemName: tab.systemImage)
                .font(.system(size: 15, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .frame(width: SettingsMetric.tabWidth, height: SettingsMetric.tabHeight)
            .foregroundStyle(isSelected ? .primary : .secondary)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? AppTheme.surfaceFill(for: colorScheme, darkOpacity: 0.16, lightOpacity: 0.1) : .clear)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.rawValue)
    }
}

private struct ShortcutKeys: View {
    let keys: [String]
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(AppSettingKey.fontDesign) private var fontDesignRawValue = AppTheme.defaultFontDesign.rawValue

    init(_ keys: [String]) {
        self.keys = keys
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(keys, id: \.self) { key in
                Text(key)
                    .font(AppTheme.font(size: 12, weight: .semibold, designRawValue: fontDesignRawValue))
                    .foregroundStyle(.primary)
                    .frame(minWidth: key.count > 1 ? 52 : 28, minHeight: 24)
                    .padding(.horizontal, key.count > 1 ? 8 : 0)
                    .background(
                        AppTheme.surfaceFill(for: colorScheme, darkOpacity: 0.13, lightOpacity: 0.08),
                        in: RoundedRectangle(cornerRadius: 5, style: .continuous)
                    )
            }
        }
    }
}
