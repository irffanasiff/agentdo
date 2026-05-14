import SwiftUI

struct TodoFilterSheet: View {
    @ObservedObject var viewModel: TodoListViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(AppSettingKey.appearance) private var appearanceRawValue = AppTheme.defaultAppearance.rawValue
    @AppStorage(AppSettingKey.backgroundIndex) private var backgroundIndex = AppTheme.defaultBackgroundIndex
    @AppStorage(AppSettingKey.fontDesign) private var fontDesignRawValue = AppTheme.defaultFontDesign.rawValue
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
        ZStack {
            AppTheme.windowBackground(
                for: backgroundIndex,
                colorScheme: effectiveColorScheme,
                extraDimOpacity: 0.08
            )
                .ignoresSafeArea()

            ScrollView(.vertical) {
                VStack(spacing: contentSpacing) {
                    #if os(macOS)
                    header
                    #endif

                    filterGroup {
                        pickerRow("Status", selection: $viewModel.statusFilter) {
                            ForEach(TodoStatusFilter.allCases) { filter in
                                Text(filter.label).tag(filter)
                            }
                        }

                        rowDivider

                        pickerRow("Priority", selection: $viewModel.priorityFilter) {
                            ForEach(TodoPriorityFilter.allCases) { filter in
                                Text(filter.label).tag(filter)
                            }
                        }
                    }

                    filterGroup {
                        pickerRow("Ordering", selection: $viewModel.sortOrder) {
                            ForEach(TodoSortOrder.allCases) { order in
                                Text(order.label).tag(order)
                            }
                        }

                        rowDivider

                        pickerRow("Maximum title length", selection: $viewModel.titleLineLimit) {
                            ForEach(TodoTitleLineLimit.allCases) { limit in
                                Text(limit.label).tag(limit)
                            }
                        }
                    }

                    rowPropertiesSection

                    footer
                }
                .padding(contentInsets)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        }
        .preferredColorScheme(preferredColorScheme)
        .frame(width: sheetWidth, height: sheetHeight)
        #if os(iOS)
        .navigationTitle("Filters")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityLabel("Close")
            }

            ToolbarItemGroup(placement: .primaryAction) {
                Button("Reset") {
                    withAnimation(.bouncy(duration: 0.24, extraBounce: 0.06)) {
                        viewModel.resetFilters()
                    }
                }
                .disabled(!viewModel.isFilterActive)

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        #endif
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Filters")
                .font(sheetFont(size: 15, weight: .semibold))

            Spacer()

            Button("Reset") {
                withAnimation(.bouncy(duration: 0.24, extraBounce: 0.06)) {
                    viewModel.resetFilters()
                }
            }
            .font(sheetFont(size: 12, weight: .semibold))
            .buttonStyle(.borderless)
            .foregroundStyle(viewModel.isFilterActive ? .primary : .tertiary)
            .disabled(!viewModel.isFilterActive)

            Button("Done") {
                dismiss()
            }
            .font(sheetFont(size: 12, weight: .semibold))
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
    }

    private var contentSpacing: CGFloat {
        #if os(iOS)
        14
        #else
        18
        #endif
    }

    private var contentInsets: EdgeInsets {
        #if os(iOS)
        EdgeInsets(top: 12, leading: 18, bottom: 44, trailing: 18)
        #else
        EdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24)
        #endif
    }

    private var sheetWidth: CGFloat {
        390
    }

    private var sheetHeight: CGFloat {
        #if os(iOS)
        372
        #else
        470
        #endif
    }

    private var footer: some View {
        HStack {
            Text("\(viewModel.items.count) of \(viewModel.totalItemCount) todos")
                .font(sheetFont(size: 12, weight: .medium))
                .foregroundStyle(.secondary)

            Spacer()

            if viewModel.isFilterActive {
                Label("Filtered", systemImage: "line.3.horizontal.decrease.circle.fill")
                    .font(sheetFont(size: 12, weight: .semibold))
                    .foregroundStyle(.blue)
            }
        }
        .padding(.top, 2)
    }

    private var rowPropertiesSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("Row properties")
                    .font(sheetFont(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)

                Spacer()

                Button("Reset") {
                    withAnimation(.bouncy(duration: 0.24, extraBounce: 0.06)) {
                        resetRowProperties()
                    }
                }
                .font(sheetFont(size: 12, weight: .medium))
                .buttonStyle(.borderless)
                .foregroundStyle(areRowPropertiesDefault ? .tertiary : .secondary)
                .disabled(areRowPropertiesDefault)
            }

            LazyVGrid(
                columns: [
                    GridItem(.adaptive(minimum: 78), spacing: 8, alignment: .leading)
                ],
                alignment: .leading,
                spacing: 8
            ) {
                rowPropertyChip("Status", isOn: $rowShowsStatus)
                rowPropertyChip("Priority", isOn: $rowShowsPriority)
                rowPropertyChip("Session", isOn: $rowShowsSession)
                rowPropertyChip("Agents", isOn: $rowShowsAgents)
                rowPropertyChip("Area", isOn: $rowShowsArea)
                rowPropertyChip("Labels", isOn: $rowShowsLabels)
                rowPropertyChip("Updated", isOn: $rowShowsUpdatedAt)
                rowPropertyChip("ID", isOn: $rowShowsID)
            }
        }
        .padding(.top, 2)
    }

    private func pickerRow<Selection: Hashable, Options: View>(
        _ title: String,
        selection: Binding<Selection>,
        @ViewBuilder options: () -> Options
    ) -> some View {
        HStack(spacing: 16) {
            Text(title)
                .font(sheetFont(size: 13, weight: .semibold))
                .foregroundStyle(.primary)

            Spacer(minLength: 12)

            Picker(title, selection: selection) {
                options()
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .controlSize(.small)
            .frame(maxWidth: 150, alignment: .trailing)
        }
        .frame(height: 48)
        .padding(.horizontal, 16)
    }

    private func filterGroup<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(
            AppTheme.surfaceFill(for: effectiveColorScheme, darkOpacity: 0.07, lightOpacity: 0.06),
            in: RoundedRectangle(cornerRadius: AppTheme.clampedCornerRadius(cornerRadius) * 0.8, style: .continuous)
        )
    }

    private var rowDivider: some View {
        Divider()
            .overlay(AppTheme.separatorFill(for: effectiveColorScheme))
            .padding(.leading, 16)
    }

    private func rowPropertyChip(_ title: String, isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(.bouncy(duration: 0.22, extraBounce: 0.05)) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            Text(title)
                .font(sheetFont(size: 12, weight: .semibold))
                .lineLimit(1)
                .frame(minWidth: 58)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .foregroundStyle(isOn.wrappedValue ? .primary : .secondary)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            isOn.wrappedValue
                            ? AppTheme.surfaceFill(for: effectiveColorScheme, darkOpacity: 0.16, lightOpacity: 0.10)
                            : AppTheme.surfaceFill(for: effectiveColorScheme, darkOpacity: 0.035, lightOpacity: 0.03)
                        )
                }
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(AppTheme.separatorFill(for: effectiveColorScheme), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private func sheetFont(size: Double, weight: Font.Weight) -> Font {
        AppTheme.font(size: platformSheetFontSize(size), weight: weight, designRawValue: fontDesignRawValue)
    }

    private func platformSheetFontSize(_ size: Double) -> Double {
        #if os(iOS)
        size + 1.3
        #else
        size
        #endif
    }

    private var areRowPropertiesDefault: Bool {
        rowShowsStatus == TodoRowPropertyDefaults.status &&
            rowShowsPriority == TodoRowPropertyDefaults.priority &&
            rowShowsSession == TodoRowPropertyDefaults.session &&
            rowShowsAgents == TodoRowPropertyDefaults.agents &&
            rowShowsArea == TodoRowPropertyDefaults.area &&
            rowShowsLabels == TodoRowPropertyDefaults.labels &&
            rowShowsUpdatedAt == TodoRowPropertyDefaults.updatedAt &&
            rowShowsID == TodoRowPropertyDefaults.id
    }

    private func resetRowProperties() {
        rowShowsStatus = TodoRowPropertyDefaults.status
        rowShowsPriority = TodoRowPropertyDefaults.priority
        rowShowsSession = TodoRowPropertyDefaults.session
        rowShowsAgents = TodoRowPropertyDefaults.agents
        rowShowsArea = TodoRowPropertyDefaults.area
        rowShowsLabels = TodoRowPropertyDefaults.labels
        rowShowsUpdatedAt = TodoRowPropertyDefaults.updatedAt
        rowShowsID = TodoRowPropertyDefaults.id
    }

    private var preferredColorScheme: ColorScheme? {
        AppTheme.preferredColorScheme(for: appearanceRawValue)
    }

    private var effectiveColorScheme: ColorScheme {
        AppTheme.effectiveColorScheme(for: appearanceRawValue, fallback: colorScheme)
    }
}
