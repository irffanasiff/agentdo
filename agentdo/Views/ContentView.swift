import SwiftUI

struct ContentView: View {
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(AppSettingKey.appearance) private var appearanceRawValue = AppTheme.defaultAppearance.rawValue
    @AppStorage(AppSettingKey.backgroundIndex) private var backgroundIndex = AppTheme.defaultBackgroundIndex
    @AppStorage(AppSettingKey.cornerRadius) private var cornerRadius = AppTheme.defaultCornerRadius
    @StateObject private var viewModel = TodoListViewModel()
    @State private var isFilterSheetPresented = false
    @State private var isSettingsSheetPresented = false

    var body: some View {
        #if os(macOS)
        rootContent
            .toolbar { toolbarItems }
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            .sheet(isPresented: $isFilterSheetPresented) {
                TodoFilterSheet(viewModel: viewModel)
            }
            .containerBackground(for: .window) {
                windowBackground.backgroundExtensionEffect()
            }
            .preferredColorScheme(preferredColorScheme)
            .onAppear {
                viewModel.start()
            }
            .frame(
                minWidth: 400,
                idealWidth: 400,
                maxWidth: 400,
                minHeight: 260,
                idealHeight: 520
            )
        #else
        NavigationStack {
            ZStack {
                windowBackground
                    .ignoresSafeArea()

                rootContent
                    .frame(maxWidth: 520, maxHeight: .infinity, alignment: .top)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.clampedCornerRadius(cornerRadius), style: .continuous))
                    .padding(.horizontal, 18)
                    .padding(.bottom, 20)
                    .ignoresSafeArea(.container, edges: .top)
            }
            .ignoresSafeArea(.container, edges: .top)
            .toolbar { toolbarItems }
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            .navigationTitle("AgentDo")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $isFilterSheetPresented) {
            NavigationStack {
                TodoFilterSheet(viewModel: viewModel)
            }
        }
        .sheet(isPresented: $isSettingsSheetPresented) {
            SettingsView()
        }
        .sheet(
            isPresented: Binding(
                get: { viewModel.selectedItem != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.closeDetails()
                    }
                }
            )
        ) {
            if let item = viewModel.selectedItem {
                NavigationStack {
                    TodoDetailWindowView(item: item)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    viewModel.closeDetails()
                                } label: {
                                    Image(systemName: "xmark")
                                }
                                .accessibilityLabel("Close")
                            }
                        }
                        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
        }
        .preferredColorScheme(preferredColorScheme)
        .onAppear {
            viewModel.start()
        }
        #endif
    }

    private var rootContent: some View {
        ZStack(alignment: .top) {
            TodoListView(viewModel: viewModel)

            #if os(macOS)
            WindowChromeConfigurator(
                cornerRadius: AppTheme.clampedCornerRadius(cornerRadius),
                appearanceRawValue: appearanceRawValue
            )
                .frame(width: 0, height: 0)
            #endif
        }
    }

    private var windowBackground: some View {
        AppTheme.windowBackground(for: backgroundIndex, colorScheme: effectiveColorScheme)
    }

    private var preferredColorScheme: ColorScheme? {
        AppTheme.preferredColorScheme(for: appearanceRawValue)
    }

    private var effectiveColorScheme: ColorScheme {
        AppTheme.effectiveColorScheme(for: appearanceRawValue, fallback: colorScheme)
    }

    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarSpacer(.flexible)

        ToolbarItem {
            Button {
                viewModel.reloadButtonTapped()
            } label: {
                Label(refreshToolbarLabel, systemImage: refreshToolbarIcon)
            }
            .help(refreshToolbarHelp)
            .foregroundStyle(refreshToolbarColor)
        }

        ToolbarSpacer(.fixed)

        ToolbarItemGroup {
            Button {
                isFilterSheetPresented = true
            } label: {
                Label(filterToolbarLabel, systemImage: filterToolbarIcon)
            }
            .help(filterToolbarLabel)
            .foregroundStyle(viewModel.isFilterActive ? .blue : .secondary)

            Button {
                #if os(macOS)
                openWindow(id: AppWindowID.settings)
                #else
                isSettingsSheetPresented = true
                #endif
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
            .help("Settings")
        }
        .sharedBackgroundVisibility(.visible)
    }

    private var filterToolbarIcon: String {
        viewModel.isFilterActive ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease"
    }

    private var filterToolbarLabel: String {
        viewModel.isFilterActive ? "Filters Active" : "Filter"
    }

    private var refreshToolbarIcon: String {
        switch viewModel.refreshFeedback {
        case .idle:
            "arrow.clockwise"
        case .succeeded:
            "checkmark.circle"
        case .failed:
            "exclamationmark.triangle"
        }
    }

    private var refreshToolbarColor: Color {
        switch viewModel.refreshFeedback {
        case .idle:
            .secondary
        case .succeeded:
            .green
        case .failed:
            .red
        }
    }

    private var refreshToolbarLabel: String {
        switch viewModel.refreshFeedback {
        case .idle:
            "Reload JSON"
        case .succeeded:
            "Reloaded"
        case .failed:
            "Reload failed"
        }
    }

    private var refreshToolbarHelp: String {
        switch viewModel.refreshFeedback {
        case .idle:
            "Reload JSON"
        case .succeeded:
            "Reloaded"
        case .failed:
            viewModel.errorMessage ?? "Reload failed"
        }
    }
}

#Preview {
    ContentView()
}
