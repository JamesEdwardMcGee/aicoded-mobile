import ActivityKit
import AppIntents
import SwiftUI
import UIKit
import WidgetKit

// MARK: - Brand

let brandInk = Color(red: 0.094, green: 0.094, blue: 0.106)
let brandBlue = Color(red: 0.078, green: 0.388, blue: 1.0)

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
            usageToday: AiCodedUsageSummary(
                requests: 4,
                tokens: 12_800,
                inputTokens: 8_200,
                outputTokens: 4_600,
                costUsd: 0.042,
                topModel: "Test Model"
            ),
            today: AiCodedDigest(chats: 1, requests: 4, tokens: 12_800, items: ["Build a tip calculator"]),
            week: AiCodedDigest(chats: 2, requests: 9, tokens: 41_000, items: ["Build a tip calculator", "Fix the login form"]),
            reminders: [],
            updatedAt: Date().timeIntervalSince1970 * 1000
        )
    }

    func placeholder(in context: Context) -> AiCodedEntry {
        AiCodedEntry(date: Date(), snapshot: sample())
    }

    func getSnapshot(in context: Context, completion: @escaping (AiCodedEntry) -> Void) {
        let snapshot = context.isPreview ? sample() : widgetSnapshot(AiCodedSharedStore.snapshot())
        completion(AiCodedEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AiCodedEntry>) -> Void) {
        let base = widgetSnapshot(AiCodedSharedStore.snapshot())
        loadFreshUsage(fallback: base.usageToday) { usage in
            let entry = AiCodedEntry(date: Date(), snapshot: applyingUsage(usage, to: base))
            let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

func chatURL(_ id: String) -> URL {
    let safe = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id
    return URL(string: "aicoded://chat/\(safe)") ?? URL(string: "aicoded://new")!
}

func compactCount(_ value: Int) -> String {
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
        let snapshot = entry.snapshot
        let latest = snapshot.activeChatTitle ?? snapshot.chats.first?.title
        let usage = snapshot.usageToday
        let today = snapshot.today
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                AiCodedOrb(size: 24)
                Text("AiCoded")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
                Text("\(usage.requests) today")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(brandBlue)
                    .lineLimit(1)
            }
            HStack(spacing: 4) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(brandBlue)
                Text("\(compactCount(usage.tokens)) tokens")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.primary)
                if let cost = formatCost(usage.costUsd) {
                    Text("· \(cost)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            if let item = today.cleanItems.first, item != latest {
                HStack(spacing: 4) {
                    Circle().fill(brandBlue).frame(width: 4, height: 4)
                    Text("Today: \(item)")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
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
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(entry.snapshot.usageToday.requests) req · \(compactCount(entry.snapshot.usageToday.tokens)) tokens")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text("today · \(entry.snapshot.today.chats) \(entry.snapshot.today.chats == 1 ? "chat" : "chats")")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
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
            HStack(spacing: 5) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(brandBlue)
                Text(todayLine(entry.snapshot))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 2)
                Text("7d: \(entry.snapshot.week.chats) \(entry.snapshot.week.chats == 1 ? "chat" : "chats")")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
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

    private func todayLine(_ snapshot: AiCodedSnapshot) -> String {
        let usage = snapshot.usageToday
        var parts = ["\(usage.requests) req · \(compactCount(usage.tokens)) tokens"]
        if let cost = formatCost(usage.costUsd) { parts.append(cost) }
        if !usage.topModel.isEmpty { parts.append(usage.topModel) }
        return parts.joined(separator: " · ")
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
                    Text("\(entry.snapshot.usageToday.requests) req today")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(usageSubtitle(entry.snapshot))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            HStack(alignment: .top, spacing: 10) {
                largeMetric("Requests", "\(entry.snapshot.usageToday.requests)", tint: .primary)
                largeMetric("Tokens", compactCount(entry.snapshot.usageToday.tokens), tint: .primary)
                largeMetric("Cost", formatCost(entry.snapshot.usageToday.costUsd) ?? "—", tint: brandBlue)
                largeMetric("7-day chats", "\(entry.snapshot.week.chats)", tint: .primary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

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
                    Text("Tap New chat or ask Siri: “Hey Siri, ask AiCoded”.")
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
                                Text(Date(timeIntervalSince1970: chat.updatedAt / 1000), style: .relative)
                                    .font(.system(size: 9.5, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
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

    private func usageSubtitle(_ snapshot: AiCodedSnapshot) -> String {
        var parts = ["\(compactCount(snapshot.usageToday.tokens)) tokens"]
        if let cost = formatCost(snapshot.usageToday.costUsd) { parts.append(cost) }
        if !snapshot.usageToday.topModel.isEmpty { parts.append(snapshot.usageToday.topModel) }
        return parts.joined(separator: " · ")
    }

    private func largeMetric(_ label: String, _ value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label.uppercased())
                .font(.system(size: 8, weight: .bold))
                .tracking(0.5)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
                Text("AiCoded · \(entry.snapshot.usageToday.requests) req today")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(entry.snapshot.activeChatTitle ?? entry.snapshot.chats.first?.title ?? "Ask anything")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text("\(compactCount(entry.snapshot.usageToday.tokens)) tokens · \(entry.snapshot.today.chats) \(entry.snapshot.today.chats == 1 ? "chat" : "chats") today")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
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
        .configurationDisplayName("AiCoded Recents")
        .description("Recent chats, reminders and quick actions, or ask AiCoded.")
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

// MARK: - Grey Agent Status widget

private let agentGreyTop = Color(red: 0.27, green: 0.28, blue: 0.31)
private let agentGreyBottom = Color(red: 0.13, green: 0.14, blue: 0.16)
private let agentGreen = Color(red: 0.36, green: 0.86, blue: 0.58)

private func shortTask(_ text: String, limit: Int = 24) -> String {
    let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if clean.count <= limit { return clean }
    return String(clean.prefix(limit - 1)) + "…"
}

private func liveURL(_ live: AiCodedLiveStatus?) -> URL {
    if let id = live?.chatId, !id.isEmpty { return chatURL(id) }
    return URL(string: "aicoded://new")!
}

/// Fetch fresh live status when a device token exists; otherwise use the cache.
private func loadLiveStatus(fallback: AiCodedLiveStatus?, completion: @escaping (AiCodedLiveStatus?) -> Void) {
    let token = AiCodedSharedStore.liveToken().trimmingCharacters(in: .whitespacesAndNewlines)
    guard !token.isEmpty else {
        DispatchQueue.main.async { completion(fallback) }
        return
    }
    AiCodedLiveClient.fetch { fetched in
        completion(fetched ?? fallback)
    }
}

struct AgentEntry: TimelineEntry {
    let date: Date
    let live: AiCodedLiveStatus?
}

struct AgentWidgetProvider: TimelineProvider {
    private func sample() -> AiCodedLiveStatus {
        let now = Date().timeIntervalSince1970 * 1000
        return AiCodedLiveStatus(
            active: true,
            runId: "sample-run",
            chatId: "sample-chat",
            chatTitle: "Fix the iOS widgets",
            task: "Add the grey agent status widget",
            status: "Working",
            detail: "Writing the Swift views",
            stepTitle: "Writing the Swift views",
            stepIndex: 2,
            stepTotal: 4,
            modelName: "Claude Sonnet",
            startedAt: now - 83_000,
            updatedAt: now,
            outcome: "",
            contextUsed: 38_000,
            contextLimit: 100_000,
            contextPercent: 38,
            source: "web"
        )
    }

    func placeholder(in context: Context) -> AgentEntry {
        AgentEntry(date: Date(), live: sample())
    }

    func getSnapshot(in context: Context, completion: @escaping (AgentEntry) -> Void) {
        if context.isPreview {
            completion(AgentEntry(date: Date(), live: sample()))
            return
        }
        let snapshot = AiCodedSharedStore.snapshot()
        let live = AiCodedLiveClient.cached() ?? snapshot.live?.normalized()
        completion(AgentEntry(date: Date(), live: live))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AgentEntry>) -> Void) {
        let snapshot = AiCodedSharedStore.snapshot()
        let fallback = AiCodedLiveClient.cached() ?? snapshot.live?.normalized()
        loadLiveStatus(fallback: fallback) { live in
            let entry = AgentEntry(date: Date(), live: live)
            // iOS decides the exact refresh time; ask for 45 s while an agent runs.
            let delay: TimeInterval = (live?.isRunning ?? false) ? 45 : 15 * 60
            completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(delay))))
        }
    }
}

struct AgentStatusPill: View {
    let live: AiCodedLiveStatus?

    private var label: String {
        guard let live else { return "Not connected" }
        if live.isRunning { return live.status.isEmpty ? "Working" : live.status }
        if live.stale || live.outcome == "offline" { return "Offline" }
        return live.stateLabel
    }

    private var tint: Color {
        guard let live else { return Color.white.opacity(0.5) }
        if live.isRunning { return agentGreen }
        if live.stale || live.outcome == "offline" { return .orange }
        if live.outcome == "error" { return .red }
        return Color.white.opacity(0.62)
    }

    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(tint).frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.12), in: Capsule())
    }
}

struct AgentTimerText: View {
    let live: AiCodedLiveStatus?
    var size: CGFloat = 20
    var weight: Font.Weight = .semibold

    var body: some View {
        Group {
            if let live, live.startedAt > 0 {
                if live.isRunning {
                    Text(timerInterval: live.startedDate...Date().addingTimeInterval(24 * 3600), countsDown: false, showsHours: true)
                } else {
                    Text(AiCodedTime.elapsed(startMs: live.startedAt, endMs: live.finishedAt ?? live.updatedAt))
                }
            } else {
                Text("--")
            }
        }
        .font(.system(size: size, weight: weight, design: .rounded).monospacedDigit())
        .lineLimit(1)
        .minimumScaleFactor(0.65)
    }
}

struct AgentContextBar: View {
    let percent: Int
    var height: CGFloat = 6
    var tint: Color = .white
    var track: Color = Color.white.opacity(0.16)

    private var ratio: CGFloat {
        CGFloat(max(0, min(100, percent))) / 100
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(percent >= 80 ? Color.orange : tint)
                    .frame(width: max(0, geo.size.width * ratio))
            }
        }
        .frame(height: height)
    }
}

struct AgentStopButton: View {
    var compact: Bool = false

    var body: some View {
        Button(intent: StopAgentWidgetIntent()) {
            Group {
                if compact {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(Color.white.opacity(0.16), in: Circle())
                } else {
                    HStack(spacing: 5) {
                        Image(systemName: "stop.fill").font(.system(size: 9.5, weight: .bold))
                        Text("Stop").font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(Color.white.opacity(0.16), in: Capsule())
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Stop agent")
    }
}

private func agentStepLine(_ live: AiCodedLiveStatus, short: Bool = false) -> String {
    if live.isRunning {
        if !live.stepTitle.isEmpty {
            if live.stepTotal > 0 {
                let index = max(1, min(live.stepIndex, live.stepTotal))
                return short ? "\(index)/\(live.stepTotal) · \(live.stepTitle)" : "Step \(index) of \(live.stepTotal) · \(live.stepTitle)"
            }
            return live.stepTitle
        }
        if !live.detail.isEmpty { return live.detail }
        return live.status.isEmpty ? "Working" : live.status
    }
    if live.stale || live.outcome == "offline" { return "No update from the agent recently." }
    if !live.detail.isEmpty { return live.detail }
    if !live.stepTitle.isEmpty { return live.stepTitle }
    return "Ready for the next task"
}

struct AgentSmallWidgetView: View {
    let entry: AgentEntry
    private var live: AiCodedLiveStatus? { entry.live }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                AiCodedOrb(size: 19)
                Text("AGENT")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.white.opacity(0.72))
                Spacer(minLength: 0)
                if live?.isRunning == true {
                    AgentStopButton(compact: true)
                }
            }
            if let live {
                Text(live.titleText)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                AgentTimerText(live: live, size: 22)
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 3) {
                    AgentContextBar(percent: live.contextPercent, height: 5)
                    HStack(spacing: 4) {
                        Text("\(max(0, min(100, live.contextPercent)))% context")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.92))
                        Spacer(minLength: 0)
                        Text(live.isRunning ? (live.stepTotal > 0 ? "\(max(1, min(live.stepIndex, live.stepTotal)))/\(live.stepTotal)" : live.stateLabel) : live.stateLabel)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                }
            } else {
                Text("No live status yet")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Sign in on AiCoded to see your agent here.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(3)
                Spacer(minLength: 0)
                Text("Updates while your agent works")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
    }
}

struct AgentMediumWidgetView: View {
    let entry: AgentEntry
    private var live: AiCodedLiveStatus? { entry.live }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                AiCodedOrb(size: 22)
                Text("AiCoded Agent")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.82))
                Spacer(minLength: 4)
                AgentStatusPill(live: live)
            }
            if let live {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(live.titleText)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        Text(agentStepLine(live))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.68))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    VStack(alignment: .trailing, spacing: 1) {
                        AgentTimerText(live: live, size: 21)
                            .foregroundStyle(.white)
                        Text(live.isRunning ? "running" : "total")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        AgentContextBar(percent: live.contextPercent, height: 6)
                        HStack(spacing: 5) {
                            Text("\(max(0, min(100, live.contextPercent)))% context")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.92))
                            if live.contextLimit > 0 {
                                Text("· \(AiCodedTime.compact(live.contextUsed)) / \(AiCodedTime.compact(live.contextLimit)) tokens")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.white.opacity(0.62))
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    if live.isRunning {
                        AgentStopButton()
                    }
                }
            } else {
                Spacer(minLength: 0)
                Text("See what your agent is doing")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Sign in on the website or desktop app and start a task. This grey box shows the task, a live timer, the current step and the context % here.")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(3)
                Spacer(minLength: 0)
            }
        }
    }
}

struct AgentLargeWidgetView: View {
    let entry: AgentEntry
    private var live: AiCodedLiveStatus? { entry.live }

    private func sourceLabel(_ live: AiCodedLiveStatus) -> String {
        if live.isRunning {
            switch live.source {
            case "desktop": return "Running on your computer (desktop app)"
            case "web": return "Running on your computer (website)"
            default: return "Running"
            }
        }
        if live.stale || live.outcome == "offline" { return "Last update was \(AiCodedTime.elapsed(startMs: live.updatedAt)) ago" }
        return "\(live.stateLabel) · updated \(AiCodedTime.elapsed(startMs: live.updatedAt)) ago"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                AiCodedOrb(size: 26)
                VStack(alignment: .leading, spacing: 0) {
                    Text("AiCoded Agent")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(live?.chatTitle.isEmpty == false ? (live?.chatTitle ?? "") : "Live status")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                AgentStatusPill(live: live)
            }
            if let live {
                Text(live.titleText)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        AgentTimerText(live: live, size: 32, weight: .bold)
                            .foregroundStyle(.white)
                        Text(live.isRunning ? "Elapsed time" : "Total time")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.58))
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(max(0, min(100, live.contextPercent)))%")
                            .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                        Text("context used")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white.opacity(0.58))
                    }
                }
                VStack(alignment: .leading, spacing: 5) {
                    AgentContextBar(percent: live.contextPercent, height: 8)
                    HStack(spacing: 5) {
                        if live.contextLimit > 0 {
                            Text("\(AiCodedTime.compact(live.contextUsed)) of \(AiCodedTime.compact(live.contextLimit)) tokens")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                        } else {
                            Text("Context window not reported yet")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        Spacer(minLength: 4)
                        if !live.modelName.isEmpty {
                            Text(live.modelName)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.62))
                                .lineLimit(1)
                        }
                    }
                }
                Divider().overlay(Color.white.opacity(0.14))
                VStack(alignment: .leading, spacing: 5) {
                    Text(live.isRunning ? "CURRENT STEP" : "LAST STEP")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(0.7)
                        .foregroundStyle(.white.opacity(0.55))
                    HStack(alignment: .top, spacing: 7) {
                        Image(systemName: live.isRunning ? "bolt.fill" : "checkmark.circle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(live.isRunning ? agentGreen : Color.white.opacity(0.6))
                            .padding(.top, 1)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(agentStepLine(live))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                            if live.stepTotal > 0 && live.stepTitle.isEmpty == false {
                                Text("Step \(max(1, min(live.stepIndex, live.stepTotal))) of \(live.stepTotal)")
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            if !live.detail.isEmpty && live.detail != live.stepTitle {
                                Text(live.detail)
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(.white.opacity(0.62))
                                    .lineLimit(2)
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    Text(sourceLabel(live))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.58))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if live.isRunning {
                        AgentStopButton()
                    }
                }
            } else {
                Spacer(minLength: 0)
                Text("Your agent, live on your Home Screen")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Sign in on the AiCoded website or desktop app and start a task. This grey box shows what your agent is doing, how long it has been running, the current step and the context %.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(4)
                Text("Widgets refresh about every 45 seconds while a task runs. iOS controls the exact timing.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        }
    }
}

struct AgentCircularView: View {
    let live: AiCodedLiveStatus?

    private var percent: Int {
        max(0, min(100, live?.contextPercent ?? 0))
    }

    var body: some View {
        if let live {
            Gauge(value: Double(percent), in: 0...100) {
                Image(systemName: live.isRunning ? "bolt.fill" : "checkmark")
            } currentValueLabel: {
                Text("\(percent)%")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
            }
            .gaugeStyle(.accessoryCircularCapacity)
        } else {
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 2) {
                    AiCodedOrb(size: 22)
                    Text("Agent")
                        .font(.system(size: 9, weight: .semibold))
                }
            }
        }
    }
}

struct AgentRectangularView: View {
    let live: AiCodedLiveStatus?

    var body: some View {
        HStack(spacing: 7) {
            AiCodedOrb(size: 26)
            if let live {
                VStack(alignment: .leading, spacing: 0) {
                    Text("AiCoded Agent")
                        .font(.system(size: 11, weight: .semibold))
                    Text(shortTask(live.titleText))
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        if live.startedAt > 0 {
                            if live.isRunning {
                                Text(timerInterval: live.startedDate...Date().addingTimeInterval(3600), countsDown: false, showsHours: false)
                                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    .lineLimit(1)
                            } else {
                                Text(AiCodedTime.elapsed(startMs: live.startedAt, endMs: live.finishedAt ?? live.updatedAt))
                                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    .lineLimit(1)
                            }
                        }
                        Text("· \(max(0, min(100, live.contextPercent)))% ctx")
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text("AiCoded Agent")
                        .font(.system(size: 12, weight: .semibold))
                    Text("No live status yet")
                        .font(.system(size: 11))
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct AgentInlineView: View {
    let live: AiCodedLiveStatus?

    var body: some View {
        if let live {
            Label(
                live.isRunning
                    ? "\(max(0, min(100, live.contextPercent)))% · \(shortTask(live.titleText, limit: 20))"
                    : "\(live.stateLabel) · \(max(0, min(100, live.contextPercent)))%",
                systemImage: live.isRunning ? "bolt.fill" : "checkmark"
            )
        } else {
            Label("AiCoded Agent", systemImage: "bolt.fill")
        }
    }
}

struct AgentWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AgentEntry

    private var isAccessory: Bool {
        family == .accessoryCircular || family == .accessoryRectangular || family == .accessoryInline
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                AgentSmallWidgetView(entry: entry).padding(14)
            case .systemMedium:
                AgentMediumWidgetView(entry: entry).padding(14)
            case .systemLarge:
                AgentLargeWidgetView(entry: entry).padding(16)
            case .accessoryCircular:
                AgentCircularView(live: entry.live)
            case .accessoryRectangular:
                AgentRectangularView(live: entry.live)
            case .accessoryInline:
                AgentInlineView(live: entry.live)
            default:
                AgentSmallWidgetView(entry: entry).padding(14)
            }
        }
        .widgetURL(liveURL(entry.live))
        .containerBackground(for: .widget) {
            if isAccessory {
                Color.clear
            } else {
                LinearGradient(colors: [agentGreyTop, agentGreyBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }
}

struct AiCodedAgentWidget: Widget {
    let kind = "AiCodedAgentWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AgentWidgetProvider()) { entry in
            AgentWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Agent Status")
        .description("A grey live box: what your agent is doing, how long it has run, the step and the context %.")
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

// MARK: - Today usage and context widget

struct UsageEntry: TimelineEntry {
    let date: Date
    let snapshot: AiCodedSnapshot
    let live: AiCodedLiveStatus?
}

struct UsageWidgetProvider: TimelineProvider {
    private func sample() -> AiCodedSnapshot {
        AiCodedSnapshot(
            chats: [AiCodedChatSummary(id: "sample-1", title: "Build a tip calculator", updatedAt: Date().timeIntervalSince1970 * 1000)],
            usageToday: AiCodedUsageSummary(
                requests: 6,
                tokens: 48_200,
                inputTokens: 31_000,
                outputTokens: 17_200,
                costUsd: 0.184,
                topModel: "Test Model"
            ),
            reminders: [],
            updatedAt: Date().timeIntervalSince1970 * 1000
        )
    }

    private func sampleLive() -> AiCodedLiveStatus {
        let now = Date().timeIntervalSince1970 * 1000
        return AiCodedLiveStatus(
            active: true,
            runId: "sample-run",
            chatTitle: "Fix the iOS widgets",
            task: "Add the grey agent status widget",
            status: "Working",
            stepTitle: "Writing the Swift views",
            stepIndex: 2,
            stepTotal: 4,
            startedAt: now - 83_000,
            updatedAt: now,
            contextUsed: 38_000,
            contextLimit: 100_000,
            contextPercent: 38
        )
    }

    func placeholder(in context: Context) -> UsageEntry {
        UsageEntry(date: Date(), snapshot: sample(), live: sampleLive())
    }

    func getSnapshot(in context: Context, completion: @escaping (UsageEntry) -> Void) {
        if context.isPreview {
            completion(UsageEntry(date: Date(), snapshot: sample(), live: sampleLive()))
            return
        }
        let snapshot = AiCodedSharedStore.snapshot()
        let live = AiCodedLiveClient.cached() ?? snapshot.live?.normalized()
        completion(UsageEntry(date: Date(), snapshot: snapshot, live: live))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UsageEntry>) -> Void) {
        let base = widgetSnapshot(AiCodedSharedStore.snapshot())
        let fallback = AiCodedLiveClient.cached() ?? base.live?.normalized()
        let group = DispatchGroup()
        var latestUsage = base.usageToday
        var latestLive = fallback
        group.enter()
        loadFreshUsage(fallback: base.usageToday) { usage in
            latestUsage = usage
            group.leave()
        }
        group.enter()
        loadLiveStatus(fallback: fallback) { live in
            latestLive = live
            group.leave()
        }
        group.notify(queue: .main) {
            let snapshot = applyingUsage(latestUsage, to: base)
            let entry = UsageEntry(date: Date(), snapshot: snapshot, live: latestLive)
            // Both live widgets refresh about every 45 s while an agent runs.
            let delay: TimeInterval = (latestLive?.isRunning ?? false) ? 45 : 15 * 60
            completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(delay))))
        }
    }
}

private func usagePercent(_ live: AiCodedLiveStatus?) -> Int {
    guard let live, live.contextLimit > 0 || live.contextUsed > 0 || live.contextPercent > 0 else { return 0 }
    return max(0, min(100, live.contextPercent))
}

struct UsageSmallWidgetView: View {
    let entry: UsageEntry

    var body: some View {
        let usage = entry.snapshot.usageToday
        let percent = usagePercent(entry.live)
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                AiCodedOrb(size: 20)
                Text("TODAY")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                if entry.live?.isRunning == true {
                    HStack(spacing: 3) {
                        Circle().fill(brandBlue).frame(width: 5, height: 5)
                        Text("Live")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(brandBlue)
                    }
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(usage.requests)")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(usage.requests == 1 ? "request" : "requests")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            HStack(spacing: 4) {
                Text(compactCount(usage.tokens))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                Text("tokens")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Text("in \(compactCount(usage.inputTokens)) · out \(compactCount(usage.outputTokens))")
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if let cost = formatCost(usage.costUsd) {
                Text(cost)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            } else if !usage.topModel.isEmpty {
                Text(usage.topModel)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if let live = entry.live {
                AgentContextBar(percent: percent, height: 4, tint: brandBlue, track: Color(.systemGray5))
                HStack(spacing: 4) {
                    Text("\(percent)% context")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    Spacer(minLength: 0)
                    Text(live.isRunning ? "Working" : live.stateLabel)
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } else {
                Text("All devices · resets at midnight")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

private struct UsageMetric: View {
    let label: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 8.5, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct UsageMediumWidgetView: View {
    let entry: UsageEntry

    var body: some View {
        let usage = entry.snapshot.usageToday
        let percent = usagePercent(entry.live)
        let cost = formatCost(usage.costUsd) ?? "\(percent)%"
        let costLabel = formatCost(usage.costUsd) == nil ? "Context" : "Cost"
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                AiCodedOrb(size: 22)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Today’s Usage")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("All devices on your account")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                if entry.live?.isRunning == true {
                    HStack(spacing: 4) {
                        Circle().fill(brandBlue).frame(width: 5, height: 5)
                        Text("Live")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(brandBlue)
                    }
                }
            }
            HStack(alignment: .top, spacing: 10) {
                UsageMetric(label: "Requests", value: "\(usage.requests)", tint: .primary)
                UsageMetric(label: "Tokens", value: compactCount(usage.tokens), tint: .primary)
                UsageMetric(label: costLabel, value: cost, tint: brandBlue)
            }
            HStack(spacing: 5) {
                Text("In \(compactCount(usage.inputTokens)) · Out \(compactCount(usage.outputTokens))")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if !usage.topModel.isEmpty {
                    Text(usage.topModel)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
            }
            AgentContextBar(percent: percent, height: 5, tint: brandBlue, track: Color(.systemGray5))
            HStack(spacing: 6) {
                if let live = entry.live, live.isRunning {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(brandBlue)
                    Text(live.titleText)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                } else {
                    Text(entry.live == nil ? "Start a chat to see live context" : "No task is running")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Link(destination: URL(string: "aicoded://new")!) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus").font(.system(size: 9, weight: .semibold))
                        Text("New chat").font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(brandBlue, in: Capsule())
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct UsageLargeWidgetView: View {
    let entry: UsageEntry

    private var todayText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEEE d MMMM"
        return formatter.string(from: entry.date)
    }

    var body: some View {
        let usage = entry.snapshot.usageToday
        let percent = usagePercent(entry.live)
        let cost = formatCost(usage.costUsd) ?? "—"
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                AiCodedOrb(size: 26)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Today’s Usage")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(todayText)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(compactCount(usage.tokens))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(usage.tokens == 1 ? "token today" : "tokens today")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(usage.requests)")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text(usage.requests == 1 ? "request today" : "requests today")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }

            HStack(alignment: .top, spacing: 10) {
                UsageMetric(label: "Input tokens", value: compactCount(usage.inputTokens), tint: .primary)
                UsageMetric(label: "Output tokens", value: compactCount(usage.outputTokens), tint: .primary)
                UsageMetric(label: "Cost", value: cost, tint: brandBlue)
            }
            .padding(10)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            HStack(spacing: 5) {
                Image(systemName: "cpu")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(usage.topModel.isEmpty ? "No model used yet today" : usage.topModel)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text("Top model")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
            }

            Divider()

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text("CURRENT TASK")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(0.7)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    Text("\(percent)% context")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(brandBlue)
                }
                AgentContextBar(percent: percent, height: 6, tint: brandBlue, track: Color(.systemGray5))
                if let live = entry.live {
                    Text(live.isRunning ? live.titleText : live.stateLabel)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                } else {
                    Text("Start a chat to see live task context here.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            HStack(spacing: 5) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                Text("Totals from every device · resets at midnight")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Link(destination: URL(string: "aicoded://new")!) {
                    Text("New chat")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(brandBlue, in: Capsule())
                }
            }
        }
    }
}

struct UsageCircularView: View {
    let entry: UsageEntry

    var body: some View {
        let requests = entry.snapshot.usageToday.requests
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Text("\(requests)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Text(requests == 1 ? "req today" : "reqs today")
                    .font(.system(size: 8.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }
}

struct UsageRectangularView: View {
    let entry: UsageEntry

    var body: some View {
        let usage = entry.snapshot.usageToday
        let detail = usageModelLine(usage)
        HStack(spacing: 7) {
            AiCodedOrb(size: 24)
            VStack(alignment: .leading, spacing: 0) {
                Text("AiCoded Today")
                    .font(.system(size: 11, weight: .semibold))
                Text("\(usage.requests) \(usage.requests == 1 ? "request" : "requests") · \(compactCount(usage.tokens)) tokens")
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                Text(detail.isEmpty ? "Total for all your devices" : detail)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }
}

struct UsageInlineView: View {
    let entry: UsageEntry

    var body: some View {
        let usage = entry.snapshot.usageToday
        Label("\(usage.requests) \(usage.requests == 1 ? "req" : "reqs") · \(compactCount(usage.tokens)) tokens today", systemImage: "chart.bar.fill")
    }
}

struct UsageWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: UsageEntry

    private var isAccessory: Bool {
        family == .accessoryCircular || family == .accessoryRectangular || family == .accessoryInline
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                UsageSmallWidgetView(entry: entry).padding(14)
            case .systemMedium:
                UsageMediumWidgetView(entry: entry).padding(14)
            case .systemLarge:
                UsageLargeWidgetView(entry: entry).padding(16)
            case .accessoryCircular:
                UsageCircularView(entry: entry)
            case .accessoryRectangular:
                UsageRectangularView(entry: entry)
            case .accessoryInline:
                UsageInlineView(entry: entry)
            default:
                UsageSmallWidgetView(entry: entry).padding(14)
            }
        }
        .widgetURL(URL(string: "aicoded://new")!)
        .containerBackground(for: .widget) {
            if isAccessory {
                Color.clear
            } else {
                Color(.systemBackground)
            }
        }
    }
}

struct AiCodedUsageWidget: Widget {
    let kind = "AiCodedUsageWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: UsageWidgetProvider()) { entry in
            UsageWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Today’s Usage")
        .description("Your total requests, tokens and cost for today across every device, plus live context.")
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

private func liveTaskText(_ context: ActivityViewContext<AiCodedActivityAttributes>) -> String {
    let task = context.state.task.trimmingCharacters(in: .whitespacesAndNewlines)
    if !task.isEmpty { return task }
    let chat = context.attributes.chatTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    return chat.isEmpty ? "AiCoded agent" : chat
}

private func liveStepText(_ context: ActivityViewContext<AiCodedActivityAttributes>) -> String {
    if !context.state.stepTitle.isEmpty {
        if context.state.stepTotal > 0 {
            let index = max(1, min(context.state.stepIndex, context.state.stepTotal))
            return "Step \(index) of \(context.state.stepTotal) · \(context.state.stepTitle)"
        }
        return context.state.stepTitle
    }
    return context.state.detail
}

private func livePercent(_ context: ActivityViewContext<AiCodedActivityAttributes>) -> Int {
    max(0, min(100, context.state.contextPercent))
}

private func liveStartDate(_ context: ActivityViewContext<AiCodedActivityAttributes>) -> Date {
    context.attributes.startedAt.timeIntervalSince1970 > 0 ? context.attributes.startedAt : context.state.updatedAt
}

private func liveTimerRange(_ startedAt: Date) -> ClosedRange<Date> {
    let end = max(Date().addingTimeInterval(12 * 3600), startedAt.addingTimeInterval(60))
    return startedAt...end
}

private func liveFinishedElapsed(_ context: ActivityViewContext<AiCodedActivityAttributes>) -> String {
    let start = liveStartDate(context)
    let end = context.state.finishedAt ?? context.state.updatedAt
    return AiCodedTime.elapsed(startMs: start.timeIntervalSince1970 * 1000, endMs: end.timeIntervalSince1970 * 1000)
}

struct LiveActivityLockScreenView: View {
    let context: ActivityViewContext<AiCodedActivityAttributes>

    private var start: Date { liveStartDate(context) }
    private var percent: Int { livePercent(context) }
    private var stepText: String { liveStepText(context) }

    private var contextDetail: String {
        if context.state.contextLimit > 0 {
            return "\(percent)% of \(AiCodedTime.compact(context.state.contextLimit)) tokens"
        }
        return "\(percent)% context"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                AiCodedOrb(size: 24)
                VStack(alignment: .leading, spacing: 0) {
                    Text("AiCoded")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.65))
                    Text(context.attributes.chatTitle.isEmpty ? "Agent" : context.attributes.chatTitle)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                HStack(spacing: 5) {
                    Circle()
                        .fill(context.state.isRunning ? agentGreen : Color.white.opacity(0.6))
                        .frame(width: 7, height: 7)
                    Text(context.state.isRunning ? (context.state.status.isEmpty ? "Working" : context.state.status) : "Finished")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.12), in: Capsule())
            }
            Text(liveTaskText(context))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Group {
                    if context.state.isRunning {
                        Text(timerInterval: liveTimerRange(start), countsDown: false, showsHours: true)
                    } else {
                        Text(liveFinishedElapsed(context))
                    }
                }
                .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(percent)%")
                        .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                    Text("context")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                AgentContextBar(percent: percent, height: 6)
                HStack(spacing: 5) {
                    Text(contextDetail)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer(minLength: 4)
                    if !context.attributes.modelName.isEmpty {
                        Text(context.attributes.modelName)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(1)
                    }
                }
            }
            if !stepText.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: context.state.isRunning ? "bolt.fill" : "checkmark.circle.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))
                    Text(stepText)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(2)
                }
            }
            if context.state.isRunning {
                Button(intent: StopAgentLiveActivityIntent()) {
                    HStack(spacing: 5) {
                        Image(systemName: "stop.fill").font(.system(size: 10, weight: .bold))
                        Text("Stop agent").font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.14), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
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
                        VStack(alignment: .leading, spacing: 0) {
                            Text("AiCoded")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.7))
                            Text(context.attributes.chatTitle.isEmpty ? "Agent" : context.attributes.chatTitle)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 0) {
                        Group {
                            if context.state.isRunning {
                                Text(timerInterval: liveTimerRange(liveStartDate(context)), countsDown: false, showsHours: true)
                            } else {
                                Text(liveFinishedElapsed(context))
                            }
                        }
                        .font(.system(size: 17, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .multilineTextAlignment(.trailing)
                        Text("\(livePercent(context))% context")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.72))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(liveTaskText(context))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if !liveStepText(context).isEmpty {
                            Text(liveStepText(context))
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.72))
                                .lineLimit(1)
                        }
                        HStack(spacing: 8) {
                            AgentContextBar(percent: livePercent(context), height: 5)
                            if context.state.isRunning {
                                Button(intent: StopAgentLiveActivityIntent()) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "stop.fill").font(.system(size: 9, weight: .bold))
                                        Text("Stop").font(.system(size: 11, weight: .semibold))
                                    }
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.white.opacity(0.16), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                AiCodedOrb(size: 18)
            } compactTrailing: {
                if context.state.isRunning {
                    Text(timerInterval: liveTimerRange(liveStartDate(context)), countsDown: false, showsHours: false)
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: 46, alignment: .trailing)
                        .multilineTextAlignment(.trailing)
                } else {
                    Text("\(livePercent(context))%")
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
            } minimal: {
                AiCodedOrb(size: 18)
            }
            .keylineTint(brandBlue)
        }
    }
}


// MARK: - Control Center (iOS 18 and later)
// NewChatControlIntent and AskAiCodedControlIntent live in ControlIntents.swift,
// which is compiled into both the app and widget extension targets.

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
        AiCodedAgentWidget()
        AiCodedUsageWidget()
        AiCodedSummaryWidget()
        AiCodedPromptWidget()
        AiCodedWidget()
        AiCodedLiveActivity()
        if #available(iOS 18.0, *) {
            NewChatControl()
            AskAiCodedControl()
        }
    }
}
