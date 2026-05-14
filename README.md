# AgentDo

AgentDo is a small local-only SwiftUI todo viewer for Pocket/Codex work.

The app reads and watches the local Pocket todo JSON file:

```text
/Users/irfanasif/Desktop/coding/prod/pocket-app/pocket/docs/testing/pocket-active-todo.local.json
```

It keeps JSON as the source of truth, refreshes when the file changes, and shows a minimal floating todo list on macOS with iPadOS support.

## Development

Build macOS:

```bash
xcodebuild -project agentdo.xcodeproj -scheme agentdo -configuration Debug -derivedDataPath build -destination 'platform=macOS' build
```

Build iPad simulator:

```bash
xcodebuild -project agentdo.xcodeproj -scheme agentdo -configuration Debug -derivedDataPath build-ios -destination 'platform=iOS Simulator,name=iPad (A16)' build
```
