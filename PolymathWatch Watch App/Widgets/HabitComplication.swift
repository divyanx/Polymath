import WidgetKit
import SwiftUI

// MARK: - Habit Progress Complication

struct HabitComplicationEntry: TimelineEntry {
    let date: Date
    let completed: Int
    let total: Int

    var progress: Double {
        guard total > 0 else { return 0 }
        return min(1.0, Double(completed) / Double(total))
    }
}

struct HabitComplicationProvider: TimelineProvider {
    func placeholder(in context: Context) -> HabitComplicationEntry {
        HabitComplicationEntry(date: .now, completed: 4, total: 6)
    }

    func getSnapshot(in context: Context, completion: @escaping (HabitComplicationEntry) -> Void) {
        let summary = ComplicationData.loadSummary()
        completion(HabitComplicationEntry(
            date: .now,
            completed: summary.habitsCompletedToday,
            total: max(summary.activeHabits, 1)
        ))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HabitComplicationEntry>) -> Void) {
        let summary = ComplicationData.loadSummary()
        let entry = HabitComplicationEntry(
            date: .now,
            completed: summary.habitsCompletedToday,
            total: max(summary.activeHabits, 1)
        )
        // Refresh every 15 minutes
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: .now)!
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

// MARK: - Widget Definition

struct HabitComplication: Widget {
    let kind = "HabitComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HabitComplicationProvider()) { entry in
            HabitComplicationView(entry: entry)
                .containerBackground(.black, for: .widget)
                .widgetURL(URL(string: "polymath-watch://habits"))
        }
        .configurationDisplayName("Habits")
        .description("Track your daily habit progress.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCorner
        ])
    }
}

// MARK: - Views

struct HabitComplicationView: View {
    let entry: HabitComplicationEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            circularView
        case .accessoryRectangular:
            rectangularView
        case .accessoryInline:
            inlineView
        case .accessoryCorner:
            cornerView
        default:
            circularView
        }
    }

    // MARK: - Circular: Progress ring with count

    private var circularView: some View {
        ZStack {
            AccessoryWidgetBackground()

            Gauge(value: entry.progress) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 10))
            } currentValueLabel: {
                Text("\(entry.completed)")
                    .font(.system(.title3, design: .rounded, weight: .bold))
            }
            .gaugeStyle(.accessoryCircular)
            .tint(.green)
        }
    }

    // MARK: - Rectangular: Names with progress bar

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Image(systemName: "leaf.fill")
                    .font(.caption2)
                Text("Habits")
                    .font(.system(.headline, design: .rounded, weight: .semibold))
                Spacer()
                Text("\(entry.completed)/\(entry.total)")
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .foregroundStyle(.green)
            }

            Gauge(value: entry.progress) {
                EmptyView()
            }
            .gaugeStyle(.accessoryLinear)
            .tint(.green)

            if entry.completed >= entry.total {
                Text("All done!")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(.green)
            } else {
                Text("\(entry.total - entry.completed) remaining")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Inline: Single line text

    private var inlineView: some View {
        HStack(spacing: 4) {
            Image(systemName: "leaf.fill")
            if entry.completed >= entry.total {
                Text("All \(entry.total) habits done")
            } else {
                Text("\(entry.completed) of \(entry.total) habits")
            }
        }
    }

    // MARK: - Corner: Arc gauge

    private var cornerView: some View {
        Text("\(entry.completed)")
            .font(.system(.title3, design: .rounded, weight: .bold))
            .widgetLabel {
                Gauge(value: entry.progress) {
                    Text("Habits")
                } currentValueLabel: {
                    Text("\(entry.completed)/\(entry.total)")
                }
                .gaugeStyle(.accessoryLinear)
                .tint(.green)
            }
    }
}

#Preview(as: .accessoryCircular) {
    HabitComplication()
} timeline: {
    HabitComplicationEntry(date: .now, completed: 4, total: 6)
    HabitComplicationEntry(date: .now, completed: 6, total: 6)
}
