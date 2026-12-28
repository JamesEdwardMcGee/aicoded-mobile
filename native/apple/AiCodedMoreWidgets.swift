import Foundation
import SwiftUI
import WidgetKit

// MARK: - Shared snapshot helpers

/// Drop yesterday's local roll-up when the app has not synced since midnight,
/// and derive today/week digests from the chat list when they are missing.
func widgetSnapshot(_ snapshot: AiCodedSnapshot) -> AiCodedSnapshot {
    var copy = snapshot
    let calendar = Calendar.current
    let updated = Date(timeIntervalSince1970: max(0, snapshot.updatedAt) / 1000)
    let fresh = snapshot.updatedAt > 0 && calendar.isDateInToday(updated)
    if !fresh {
        copy.usageToday = AiCodedUsageSummary()
        copy.today = AiCodedDigest()
    }
    let todayStart = calendar.startOfDay(for: Date()).timeIntervalSince1970 * 1000
    let weekStart = todayStart - 6 * 86_400_000
    if copy.today.chats == 0 && copy.today.cleanItems.isEmpty {
        let items = snapshot.chats.filter { $0.updatedAt >= todayStart }
        copy.today = AiCodedDigest(
            chats: items.count,
            requests: copy.today.requests,
            tokens: copy.today.tokens,
            items: items.prefix(5).map { $0.title }
        )
    }
    if copy.week.chats == 0 && copy.week.cleanItems.isEmpty {
        let items = snapshot.chats.filter { $0.updatedAt >= weekStart }
        copy.week = AiCodedDigest(
            chats: items.count,
            requests: copy.week.requests,
            tokens: copy.week.tokens,
            items: items.prefix(6).map { $0.title }
        )
    }
    return copy
}

/// Replace today's local total with the summed total from every device.
/// Until this device's total has been published, keep a fresh local total
/// instead of flashing zero when the server record is still empty.
func applyingUsage(_ usage: AiCodedUsageSummary, to snapshot: AiCodedSnapshot) -> AiCodedSnapshot {
    var copy = snapshot
    let local = copy.usageToday
    // If the server has a lower total than this fresh device (its latest
    // publish may still be in flight), keep the local total until they agree.
    let serverCoversLocal = !usage.isEmpty && usage.requests >= local.requests && usage.tokens >= local.tokens
    if !serverCoversLocal && !local.isEmpty {
        copy.today.requests = local.requests
        copy.today.tokens = local.tokens
        return copy
    }
    copy.usageToday = usage
    copy.today.requests = usage.requests
    copy.today.tokens = usage.tokens
    return copy
}

/// Read the account-wide total for today; keep the local snapshot as fallback.
func loadFreshUsage(fallback: AiCodedUsageSummary, completion: @escaping (AiCodedUsageSummary) -> Void) {
    let token = AiCodedSharedStore.liveToken().trimmingCharacters(in: .whitespacesAndNewlines)
    guard !token.isEmpty else {
        DispatchQueue.main.async { completion(fallback) }
        return
    }
    AiCodedLiveClient.fetchUsage(date: AiCodedTime.dayKey()) { fetched in
        completion(fetched ?? fallback)
    }
}

func formatCost(_ value: Double?) -> String? {
    guard let value, value > 0 else { return nil }
    if value >= 1 { return String(format: "$%.2f", value) }
    if value >= 0.0001 { return String(format: "$%.4f", value) }
    return "<$0.0001"
}

func usageModelLine(_ usage: AiCodedUsageSummary) -> String {
    var parts: [String] = []
    if usage.inputTokens > 0 || usage.outputTokens > 0 {
        parts.append("in \(compactCount(usage.inputTokens)) · out \(compactCount(usage.outputTokens))")
    }
    if !usage.topModel.isEmpty { parts.append(usage.topModel) }
    if let cost = formatCost(usage.costUsd) { parts.append(cost) }
    return parts.joined(separator: " · ")
}

// MARK: - Daily Summary widget

struct SummaryEntry: TimelineEntry {
    let date: Date
    let snapshot: AiCodedSnapshot
}

struct SummaryWidgetProvider: TimelineProvider {
    private func sample() -> AiCodedSnapshot {
        let now = Date().timeIntervalSince1970 * 1000
        return AiCodedSnapshot(
            chats: [
                AiCodedChatSummary(id: "sample-1", title: "Build a tip calculator", updatedAt: now),
                AiCodedChatSummary(id: "sample-2", title: "Fix the login form", updatedAt: now - 2 * 86_400_000),
                AiCodedChatSummary(id: "sample-3", title: "Plan the weekend trip", updatedAt: now - 4 * 86_400_000),
            ],
            usageToday: AiCodedUsageSummary(requests: 6, tokens: 48_200, inputTokens: 31_000, outputTokens: 17_200, topModel: "Test Model"),
            today: AiCodedDigest(chats: 1, requests: 6, tokens: 48_200, items: ["Build a tip calculator"]),
            week: AiCodedDigest(chats: 3, requests: 14, tokens: 96_000, items: ["Build a tip calculator", "Fix the login form", "Plan the weekend trip"]),
            reminders: [],
            updatedAt: now
        )
    }

    func placeholder(in context: Context) -> SummaryEntry {
        SummaryEntry(date: Date(), snapshot: sample())
    }

    func getSnapshot(in context: Context, completion: @escaping (SummaryEntry) -> Void) {
        if context.isPreview {
            completion(SummaryEntry(date: Date(), snapshot: sample()))
            return
        }
        completion(SummaryEntry(date: Date(), snapshot: widgetSnapshot(AiCodedSharedStore.snapshot())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SummaryEntry>) -> Void) {
        let base = widgetSnapshot(AiCodedSharedStore.snapshot())
        loadFreshUsage(fallback: base.usageToday) { usage in
            let snapshot = applyingUsage(usage, to: base)
            let entry = SummaryEntry(date: Date(), snapshot: snapshot)
            let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

private func historyDateText(_ digest: AiCodedDigest) -> String {
    let chats = digest.chats
    let requests = digest.requests
    if chats == 0 && requests == 0 { return "No activity yet" }
    var parts: [String] = []
    if chats > 0 { parts.append("\(chats) \(chats == 1 ? "chat" : "chats")") }
    if requests > 0 { parts.append("\(requests) \(requests == 1 ? "request" : "requests")") }
    return parts.joined(separator: " · ")
}

struct SummarySmallWidgetView: View {
    let entry: SummaryEntry

    var body: some View {
        let today = entry.snapshot.today
        let usage = entry.snapshot.usageToday
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                AiCodedOrb(size: 20)
                Text("TODAY")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            Text("\(today.chats)")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(today.chats == 1 ? "chat worked on" : "chats worked on")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            if let first = today.cleanItems.first {
                Text(first)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Text("\(usage.requests) req · \(compactCount(usage.tokens)) tokens")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

private struct SummaryColumn: View {
    let title: String
    let digest: AiCodedDigest
    let accent: Bool
    let footer: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .tracking(0.7)
                .foregroundStyle(accent ? brandBlue : .secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(digest.chats)")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text(digest.chats == 1 ? "chat" : "chats")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            let items = Array(digest.cleanItems.prefix(2))
            if items.isEmpty {
                Text("Nothing yet")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(items, id: \.self) { item in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(accent ? brandBlue : Color.secondary.opacity(0.5))
                            .frame(width: 4, height: 4)
                        Text(item)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }
                }
            }
            Spacer(minLength: 0)
            if let footer, !footer.isEmpty {
                Text(footer)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct SummaryMediumWidgetView: View {
    let entry: SummaryEntry

    var body: some View {
        let today = entry.snapshot.today
        let week = entry.snapshot.week
        let usage = entry.snapshot.usageToday
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                AiCodedOrb(size: 21)
                Text("AiCoded Summary")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
                Text("Today & week")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            HStack(alignment: .top, spacing: 12) {
                SummaryColumn(
                    title: "Today",
                    digest: today,
                    accent: true,
                    footer: "\(usage.requests) req · \(compactCount(usage.tokens)) tokens"
                )
                Rectangle()
                    .fill(Color.secondary.opacity(0.18))
                    .frame(width: 1)
                SummaryColumn(
                    title: "This week",
                    digest: week,
                    accent: false,
                    footer: historyDateText(week)
                )
            }
        }
    }
}

struct SummaryLargeWidgetView: View {
    let entry: SummaryEntry
    private let dateFormat: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEEE d MMMM"
        return formatter
    }()

    var body: some View {
        let today = entry.snapshot.today
        let week = entry.snapshot.week
        let usage = entry.snapshot.usageToday
        let todayItems = Array(today.cleanItems.prefix(4))
        let weekItems = Array(week.cleanItems.prefix(5))
        let reminders = entry.snapshot.reminders
            .filter { $0.dueAt > Date().timeIntervalSince1970 * 1000 }
            .sorted { $0.dueAt < $1.dueAt }

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                AiCodedOrb(size: 26)
                VStack(alignment: .leading, spacing: 0) {
                    Text("AiCoded Summary")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(dateFormat.string(from: entry.date))
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(usage.requests)")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("\(compactCount(usage.tokens)) tokens")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text("TODAY")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(0.7)
                        .foregroundStyle(brandBlue)
                    Text(historyDateText(today))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                if todayItems.isEmpty {
                    Text("No chats yet today.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(todayItems, id: \.self) { item in
                        HStack(spacing: 6) {
                            Image(systemName: "bubble.left.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(brandBlue)
                            Text(item)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                        }
                    }
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text("THIS WEEK")
                        .font(.system(size: 9.5, weight: .bold))
                        .tracking(0.7)
                        .foregroundStyle(.secondary)
                    Text("last 7 days")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                if weekItems.isEmpty {
                    Text("Nothing in the last seven days yet.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(weekItems, id: \.self) { item in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.secondary.opacity(0.45))
                                .frame(width: 4, height: 4)
                            Text(item)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            if let next = reminders.first {
                HStack(spacing: 5) {
                    Image(systemName: "bell")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text(next.title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(Date(timeIntervalSince1970: next.dueAt / 1000), style: .relative)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } else if let model = usageModelLine(usage).components(separatedBy: " · ").last {
                Text(String(model))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

struct SummaryCircularView: View {
    let entry: SummaryEntry

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                Text("\(entry.snapshot.today.chats)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Text("today")
                    .font(.system(size: 9, weight: .semibold))
            }
        }
    }
}

struct SummaryRectangularView: View {
    let entry: SummaryEntry

    var body: some View {
        let today = entry.snapshot.today
        HStack(spacing: 7) {
            AiCodedOrb(size: 24)
            VStack(alignment: .leading, spacing: 0) {
                Text("AiCoded Today")
                    .font(.system(size: 11, weight: .semibold))
                Text(historyDateText(today))
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                Text(today.cleanItems.first ?? "Ask AiCoded to start something")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }
}

struct SummaryInlineView: View {
    let entry: SummaryEntry

    var body: some View {
        let chats = entry.snapshot.today.chats
        Label("\(chats) \(chats == 1 ? "chat" : "chats") today", systemImage: "list.bullet.rectangle")
    }
}

struct SummaryWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SummaryEntry

    private var isAccessory: Bool {
        family == .accessoryCircular || family == .accessoryRectangular || family == .accessoryInline
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                SummarySmallWidgetView(entry: entry).padding(14)
            case .systemMedium:
                SummaryMediumWidgetView(entry: entry).padding(14)
            case .systemLarge:
                SummaryLargeWidgetView(entry: entry).padding(16)
            case .accessoryCircular:
                SummaryCircularView(entry: entry)
            case .accessoryRectangular:
                SummaryRectangularView(entry: entry)
            case .accessoryInline:
                SummaryInlineView(entry: entry)
            default:
                SummarySmallWidgetView(entry: entry).padding(14)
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

struct AiCodedSummaryWidget: Widget {
    let kind = "AiCodedSummaryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SummaryWidgetProvider()) { entry in
            SummaryWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Daily Summary")
        .description("What you worked on today and in the last seven days, plus today’s totals.")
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

// MARK: - Ask AiCoded preset prompts widget

private struct AiCodedPromptPreset: Identifiable {
    let id: String
    let label: String
    let prompt: String
    let icon: String
}

private let aiCodedPromptPresets: [AiCodedPromptPreset] = [
    AiCodedPromptPreset(id: "today", label: "Today", prompt: "What did I work on today?", icon: "sun.max.fill"),
    AiCodedPromptPreset(id: "week", label: "This week", prompt: "Summarise what I did this week.", icon: "calendar"),
    AiCodedPromptPreset(id: "next", label: "Next up", prompt: "What should I focus on next?", icon: "arrow.right.circle.fill"),
    AiCodedPromptPreset(id: "plan", label: "Plan my day", prompt: "Plan my day and list my top three priorities.", icon: "list.bullet.clipboard"),
]

private func askPromptURL(_ prompt: String) -> URL {
    var components = URLComponents(string: "aicoded://ask")
    components?.queryItems = [URLQueryItem(name: "q", value: prompt)]
    return components?.url ?? URL(string: "aicoded://new")!
}

/// Preset questions that need the account's recent chat titles carry them in the
/// prompt, because a new chat does not automatically know about other chats.
private func presetPrompt(_ preset: AiCodedPromptPreset, snapshot: AiCodedSnapshot) -> String {
    let today = Array(snapshot.today.cleanItems.prefix(4))
    let week = Array(snapshot.week.cleanItems.prefix(5))
    switch preset.id {
    case "today":
        guard !today.isEmpty else {
            return "I have not logged any AiCoded chats today yet. Help me plan what to work on today."
        }
        return "Here is what I worked on today in AiCoded: \(today.joined(separator: "; ")). Summarise what I did and suggest the next step."
    case "week":
        guard !week.isEmpty else {
            return "I have not logged any AiCoded chats in the last seven days yet. Help me plan this week."
        }
        return "Here is what I worked on in the last 7 days in AiCoded: \(week.joined(separator: "; ")). Summarise my week and suggest what to focus on next."
    case "next":
        let recent = !today.isEmpty ? today : week
        guard !recent.isEmpty else {
            return "I have not logged any AiCoded chats recently. What should I focus on next?"
        }
        return "Recent AiCoded work: \(recent.joined(separator: "; ")). What should I focus on next?"
    default:
        return preset.prompt
    }
}

struct PromptEntry: TimelineEntry {
    let date: Date
    let snapshot: AiCodedSnapshot
}

struct PromptWidgetProvider: TimelineProvider {
    private func sample() -> AiCodedSnapshot {
        let now = Date().timeIntervalSince1970 * 1000
        return AiCodedSnapshot(
            usageToday: AiCodedUsageSummary(requests: 3, tokens: 8_200),
            today: AiCodedDigest(chats: 1, requests: 3, tokens: 8_200, items: ["Build a tip calculator"]),
            week: AiCodedDigest(chats: 2, requests: 9, tokens: 28_000, items: ["Build a tip calculator", "Fix the login form"]),
            updatedAt: now
        )
    }

    func placeholder(in context: Context) -> PromptEntry {
        PromptEntry(date: Date(), snapshot: sample())
    }

    func getSnapshot(in context: Context, completion: @escaping (PromptEntry) -> Void) {
        let snapshot = context.isPreview ? sample() : widgetSnapshot(AiCodedSharedStore.snapshot())
        completion(PromptEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PromptEntry>) -> Void) {
        let entry = PromptEntry(date: Date(), snapshot: widgetSnapshot(AiCodedSharedStore.snapshot()))
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct PromptSmallWidgetView: View {
    let entry: PromptEntry

    var body: some View {
        let preset = aiCodedPromptPresets[0]
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                AiCodedOrb(size: 20)
                Text("ASK AICODED")
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
            HStack(spacing: 5) {
                Image(systemName: preset.icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(brandBlue)
                Text(preset.label.uppercased())
                    .font(.system(size: 9.5, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(brandBlue)
            }
            Text(preset.prompt)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(3)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("Tap to ask")
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(brandBlue, in: Capsule())
        }
    }
}

private struct PromptRow: View {
    let preset: AiCodedPromptPreset
    let snapshot: AiCodedSnapshot
    var compact: Bool = false

    var body: some View {
        Link(destination: askPromptURL(presetPrompt(preset, snapshot: snapshot))) {
            HStack(spacing: 7) {
                Image(systemName: preset.icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(brandBlue)
                    .frame(width: 16)
                VStack(alignment: .leading, spacing: 0) {
                    Text(preset.label)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Text(preset.prompt)
                        .font(.system(size: compact ? 11.5 : 12.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, compact ? 5 : 7)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
}

struct PromptMediumWidgetView: View {
    let entry: PromptEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                AiCodedOrb(size: 21)
                Text("Ask AiCoded")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
                Link(destination: URL(string: "aicoded://new")!) {
                    HStack(spacing: 3) {
                        Image(systemName: "plus").font(.system(size: 9, weight: .semibold))
                        Text("Ask anything").font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(brandBlue, in: Capsule())
                }
            }
            VStack(spacing: 4) {
                ForEach(Array(aiCodedPromptPresets.prefix(3))) { preset in
                    PromptRow(preset: preset, snapshot: entry.snapshot, compact: true)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct PromptLargeWidgetView: View {
    let entry: PromptEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                AiCodedOrb(size: 26)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Ask AiCoded")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("Preset prompts that start a new chat")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
            }
            VStack(spacing: 6) {
                ForEach(aiCodedPromptPresets) { preset in
                    PromptRow(preset: preset, snapshot: entry.snapshot)
                }
            }
            Spacer(minLength: 0)
            Link(destination: URL(string: "aicoded://new")!) {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .semibold))
                    Text("Ask anything")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(brandBlue, in: Capsule())
            }
        }
    }
}

struct PromptCircularView: View {
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 2) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                Text("Ask")
                    .font(.system(size: 9, weight: .semibold))
            }
        }
    }
}

struct PromptRectangularView: View {
    var body: some View {
        HStack(spacing: 7) {
            AiCodedOrb(size: 24)
            VStack(alignment: .leading, spacing: 0) {
                Text("Ask AiCoded")
                    .font(.system(size: 11, weight: .semibold))
                Text("What did I work on today?")
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
                Text("Tap for preset prompts")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}

struct PromptInlineView: View {
    var body: some View {
        Label("Ask AiCoded", systemImage: "sparkles")
    }
}

struct PromptWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PromptEntry

    private var isAccessory: Bool {
        family == .accessoryCircular || family == .accessoryRectangular || family == .accessoryInline
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                PromptSmallWidgetView(entry: entry).padding(14)
            case .systemMedium:
                PromptMediumWidgetView(entry: entry).padding(14)
            case .systemLarge:
                PromptLargeWidgetView(entry: entry).padding(16)
            case .accessoryCircular:
                PromptCircularView()
            case .accessoryRectangular:
                PromptRectangularView()
            case .accessoryInline:
                PromptInlineView()
            default:
                PromptSmallWidgetView(entry: entry).padding(14)
            }
        }
        .widgetURL(askPromptURL(presetPrompt(aiCodedPromptPresets[0], snapshot: entry.snapshot)))
        .containerBackground(for: .widget) {
            if isAccessory {
                Color.clear
            } else {
                Color(.systemBackground)
            }
        }
    }
}

struct AiCodedPromptWidget: Widget {
    let kind = "AiCodedPromptWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PromptWidgetProvider()) { entry in
            PromptWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Ask AiCoded")
        .description("Preset prompts that start a new chat with one tap.")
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
