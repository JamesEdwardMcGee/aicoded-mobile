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
    static let liveTokenKey = "aicoded.liveToken.v1"
    static let liveCacheKey = "aicoded.liveCache.v1"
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
    var requests: Int
    var tokens: Int
    var inputTokens: Int
    var outputTokens: Int
    var costUsd: Double?
    var topModel: String

    enum CodingKeys: String, CodingKey {
        case requests, tokens, inputTokens, outputTokens, costUsd, topModel
    }

    init(
        requests: Int = 0,
        tokens: Int = 0,
        inputTokens: Int = 0,
        outputTokens: Int = 0,
        costUsd: Double? = nil,
        topModel: String = ""
    ) {
        self.requests = requests
        self.tokens = tokens
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.costUsd = costUsd
        self.topModel = topModel
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        requests = try c.decodeIfPresent(Int.self, forKey: .requests) ?? 0
        tokens = try c.decodeIfPresent(Int.self, forKey: .tokens) ?? 0
        inputTokens = try c.decodeIfPresent(Int.self, forKey: .inputTokens) ?? 0
        outputTokens = try c.decodeIfPresent(Int.self, forKey: .outputTokens) ?? 0
        costUsd = try c.decodeIfPresent(Double.self, forKey: .costUsd)
        topModel = try c.decodeIfPresent(String.self, forKey: .topModel) ?? ""
    }

    var isEmpty: Bool { requests == 0 && tokens == 0 }
}

/// What was worked on in a period (today or the last seven days).
struct AiCodedDigest: Codable, Hashable {
    var chats: Int
    var requests: Int
    var tokens: Int
    var items: [String]

    enum CodingKeys: String, CodingKey {
        case chats, requests, tokens, items
    }

    init(chats: Int = 0, requests: Int = 0, tokens: Int = 0, items: [String] = []) {
        self.chats = chats
        self.requests = requests
        self.tokens = tokens
        self.items = items
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        chats = try c.decodeIfPresent(Int.self, forKey: .chats) ?? 0
        requests = try c.decodeIfPresent(Int.self, forKey: .requests) ?? 0
        tokens = try c.decodeIfPresent(Int.self, forKey: .tokens) ?? 0
        items = try c.decodeIfPresent([String].self, forKey: .items) ?? []
    }

    var cleanItems: [String] {
        items
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

struct AiCodedReminder: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    /// Due time in milliseconds since 1970, matching JavaScript Date.now().
    let dueAt: Double
}

/// Live agent status from the website, desktop app or iPhone app.
/// This is the same small record the browser publishes (no chat messages,
/// prompts beyond the short task title, keys or tokens).
struct AiCodedLiveStatus: Codable, Hashable {
    static let staleAfterMs: Double = 120_000

    var active: Bool = false
    var runId: String = ""
    var chatId: String = ""
    var chatTitle: String = ""
    var task: String = ""
    var status: String = ""
    var detail: String = ""
    var stepTitle: String = ""
    var stepIndex: Int = 0
    var stepTotal: Int = 0
    var modelName: String = ""
    /// Times are milliseconds since 1970, matching JavaScript Date.now().
    var startedAt: Double = 0
    var updatedAt: Double = 0
    var finishedAt: Double? = nil
    var outcome: String = ""
    var contextUsed: Int = 0
    var contextLimit: Int = 0
    var contextPercent: Int = 0
    var source: String = ""
    var stale: Bool = false

    enum CodingKeys: String, CodingKey {
        case active, runId, chatId, chatTitle, task, status, detail, stepTitle, stepIndex, stepTotal
        case modelName, startedAt, updatedAt, finishedAt, outcome, contextUsed, contextLimit, contextPercent, source, stale
    }

    init(
        active: Bool = false,
        runId: String = "",
        chatId: String = "",
        chatTitle: String = "",
        task: String = "",
        status: String = "",
        detail: String = "",
        stepTitle: String = "",
        stepIndex: Int = 0,
        stepTotal: Int = 0,
        modelName: String = "",
        startedAt: Double = 0,
        updatedAt: Double = 0,
        finishedAt: Double? = nil,
        outcome: String = "",
        contextUsed: Int = 0,
        contextLimit: Int = 0,
        contextPercent: Int = 0,
        source: String = "",
        stale: Bool = false
    ) {
        self.active = active
        self.runId = runId
        self.chatId = chatId
        self.chatTitle = chatTitle
        self.task = task
        self.status = status
        self.detail = detail
        self.stepTitle = stepTitle
        self.stepIndex = stepIndex
        self.stepTotal = stepTotal
        self.modelName = modelName
        self.startedAt = startedAt
        self.updatedAt = updatedAt
        self.finishedAt = finishedAt
        self.outcome = outcome
        self.contextUsed = contextUsed
        self.contextLimit = contextLimit
        self.contextPercent = contextPercent
        self.source = source
        self.stale = stale
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        active = try c.decodeIfPresent(Bool.self, forKey: .active) ?? false
        runId = try c.decodeIfPresent(String.self, forKey: .runId) ?? ""
        chatId = try c.decodeIfPresent(String.self, forKey: .chatId) ?? ""
        chatTitle = try c.decodeIfPresent(String.self, forKey: .chatTitle) ?? ""
        task = try c.decodeIfPresent(String.self, forKey: .task) ?? ""
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? ""
        detail = try c.decodeIfPresent(String.self, forKey: .detail) ?? ""
        stepTitle = try c.decodeIfPresent(String.self, forKey: .stepTitle) ?? ""
        stepIndex = try c.decodeIfPresent(Int.self, forKey: .stepIndex) ?? 0
        stepTotal = try c.decodeIfPresent(Int.self, forKey: .stepTotal) ?? 0
        modelName = try c.decodeIfPresent(String.self, forKey: .modelName) ?? ""
        startedAt = try c.decodeIfPresent(Double.self, forKey: .startedAt) ?? 0
        updatedAt = try c.decodeIfPresent(Double.self, forKey: .updatedAt) ?? 0
        finishedAt = try c.decodeIfPresent(Double.self, forKey: .finishedAt)
        outcome = try c.decodeIfPresent(String.self, forKey: .outcome) ?? ""
        contextUsed = try c.decodeIfPresent(Int.self, forKey: .contextUsed) ?? 0
        contextLimit = try c.decodeIfPresent(Int.self, forKey: .contextLimit) ?? 0
        contextPercent = try c.decodeIfPresent(Int.self, forKey: .contextPercent) ?? 0
        source = try c.decodeIfPresent(String.self, forKey: .source) ?? ""
        stale = try c.decodeIfPresent(Bool.self, forKey: .stale) ?? false
    }

    /// Build from the JavaScript snapshot object sent by the web app.
    static func from(dictionary obj: [String: Any]) -> AiCodedLiveStatus {
        func text(_ key: String) -> String {
            if let s = obj[key] as? String { return s }
            return ""
        }
        func num(_ key: String) -> Double {
            if let n = obj[key] as? NSNumber { return n.doubleValue }
            if let d = obj[key] as? Double { return d }
            if let i = obj[key] as? Int { return Double(i) }
            if let s = obj[key] as? String { return Double(s) ?? 0 }
            return 0
        }
        func flag(_ key: String) -> Bool {
            if let b = obj[key] as? Bool { return b }
            if let n = obj[key] as? NSNumber { return n.boolValue }
            return false
        }
        let finished = num("finishedAt")
        let status = AiCodedLiveStatus(
            active: flag("active"),
            runId: text("runId"),
            chatId: text("chatId"),
            chatTitle: text("chatTitle"),
            task: text("task"),
            status: text("status"),
            detail: text("detail"),
            stepTitle: text("stepTitle"),
            stepIndex: Int(num("stepIndex").rounded()),
            stepTotal: Int(num("stepTotal").rounded()),
            modelName: text("modelName"),
            startedAt: num("startedAt"),
            updatedAt: num("updatedAt"),
            finishedAt: finished > 0 ? finished : nil,
            outcome: text("outcome"),
            contextUsed: Int(num("contextUsed").rounded()),
            contextLimit: Int(num("contextLimit").rounded()),
            contextPercent: Int(num("contextPercent").rounded()),
            source: text("source"),
            stale: flag("stale")
        )
        return status.normalized()
    }

    /// Treat an old running record as offline when no heartbeat arrived.
    func normalized(nowMs: Double = Date().timeIntervalSince1970 * 1000) -> AiCodedLiveStatus {
        var copy = self
        if copy.active && (copy.updatedAt <= 0 || nowMs - copy.updatedAt > AiCodedLiveStatus.staleAfterMs) {
            copy.active = false
            copy.stale = true
            copy.outcome = "offline"
            copy.status = "Offline"
            copy.detail = "No update from the agent. It may have stopped."
        }
        if copy.contextPercent <= 0 && copy.contextUsed > 0 && copy.contextLimit > 0 {
            let raw = Double(copy.contextUsed) / Double(copy.contextLimit) * 100
            copy.contextPercent = min(100, max(0, Int(raw.rounded())))
        }
        return copy
    }

    var isRunning: Bool {
        let now = Date().timeIntervalSince1970 * 1000
        return active && !stale && updatedAt > 0 && now - updatedAt <= AiCodedLiveStatus.staleAfterMs
    }

    var startedDate: Date {
        Date(timeIntervalSince1970: max(0, startedAt) / 1000)
    }

    var finishedDate: Date? {
        guard let finishedAt, finishedAt > 0 else { return nil }
        return Date(timeIntervalSince1970: finishedAt / 1000)
    }

    var titleText: String {
        let cleanTask = task.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanTask.isEmpty { return cleanTask }
        let cleanChat = chatTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleanChat.isEmpty ? "AiCoded agent" : cleanChat
    }

    var stateLabel: String {
        if isRunning {
            let clean = status.trimmingCharacters(in: .whitespacesAndNewlines)
            return clean.isEmpty ? "Working" : clean
        }
        switch outcome {
        case "stopped": return "Stopped"
        case "error": return "Error"
        case "offline": return "Offline"
        case "done": return "Finished"
        default: return "Idle"
        }
    }
}

enum AiCodedTime {
    static func elapsed(startMs: Double, endMs: Double? = nil, nowMs: Double = Date().timeIntervalSince1970 * 1000) -> String {
        guard startMs > 0 else { return "0s" }
        let end: Double
        if let endMs, endMs > startMs { end = endMs } else { end = max(nowMs, startMs) }
        let seconds = max(0, Int(((end - startMs) / 1000).rounded()))
        if seconds < 60 { return "\(seconds)s" }
        let minutes = seconds / 60
        let rest = seconds % 60
        if minutes < 60 { return rest > 0 ? "\(minutes)m \(rest)s" : "\(minutes)m" }
        let hours = minutes / 60
        let mins = minutes % 60
        return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
    }

    static func compact(_ value: Int) -> String {
        switch value {
        case 1_000_000...:
            return String(format: "%.1fM", Double(value) / 1_000_000)
        case 1_000...:
            return String(format: "%.0fk", Double(value) / 1_000)
        default:
            return "\(value)"
        }
    }

    /// Local calendar day key such as 2026-12-28.
    static func dayKey(_ date: Date = Date()) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

/// Reads live status and asks the running agent to stop. The device token is
/// saved in the app group by the iPhone app after sign-in.
enum AiCodedLiveClient {
    static let baseURL = "https://aicoded.co.uk/api/agent"

    private struct LivePublicResponse: Decodable {
        let ok: Bool?
        let live: AiCodedLiveStatus?
    }

    private struct LiveStopResponse: Decodable {
        let ok: Bool?
        let stopped: Bool?
    }

    private struct UsagePublicResponse: Decodable {
        let ok: Bool?
        let usage: AiCodedUsageSummary?
    }

    private struct QuickAskResponse: Decodable {
        let ok: Bool?
        let answer: String?
    }

    static func cached() -> AiCodedLiveStatus? {
        guard let live = AiCodedSharedStore.liveCache() else { return nil }
        return live.normalized()
    }

    static func fetch(completion: @escaping (AiCodedLiveStatus?) -> Void) {
        let token = AiCodedSharedStore.liveToken().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty,
              var components = URLComponents(string: baseURL)
        else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        // Send the token in the Authorization header, not the URL, so it does
        // not appear in server access logs.
        components.queryItems = [URLQueryItem(name: "op", value: "live-public")]
        guard let url = components.url else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 12
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "authorization")
        URLSession.shared.dataTask(with: request) { data, response, _ in
            var result: AiCodedLiveStatus?
            if let data,
               let http = response as? HTTPURLResponse,
               (200..<300).contains(http.statusCode),
               let decoded = try? JSONDecoder().decode(LivePublicResponse.self, from: data),
               decoded.ok != false {
                if let live = decoded.live {
                    result = live.normalized()
                    AiCodedSharedStore.saveLiveCache(result)
                } else {
                    AiCodedSharedStore.saveLiveCache(nil)
                }
            }
            DispatchQueue.main.async { completion(result) }
        }.resume()
    }

    static func fetchAsync() async -> AiCodedLiveStatus? {
        await withCheckedContinuation { (continuation: CheckedContinuation<AiCodedLiveStatus?, Never>) in
            fetch { continuation.resume(returning: $0) }
        }
    }

    static func stop(completion: @escaping (Bool) -> Void) {
        let token = AiCodedSharedStore.liveToken().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty, let url = URL(string: baseURL) else {
            DispatchQueue.main.async { completion(false) }
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue("application/json", forHTTPHeaderField: "accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "authorization")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["token": token])
        URLSession.shared.dataTask(with: request) { data, response, _ in
            var stopped = false
            if let data,
               let http = response as? HTTPURLResponse,
               (200..<300).contains(http.statusCode),
               let decoded = try? JSONDecoder().decode(LiveStopResponse.self, from: data) {
                stopped = decoded.stopped == true
            }
            DispatchQueue.main.async { completion(stopped) }
        }.resume()
    }

    static func stopAsync() async -> Bool {
        await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            stop { continuation.resume(returning: $0) }
        }
    }

    /// Today's total usage from every device on the account.
    static func fetchUsage(date: String, completion: @escaping (AiCodedUsageSummary?) -> Void) {
        let token = AiCodedSharedStore.liveToken().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty,
              var components = URLComponents(string: baseURL)
        else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        components.queryItems = [
            URLQueryItem(name: "op", value: "usage-public"),
            URLQueryItem(name: "date", value: date),
        ]
        guard let url = components.url else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 12
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "authorization")
        URLSession.shared.dataTask(with: request) { data, response, _ in
            var result: AiCodedUsageSummary?
            if let data,
               let http = response as? HTTPURLResponse,
               (200..<300).contains(http.statusCode),
               let decoded = try? JSONDecoder().decode(UsagePublicResponse.self, from: data),
               decoded.ok != false,
               let usage = decoded.usage {
                result = usage
            }
            DispatchQueue.main.async { completion(result) }
        }.resume()
    }

    static func fetchUsageAsync(date: String) async -> AiCodedUsageSummary? {
        await withCheckedContinuation { (continuation: CheckedContinuation<AiCodedUsageSummary?, Never>) in
            fetchUsage(date: date) { continuation.resume(returning: $0) }
        }
    }

    /// Ask AiCoded a short question from Siri. The answer is returned without opening the app.
    static func quickAsk(prompt: String, date: String = AiCodedTime.dayKey(), completion: @escaping (String?) -> Void) {
        let token = AiCodedSharedStore.liveToken().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty, var components = URLComponents(string: baseURL) else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        components.queryItems = [URLQueryItem(name: "op", value: "quick-ask")]
        guard let url = components.url else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue("application/json", forHTTPHeaderField: "accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "authorization")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["prompt": prompt, "date": date])
        URLSession.shared.dataTask(with: request) { data, response, _ in
            var answer: String?
            if let data,
               let http = response as? HTTPURLResponse,
               (200..<300).contains(http.statusCode),
               let decoded = try? JSONDecoder().decode(QuickAskResponse.self, from: data),
               decoded.ok != false,
               let text = decoded.answer?.trimmingCharacters(in: .whitespacesAndNewlines),
               !text.isEmpty {
                answer = text
            }
            DispatchQueue.main.async { completion(answer) }
        }.resume()
    }

    static func quickAskAsync(prompt: String, date: String = AiCodedTime.dayKey()) async -> String? {
        await withCheckedContinuation { (continuation: CheckedContinuation<String?, Never>) in
            quickAsk(prompt: prompt, date: date) { continuation.resume(returning: $0) }
        }
    }
}

struct AiCodedSnapshot: Codable, Hashable {
    var chats: [AiCodedChatSummary]
    var activeChatId: String?
    var activeChatTitle: String?
    var usageToday: AiCodedUsageSummary
    var today: AiCodedDigest
    var week: AiCodedDigest
    var reminders: [AiCodedReminder]
    var live: AiCodedLiveStatus?
    var updatedAt: Double

    enum CodingKeys: String, CodingKey {
        case chats, activeChatId, activeChatTitle, usageToday, today, week, reminders, live, updatedAt
    }

    init(
        chats: [AiCodedChatSummary] = [],
        activeChatId: String? = nil,
        activeChatTitle: String? = nil,
        usageToday: AiCodedUsageSummary = AiCodedUsageSummary(),
        today: AiCodedDigest = AiCodedDigest(),
        week: AiCodedDigest = AiCodedDigest(),
        reminders: [AiCodedReminder] = [],
        live: AiCodedLiveStatus? = nil,
        updatedAt: Double = 0
    ) {
        self.chats = chats
        self.activeChatId = activeChatId
        self.activeChatTitle = activeChatTitle
        self.usageToday = usageToday
        self.today = today
        self.week = week
        self.reminders = reminders
        self.live = live
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        chats = try c.decodeIfPresent([AiCodedChatSummary].self, forKey: .chats) ?? []
        activeChatId = try c.decodeIfPresent(String.self, forKey: .activeChatId)
        activeChatTitle = try c.decodeIfPresent(String.self, forKey: .activeChatTitle)
        usageToday = try c.decodeIfPresent(AiCodedUsageSummary.self, forKey: .usageToday) ?? AiCodedUsageSummary()
        today = try c.decodeIfPresent(AiCodedDigest.self, forKey: .today) ?? AiCodedDigest()
        week = try c.decodeIfPresent(AiCodedDigest.self, forKey: .week) ?? AiCodedDigest()
        reminders = try c.decodeIfPresent([AiCodedReminder].self, forKey: .reminders) ?? []
        live = try c.decodeIfPresent(AiCodedLiveStatus.self, forKey: .live)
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
        if let live = snapshot.live {
            saveLiveCache(live.normalized())
        } else {
            defaults.removeObject(forKey: AiCodedShared.liveCacheKey)
        }
    }

    static func liveToken() -> String {
        defaults.string(forKey: AiCodedShared.liveTokenKey) ?? ""
    }

    static func saveLiveToken(_ token: String) {
        let clean = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty {
            defaults.removeObject(forKey: AiCodedShared.liveTokenKey)
        } else {
            defaults.set(clean, forKey: AiCodedShared.liveTokenKey)
        }
    }

    static func liveCache() -> AiCodedLiveStatus? {
        guard let data = defaults.data(forKey: AiCodedShared.liveCacheKey),
              let live = try? JSONDecoder().decode(AiCodedLiveStatus.self, from: data)
        else { return nil }
        return live
    }

    static func saveLiveCache(_ live: AiCodedLiveStatus?) {
        guard let live else {
            defaults.removeObject(forKey: AiCodedShared.liveCacheKey)
            // Also clear the fallback copy inside the chat snapshot so an old
            // run cannot reappear after the server reports no live status.
            var snap = snapshot()
            if snap.live != nil {
                snap.live = nil
                if let data = try? JSONEncoder().encode(snap) {
                    defaults.set(data, forKey: AiCodedShared.snapshotKey)
                }
            }
            return
        }
        guard let data = try? JSONEncoder().encode(live) else { return }
        defaults.set(data, forKey: AiCodedShared.liveCacheKey)
    }

    /// Called by the widget or Live Activity Stop button so the display reacts at once.
    static func markLiveStopping() {
        guard var live = liveCache(), live.active else { return }
        live.status = "Stopping"
        live.detail = "Stop request sent. The agent stops in a few seconds."
        saveLiveCache(live)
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
