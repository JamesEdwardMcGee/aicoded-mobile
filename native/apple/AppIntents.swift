import AppIntents
import Foundation

// Siri, Shortcuts, Spotlight and the Action Button use these App Intents.
// "Open app" actions save a small request in the app group. The web app reads
// it when it comes to the foreground and starts the chat, so every action uses
// the same account, keys, models and sync as the rest of AiCoded.

struct AskAiCodedIntent: AppIntent {
    static var title: LocalizedStringResource = "Ask AiCoded"
    static var description = IntentDescription("Start a new chat in AiCoded with a prompt.")
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "Prompt", requestValueDialog: "What should I ask AiCoded?")
    var prompt: String

    init() {}

    init(prompt: String) {
        self.prompt = prompt
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let clean = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        AiCodedSharedStore.savePendingPrompt(clean.isEmpty ? "Hello" : clean, source: "siri")
        return .result(dialog: "Opening AiCoded with your prompt.")
    }
}

struct NewChatIntent: AppIntent {
    static var title: LocalizedStringResource = "New Chat"
    static var description = IntentDescription("Start a new chat in AiCoded.")
    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        AiCodedSharedStore.savePendingAction("new")
        return .result(dialog: "Starting a new chat in AiCoded.")
    }
}

struct OpenLibraryIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Library"
    static var description = IntentDescription("Open your templates, snippets and reminders in AiCoded Library.")
    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        AiCodedSharedStore.savePendingAction("library")
        return .result(dialog: "Opening AiCoded Library.")
    }
}

struct OpenAppletsIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Applets"
    static var description = IntentDescription("Open your applets in AiCoded.")
    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        AiCodedSharedStore.savePendingAction("applets")
        return .result(dialog: "Opening your AiCoded applets.")
    }
}

struct CheckUsageIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Daily Usage"
    static var description = IntentDescription("Hear how many AiCoded requests and tokens you used today.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let usage = AiCodedSharedStore.snapshot().usageToday
        if usage.requests == 0 {
            return .result(dialog: "You have not made any AiCoded requests today.")
        }
        let noun = usage.requests == 1 ? "request" : "requests"
        let tokens = usage.tokens.formatted()
        return .result(dialog: "You made \(usage.requests) AiCoded \(noun) today, using \(tokens) tokens.")
    }
}

struct CheckAgentIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Agent Status"
    static var description = IntentDescription("Hear what your AiCoded agent is doing, how long it has run and its context use.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let fetched = await AiCodedLiveClient.fetchAsync()
        let live = fetched ?? AiCodedLiveClient.cached() ?? AiCodedSharedStore.snapshot().live?.normalized()
        guard let live else {
            return .result(dialog: "I cannot see an AiCoded agent yet. Sign in to AiCoded on your computer or phone, then try again.")
        }
        if live.isRunning {
            let elapsed = AiCodedTime.elapsed(startMs: live.startedAt)
            var parts: [String] = ["Your AiCoded agent has been running for \(elapsed).", "Task: \(live.titleText)."]
            if !live.stepTitle.isEmpty {
                if live.stepTotal > 0 {
                    let index = max(1, min(live.stepIndex, live.stepTotal))
                    parts.append("Step \(index) of \(live.stepTotal): \(live.stepTitle).")
                } else {
                    parts.append("\(live.stepTitle).")
                }
            } else if !live.detail.isEmpty {
                parts.append("\(live.detail).")
            }
            parts.append("Context is at \(live.contextPercent)%.")
            return .result(dialog: "\(parts.joined(separator: " "))")
        }
        if live.stale || live.outcome == "offline" {
            let elapsed = AiCodedTime.elapsed(startMs: live.startedAt, endMs: live.updatedAt)
            return .result(dialog: "Your AiCoded agent has not sent an update for a while. Its last task, \(live.titleText), ran for \(elapsed).")
        }
        if live.runId.hasPrefix("idle") || live.stateLabel == "Idle" {
            return .result(dialog: "No AiCoded agent is running right now.")
        }
        let elapsed = AiCodedTime.elapsed(startMs: live.startedAt, endMs: live.finishedAt ?? live.updatedAt)
        let outcome = live.stateLabel.lowercased()
        return .result(dialog: "No AiCoded agent is running right now. The last task, \(live.titleText), \(outcome) after \(elapsed).")
    }
}

struct StopAgentIntent: AppIntent {
    static var title: LocalizedStringResource = "Stop AiCoded Agent"
    static var description = IntentDescription("Ask the running AiCoded agent to stop.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let token = AiCodedSharedStore.liveToken().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else {
            return .result(dialog: "Open AiCoded and sign in first, then I can stop your agent.")
        }
        let stopped = await AiCodedLiveClient.stopAsync()
        if stopped {
            AiCodedSharedStore.markLiveStopping()
            return .result(dialog: "Stopping the AiCoded agent.")
        }
        if let live = AiCodedLiveClient.cached(), live.isRunning {
            return .result(dialog: "I could not reach AiCoded to stop the agent. Open AiCoded and tap Stop.")
        }
        return .result(dialog: "No AiCoded agent is running right now.")
    }
}

struct AiCodedShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AskAiCodedIntent(),
            phrases: [
                "Ask \(.applicationName)",
                "Ask \(.applicationName) this",
                "Ask \(.applicationName) about this",
                "Ask \(.applicationName) a question",
            ],
            shortTitle: "Ask AiCoded",
            systemImageName: "sparkles"
        )
        AppShortcut(
            intent: NewChatIntent(),
            phrases: [
                "New chat in \(.applicationName)",
                "Start a new chat in \(.applicationName)",
            ],
            shortTitle: "New Chat",
            systemImageName: "plus.bubble"
        )
        AppShortcut(
            intent: OpenLibraryIntent(),
            phrases: [
                "Open \(.applicationName) Library",
                "Show my Library in \(.applicationName)",
            ],
            shortTitle: "Open Library",
            systemImageName: "books.vertical"
        )
        AppShortcut(
            intent: OpenAppletsIntent(),
            phrases: [
                "Open \(.applicationName) Applets",
                "Show my applets in \(.applicationName)",
            ],
            shortTitle: "Open Applets",
            systemImageName: "square.grid.2x2"
        )
        AppShortcut(
            intent: CheckUsageIntent(),
            phrases: [
                "Check \(.applicationName) usage",
                "How much have I used \(.applicationName)",
            ],
            shortTitle: "Check Usage",
            systemImageName: "chart.bar"
        )
        AppShortcut(
            intent: CheckAgentIntent(),
            phrases: [
                "Check \(.applicationName) agent",
                "What is \(.applicationName) doing",
                "How long has \(.applicationName) been running",
            ],
            shortTitle: "Check Agent",
            systemImageName: "bolt.horizontal.circle"
        )
        AppShortcut(
            intent: StopAgentIntent(),
            phrases: [
                "Stop \(.applicationName) agent",
                "Stop \(.applicationName)",
            ],
            shortTitle: "Stop Agent",
            systemImageName: "stop.circle"
        )
    }
}
