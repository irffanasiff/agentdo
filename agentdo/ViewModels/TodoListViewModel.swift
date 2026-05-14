import Combine
import Foundation

enum RefreshFeedback: Equatable {
    case idle
    case succeeded
    case failed
}

@MainActor
final class TodoListViewModel: ObservableObject {
    @Published private(set) var document = TodoDocument.empty()
    @Published var selectedItemID: TodoItem.ID?
    @Published private(set) var errorMessage: String?
    @Published private(set) var refreshFeedback: RefreshFeedback = .idle
    @Published var statusFilter: TodoStatusFilter {
        didSet { defaults.set(statusFilter.rawValue, forKey: TodoFilterDefaults.status) }
    }
    @Published var priorityFilter: TodoPriorityFilter {
        didSet { defaults.set(priorityFilter.rawValue, forKey: TodoFilterDefaults.priority) }
    }
    @Published var sortOrder: TodoSortOrder {
        didSet { defaults.set(sortOrder.rawValue, forKey: TodoFilterDefaults.sortOrder) }
    }
    @Published var titleLineLimit: TodoTitleLineLimit {
        didSet { defaults.set(titleLineLimit.rawValue, forKey: TodoFilterDefaults.titleLineLimit) }
    }

    let store: TodoFileStore
    private let watcher: TodoFileWatcher
    #if os(macOS)
    private let detailWindow = TodoDetailWindowController()
    #endif
    private let defaults: UserDefaults

    convenience init() {
        self.init(store: TodoFileStore())
    }

    init(store: TodoFileStore, defaults: UserDefaults = .standard) {
        self.store = store
        self.defaults = defaults
        self.watcher = TodoFileWatcher(url: store.jsonURL)
        self.statusFilter = defaults.statusFilter
        self.priorityFilter = defaults.priorityFilter
        self.sortOrder = defaults.sortOrder
        self.titleLineLimit = defaults.titleLineLimit
        self.watcher.onChange = { [weak self] in
            Task { @MainActor in
                self?.reloadFromExternalChange()
            }
        }
    }

    var items: [TodoItem] {
        sortedItems(filteredItems(document.items))
    }

    var totalItemCount: Int {
        document.items.count
    }

    var selectedItem: TodoItem? {
        guard let selectedItemID else {
            return nil
        }
        return document.items.first { $0.id == selectedItemID }
    }

    var isFilterActive: Bool {
        statusFilter != .all ||
            priorityFilter != .all ||
            sortOrder != .fileOrder ||
            titleLineLimit != .two
    }

    func start() {
        reload(createIfMissing: true, showRefreshFeedback: false)
        watcher.start()
    }

    func reloadButtonTapped() {
        reload(createIfMissing: true, showRefreshFeedback: true)
    }

    func showDetails(for itemID: TodoItem.ID) {
        guard let item = document.items.first(where: { $0.id == itemID }) else {
            return
        }
        selectedItemID = itemID
        #if os(macOS)
        detailWindow.show(item: item)
        #endif
    }

    func closeDetails() {
        selectedItemID = nil
        #if os(macOS)
        detailWindow.close()
        #endif
    }

    func resetFilters() {
        statusFilter = .all
        priorityFilter = .all
        sortOrder = .fileOrder
        titleLineLimit = .two
    }

    private func reloadFromExternalChange() {
        reload(createIfMissing: true, showRefreshFeedback: true)
    }

    private func reload(createIfMissing: Bool, showRefreshFeedback: Bool) {
        do {
            document = createIfMissing ? try store.loadOrCreate() : try store.loadExisting()
            errorMessage = nil
            watcher.noteCurrentFileState()

            if let selectedItemID, !document.items.contains(where: { $0.id == selectedItemID }) {
                self.selectedItemID = nil
            }
            refreshDetailWindow()

            if showRefreshFeedback {
                setRefreshFeedback(.succeeded)
            }
        } catch {
            errorMessage = error.localizedDescription
            if showRefreshFeedback {
                setRefreshFeedback(.failed)
            }
        }
    }

    private func refreshDetailWindow() {
        #if os(macOS)
        guard let itemID = detailWindow.itemID else {
            return
        }

        let item = document.items.first { $0.id == itemID }
        if item == nil {
            selectedItemID = nil
        }
        detailWindow.refresh(item: item)
        #else
        if let selectedItemID, !document.items.contains(where: { $0.id == selectedItemID }) {
            self.selectedItemID = nil
        }
        #endif
    }

    private func setRefreshFeedback(_ feedback: RefreshFeedback) {
        refreshFeedback = feedback
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3.5))
            if refreshFeedback == feedback {
                refreshFeedback = .idle
            }
        }
    }

    private func filteredItems(_ items: [TodoItem]) -> [TodoItem] {
        items.filter { item in
            statusFilter.matches(item) && priorityFilter.matches(item)
        }
    }

    private func sortedItems(_ items: [TodoItem]) -> [TodoItem] {
        switch sortOrder {
        case .fileOrder:
            items
        case .priority:
            items.enumerated()
                .sorted { lhs, rhs in
                    let lhsPriority = lhs.element.priority.sortOrder
                    let rhsPriority = rhs.element.priority.sortOrder
                    return lhsPriority == rhsPriority ? lhs.offset < rhs.offset : lhsPriority < rhsPriority
                }
                .map(\.element)
        case .lastUpdated:
            items.enumerated()
                .sorted { lhs, rhs in
                    let lhsDate = TodoTimestamp.parse(lhs.element.updatedAt) ?? .distantPast
                    let rhsDate = TodoTimestamp.parse(rhs.element.updatedAt) ?? .distantPast
                    return lhsDate == rhsDate ? lhs.offset < rhs.offset : lhsDate > rhsDate
                }
                .map(\.element)
        case .created:
            items.enumerated()
                .sorted { lhs, rhs in
                    let lhsDate = TodoTimestamp.parse(lhs.element.createdAt) ?? .distantPast
                    let rhsDate = TodoTimestamp.parse(rhs.element.createdAt) ?? .distantPast
                    return lhsDate == rhsDate ? lhs.offset < rhs.offset : lhsDate > rhsDate
                }
                .map(\.element)
        case .title:
            items.sorted { lhs, rhs in
                lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
            }
        }
    }
}

private extension UserDefaults {
    var statusFilter: TodoStatusFilter {
        string(forKey: TodoFilterDefaults.status).flatMap(TodoStatusFilter.init(rawValue:)) ?? .all
    }

    var priorityFilter: TodoPriorityFilter {
        string(forKey: TodoFilterDefaults.priority).flatMap(TodoPriorityFilter.init(rawValue:)) ?? .all
    }

    var sortOrder: TodoSortOrder {
        string(forKey: TodoFilterDefaults.sortOrder).flatMap(TodoSortOrder.init(rawValue:)) ?? .fileOrder
    }

    var titleLineLimit: TodoTitleLineLimit {
        let value = integer(forKey: TodoFilterDefaults.titleLineLimit)
        return TodoTitleLineLimit(rawValue: value) ?? .two
    }
}
