import WidgetKit
import SwiftUI

private struct PolymathEntry: TimelineEntry {
    let date: Date
    let summary: WidgetSummary
}

private struct PolymathProvider: TimelineProvider {
    func placeholder(in context: Context) -> PolymathEntry {
        PolymathEntry(date: Date(), summary: .empty)
    }

    func getSnapshot(in context: Context, completion: @escaping (PolymathEntry) -> Void) {
        completion(PolymathEntry(date: Date(), summary: WidgetDataStore.loadSummary()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PolymathEntry>) -> Void) {
        let entry = PolymathEntry(date: Date(), summary: WidgetDataStore.loadSummary())
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

private struct PolymathWidgetView: View {
    var entry: PolymathProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Polymath")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                statBlock(title: "Tasks", value: "\(entry.summary.tasksDueToday)")
                statBlock(title: "Habits", value: "\(entry.summary.habitsCompletedToday)")
                statBlock(title: "Overdue", value: "\(entry.summary.tasksOverdue)")
            }
        }
        .padding(12)
    }

    @ViewBuilder
    private func statBlock(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@main
struct PolymathWidgets: Widget {
    let kind: String = "PolymathWidgets"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PolymathProvider()) { entry in
            PolymathWidgetView(entry: entry)
        }
        .configurationDisplayName("Polymath Summary")
        .description("Quick glance at tasks and habits.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
