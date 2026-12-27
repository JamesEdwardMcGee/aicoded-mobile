import AppIntents
import SwiftUI
import UIKit
import WidgetKit

// MARK: - Brand

private let brandInk = Color(red: 0.094, green: 0.094, blue: 0.106)
private let brandBlue = Color(red: 0.078, green: 0.388, blue: 1.0)

struct AiCodedOrb: View {
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            Circle().fill(brandInk)
            HStack(spacing: size * 0.14) {
                Capsule().fill(.white).frame(width: size * 0.11, height: size * 0.28)
                Capsule().fill(.white).frame(width: size * 0.11, height: size * 0.28)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Timeline

struct AiCodedEntry: TimelineEntry {
    let date: Date
    let snapshot: AiCodedSnapshot
}

struct AiCodedProvider: TimelineProvider {
    private func sample() -> AiCodedSnapshot {
        AiCodedSnapshot(
            chats: [
                AiCodedChatSummary(id: "sample-1", title: "Build a tip calculator", updatedAt: Date().timeIntervalSince1970 * 1000),
                AiCodedChatSummary(id: "sample-2", title: "Fix the login form", updatedAt: Date().timeIntervalSince1970 * 1000),
            ],
            usageToday: AiCodedUsageSummary(requests: 4, tokens: 12800),
            reminders: [],
            updatedAt: Date().timeIntervalSince1970 * 1000
        )
    }

    func placeholder(in context: Context) -> AiCodedEntry {
        AiCodedEntry(date: Date(), snapshot: sample())
    }

    func getSnapshot(in context: Context, completion: @escaping (AiCodedEntry) -> Void) {
        completion(AiCodedEntry(date: Date(), snapshot: context.isPreview ? sample() : AiCodedSharedStore.snapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AiCodedEntry>) -> Void) {
        let entry = AiCodedEntry(date: Date(), snapshot: AiCodedSharedStore.snapshot())
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

private func chatURL(_ id: String) -> URL {
    let safe = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id
    return URL(string: "aicoded://chat/\(safe)") ?? URL(string: "aicoded://new")!
}

private func compactCount(_ value: Int) -> String {
    switch value {
    case 1_000_000...:
        return String(format: "%.1fM", Double(value) / 1_000_000)
    case 1_000...:
        return String(format: "%.1fk", Double(value) / 1_000)
    default:
        return "\(value)"
    }
}

// MARK: - Home Screen widgets

struct SmallWidgetView: View {
    let entry: AiCodedEntry

    var body: some View {
        let latest = entry.snapshot.activeChatTitle ?? entry.snapshot.chats.first?.title
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                AiCodedOrb(size: 24)
                Text("AiCoded")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
            }
            Spacer(minLength: 0)
            Text(latest ?? "Ask anything")
                .font(.system(size: latest == nil ? 15 : 12.5, weight: latest == nil ? .semibold : .medium))
                .foregroundStyle(latest == nil ? .primary : .secondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Link(destination: URL(string: "aicoded://new")!) {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                    Text("New chat")
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(brandBlue, in: Capsule())
            }
        }
        .widgetURL(entry.snapshot.chats.first.map { chatURL($0.id) } ?? URL(string: "aicoded://new")!)
    }
}

struct MediumWidgetView: View {
    let entry: AiCodedEntry
    private var reminder: AiCodedReminder? {
        let now = Date().timeIntervalSince1970 * 1000
        return entry.snapshot.reminders.filter { $0.dueAt > now }.sorted { $0.dueAt < $1.dueAt }.first
    }

    var body: some View {
        let latest = entry.snapshot.chats.first
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                AiCodedOrb(size: 26)
                Text("AiCoded")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
                Text("\(entry.snapshot.usageToday.requests) today · \(compactCount(entry.snapshot.usageToday.tokens)) tokens")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if let latest {
                Link(destination: chatURL(latest.id)) {
                    HStack(spacing: 8) {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(brandBlue)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Continue chat")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                            Text(latest.title)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
            } else {
                Text("Ask a question, plan a project or build an app.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }
            if let reminder {
                HStack(spacing: 5) {
                    Image(systemName: "bell")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text(reminder.title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(Date(timeIntervalSince1970: reminder.dueAt / 1000), style: .relative)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                quickLink("New chat", icon: "plus", url: "aicoded://new", filled: true)
                quickLink("Library", icon: "books.vertical", url: "aicoded://library", filled: false)
                quickLink("Applets", icon: "square.grid.2x2", url: "aicoded://applets", filled: false)
            }
        }
    }

    private func quickLink(_ title: String, icon: String, url: String, filled: Bool) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .foregroundStyle(filled ? Color.white : Color.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(filled ? brandBlue : Color(.secondarySystemBackground), in: Capsule())
        }
    }
}

struct LargeWidgetView: View {
    let entry: AiCodedEntry
    private var reminders: [AiCodedReminder] {
        let now = Date().timeIntervalSince1970 * 1000
        return entry.snapshot.reminders.filter { $0.dueAt > now }.sorted { $0.dueAt < $1.dueAt }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                AiCodedOrb(size: 28)
                VStack(alignment: .leading, spacing: 0) {
                    Text("AiCoded")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(entry.snapshot.activeChatTitle ?? "Your coding agent")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(entry.snapshot.usageToday.requests)")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("\(compactCount(entry.snapshot.usageToday.tokens)) tokens today")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 6) {
                quickLink("New chat", icon: "plus", url: "aicoded://new", filled: true)
                quickLink("Library", icon: "books.vertical", url: "aicoded://library", filled: false)
                quickLink("Applets", icon: "square.grid.2x2", url: "aicoded://applets", filled: false)
            }

            if entry.snapshot.chats.isEmpty {
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start your first chat")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("Tap New chat or ask Siri: “Ask AiCoded to build a tip calculator.”")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
                Spacer(minLength: 0)
            } else {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Recent chats")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    ForEach(Array(entry.snapshot.chats.prefix(4))) { chat in
                        Link(destination: chatURL(chat.id)) {
                            HStack(spacing: 7) {
                                Image(systemName: "bubble.left")
                                    .font(.system(size: 11))
                                    .foregroundStyle(brandBlue)
                                Text(chat.title)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 5)
                        }
                        if chat.id != entry.snapshot.chats.prefix(4).last?.id {
                            Divider()
                        }
                    }
                }
            }

            if !reminders.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Next reminders")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    ForEach(reminders.prefix(2)) { reminder in
                        HStack(spacing: 6) {
                            Image(systemName: "bell")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                            Text(reminder.title)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            Text(Date(timeIntervalSince1970: reminder.dueAt / 1000), style: .relative)
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func quickLink(_ title: String, icon: String, url: String, filled: Bool) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .foregroundStyle(filled ? Color.white : Color.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(filled ? brandBlue : Color(.secondarySystemBackground), in: Capsule())
        }
    }
}

// MARK: - Lock Screen and StandBy widgets

struct AccessoryCircularView: View {
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 2) {
                AiCodedOrb(size: 22)
                Text("Ask")
                    .font(.system(size: 9, weight: .semibold))
            }
        }
        .widgetURL(URL(string: "aicoded://new")!)
    }
}

struct AccessoryRectangularView: View {
    let entry: AiCodedEntry

    var body: some View {
        HStack(spacing: 7) {
            AiCodedOrb(size: 26)
            VStack(alignment: .leading, spacing: 0) {
                Text("AiCoded")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(entry.snapshot.activeChatTitle ?? entry.snapshot.chats.first?.title ?? "Ask anything")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .widgetURL(entry.snapshot.chats.first.map { chatURL($0.id) } ?? URL(string: "aicoded://new")!)
    }
}

struct AccessoryInlineView: View {
    var body: some View {
        Label("Ask AiCoded", systemImage: "sparkles")
            .widgetURL(URL(string: "aicoded://new")!)
    }
}

// MARK: - Widget entry view and widget

struct AiCodedWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AiCodedEntry

    private var isAccessory: Bool {
        family == .accessoryCircular || family == .accessoryRectangular || family == .accessoryInline
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                SmallWidgetView(entry: entry).padding(14)
            case .systemMedium:
                MediumWidgetView(entry: entry).padding(14)
            case .systemLarge:
                LargeWidgetView(entry: entry).padding(16)
            case .accessoryCircular:
                AccessoryCircularView()
            case .accessoryRectangular:
                AccessoryRectangularView(entry: entry)
            case .accessoryInline:
                AccessoryInlineView()
            default:
                SmallWidgetView(entry: entry).padding(14)
            }
        }
        .containerBackground(for: .widget) {
            if isAccessory {
                Color.clear
            } else {
                Color(.systemBackground)
            }
        }
    }
}

struct AiCodedWidget: Widget {
    let kind = "AiCodedWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AiCodedProvider()) { entry in
            AiCodedWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("AiCoded")
        .description("Recent chats, today’s usage, reminders and quick actions.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
        ])
        .contentMarginsDisabled()
    }
}

// MARK: - Live Activity and Dynamic Island

struct LiveActivityLockScreenView: View {
    let context: ActivityViewContext<AiCodedActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                AiCodedOrb(size: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text("AiCoded")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                    Text(context.attributes.chatTitle)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                ProgressView()
                    .tint(.white)
                    .scaleEffect(0.85)
            }
            Text(context.state.status)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white)
            if !context.state.detail.isEmpty {
                Text(context.state.detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(2)
            }
            HStack(spacing: 6) {
                if !context.attributes.modelName.isEmpty {
                    Text(context.attributes.modelName)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Text(context.state.updatedAt, style: .time)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
        .padding(14)
        .activityBackgroundTint(brandInk)
        .activitySystemActionForegroundColor(.white)
    }
}

struct AiCodedLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AiCodedActivityAttributes.self) { context in
            LiveActivityLockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        AiCodedOrb(size: 20)
                        Text("AiCoded")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.8)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.chatTitle)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.status)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white)
                        if !context.state.detail.isEmpty {
                            Text(context.state.detail)
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                AiCodedOrb(size: 18)
            } compactTrailing: {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(0.72)
            } minimal: {
                AiCodedOrb(size: 18)
            }
            .keylineTint(brandBlue)
        }
    }
}

// MARK: - Control Center (iOS 18 and later)

@available(iOS 18.0, *)
struct NewChatControlIntent: AppIntent {
    static var title: LocalizedStringResource = "New Chat in AiCoded"
    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult {
        AiCodedSharedStore.savePendingAction("new")
        return .result()
    }
}

@available(iOS 18.0, *)
struct AskAiCodedControlIntent: AppIntent {
    static var title: LocalizedStringResource = "Ask AiCoded"
    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult {
        AiCodedSharedStore.savePendingAction("ask")
        return .result()
    }
}

@available(iOS 18.0, *)
struct NewChatControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "uk.co.aicoded.control.newchat") {
            ControlWidgetButton(action: NewChatControlIntent()) {
                Label("New Chat", systemImage: "plus.bubble")
            }
        }
        .displayName("New Chat")
        .description("Start a new chat in AiCoded.")
    }
}

@available(iOS 18.0, *)
struct AskAiCodedControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "uk.co.aicoded.control.ask") {
            ControlWidgetButton(action: AskAiCodedControlIntent()) {
                Label("Ask AiCoded", systemImage: "sparkles")
            }
        }
        .displayName("Ask AiCoded")
        .description("Open AiCoded ready for a new prompt.")
    }
}

// MARK: - Widget bundle

@main
struct AiCodedWidgetsBundle: WidgetBundle {
    var body: some Widget {
        AiCodedWidget()
        AiCodedLiveActivity()
        if #available(iOS 18.0, *) {
            NewChatControl()
            AskAiCodedControl()
        }
    }
}
