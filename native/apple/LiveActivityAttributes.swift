import ActivityKit
import Foundation

// Shared by the app (which starts and updates it) and the widget extension
// (which draws the Lock Screen and Dynamic Island views).
struct AiCodedActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String
        var detail: String
        var updatedAt: Date
    }

    var chatTitle: String
    var modelName: String
}
