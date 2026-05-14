#if os(macOS)
import AppKit
import SwiftUI

struct WindowChromeConfigurator: NSViewRepresentable {
    let cornerRadius: CGFloat
    let appearanceRawValue: String

    init(
        cornerRadius: CGFloat = AppTheme.clampedCornerRadius(AppTheme.defaultCornerRadius),
        appearanceRawValue: String = AppTheme.defaultAppearance.rawValue
    ) {
        self.cornerRadius = cornerRadius
        self.appearanceRawValue = appearanceRawValue
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            context.coordinator.configure(
                view.window,
                cornerRadius: cornerRadius,
                appearanceRawValue: appearanceRawValue
            )
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            context.coordinator.configure(
                nsView.window,
                cornerRadius: cornerRadius,
                appearanceRawValue: appearanceRawValue
            )
        }
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.reset()
    }

    @MainActor
    final class Coordinator {
        private weak var window: NSWindow?

        func configure(_ window: NSWindow?, cornerRadius: CGFloat, appearanceRawValue: String) {
            guard let window else {
                return
            }

            configureWindow(window, cornerRadius: cornerRadius, appearanceRawValue: appearanceRawValue)

            if self.window !== window {
                self.window = window
            }
        }

        func reset() {
            window = nil
        }

        private func configureWindow(_ window: NSWindow, cornerRadius: CGFloat, appearanceRawValue: String) {
            let behaviors: NSWindow.CollectionBehavior = [
                .canJoinAllSpaces,
                .fullScreenAuxiliary,
                .transient
            ]

            window.level = .statusBar
            window.collectionBehavior.insert(behaviors)
            window.isExcludedFromWindowsMenu = true
            window.isOpaque = false
            window.backgroundColor = .clear
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
            window.isMovableByWindowBackground = false
            window.appearance = AppTheme.nsAppearance(for: appearanceRawValue)
            window.toolbarStyle = .unified
            restoreStandardTrafficLights(in: window)
            lockWindowWidth(window)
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

        private func lockWindowWidth(_ window: NSWindow) {
            let contentWidth: CGFloat = 400
            let minimumContentSize = NSSize(width: contentWidth, height: 260)
            let maximumContentSize = NSSize(width: contentWidth, height: 2_000)

            window.contentMinSize = minimumContentSize
            window.contentMaxSize = maximumContentSize
            window.minSize = window.frameRect(forContentRect: NSRect(origin: .zero, size: minimumContentSize)).size
            window.maxSize = window.frameRect(forContentRect: NSRect(origin: .zero, size: maximumContentSize)).size
            window.isRestorable = false

            let currentContentHeight = max(window.contentLayoutRect.height, 260)
            let currentContentWidth = window.contentLayoutRect.width
            if abs(currentContentWidth - contentWidth) > 0.5 {
                let currentFrame = window.frame
                let nextContentSize = NSSize(width: contentWidth, height: currentContentHeight)
                let nextFrame = window.frameRect(forContentRect: NSRect(origin: .zero, size: nextContentSize))
                let nextOrigin = NSPoint(
                    x: currentFrame.midX - nextFrame.width / 2,
                    y: currentFrame.maxY - nextFrame.height
                )
                window.setFrame(NSRect(origin: nextOrigin, size: nextFrame.size), display: true)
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
}
#endif
