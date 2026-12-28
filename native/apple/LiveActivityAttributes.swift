import ActivityKit
import Foundation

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
