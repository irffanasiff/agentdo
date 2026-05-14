#if os(macOS)
import AppKit
#endif
import SwiftUI

#if os(macOS)
@MainActor
final class TodoDetailWindowController: NSObject, NSWindowDelegate {
    private enum Metric {
        static let panelSize = NSSize(width: 380, height: 460)
        static let minimumPanelSize = NSSize(width: 320, height: 260)
        static let maximumPanelSize = NSSize(width: 520, height: 800)
        static let windowGap: CGFloat = 14
    }

    private var panel: NSPanel?
    private var hostingController: NSHostingController<TodoDetailWindowView>?
    private(set) var itemID: TodoItem.ID?

    func show(item: TodoItem) {
        itemID = item.id

        if let hostingController {
            hostingController.rootView = TodoDetailWindowView(item: item)
        } else {
            let hostingController = NSHostingController(rootView: TodoDetailWindowView(item: item))
            self.hostingController = hostingController
            panel = makePanel(contentView: hostingController.view)
        }

        guard let panel else {
            return
        }

        position(panel)
        panel.orderFrontRegardless()
        panel.makeKey()
    }

    func refresh(item: TodoItem?) {
        guard itemID != nil else {
            return
        }

        guard let item else {
            close()
            return
        }
        show(item: item)
    }

    func close() {
        panel?.close()
        panel = nil
        hostingController = nil
        itemID = nil
    }

    func windowWillClose(_ notification: Notification) {
        panel = nil
        hostingController = nil
        itemID = nil
    }

    private func makePanel(contentView: NSView) -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Metric.panelSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.delegate = self
        panel.contentView = contentView
        panel.isReleasedWhenClosed = false
        panel.isFloatingPanel = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.backgroundColor = .clear
        panel.isOpaque = false
        let appearanceRawValue = UserDefaults.standard.string(forKey: AppSettingKey.appearance)
            ?? AppTheme.defaultAppearance.rawValue
        panel.appearance = AppTheme.nsAppearance(for: appearanceRawValue)
        panel.toolbarStyle = .unified
        panel.isExcludedFromWindowsMenu = true
        panel.isRestorable = false
        panel.isMovableByWindowBackground = true
        panel.minSize = Metric.minimumPanelSize
        panel.maxSize = Metric.maximumPanelSize
        restoreStandardTrafficLights(in: panel)
        applyCornerRadius(AppTheme.storedCornerRadius(), to: panel)
        return panel
    }

    private func position(_ panel: NSPanel) {
        let panelSize = panel.frame.size
        let anchorWindow = anchorWindow(excluding: panel)
        let screenFrame = (anchorWindow?.screen ?? NSScreen.main)?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        guard let anchorWindow else {
            let topLeft = NSPoint(
                x: screenFrame.midX - panelSize.width / 2,
                y: screenFrame.midY + panelSize.height / 2
            )
            panel.setFrameTopLeftPoint(clampedTopLeft(topLeft, panelSize: panelSize, screenFrame: screenFrame))
            return
        }

        let anchorFrame = anchorWindow.frame
        let rightX = anchorFrame.maxX + Metric.windowGap
        let leftX = anchorFrame.minX - panelSize.width - Metric.windowGap
        let centeredX = anchorFrame.midX - panelSize.width / 2

        let x: CGFloat
        if rightX + panelSize.width <= screenFrame.maxX {
            x = rightX
        } else if leftX >= screenFrame.minX {
            x = leftX
        } else {
            x = centeredX
        }

        panel.setFrameTopLeftPoint(clampedTopLeft(
            NSPoint(x: x, y: anchorFrame.maxY),
            panelSize: panelSize,
            screenFrame: screenFrame
        ))
    }

    private func anchorWindow(excluding panel: NSPanel) -> NSWindow? {
        if let keyWindow = NSApplication.shared.keyWindow,
           keyWindow !== panel,
           !(keyWindow is NSPanel) {
            return keyWindow
        }

        if let mainWindow = NSApplication.shared.mainWindow,
           mainWindow !== panel,
           !(mainWindow is NSPanel) {
            return mainWindow
        }

        return NSApplication.shared.windows.first { window in
            window.isVisible &&
                window !== panel &&
                !(window is NSPanel)
        }
    }

    private func clampedTopLeft(_ topLeft: NSPoint, panelSize: NSSize, screenFrame: NSRect) -> NSPoint {
        NSPoint(
            x: max(screenFrame.minX, min(topLeft.x, screenFrame.maxX - panelSize.width)),
            y: max(screenFrame.minY + panelSize.height, min(topLeft.y, screenFrame.maxY))
        )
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

private struct TodoDetailWindowConfigurator: NSViewRepresentable {
    let cornerRadius: CGFloat
    let appearanceRawValue: String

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

        window.isOpaque = false
        window.backgroundColor = .clear
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask.insert(.fullSizeContentView)
        window.appearance = AppTheme.nsAppearance(for: appearanceRawValue)
        window.toolbarStyle = .unified
        window.isRestorable = false
        applyCornerRadius(cornerRadius, to: window)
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

struct TodoDetailWindowView: View {
    let item: TodoItem
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(AppSettingKey.appearance) private var appearanceRawValue = AppTheme.defaultAppearance.rawValue
    @AppStorage(AppSettingKey.backgroundIndex) private var backgroundIndex = AppTheme.defaultBackgroundIndex
    @AppStorage(AppSettingKey.fontDesign) private var fontDesignRawValue = AppTheme.defaultFontDesign.rawValue
    @AppStorage(AppSettingKey.fontSize) private var fontSize = AppTheme.defaultFontSize
    @AppStorage(AppSettingKey.cornerRadius) private var cornerRadius = AppTheme.defaultCornerRadius

    var body: some View {
        ZStack {
            AppTheme.windowBackground(for: backgroundIndex, colorScheme: effectiveColorScheme)
                #if os(macOS)
                .backgroundExtensionEffect()
                #endif
                .ignoresSafeArea()

            #if os(macOS)
            TodoDetailWindowConfigurator(
                cornerRadius: AppTheme.clampedCornerRadius(cornerRadius),
                appearanceRawValue: appearanceRawValue
            )
                .frame(width: 0, height: 0)
            #endif

            VStack(alignment: .leading, spacing: 0) {
                Text(item.title.isEmpty ? "Untitled todo" : item.title)
                    .font(AppTheme.font(size: detailFontSize + 4.8, weight: .semibold, designRawValue: fontDesignRawValue))
                    .foregroundStyle(.primary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                detailMetadataRow
                .padding(.top, 10)

                ScrollView {
                    MarkdownBodyView(
                        markdown: markdownText,
                        fontDesignRawValue: fontDesignRawValue,
                        bodySize: detailFontSize,
                        cornerRadius: cornerRadius
                    )
                        .padding(.top, 18)
                }
                .scrollIndicators(.hidden)
            }
            .padding(.top, detailTopPadding)
            .padding(.horizontal, 24)
            .padding(.bottom, 22)
        }
        .preferredColorScheme(preferredColorScheme)
    }

    private var markdownText: String {
        item.notes.isEmpty ? "No description yet." : item.notes.joined(separator: "\n\n")
    }

    private var detailMetadataRow: some View {
        HStack(alignment: .center, spacing: 7) {
            Text(TodoTimestamp.shortDisplay(item.updatedAt))
                .font(metadataFont(weight: .medium, sizeOffset: -1.2))
                .foregroundStyle(.secondary)
                .monospacedDigit()

            TodoPriorityBadgeView(priority: item.priority, size: 12)

            if let sessionDisplayName = item.sessionDisplayName {
                Text(sessionDisplayName)
                    .font(metadataFont(weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Text(item.areaDisplayName)
                .font(metadataFont(weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 12)

            Text(item.status.label)
                .font(metadataFont(weight: .semibold))
                .foregroundStyle(statusColor)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: 18, alignment: .center)
    }

    private func metadataFont(weight: Font.Weight, sizeOffset: Double = -2) -> Font {
        AppTheme.font(size: detailFontSize + sizeOffset, weight: weight, designRawValue: fontDesignRawValue)
    }

    private var detailFontSize: Double {
        #if os(iOS)
        min(fontSize + 1.8, 18)
        #else
        fontSize
        #endif
    }

    private var detailTopPadding: CGFloat {
        #if os(iOS)
        18
        #else
        34
        #endif
    }

    private var statusColor: Color {
        switch item.status {
        case .blocked:
            .red
        case .done:
            .green
        case .inProgress:
            .blue
        case .cancelled:
            .secondary
        case .todo:
            .secondary
        }
    }

    private var preferredColorScheme: ColorScheme? {
        AppTheme.preferredColorScheme(for: appearanceRawValue)
    }

    private var effectiveColorScheme: ColorScheme {
        AppTheme.effectiveColorScheme(for: appearanceRawValue, fallback: colorScheme)
    }
}

private struct MarkdownBodyView: View {
    let markdown: String
    let fontDesignRawValue: String
    let bodySize: Double
    let cornerRadius: Double
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(MarkdownBlock.parse(markdown).enumerated()), id: \.offset) { _, block in
                blockView(block)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }

    @ViewBuilder
    private func blockView(_ block: MarkdownBlock) -> some View {
        switch block {
        case .heading(let level, let text):
            InlineMarkdownText(
                text: text,
                size: headingSize(for: level),
                weight: .semibold,
                designRawValue: fontDesignRawValue,
                lineSpacing: 2
            )

        case .paragraph(let text):
            InlineMarkdownText(
                text: text,
                size: AppTheme.clampedFontSize(bodySize),
                weight: .regular,
                designRawValue: fontDesignRawValue,
                lineSpacing: 3
            )

        case .bullets(let items):
            VStack(alignment: .leading, spacing: 7) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("•")
                            .font(AppTheme.font(size: bodySize, weight: .semibold, designRawValue: fontDesignRawValue))
                            .foregroundStyle(.secondary)
                        InlineMarkdownText(
                            text: item,
                            size: AppTheme.clampedFontSize(bodySize),
                            weight: .regular,
                            designRawValue: fontDesignRawValue,
                            lineSpacing: 3
                        )
                    }
                }
            }

        case .numbered(let items):
            VStack(alignment: .leading, spacing: 7) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(index + 1).")
                            .font(AppTheme.font(size: bodySize - 1, weight: .semibold, designRawValue: fontDesignRawValue))
                            .foregroundStyle(.secondary)
                            .frame(width: 20, alignment: .trailing)
                        InlineMarkdownText(
                            text: item,
                            size: AppTheme.clampedFontSize(bodySize),
                            weight: .regular,
                            designRawValue: fontDesignRawValue,
                            lineSpacing: 3
                        )
                    }
                }
            }

        case .quote(let text):
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 1)
                    .fill(AppTheme.surfaceFill(for: colorScheme, darkOpacity: 0.22, lightOpacity: 0.14))
                    .frame(width: 3)
                InlineMarkdownText(
                    text: text,
                    size: AppTheme.clampedFontSize(bodySize),
                    weight: .regular,
                    color: .secondary,
                    designRawValue: fontDesignRawValue,
                    lineSpacing: 3
                )
            }

        case .code(let text):
            ScrollView(.horizontal) {
                Text(text)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
            }
            .scrollIndicators(.hidden)
            .background(
                AppTheme.surfaceFill(for: colorScheme, darkOpacity: 0.07, lightOpacity: 0.06),
                in: RoundedRectangle(cornerRadius: AppTheme.clampedCornerRadius(cornerRadius) / 2, style: .continuous)
            )
        }
    }

    private func headingSize(for level: Int) -> CGFloat {
        let base = AppTheme.clampedFontSize(bodySize)
        switch level {
        case 1:
            return base + 5
        case 2:
            return base + 3
        default:
            return base + 1
        }
    }
}

private struct InlineMarkdownText: View {
    let text: String
    let size: CGFloat
    let weight: Font.Weight
    var color: Color = .primary
    let designRawValue: String
    let lineSpacing: CGFloat

    var body: some View {
        Text(attributedText)
            .lineSpacing(lineSpacing)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var attributedText: AttributedString {
        var result = AttributedString()
        for run in MarkdownInline.parse(text) {
            result.append(run.attributedString(
                size: size,
                baseWeight: weight,
                color: color,
                designRawValue: designRawValue
            ))
        }
        return result
    }
}

private enum MarkdownInline: Equatable {
    case plain(String)
    case strong(String)
    case emphasis(String)
    case code(String)

    func attributedString(size: CGFloat, baseWeight: Font.Weight, color: Color, designRawValue: String) -> AttributedString {
        let value: String
        var font: Font
        var foregroundColor: Color

        switch self {
        case .plain(let text):
            value = text
            font = AppTheme.font(size: Double(size), weight: baseWeight, designRawValue: designRawValue)
            foregroundColor = color
        case .strong(let text):
            value = text
            font = AppTheme.font(size: Double(size), weight: .semibold, designRawValue: designRawValue)
            foregroundColor = color
        case .emphasis(let text):
            value = text
            font = AppTheme.font(size: Double(size), weight: baseWeight, designRawValue: designRawValue).italic()
            foregroundColor = color
        case .code(let text):
            value = text
            font = .system(size: max(size - 0.5, 10), weight: .medium, design: .monospaced)
            foregroundColor = color
        }

        var attributed = AttributedString(value)
        attributed.font = font
        attributed.foregroundColor = foregroundColor
        return attributed
    }

    static func parse(_ text: String) -> [MarkdownInline] {
        var runs: [MarkdownInline] = []
        var buffer = ""
        var index = text.startIndex

        func flushBuffer() {
            guard !buffer.isEmpty else {
                return
            }
            runs.append(.plain(buffer))
            buffer.removeAll(keepingCapacity: true)
        }

        while index < text.endIndex {
            if text[index] == "`",
               let closeIndex = text[text.index(after: index)...].firstIndex(of: "`") {
                flushBuffer()
                let contentStart = text.index(after: index)
                let content = String(text[contentStart..<closeIndex])
                runs.append(.code(content))
                index = text.index(after: closeIndex)
                continue
            }

            if let strong = parseWrappedRun(in: text, from: index, marker: "**") {
                flushBuffer()
                runs.append(.strong(strong.content))
                index = strong.end
                continue
            }

            if let strong = parseWrappedRun(in: text, from: index, marker: "__") {
                flushBuffer()
                runs.append(.strong(strong.content))
                index = strong.end
                continue
            }

            if text[index] == "*",
               let emphasis = parseWrappedRun(in: text, from: index, marker: "*") {
                flushBuffer()
                runs.append(.emphasis(emphasis.content))
                index = emphasis.end
                continue
            }

            if text[index] == "_",
               let emphasis = parseWrappedRun(in: text, from: index, marker: "_") {
                flushBuffer()
                runs.append(.emphasis(emphasis.content))
                index = emphasis.end
                continue
            }

            buffer.append(text[index])
            index = text.index(after: index)
        }

        flushBuffer()
        return runs.isEmpty ? [.plain(text)] : runs
    }

    private static func parseWrappedRun(
        in text: String,
        from index: String.Index,
        marker: String
    ) -> (content: String, end: String.Index)? {
        guard text[index...].hasPrefix(marker) else {
            return nil
        }

        let contentStart = text.index(index, offsetBy: marker.count)
        guard contentStart < text.endIndex,
              let closeRange = text.range(of: marker, range: contentStart..<text.endIndex) else {
            return nil
        }

        let content = String(text[contentStart..<closeRange.lowerBound])
        guard !content.isEmpty else {
            return nil
        }

        return (content, closeRange.upperBound)
    }
}

private enum MarkdownBlock: Equatable {
    case heading(level: Int, text: String)
    case paragraph(String)
    case bullets([String])
    case numbered([String])
    case quote(String)
    case code(String)

    static func parse(_ markdown: String) -> [MarkdownBlock] {
        let lines = markdown
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")

        var blocks: [MarkdownBlock] = []
        var paragraph: [String] = []
        var bullets: [String] = []
        var numbered: [String] = []
        var quote: [String] = []
        var code: [String] = []
        var inCodeFence = false

        func flushParagraph() {
            let text = paragraph.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                blocks.append(.paragraph(text))
            }
            paragraph.removeAll()
        }

        func flushBullets() {
            if !bullets.isEmpty {
                blocks.append(.bullets(bullets))
                bullets.removeAll()
            }
        }

        func flushNumbered() {
            if !numbered.isEmpty {
                blocks.append(.numbered(numbered))
                numbered.removeAll()
            }
        }

        func flushQuote() {
            let text = quote.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                blocks.append(.quote(text))
            }
            quote.removeAll()
        }

        func flushAllTextBlocks() {
            flushParagraph()
            flushBullets()
            flushNumbered()
            flushQuote()
        }

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespaces)

            if line.hasPrefix("```") {
                if inCodeFence {
                    blocks.append(.code(code.joined(separator: "\n")))
                    code.removeAll()
                    inCodeFence = false
                } else {
                    flushAllTextBlocks()
                    inCodeFence = true
                }
                continue
            }

            if inCodeFence {
                code.append(rawLine)
                continue
            }

            guard !line.isEmpty else {
                flushAllTextBlocks()
                continue
            }

            if let heading = parseHeading(line) {
                flushAllTextBlocks()
                blocks.append(.heading(level: heading.level, text: heading.text))
            } else if let item = parseBullet(line) {
                flushParagraph()
                flushNumbered()
                flushQuote()
                bullets.append(item)
            } else if let item = parseNumbered(line) {
                flushParagraph()
                flushBullets()
                flushQuote()
                numbered.append(item)
            } else if let item = parseQuote(line) {
                flushParagraph()
                flushBullets()
                flushNumbered()
                quote.append(item)
            } else {
                flushBullets()
                flushNumbered()
                flushQuote()
                paragraph.append(line)
            }
        }

        if inCodeFence {
            blocks.append(.code(code.joined(separator: "\n")))
        }
        flushAllTextBlocks()

        return blocks.isEmpty ? [.paragraph("No description yet.")] : blocks
    }

    private static func parseHeading(_ line: String) -> (level: Int, text: String)? {
        let hashes = line.prefix { $0 == "#" }.count
        guard hashes > 0, hashes <= 6 else {
            return nil
        }

        let startIndex = line.index(line.startIndex, offsetBy: hashes)
        guard startIndex < line.endIndex, line[startIndex] == " " else {
            return nil
        }

        let text = line[line.index(after: startIndex)...].trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? nil : (hashes, text)
    }

    private static func parseBullet(_ line: String) -> String? {
        guard line.count > 2 else {
            return nil
        }

        let marker = line[line.startIndex]
        guard marker == "-" || marker == "*" || marker == "+" else {
            return nil
        }

        let next = line.index(after: line.startIndex)
        guard line[next] == " " else {
            return nil
        }

        return String(line[line.index(after: next)...]).trimmingCharacters(in: .whitespaces)
    }

    private static func parseNumbered(_ line: String) -> String? {
        guard let dotIndex = line.firstIndex(of: ".") else {
            return nil
        }

        let number = line[..<dotIndex]
        guard !number.isEmpty, number.allSatisfy(\.isNumber) else {
            return nil
        }

        let next = line.index(after: dotIndex)
        guard next < line.endIndex, line[next] == " " else {
            return nil
        }

        return String(line[line.index(after: next)...]).trimmingCharacters(in: .whitespaces)
    }

    private static func parseQuote(_ line: String) -> String? {
        guard line.hasPrefix(">") else {
            return nil
        }

        return String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
    }
}
