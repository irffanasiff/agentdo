import Foundation

enum TodoStatusFilter: String, CaseIterable, Identifiable {
    case all
    case open
    case todo
    case inProgress
    case blocked
    case done
    case cancelled

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all:
            "All"
        case .open:
            "Open"
        case .todo:
            "Todo"
        case .inProgress:
            "In Progress"
        case .blocked:
            "Blocked"
        case .done:
            "Done"
        case .cancelled:
            "Cancelled"
        }
    }

    func matches(_ item: TodoItem) -> Bool {
        switch self {
        case .all:
            true
        case .open:
            item.status != .done && item.status != .cancelled
        case .todo:
            item.status == .todo
        case .inProgress:
            item.status == .inProgress
        case .blocked:
            item.status == .blocked
        case .done:
            item.status == .done
        case .cancelled:
            item.status == .cancelled
        }
    }
}

enum TodoPriorityFilter: String, CaseIterable, Identifiable {
    case all
    case p0 = "P0"
    case p1 = "P1"
    case p2 = "P2"
    case p3 = "P3"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all:
            "Any"
        case .p0, .p1, .p2, .p3:
            rawValue
        }
    }

    func matches(_ item: TodoItem) -> Bool {
        switch self {
        case .all:
            true
        case .p0:
            item.priority == .p0
        case .p1:
            item.priority == .p1
        case .p2:
            item.priority == .p2
        case .p3:
            item.priority == .p3
        }
    }
}

enum TodoSortOrder: String, CaseIterable, Identifiable {
    case fileOrder
    case priority
    case lastUpdated
    case created
    case title

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fileOrder:
            "File order"
        case .priority:
            "Priority"
        case .lastUpdated:
            "Last updated"
        case .created:
            "Created"
        case .title:
            "Title"
        }
    }
}

enum TodoTitleLineLimit: Int, CaseIterable, Identifiable {
    case one = 1
    case two = 2
    case three = 3

    var id: Int { rawValue }

    var label: String {
        "\(rawValue) \(rawValue == 1 ? "line" : "lines")"
    }
}

enum TodoFilterDefaults {
    static let status = "filters.status"
    static let priority = "filters.priority"
    static let sortOrder = "filters.sortOrder"
    static let titleLineLimit = "filters.titleLineLimit"
}
