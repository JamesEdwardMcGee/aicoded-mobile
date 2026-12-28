import ActivityKit
import AppIntents
import Foundation
import WidgetKit

// Shared by the app (which starts and updates it) and the widget extension
// (which draws the Lock Screen and Dynamic Island views).
struct AiCodedActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String
        var detail: String
        var updatedAt: Date
        var task: String = ""
        var stepTitle: String = ""
        var stepIndex: Int = 0
        var stepTotal: Int = 0
        var contextPercent: Int = 0
        var contextUsed: Int = 0
        var contextLimit: Int = 0
        var isRunning: Bool = true
        var finishedAt: Date? = nil

        enum CodingKeys: String, CodingKey {
            case status, detail, updatedAt, task, stepTitle, stepIndex, stepTotal
            case contextPercent, contextUsed, contextLimit, isRunning, finishedAt
        }

        init(
            status: String,
            detail: String,
            updatedAt: Date = Date(),
            task: String = "",
            stepTitle: String = "",
            stepIndex: Int = 0,
            stepTotal: Int = 0,
            contextPercent: Int = 0,
            contextUsed: Int = 0,
            contextLimit: Int = 0,
            isRunning: Bool = true,
            finishedAt: Date? = nil
        ) {
            self.status = status
            self.detail = detail
            self.updatedAt = updatedAt
            self.task = task
            self.stepTitle = stepTitle
            self.stepIndex = stepIndex
            self.stepTotal = stepTotal
            self.contextPercent = contextPercent
            self.contextUsed = contextUsed
            self.contextLimit = contextLimit
            self.isRunning = isRunning
            self.finishedAt = finishedAt
        }

        // Older Live Activities may not have the new fields, so decode them softly.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            status = try c.decodeIfPresent(String.self, forKey: .status) ?? "Working"
            detail = try c.decodeIfPresent(String.self, forKey: .detail) ?? ""
            updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
            task = try c.decodeIfPresent(String.self, forKey: .task) ?? ""
            stepTitle = try c.decodeIfPresent(String.self, forKey: .stepTitle) ?? ""
            stepIndex = try c.decodeIfPresent(Int.self, forKey: .stepIndex) ?? 0
            stepTotal = try c.decodeIfPresent(Int.self, forKey: .stepTotal) ?? 0
            contextPercent = try c.decodeIfPresent(Int.self, forKey: .contextPercent) ?? 0
            contextUsed = try c.decodeIfPresent(Int.self, forKey: .contextUsed) ?? 0
            contextLimit = try c.decodeIfPresent(Int.self, forKey: .contextLimit) ?? 0
            isRunning = try c.decodeIfPresent(Bool.self, forKey: .isRunning) ?? true
            finishedAt = try c.decodeIfPresent(Date.self, forKey: .finishedAt)
        }
    }

    var chatTitle: String
    var modelName: String
    var startedAt: Date
}

// Ask the running agent to stop, then show “Stopping” on the widgets and Live Activities.
// This file is compiled into both the app and widget targets so the Live Activity
// intents run in the app's process, as Apple requires for Live Activity buttons.
@discardableResult
@MainActor
private func requestAgentStop() async -> Bool {
    let stopped = await AiCodedLiveClient.stopAsync()
    guard stopped else { return false }
    AiCodedSharedStore.markLiveStopping()
    let activities = Activity<AiCodedActivityAttributes>.activities
    for activity in activities {
        let current = activity.content.state
        let next = AiCodedActivityAttributes.ContentState(
            status: "Stopping",
            detail: "Stop request sent. The agent stops in a few seconds.",
            updatedAt: Date(),
            task: current.task,
            stepTitle: current.stepTitle,
            stepIndex: current.stepIndex,
            stepTotal: current.stepTotal,
            contextPercent: current.contextPercent,
            contextUsed: current.contextUsed,
            contextLimit: current.contextLimit,
            isRunning: true,
            finishedAt: nil
        )
        await activity.update(ActivityContent(state: next, staleDate: Date().addingTimeInterval(45)))
    }
    WidgetCenter.shared.reloadAllTimelines()
    return true
}

// Interactive Stop button on the grey Agent Status widget.
struct StopAgentWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "Stop AiCoded Agent"
    static var description = IntentDescription("Ask the running AiCoded agent to stop.")

    func perform() async throws -> some IntentResult {
        _ = await requestAgentStop()
        return .result()
    }
}

// Interactive Stop button on the Lock Screen and Dynamic Island Live Activity.
struct StopAgentLiveActivityIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Stop AiCoded Agent"
    static var description = IntentDescription("Ask the running AiCoded agent to stop.")

    func perform() async throws -> some IntentResult {
        _ = await requestAgentStop()
        return .result()
    }
}
