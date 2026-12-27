import Foundation

// Shared between the AiCoded app, its widgets and its Share Sheet extension.
// Only chat titles, usage counts, reminder titles and pending share text are
// stored here. Chat messages, prompts and API keys never enter the app group.
enum AiCodedShared {
    static let defaultGroup = "group.com.jamesmcgee.vela"
    static let snapshotKey = "aicoded.snapshot.v1"
    static let pendingPromptKey = "aicoded.pendingPrompt.v1"
    static let pendingActionKey = "aicoded.pendingAction.v1"
    static let pendingShareKey = "aicoded.pendingShare.v1"
    static let handoffActivityType = "uk.co.aicoded.handoff"
    static let spotlightDomain = "uk.co.aicoded.chats"
    static let appURL = "https://aicoded.co.uk/"

    /// The app's bundle ID, even when called from the .widgets or .share extension.
    static var baseBundleID: String {
        let raw = Bundle.main.bundleIdentifier ?? "com.jamesmcgee.vela"
        for suffix in [".widgets", ".share"] where raw.hasSuffix(suffix) {
            return String(raw.dropLast(suffix.count))
        }
        return raw
    }

    static var appGroupID: String { "group." + baseBundleID }

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }
}

struct AiCodedChatSummary: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    let updatedAt: Double
}

struct AiCodedUsageSummary: Codable, Hashable {
    let requests: Int
    let tokens: Int
}

struct AiCodedReminder: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    /// Due time in milliseconds since 1970, matching JavaScript Date.now().
    let dueAt: Double
}

struct AiCodedSnapshot: Codable, Hashable {
    var chats: [AiCodedChatSummary]
    var activeChatId: String?
    var activeChatTitle: String?
    var usageToday: AiCodedUsageSummary
    var reminders: [AiCodedReminder]
    var updatedAt: Double

    enum CodingKeys: String, CodingKey {
        case chats, activeChatId, activeChatTitle, usageToday, reminders, updatedAt
    }

    init(
        chats: [AiCodedChatSummary] = [],
        activeChatId: String? = nil,
        activeChatTitle: String? = nil,
        usageToday: AiCodedUsageSummary = AiCodedUsageSummary(requests: 0, tokens: 0),
        reminders: [AiCodedReminder] = [],
        updatedAt: Double = 0
    ) {
        self.chats = chats
        self.activeChatId = activeChatId
        self.activeChatTitle = activeChatTitle
        self.usageToday = usageToday
        self.reminders = reminders
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        chats = try c.decodeIfPresent([AiCodedChatSummary].self, forKey: .chats) ?? []
        activeChatId = try c.decodeIfPresent(String.self, forKey: .activeChatId)
        activeChatTitle = try c.decodeIfPresent(String.self, forKey: .activeChatTitle)
        usageToday = try c.decodeIfPresent(AiCodedUsageSummary.self, forKey: .usageToday) ?? AiCodedUsageSummary(requests: 0, tokens: 0)
        reminders = try c.decodeIfPresent([AiCodedReminder].self, forKey: .reminders) ?? []
        updatedAt = try c.decodeIfPresent(Double.self, forKey: .updatedAt) ?? 0
    }

    static let empty = AiCodedSnapshot()
}

struct AiCodedPendingPrompt: Codable {
    let prompt: String
    let source: String
    let createdAt: Double
}

struct AiCodedPendingShare: Codable {
    let text: String
    let url: String?
    let createdAt: Double
}

enum AiCodedSharedStore {
    static var defaults: UserDefaults { AiCodedShared.defaults }

    static func snapshot() -> AiCodedSnapshot {
        guard let data = defaults.data(forKey: AiCodedShared.snapshotKey),
              let snapshot = try? JSONDecoder().decode(AiCodedSnapshot.self, from: data)
        else { return .empty }
        return snapshot
    }

    static func saveSnapshot(_ snapshot: AiCodedSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: AiCodedShared.snapshotKey)
    }

    static func savePendingPrompt(_ prompt: String, source: String = "siri") {
        let item = AiCodedPendingPrompt(prompt: prompt, source: source, createdAt: Date().timeIntervalSince1970 * 1000)
        guard let data = try? JSONEncoder().encode(item) else { return }
        defaults.set(data, forKey: AiCodedShared.pendingPromptKey)
    }

    /// Returns the pending prompt once and clears it so it is never sent twice.
    static func consumePendingPrompt() -> [String: Any]? {
        guard let data = defaults.data(forKey: AiCodedShared.pendingPromptKey),
              let item = try? JSONDecoder().decode(AiCodedPendingPrompt.self, from: data)
        else { return nil }
        defaults.removeObject(forKey: AiCodedShared.pendingPromptKey)
        return ["prompt": item.prompt, "source": item.source]
    }

    static func savePendingAction(_ action: String) {
        defaults.set(action, forKey: AiCodedShared.pendingActionKey)
    }

    static func consumePendingAction() -> String? {
        guard let action = defaults.string(forKey: AiCodedShared.pendingActionKey) else { return nil }
        defaults.removeObject(forKey: AiCodedShared.pendingActionKey)
        return action
    }

    static func savePendingShare(_ share: AiCodedPendingShare) {
        guard let data = try? JSONEncoder().encode(share) else { return }
        defaults.set(data, forKey: AiCodedShared.pendingShareKey)
    }

    static func consumePendingShare() -> AiCodedPendingShare? {
        guard let data = defaults.data(forKey: AiCodedShared.pendingShareKey),
              let item = try? JSONDecoder().decode(AiCodedPendingShare.self, from: data)
        else { return nil }
        defaults.removeObject(forKey: AiCodedShared.pendingShareKey)
        return item
    }
}
