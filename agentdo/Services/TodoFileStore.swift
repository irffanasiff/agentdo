import Darwin
import Foundation

enum TodoFileStoreError: LocalizedError {
    case invalidUTF8(URL)
    case renameFailed(errno: Int32)

    var errorDescription: String? {
        switch self {
        case .invalidUTF8(let url):
            "Could not read \(url.path) as UTF-8."
        case .renameFailed(let errno):
            "Atomic rename failed: \(String(cString: strerror(errno)))."
        }
    }
}

struct TodoFileStore {
    #if os(macOS)
    static let defaultJSONURL = URL(fileURLWithPath: "/Users/irfanasif/Desktop/coding/prod/pocket-app/pocket/docs/testing/pocket-active-todo.local.json")
    static let defaultMarkdownURL = URL(fileURLWithPath: "/Users/irfanasif/Desktop/coding/prod/pocket-app/pocket/docs/testing/crypto-trigger-eval-todo.local.md")
    #else
    static let defaultJSONURL = documentsDirectory.appendingPathComponent("pocket-active-todo.local.json")
    static let defaultMarkdownURL = documentsDirectory.appendingPathComponent("crypto-trigger-eval-todo.local.md")
    #endif

    let jsonURL: URL
    let markdownURL: URL
    private let fileManager: FileManager

    init(
        jsonURL: URL = TodoFileStore.defaultJSONURL,
        markdownURL: URL = TodoFileStore.defaultMarkdownURL,
        fileManager: FileManager = .default
    ) {
        self.jsonURL = jsonURL
        self.markdownURL = markdownURL
        self.fileManager = fileManager
    }

    func loadOrCreate() throws -> TodoDocument {
        if fileManager.fileExists(atPath: jsonURL.path) {
            return try loadExisting()
        }

        let document = try loadFromMarkdown() ?? Self.seedDocument()
        try save(document)
        return document
    }

    func loadExisting() throws -> TodoDocument {
        let data = try Data(contentsOf: jsonURL)
        return try decoder.decode(TodoDocument.self, from: data)
    }

    func save(_ document: TodoDocument) throws {
        var documentToWrite = document
        documentToWrite.version = TodoDocument.currentVersion
        documentToWrite.source = TodoDocument.sourceName
        documentToWrite.updatedAt = TodoTimestamp.now()

        let data = try encoder.encode(documentToWrite)
        let directoryURL = jsonURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let tempURL = directoryURL.appendingPathComponent(".\(jsonURL.lastPathComponent).\(UUID().uuidString).tmp")
        try data.write(to: tempURL)

        let result = tempURL.path.withCString { tempPath in
            jsonURL.path.withCString { targetPath in
                Darwin.rename(tempPath, targetPath)
            }
        }

        if result != 0 {
            let capturedErrno = errno
            try? fileManager.removeItem(at: tempURL)
            throw TodoFileStoreError.renameFailed(errno: capturedErrno)
        }
    }

    private func loadFromMarkdown() throws -> TodoDocument? {
        guard fileManager.fileExists(atPath: markdownURL.path) else {
            return nil
        }

        let data = try Data(contentsOf: markdownURL)
        guard let markdown = String(data: data, encoding: .utf8) else {
            throw TodoFileStoreError.invalidUTF8(markdownURL)
        }

        let items = Self.parseMarkdown(markdown)
        guard !items.isEmpty else {
            return nil
        }

        return TodoDocument(
            version: TodoDocument.currentVersion,
            updatedAt: TodoTimestamp.now(),
            source: TodoDocument.sourceName,
            items: items
        )
    }

    private var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    private var decoder: JSONDecoder {
        JSONDecoder()
    }

    private static var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
}

extension TodoFileStore {
    static func seedDocument() -> TodoDocument {
        let now = TodoTimestamp.now()
        return TodoDocument(
            version: TodoDocument.currentVersion,
            updatedAt: now,
            source: TodoDocument.sourceName,
            items: seedItems(now: now)
        )
    }

    private static func seedItems(now: String) -> [TodoItem] {
        [
            TodoItem(
                id: "trigger-db-migration",
                title: "Apply/fix trigger DB migration",
                status: .todo,
                priority: .p0,
                area: "migration",
                notes: [
                    "DB is missing unified trigger columns like kind, schedule_kind, fire_at.",
                    "This blocks writeTriggers and readTriggers."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "verify-database-url",
                title: "Verify correct DATABASE_URL",
                status: .todo,
                priority: .p0,
                area: "migration",
                notes: [
                    "Env points to neondb through localhost/pooler, not clearly the expected local pocket DB.",
                    "Migration status also shows local/DB migration history mismatch."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "writetriggers-first-call-args",
                title: "Fix writeTriggers first-call args",
                status: .todo,
                priority: .p0,
                area: "tool-contract",
                notes: [
                    "Model often omits source: \"METRIC\" on condition triggers.",
                    "Causes avoidable MISSING_FIELD failures."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "schedule-reminder-routing",
                title: "Fix schedule/reminder routing",
                status: .todo,
                priority: .p0,
                area: "prompt-routing",
                notes: [
                    "Prompts like \"Remind me in 2 hours...\" and \"daily summary at 8am IST\" did not call writeTriggers.",
                    "Interaction answered that reminders/schedules are unsupported."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "false-success-responses",
                title: "Prevent false success responses",
                status: .todo,
                priority: .p0,
                area: "synthesis",
                notes: [
                    "A4 said the BONK alert was active even though both writes failed.",
                    "Final synthesis must require successful tool result / durable row evidence."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "optional-numeric-args",
                title: "Fix optional numeric arg handling",
                status: .todo,
                priority: .p1,
                area: "tool-contract",
                notes: [
                    "Model emitted maxFires: \"null\" as a string.",
                    "Should omit optional fields instead of using string sentinels."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "separate-routing-persistence-evals",
                title: "Separate routing eval pass from persistence eval pass",
                status: .todo,
                priority: .p1,
                area: "eval-harness",
                notes: [
                    "Formal eval marked one schedule case as pass because writeTriggers fired, even though persistence failed.",
                    "Need E2E checks for result success / DB row."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "ping-json-output",
                title: "Fix ping --json output",
                status: .todo,
                priority: .p1,
                area: "eval-harness",
                notes: [
                    "Output includes status text before JSON.",
                    "Raw files are not directly JSON.parse-able."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "eval-isolation",
                title: "Fix eval isolation",
                status: .todo,
                priority: .p1,
                area: "eval-harness",
                notes: [
                    "--fresh-session alone is not enough; old user memory polluted one run.",
                    "Use fresh user IDs or reset state for each creation prompt."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "duplicate-spawn-finish",
                title: "Investigate duplicate spawnAgents / finishInteraction",
                status: .todo,
                priority: .p1,
                area: "harness",
                notes: [
                    "Several runs had duplicate spawn/finish calls.",
                    "Formal price-alert failed with duplicate_tool."
                ],
                createdAt: now,
                updatedAt: now
            ),
            TodoItem(
                id: "rerun-p0-after-fixes",
                title: "Rerun P0 only after fixes",
                status: .todo,
                priority: .p0,
                area: "retest",
                notes: [
                    "Re-run: A1 A2 A3 A4 B1 B2 D1 D4 E1.",
                    "Do not run P1/P2 until P0 is clean."
                ],
                createdAt: now,
                updatedAt: now
            )
        ]
    }

    static func parseMarkdown(_ markdown: String) -> [TodoItem] {
        let now = TodoTimestamp.now()
        var items: [TodoItem] = []
        var currentHeading = ""
        var currentItem: TodoItem?

        func flushCurrentItem() {
            if let currentItem {
                items.append(currentItem)
            }
            currentItem = nil
        }

        for rawLine in markdown.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)

            if line.hasPrefix("## ") {
                flushCurrentItem()
                currentHeading = String(line.dropFirst(3))
                continue
            }

            if line.hasPrefix("- [") {
                flushCurrentItem()

                let isDone = line.hasPrefix("- [x]") || line.hasPrefix("- [X]")
                let rawTitle = line
                    .replacingOccurrences(of: "- [ ]", with: "")
                    .replacingOccurrences(of: "- [x]", with: "")
                    .replacingOccurrences(of: "- [X]", with: "")
                    .trimmingCharacters(in: .whitespaces)
                let title = canonicalTitle(stripTrailingPeriod(rawTitle))

                currentItem = TodoItem(
                    id: id(for: title, existingIDs: Set(items.map(\.id))),
                    title: title,
                    status: isDone ? .done : .todo,
                    priority: priority(for: title, heading: currentHeading),
                    area: area(for: title, heading: currentHeading),
                    notes: [],
                    createdAt: now,
                    updatedAt: now
                )
                continue
            }

            if line.hasPrefix("- "), var item = currentItem {
                let note = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                if !note.isEmpty {
                    item.notes.append(stripTrailingPeriod(note))
                    currentItem = item
                }
            }
        }

        flushCurrentItem()
        return items
    }

    private static func canonicalTitle(_ title: String) -> String {
        let lowercased = title.lowercased()
        if lowercased.hasPrefix("verify the correct database_url") {
            return "Verify correct DATABASE_URL"
        }
        if lowercased.hasPrefix("split routing evals") {
            return "Separate routing eval pass from persistence eval pass"
        }
        if lowercased.hasPrefix("after fixes, rerun p0 only") {
            return "Rerun P0 only after fixes"
        }
        return title
    }

    private static func stripTrailingPeriod(_ value: String) -> String {
        value.hasSuffix(".") ? String(value.dropLast()) : value
    }

    private static func id(for title: String, existingIDs: Set<String>) -> String {
        let lowercased = title.lowercased()
        let baseID: String

        if lowercased.contains("trigger db migration") {
            baseID = "trigger-db-migration"
        } else if lowercased.contains("database_url") {
            baseID = "verify-database-url"
        } else if lowercased.contains("writetriggers first-call") {
            baseID = "writetriggers-first-call-args"
        } else if lowercased.contains("schedule/reminder") {
            baseID = "schedule-reminder-routing"
        } else if lowercased.contains("false success") {
            baseID = "false-success-responses"
        } else if lowercased.contains("optional numeric") {
            baseID = "optional-numeric-args"
        } else if lowercased.contains("routing eval") || lowercased.contains("persistence") {
            baseID = "separate-routing-persistence-evals"
        } else if lowercased.contains("ping --json") {
            baseID = "ping-json-output"
        } else if lowercased.contains("eval isolation") {
            baseID = "eval-isolation"
        } else if lowercased.contains("duplicate") {
            baseID = "duplicate-spawn-finish"
        } else if lowercased.contains("rerun p0") {
            baseID = "rerun-p0-after-fixes"
        } else {
            baseID = slug(title)
        }

        guard existingIDs.contains(baseID) else {
            return baseID
        }

        var suffix = 2
        while existingIDs.contains("\(baseID)-\(suffix)") {
            suffix += 1
        }
        return "\(baseID)-\(suffix)"
    }

    private static func priority(for title: String, heading: String) -> TodoPriority {
        let lowercased = title.lowercased()
        if lowercased.contains("optional numeric")
            || lowercased.contains("routing eval")
            || lowercased.contains("persistence")
            || lowercased.contains("ping --json")
            || lowercased.contains("eval isolation")
            || lowercased.contains("duplicate") {
            return .p1
        }
        if lowercased.contains("do not run p1/p2") || lowercased.contains("promote stable") {
            return .p2
        }
        if heading.lowercased().contains("p0") || lowercased.contains("rerun p0") {
            return .p0
        }
        return .p1
    }

    private static func area(for title: String, heading: String) -> String {
        let lowercased = title.lowercased()
        if lowercased.contains("migration") || lowercased.contains("database_url") {
            return "migration"
        }
        if lowercased.contains("writetriggers") || lowercased.contains("optional numeric") {
            return "tool-contract"
        }
        if lowercased.contains("schedule/reminder") {
            return "prompt-routing"
        }
        if lowercased.contains("false success") {
            return "synthesis"
        }
        if lowercased.contains("routing eval")
            || lowercased.contains("persistence")
            || lowercased.contains("ping --json")
            || lowercased.contains("eval isolation")
            || lowercased.contains("promote stable") {
            return "eval-harness"
        }
        if lowercased.contains("duplicate") {
            return "harness"
        }
        if lowercased.contains("rerun p0") || lowercased.contains("do not run p1/p2") {
            return "retest"
        }
        return slug(heading.isEmpty ? "general" : heading)
    }

    private static func slug(_ value: String) -> String {
        let rawSlug = value.lowercased().unicodeScalars.map { scalar in
            CharacterSet.alphanumerics.contains(scalar) ? String(scalar) : "-"
        }.joined()
        let collapsed = rawSlug.split(separator: "-").joined(separator: "-")
        return collapsed.isEmpty ? "todo" : collapsed
    }
}
