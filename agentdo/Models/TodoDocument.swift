import Foundation

struct TodoDocument: Codable, Equatable {
    var version: Int
    var updatedAt: String
    var source: String
    var session: TodoSession? = nil
    var agent: TodoAgent? = nil
    var agents: [TodoAgent]? = nil
    var items: [TodoItem]

    var documentAgents: [TodoAgent] {
        [agent, session?.agent].compactMap(\.self) +
            (agents ?? []) +
            (session?.agents ?? [])
    }

    static let currentVersion = 1
    static let sourceName = "pocket-local-todo"

    static func empty(updatedAt: String = TodoTimestamp.now()) -> TodoDocument {
        TodoDocument(
            version: currentVersion,
            updatedAt: updatedAt,
            source: sourceName,
            items: []
        )
    }
}

enum TodoTimestamp {
    static func now() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .iso8601)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXXXX"
        return formatter.string(from: Date())
    }

    static func shortDisplay(_ value: String) -> String {
        guard let date = parse(value) else {
            return value
        }

        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    static func parse(_ value: String) -> Date? {
        for options in iso8601FormatOptions {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = options
            if let date = formatter.date(from: value) {
                return date
            }
        }
        return nil
    }

    private static let iso8601FormatOptions: [ISO8601DateFormatter.Options] = [
        [.withInternetDateTime, .withFractionalSeconds],
        [.withInternetDateTime]
    ]
}
