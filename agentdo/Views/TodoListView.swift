import SwiftUI

private enum TodoLayout {
    #if os(iOS)
    static let rowHorizontalInset: CGFloat = 18
    static let rowInnerInset: CGFloat = 9
    static let statusIconSize: CGFloat = 16
    static let statusBadgeSize: CGFloat = 24
    static let titleGap: CGFloat = 10
    static let priorityColumnWidth: CGFloat = 26
    static let priorityBadgeSize: CGFloat = 21
    static let metadataSpacing: CGFloat = 7
    static let fallbackTopContentMargin: CGFloat = 64
    static let topContentPadding: CGFloat = 12
    static let verticalContentPadding: CGFloat = 10
    #else
    static let rowHorizontalInset: CGFloat = 14
    static let rowInnerInset: CGFloat = 7
    static let statusIconSize: CGFloat = 13.5
    static let statusBadgeSize: CGFloat = 20
    static let titleGap: CGFloat = 8
    static let priorityColumnWidth: CGFloat = 22
    static let priorityBadgeSize: CGFloat = 18
    static let metadataSpacing: CGFloat = 6
    static let fallbackTopContentMargin: CGFloat = 54
    static let topContentPadding: CGFloat = 8
    static let verticalContentPadding: CGFloat = 8
    #endif
}

struct TodoListView: View {
    @ObservedObject var viewModel: TodoListViewModel
    @AppStorage(AppSettingKey.fontDesign) private var fontDesignRawValue = AppTheme.defaultFontDesign.rawValue
    @AppStorage(AppSettingKey.fontSize) private var fontSize = AppTheme.defaultFontSize
    @AppStorage(AppSettingKey.cornerRadius) private var cornerRadius = AppTheme.defaultCornerRadius
    @AppStorage(AppSettingKey.rowShowsStatus) private var rowShowsStatus = TodoRowPropertyDefaults.status
    @AppStorage(AppSettingKey.rowShowsPriority) private var rowShowsPriority = TodoRowPropertyDefaults.priority
    @AppStorage(AppSettingKey.rowShowsSession) private var rowShowsSession = TodoRowPropertyDefaults.session
    @AppStorage(AppSettingKey.rowShowsAgents) private var rowShowsAgents = TodoRowPropertyDefaults.agents
    @AppStorage(AppSettingKey.rowShowsArea) private var rowShowsArea = TodoRowPropertyDefaults.area
    @AppStorage(AppSettingKey.rowShowsLabels) private var rowShowsLabels = TodoRowPropertyDefaults.labels
    @AppStorage(AppSettingKey.rowShowsUpdatedAt) private var rowShowsUpdatedAt = TodoRowPropertyDefaults.updatedAt
    @AppStorage(AppSettingKey.rowShowsID) private var rowShowsID = TodoRowPropertyDefaults.id

    var body: some View {
        GeometryReader { geometry in
            todoScrollView
            .id(scrollResetID)
            .scrollIndicators(.never, axes: .vertical)
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
            .defaultScrollAnchor(.top)
            #if os(macOS)
            .scrollEdgeEffectStyle(.soft, for: .top)
            .contentMargins(.top, topContentMargin(for: geometry), for: .scrollContent)
            .ignoresSafeArea(.container, edges: .top)
            #else
            .scrollEdgeEffectStyle(.soft, for: .top)
            .contentMargins(.top, topContentMargin(for: geometry), for: .scrollContent)
            .contentMargins(.bottom, bottomContentMargin(for: geometry), for: .scrollContent)
            .ignoresSafeArea(.container, edges: .top)
            #endif
        }
    }

    private var todoScrollView: some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 4) {
                ForEach(viewModel.items) { item in
                    TodoRowView(
                        item: item,
                        viewModel: viewModel,
                        fontDesignRawValue: fontDesignRawValue,
                        fontSize: rowFontSize,
                        cornerRadius: rowCornerRadius,
                        titleLineLimit: viewModel.titleLineLimit.rawValue,
                        documentSession: viewModel.document.session,
                        documentAgents: viewModel.document.documentAgents,
                        showStatus: rowShowsStatus,
                        showPriority: rowShowsPriority,
                        showSession: rowShowsSession,
                        showAgents: rowShowsAgents,
                        showArea: rowShowsArea,
                        showLabels: rowShowsLabels,
                        showUpdatedAt: rowShowsUpdatedAt,
                        showID: rowShowsID
                    )
                    .padding(.horizontal, TodoLayout.rowHorizontalInset)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.vertical, TodoLayout.verticalContentPadding)
        }
    }

    private var scrollResetID: String {
        viewModel.items.map(\.id).joined(separator: "|")
    }

    private func topContentMargin(for geometry: GeometryProxy) -> CGFloat {
        max(
            geometry.safeAreaInsets.top + TodoLayout.topContentPadding,
            TodoLayout.fallbackTopContentMargin
        )
    }

    private func bottomContentMargin(for geometry: GeometryProxy) -> CGFloat {
        max(geometry.safeAreaInsets.bottom + 44, 72)
    }

    private var rowFontSize: Double {
        #if os(iOS)
        min(fontSize + 2.0, 18)
        #else
        fontSize
        #endif
    }

    private var rowCornerRadius: CGFloat {
        AppTheme.clampedCornerRadius(cornerRadius) / 2
    }
}

private struct TodoRowView: View {
    let item: TodoItem
    @ObservedObject var viewModel: TodoListViewModel
    let fontDesignRawValue: String
    let fontSize: Double
    let cornerRadius: CGFloat
    let titleLineLimit: Int
    let documentSession: TodoSession?
    let documentAgents: [TodoAgent]
    let showStatus: Bool
    let showPriority: Bool
    let showSession: Bool
    let showAgents: Bool
    let showArea: Bool
    let showLabels: Bool
    let showUpdatedAt: Bool
    let showID: Bool
    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovering = false

    var body: some View {
        HStack(alignment: .top, spacing: TodoLayout.titleGap) {
            if showStatus {
                StatusBadgeView(
                    status: item.status,
                    label: item.status.label
                )
                .padding(.top, 1)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(titleText)
                    .font(AppTheme.font(size: fontSize, weight: .medium, designRawValue: fontDesignRawValue))
                    .foregroundStyle(item.status == .done ? .secondary : .primary)
                    .strikethrough(item.status == .done)
                    .lineLimit(titleLineLimit)
                    .fixedSize(horizontal: false, vertical: true)

                if !metadataTokens.isEmpty {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: TodoLayout.metadataSpacing) {
                            metadataTokenViews
                        }

                        VStack(alignment: .leading, spacing: TodoLayout.metadataSpacing) {
                            metadataTokenViews
                        }
                    }
                    .padding(.top, -1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 4)

            rightAccessory
        }
        .opacity(contentOpacity)
        .padding(TodoLayout.rowInnerInset)
        .contentShape(Rectangle())
        .background {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    isHovering
                    ? AppTheme.surfaceFill(for: colorScheme, darkOpacity: 0.025, lightOpacity: 0.045)
                    : .clear
                )
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.14)) {
                isHovering = hovering
            }
        }
        .onTapGesture {
            viewModel.showDetails(for: item.id)
        }
    }

    private var titleText: String {
        item.title.isEmpty ? "Untitled todo" : item.title
    }

    private var contentOpacity: Double {
        item.status == .done ? 0.42 : 1
    }

    @ViewBuilder
    private var metadataTokenViews: some View {
        ForEach(metadataTokens) { token in
            TodoRowMetadataTokenView(
                token: token,
                fontDesignRawValue: fontDesignRawValue,
                fontSize: fontSize,
                colorScheme: colorScheme
            )
        }
    }

    private var metadataTokens: [TodoRowMetadataToken] {
        var tokens: [TodoRowMetadataToken] = []

        if showSession, let sessionDisplayName = item.sessionDisplayName(inheriting: documentSession) {
            tokens.append(TodoRowMetadataToken(id: "session", text: sessionDisplayName, icon: "rectangle.stack", imageURL: nil, maxCharacters: 28))
        }

        if showArea {
            tokens.append(TodoRowMetadataToken(id: "area", text: item.areaDisplayName, icon: "folder", imageURL: nil, maxCharacters: 22))
        }

        if showLabels {
            for (index, label) in item.labelDisplayNames.enumerated() {
                tokens.append(TodoRowMetadataToken(id: "label-\(index)-\(label)", text: label, icon: "tag", imageURL: nil, maxCharacters: 18))
            }
        }

        if showUpdatedAt {
            tokens.append(TodoRowMetadataToken(id: "updated", text: TodoTimestamp.shortDisplay(item.updatedAt), icon: "clock", imageURL: nil, maxCharacters: 12))
        }

        if showID {
            tokens.append(TodoRowMetadataToken(id: "id", text: item.id, icon: "number", imageURL: nil, maxCharacters: 22))
        }

        return tokens
    }

    private var agentInfos: [TodoAgentDisplayInfo] {
        showAgents ? item.agentDisplayInfos(inheriting: documentAgents, documentSession: documentSession) : []
    }

    @ViewBuilder
    private var rightAccessory: some View {
        HStack(spacing: 6) {
            if !agentInfos.isEmpty {
                TodoAgentAvatarStack(agents: agentInfos)
            }

            if showPriority {
                TodoPriorityBadgeView(priority: item.priority)
                    .frame(width: TodoLayout.priorityColumnWidth, height: TodoLayout.priorityBadgeSize, alignment: .center)
            }
        }
        .padding(.top, 2)
    }
}

private struct TodoRowMetadataToken: Identifiable {
    let id: String
    let text: String
    let icon: String?
    let imageURL: URL?
    let maxCharacters: Int
}

private struct TodoAgentAvatarStack: View {
    let agents: [TodoAgentDisplayInfo]

    var body: some View {
        HStack(spacing: -4) {
            ForEach(Array(agents.prefix(3).enumerated()), id: \.element.id) { index, agent in
                TodoAgentAvatar(agent: agent)
                    .zIndex(Double(agents.count - index))
            }
        }
        .accessibilityLabel(agents.map(\.name).joined(separator: ", "))
    }
}

private struct TodoAgentAvatar: View {
    let agent: TodoAgentDisplayInfo

    var body: some View {
        Group {
            if let imageURL = agent.imageURL {
                AsyncImage(url: imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                    default:
                        fallbackAvatar
                    }
                }
            } else {
                fallbackAvatar
            }
        }
        .frame(width: TodoLayout.priorityBadgeSize - 4, height: TodoLayout.priorityBadgeSize - 4)
        .padding(1.5)
        .background(.background.opacity(0.58), in: Circle())
        .clipShape(Circle())
        .help(agent.name)
    }

    private var fallbackAvatar: some View {
        Image(systemName: "person.crop.circle.fill")
            .resizable()
            .scaledToFit()
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.secondary)
    }
}

private struct TodoRowMetadataTokenView: View {
    let token: TodoRowMetadataToken
    let fontDesignRawValue: String
    let fontSize: Double
    let colorScheme: ColorScheme

    var body: some View {
        HStack(spacing: 4.5) {
            tokenIcon

            Text(displayText)
                .font(AppTheme.font(size: max(fontSize - 3.2, 10), weight: .medium, designRawValue: fontDesignRawValue))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 2.5)
        .background(
            AppTheme.surfaceFill(for: colorScheme, darkOpacity: 0.026, lightOpacity: 0.022),
            in: Capsule(style: .continuous)
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(AppTheme.separatorFill(for: colorScheme).opacity(0.58), lineWidth: 0.65)
        )
        .fixedSize(horizontal: true, vertical: false)
    }

    @ViewBuilder
    private var tokenIcon: some View {
        if let imageURL = token.imageURL {
            AsyncImage(url: imageURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFit()
                default:
                    fallbackIcon
                }
            }
            .frame(width: iconSize, height: iconSize)
            .clipShape(Circle())
        } else {
            fallbackIcon
        }
    }

    @ViewBuilder
    private var fallbackIcon: some View {
        if let icon = token.icon {
            Image(systemName: icon)
                .font(.system(size: max(fontSize - 5.6, 8), weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tertiary)
        }
    }

    private var iconSize: CGFloat {
        max(fontSize - 3.8, 9)
    }

    private var displayText: String {
        guard token.text.count > token.maxCharacters else {
            return token.text
        }

        let headCount = max((token.maxCharacters - 3) / 2, 4)
        let tailCount = max(token.maxCharacters - headCount - 3, 4)
        return "\(token.text.prefix(headCount))...\(token.text.suffix(tailCount))"
    }
}

private struct StatusBadgeView: View {
    let status: TodoStatus
    let label: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        statusIcon
            .frame(width: TodoLayout.statusIconSize, height: TodoLayout.statusIconSize)
            .frame(width: TodoLayout.statusBadgeSize, height: TodoLayout.statusBadgeSize)
            .help(label)
            .accessibilityLabel(label)
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch status {
        case .todo:
            Circle()
                .stroke(
                    iconColor,
                    style: StrokeStyle(lineWidth: 1.45, lineCap: .round, dash: [2.8, 3.2])
                )

        case .inProgress:
            ZStack {
                Circle()
                    .stroke(iconColor.opacity(0.34), lineWidth: 1.45)

                PieSlice(progress: 0.38)
                    .fill(iconColor.opacity(0.78))
                    .padding(2.55)
                    .rotationEffect(.degrees(-90))
            }

        case .done:
            ZStack {
                Circle()
                    .stroke(iconColor.opacity(0.32), lineWidth: 1.35)

                Circle()
                    .fill(iconColor.opacity(0.78))
                    .padding(3)
            }

        case .blocked:
            ZStack {
                Circle()
                    .stroke(iconColor.opacity(0.78), lineWidth: 1.45)

                Capsule(style: .continuous)
                    .fill(iconColor.opacity(0.82))
                    .frame(width: 1.35, height: 5.4)
                    .offset(y: -1.2)

                Circle()
                    .fill(iconColor.opacity(0.82))
                    .frame(width: 1.55, height: 1.55)
                    .offset(y: 3.8)
            }

        case .cancelled:
            ZStack {
                Circle()
                    .stroke(iconColor.opacity(0.56), lineWidth: 1.35)

                Capsule(style: .continuous)
                    .fill(iconColor.opacity(0.62))
                    .frame(width: 8.2, height: 1.25)
                    .rotationEffect(.degrees(-45))
            }
        }
    }

    private var iconColor: Color {
        switch status {
        case .inProgress:
            Color(red: 0.52, green: 0.67, blue: 1)
        case .done:
            Color(red: 0.45, green: 0.78, blue: 0.58)
        case .blocked:
            Color(red: 1, green: 0.66, blue: 0.34)
        case .cancelled:
            Color(red: 0.9, green: 0.48, blue: 0.52)
        case .todo:
            AppTheme.subtleIconColor(for: colorScheme)
        }
    }
}

private struct PieSlice: Shape {
    let progress: CGFloat

    func path(in rect: CGRect) -> Path {
        let progress = min(max(progress, 0), 1)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let startAngle = Angle.degrees(0)
        let endAngle = Angle.degrees(360 * progress)

        var path = Path()
        path.move(to: center)
        path.addArc(
            center: center,
            radius: radius,
            startAngle: startAngle,
            endAngle: endAngle,
            clockwise: false
        )
        path.closeSubpath()

        return path
    }
}
