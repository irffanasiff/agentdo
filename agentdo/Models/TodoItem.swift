import Foundation

enum TodoStatus: String, Codable, CaseIterable, Identifiable {
    case todo
    case inProgress = "in_progress"
    case blocked
    case done
    case cancelled

    var id: String { rawValue }

    var label: String {
        switch self {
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
}

enum TodoPriority: String, Codable, CaseIterable, Identifiable {
    case p0 = "P0"
    case p1 = "P1"
    case p2 = "P2"
    case p3 = "P3"

    var id: String { rawValue }

    var sortOrder: Int {
        switch self {
        case .p0:
            0
        case .p1:
            1
        case .p2:
            2
        case .p3:
            3
        }
    }
}

struct TodoSession: Codable, Equatable {
    var id: String? = nil
    var name: String? = nil
    var url: String? = nil
    var path: String? = nil
    var agent: TodoAgent? = nil
    var agents: [TodoAgent]? = nil

    var displayName: String? {
        TodoMetadata.firstNonEmpty([name, id])
    }

    var agentDisplayNames: [String] {
        TodoMetadata.displayNames(from: [agent], and: agents)
    }

    var agentDisplayInfos: [TodoAgentDisplayInfo] {
        TodoMetadata.displayInfos(from: [agent], and: agents)
    }
}

struct TodoAgent: Codable, Equatable {
    var id: String? = nil
    var name: String? = nil
    var runtime: String? = nil
    var role: String? = nil

    var displayName: String? {
        TodoMetadata.firstNonEmpty([name, id, runtime])
    }

    var displayInfo: TodoAgentDisplayInfo? {
        displayName.map { TodoAgentDisplayInfo(name: $0, imageURL: TodoMetadata.imageURL(forAgentName: $0)) }
    }
}

struct TodoAgentDisplayInfo: Identifiable, Equatable {
    var id: String { name.lowercased() }
    let name: String
    let imageURL: URL?
}

struct TodoItem: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var status: TodoStatus
    var priority: TodoPriority
    var area: String
    var notes: [String]
    var createdAt: String
    var updatedAt: String
    var session: TodoSession? = nil
    var sessionName: String? = nil
    var sessionId: String? = nil
    var agent: TodoAgent? = nil
    var agents: [TodoAgent]? = nil
    var agentName: String? = nil
    var agentId: String? = nil
    var labels: [String]? = nil

    var sessionDisplayName: String? {
        TodoMetadata.firstNonEmpty([
            session?.name,
            sessionName,
            session?.id,
            sessionId
        ])
    }

    func sessionDisplayName(inheriting documentSession: TodoSession?) -> String? {
        sessionDisplayName ?? documentSession?.displayName
    }

    func agentDisplayNames(inheriting documentAgents: [TodoAgent], documentSession: TodoSession?) -> [String] {
        agentDisplayInfos(inheriting: documentAgents, documentSession: documentSession).map(\.name)
    }

    func agentDisplayInfos(inheriting documentAgents: [TodoAgent], documentSession: TodoSession?) -> [TodoAgentDisplayInfo] {
        TodoMetadata.uniqueAgentInfos(
            TodoMetadata.displayInfos(from: [agent], and: agents) +
                (session?.agentDisplayInfos ?? []) +
                TodoMetadata.displayInfos(from: agentName, agentId) +
                (documentSession?.agentDisplayInfos ?? []) +
                TodoMetadata.displayInfos(from: documentAgents)
        )
    }

    var areaDisplayName: String {
        area.isEmpty ? "general" : area
    }

    var labelDisplayNames: [String] {
        labels?.compactMap { label in
            let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        } ?? []
    }
}

enum TodoMetadata {
    static func firstNonEmpty(_ values: [String?]) -> String? {
        values.compactMap { value in
            let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed?.isEmpty == false ? trimmed : nil
        }
        .first
    }

    static func displayNames(from agents: [TodoAgent?], and extraAgents: [TodoAgent]? = nil) -> [String] {
        let allAgents = agents.compactMap(\.self) + (extraAgents ?? [])
        return displayNames(from: allAgents)
    }

    static func displayNames(from agents: [TodoAgent]) -> [String] {
        uniqueDisplayNames(agents.compactMap(\.displayName))
    }

    static func displayNames(from name: String?, _ id: String?) -> [String] {
        firstNonEmpty([name, id]).map { [$0] } ?? []
    }

    static func displayInfos(from agents: [TodoAgent?], and extraAgents: [TodoAgent]? = nil) -> [TodoAgentDisplayInfo] {
        let allAgents = agents.compactMap(\.self) + (extraAgents ?? [])
        return displayInfos(from: allAgents)
    }

    static func displayInfos(from agents: [TodoAgent]) -> [TodoAgentDisplayInfo] {
        uniqueAgentInfos(agents.compactMap(\.displayInfo))
    }

    static func displayInfos(from name: String?, _ id: String?) -> [TodoAgentDisplayInfo] {
        firstNonEmpty([name, id]).map {
            [TodoAgentDisplayInfo(name: $0, imageURL: imageURL(forAgentName: $0))]
        } ?? []
    }

    static func uniqueDisplayNames(_ names: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []

        for name in names {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = trimmed.lowercased()
            guard !trimmed.isEmpty, !seen.contains(key) else {
                continue
            }
            seen.insert(key)
            result.append(trimmed)
        }

        return result
    }

    static func uniqueAgentInfos(_ infos: [TodoAgentDisplayInfo]) -> [TodoAgentDisplayInfo] {
        var seen = Set<String>()
        var result: [TodoAgentDisplayInfo] = []

        for info in infos {
            let key = info.name.lowercased()
            guard !seen.contains(key) else {
                continue
            }
            seen.insert(key)
            result.append(info)
        }

        return result
    }

    static func imageURL(forAgentName agentName: String) -> URL? {
        let normalized = agentName.lowercased()
        if normalized.contains("codex") {
            return URL(string: "https://raw.githubusercontent.com/lobehub/lobe-icons/refs/heads/master/packages/static-png/dark/codex-color.png")
        }
        if normalized.contains("claude") {
            return URL(string: "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRnM91o7r1wba01xcHW15PLqbe-ONaTIjOO3g&s")
        }
        return nil
    }
}
