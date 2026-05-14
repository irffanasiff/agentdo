#if os(macOS)
import AppKit
import SwiftUI

struct SettingsWindowConfigurator: NSViewRepresentable {
    let cornerRadius: CGFloat
    let appearanceRawValue: String

    init(
        cornerRadius: CGFloat = AppTheme.clampedCornerRadius(AppTheme.defaultCornerRadius),
        appearanceRawValue: String = AppTheme.defaultAppearance.rawValue
    ) {
        self.cornerRadius = cornerRadius
        self.appearanceRawValue = appearanceRawValue
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            configure(
                view.window,
                cornerRadius: cornerRadius,
                appearanceRawValue: appearanceRawValue
            )
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            configure(
                nsView.window,
                cornerRadius: cornerRadius,
                appearanceRawValue: appearanceRawValue
            )
        }
    }

    private func configure(_ window: NSWindow?, cornerRadius: CGFloat, appearanceRawValue: String) {
        guard let window else {
            return
        }

        window.level = .floating
        window.isOpaque = false
        window.backgroundColor = .clear
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask.insert(.fullSizeContentView)
        window.appearance = AppTheme.nsAppearance(for: appearanceRawValue)
        window.toolbarStyle = .unified
        window.isRestorable = false
        window.contentMinSize = NSSize(width: SettingsMetric.windowWidth, height: SettingsMetric.windowHeight)
        window.contentMaxSize = NSSize(width: SettingsMetric.windowWidth, height: SettingsMetric.windowHeight)
        restoreStandardTrafficLights(in: window)
        applyCornerRadius(cornerRadius, to: window)
    }

    private func restoreStandardTrafficLights(in window: NSWindow) {
        [
            window.standardWindowButton(.closeButton),
            window.standardWindowButton(.miniaturizeButton),
            window.standardWindowButton(.zoomButton)
        ].forEach { button in
            button?.isHidden = false
            button?.isEnabled = true
        }
    }

    private func applyCornerRadius(_ cornerRadius: CGFloat, to window: NSWindow) {
        guard let frameView = window.contentView?.superview else {
            return
        }

        frameView.wantsLayer = true
        frameView.layer?.cornerRadius = cornerRadius
        frameView.layer?.cornerCurve = .continuous
        frameView.layer?.masksToBounds = true
    }
}
#endif
