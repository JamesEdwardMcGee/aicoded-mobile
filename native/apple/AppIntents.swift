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

struct AiCodedShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AskAiCodedIntent(),
            phrases: [
                "Ask \(.applicationName)",
                "Ask \(.applicationName) \(\.$prompt)",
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
    }
}
