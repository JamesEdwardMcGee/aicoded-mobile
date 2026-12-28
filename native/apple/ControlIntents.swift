import AppIntents
import Foundation

// Control Center buttons (iOS 18 and later). These intents are compiled into
// both the app and the widget extension target. Apple requires that shared
// target membership for a control to launch the app. They return an
// OpenURLIntent with a universal link, and the website handles /new and /ask.
// A pending action is also saved as a fallback for the web app.

@available(iOS 18.0, *)
struct NewChatControlIntent: AppIntent {
    static var title: LocalizedStringResource = "New Chat in AiCoded"
    static var description = IntentDescription("Open AiCoded in a new chat.")

    func perform() async throws -> some IntentResult & OpensIntent {
        AiCodedSharedStore.savePendingAction("new")
        let url = URL(string: "https://aicoded.co.uk/new")!
        return .result(opensIntent: OpenURLIntent(url))
    }
}

@available(iOS 18.0, *)
struct AskAiCodedControlIntent: AppIntent {
    static var title: LocalizedStringResource = "Ask AiCoded"
    static var description = IntentDescription("Open AiCoded ready for a new prompt.")

    func perform() async throws -> some IntentResult & OpensIntent {
        AiCodedSharedStore.savePendingAction("ask")
        let url = URL(string: "https://aicoded.co.uk/ask")!
        return .result(opensIntent: OpenURLIntent(url))
    }
}
