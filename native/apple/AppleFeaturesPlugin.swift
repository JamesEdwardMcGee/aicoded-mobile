import ActivityKit
import Capacitor
import CoreSpotlight
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import WidgetKit

// Native side of src/lib/apple.ts. The website calls these methods only in the
// iOS app; in a browser the bridge is absent and all calls are safe no-ops.
@objc(AppleFeaturesPlugin)
public class AppleFeaturesPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "AppleFeaturesPlugin"
    public let jsName = "AppleFeatures"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "syncSnapshot", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "syncReminders", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestNotifications", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openSettings", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setActivity", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "haptic", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "startLiveActivity", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "updateLiveActivity", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "endLiveActivity", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setLiveConfig", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "reloadWidgets", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "consumePendingIntent", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "consumePendingShare", returnType: CAPPluginReturnPromise),
    ]

    private var handoffActivity: NSUserActivity?

    // MARK: - Helpers

    private func number(_ value: JSValue?) -> Double {
        if let n = value as? NSNumber { return n.doubleValue }
        if let d = value as? Double { return d }
        if let i = value as? Int { return Double(i) }
        if let s = value as? String { return Double(s) ?? 0 }
        return 0
    }

    private func parseChats(_ raw: JSValue?) -> [AiCodedChatSummary] {
        guard let list = raw as? JSArray else { return [] }
        return list.compactMap { item in
            guard let obj = item as? JSObject,
                  let id = obj["id"] as? String,
                  let title = obj["title"] as? String
            else { return nil }
            let updated = number(obj["updatedAt"])
            return AiCodedChatSummary(id: id, title: title, updatedAt: updated)
        }
    }

    private func parseReminders(_ raw: JSValue?) -> [AiCodedReminder] {
        guard let list = raw as? JSArray else { return [] }
        return list.compactMap { item in
            guard let obj = item as? JSObject,
                  let id = obj["id"] as? String,
                  let title = obj["title"] as? String
            else { return nil }
            let due = number(obj["dueAt"])
            guard due > 0 else { return nil }
            return AiCodedReminder(id: id, title: title, dueAt: due)
        }
    }

    private func parseLive(_ raw: Any?) -> AiCodedLiveStatus? {
        guard let obj = raw as? [String: Any] else { return nil }
        return AiCodedLiveStatus.from(dictionary: obj)
    }

    private func parseUsage(_ raw: JSValue?) -> AiCodedUsageSummary {
        guard let obj = raw as? JSObject else { return AiCodedUsageSummary() }
        let cost = number(obj["costUsd"])
        return AiCodedUsageSummary(
            requests: Int(number(obj["requests"])),
            tokens: Int(number(obj["tokens"])),
            inputTokens: Int(number(obj["inputTokens"])),
            outputTokens: Int(number(obj["outputTokens"])),
            costUsd: cost > 0 ? cost : nil,
            topModel: (obj["topModel"] as? String) ?? ""
        )
    }

    private func parseDigest(_ raw: Any?) -> AiCodedDigest {
        guard let obj = raw as? JSObject else { return AiCodedDigest() }
        let rawItems = (obj["items"] as? JSArray) ?? []
        let items = rawItems.compactMap { $0 as? String }.prefix(8)
        return AiCodedDigest(
            chats: Int(number(obj["chats"])),
            requests: Int(number(obj["requests"])),
            tokens: Int(number(obj["tokens"])),
            items: Array(items)
        )
    }

    /// Index chat titles in Spotlight. Tapping a result opens aicoded://chat/<id>.
    private func indexChats(_ chats: [AiCodedChatSummary]) {
        let items: [CSSearchableItem] = chats.prefix(12).map { chat in
            let attributes = CSSearchableItemAttributeSet(itemContentType: UTType.text.identifier)
            attributes.title = chat.title
            attributes.contentDescription = "Chat in AiCoded"
            attributes.keywords = ["AiCoded", "chat", chat.title]
            let id = chat.id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? chat.id
            attributes.contentURL = URL(string: "aicoded://chat/\(id)")
            return CSSearchableItem(
                uniqueIdentifier: "chat-\(chat.id)",
                domainIdentifier: AiCodedShared.spotlightDomain,
                attributeSet: attributes
            )
        }
        let index = CSSearchableIndex.default()
        index.deleteSearchableItems(withDomainIdentifiers: [AiCodedShared.spotlightDomain]) { _ in
            guard !items.isEmpty else { return }
            index.indexSearchableItems(items) { _ in }
        }
    }

    // MARK: - Widget snapshot and Spotlight

    @objc func syncSnapshot(_ call: CAPPluginCall) {
        let obj = call.getObject("snapshot") ?? [:]
        let chats = parseChats(obj["chats"])
        let snapshot = AiCodedSnapshot(
            chats: chats,
            activeChatId: obj["activeChatId"] as? String,
            activeChatTitle: obj["activeChatTitle"] as? String,
            usageToday: parseUsage(obj["usageToday"]),
            today: parseDigest(obj["today"]),
            week: parseDigest(obj["week"]),
            reminders: parseReminders(obj["reminders"]),
            live: parseLive(obj["live"]),
            updatedAt: Date().timeIntervalSince1970 * 1000
        )
        AiCodedSharedStore.saveSnapshot(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
        indexChats(chats)
        call.resolve(["ok": true])
    }

    // MARK: - Local reminder notifications

    @objc func syncReminders(_ call: CAPPluginCall) {
        let reminders = parseReminders(call.getArray("reminders"))
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            let allowed = settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
                || settings.authorizationStatus == .ephemeral
            guard allowed else {
                DispatchQueue.main.async { call.resolve(["authorized": false, "scheduled": 0]) }
                return
            }
            let now = Date().timeIntervalSince1970 * 1000
            let upcoming = reminders
                .filter { $0.dueAt > now }
                .sorted { $0.dueAt < $1.dueAt }
                .prefix(20)
            center.getPendingNotificationRequests { pending in
                let old = pending.map { $0.identifier }.filter { $0.hasPrefix("aicoded.reminder.") }
                center.removePendingNotificationRequests(withIdentifiers: old)
                for reminder in upcoming {
                    let content = UNMutableNotificationContent()
                    content.title = "AiCoded reminder"
                    content.body = reminder.title
                    content.sound = .default
                    content.userInfo = ["reminderId": reminder.id]
                    let seconds = max(1, (reminder.dueAt - now) / 1000)
                    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
                    let safeID = reminder.id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "item"
                    let request = UNNotificationRequest(
                        identifier: "aicoded.reminder.\(safeID)",
                        content: content,
                        trigger: trigger
                    )
                    center.add(request, withCompletionHandler: nil)
                }
                DispatchQueue.main.async {
                    call.resolve(["authorized": true, "scheduled": upcoming.count])
                }
            }
        }
    }

    @objc func requestNotifications(_ call: CAPPluginCall) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { call.resolve(["granted": granted]) }
        }
    }

    @objc func openSettings(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            call.resolve(["ok": true])
        }
    }

    // MARK: - Handoff

    @objc func setActivity(_ call: CAPPluginCall) {
        let raw = call.getString("url") ?? ""
        let title = call.getString("title") ?? "AiCoded"
        guard let url = URL(string: raw),
              url.scheme?.lowercased() == "https",
              let host = url.host?.lowercased(),
              host == "aicoded.co.uk" || host == "www.aicoded.co.uk"
        else {
            call.resolve(["ok": false])
            return
        }
        DispatchQueue.main.async {
            let activity = NSUserActivity(activityType: AiCodedShared.handoffActivityType)
            activity.title = title
            activity.webpageURL = url
            activity.isEligibleForHandoff = true
            activity.isEligibleForSearch = false
            activity.becomeCurrent()
            self.handoffActivity = activity
            call.resolve(["ok": true])
        }
    }

    // MARK: - Haptics

    @objc func haptic(_ call: CAPPluginCall) {
        let style = call.getString("style") ?? "light"
        DispatchQueue.main.async {
            switch style {
            case "success":
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            case "warning":
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
            case "error":
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            case "selection":
                UISelectionFeedbackGenerator().selectionChanged()
            case "medium":
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            case "heavy":
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            default:
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
            call.resolve(["ok": true])
        }
    }

    // MARK: - Live widget token and reloads

    @objc func setLiveConfig(_ call: CAPPluginCall) {
        let token = String((call.getString("token") ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        AiCodedSharedStore.saveLiveToken(token)
        if token.isEmpty {
            // Signed out: remove the cached live status and the old device token.
            AiCodedSharedStore.saveLiveCache(nil)
        }
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve(["ok": !token.isEmpty])
    }

    @objc func reloadWidgets(_ call: CAPPluginCall) {
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve(["ok": true])
    }

    // MARK: - Live Activities

    private func dateFromMs(_ value: Double?, fallback: Date = Date()) -> Date {
        guard let value, value > 0 else { return fallback }
        return Date(timeIntervalSince1970: value / 1000)
    }

    private func activityState(
        from call: CAPPluginCall,
        status: String,
        detail: String,
        running: Bool,
        finishedAt: Date? = nil
    ) -> AiCodedActivityAttributes.ContentState {
        let percent = max(0, min(100, call.getInt("contextPercent") ?? 0))
        let finishedMs = call.getDouble("finishedAt") ?? 0
        let finished = running ? nil : (finishedAt ?? dateFromMs(finishedMs > 0 ? finishedMs : nil))
        return AiCodedActivityAttributes.ContentState(
            status: status,
            detail: detail,
            updatedAt: Date(),
            task: call.getString("task") ?? "",
            stepTitle: call.getString("stepTitle") ?? "",
            stepIndex: call.getInt("stepIndex") ?? 0,
            stepTotal: call.getInt("stepTotal") ?? 0,
            contextPercent: percent,
            contextUsed: call.getInt("contextUsed") ?? 0,
            contextLimit: call.getInt("contextLimit") ?? 0,
            isRunning: running,
            finishedAt: finished
        )
    }

    @objc func startLiveActivity(_ call: CAPPluginCall) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            call.resolve(["started": false, "reason": "disabled"])
            return
        }
        let chatTitle = call.getString("chatTitle") ?? "AiCoded"
        let modelName = call.getString("modelName") ?? ""
        let status = call.getString("status") ?? "Working…"
        let detail = call.getString("detail") ?? ""
        let startedAt = dateFromMs(call.getDouble("startedAt"))
        let state = activityState(from: call, status: status, detail: detail, running: true)
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(90))
        Task { @MainActor in
            for existing in Activity<AiCodedActivityAttributes>.activities {
                await existing.end(nil, dismissalPolicy: .immediate)
            }
            do {
                let attributes = AiCodedActivityAttributes(
                    chatTitle: chatTitle,
                    modelName: modelName,
                    startedAt: startedAt
                )
                let activity = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil
                )
                call.resolve(["started": true, "id": activity.id])
            } catch {
                call.reject("Could not start Live Activity.", nil, error)
            }
        }
    }

    @objc func updateLiveActivity(_ call: CAPPluginCall) {
        let status = call.getString("status") ?? "Working…"
        let detail = call.getString("detail") ?? ""
        let state = activityState(from: call, status: status, detail: detail, running: true)
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(90))
        Task { @MainActor in
            guard let active = Activity<AiCodedActivityAttributes>.activities.first else {
                call.resolve(["updated": false])
                return
            }
            await active.update(content)
            call.resolve(["updated": true])
        }
    }

    @objc func endLiveActivity(_ call: CAPPluginCall) {
        let status = call.getString("status") ?? "Done"
        let detail = call.getString("detail") ?? ""
        let state = activityState(from: call, status: status, detail: detail, running: false, finishedAt: Date())
        let final = ActivityContent(state: state, staleDate: nil)
        Task { @MainActor in
            let activities = Activity<AiCodedActivityAttributes>.activities
            for active in activities {
                await active.end(final, dismissalPolicy: .after(Date().addingTimeInterval(8)))
            }
            call.resolve(["ended": !activities.isEmpty])
        }
    }

    // MARK: - Pending Siri, Shortcut and Share Sheet requests

    @objc func consumePendingIntent(_ call: CAPPluginCall) {
        var out: [String: Any] = [:]
        if let prompt = AiCodedSharedStore.consumePendingPrompt() {
            for (key, value) in prompt { out[key] = value }
        }
        if let action = AiCodedSharedStore.consumePendingAction() {
            out["action"] = action
        }
        call.resolve(out)
    }

    @objc func consumePendingShare(_ call: CAPPluginCall) {
        guard let share = AiCodedSharedStore.consumePendingShare() else {
            call.resolve([:])
            return
        }
        var out: [String: Any] = ["text": share.text]
        if let url = share.url { out["url"] = url }
        call.resolve(out)
    }
}
