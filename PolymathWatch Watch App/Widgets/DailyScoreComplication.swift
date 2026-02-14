import WidgetKit
import SwiftUI

// MARK: - Daily Score Complication

struct DailyScoreEntry: TimelineEntry {
    let date: Date
    let habitsCompleted: Int
    let habitsTotal: Int
    let tasksDue: Int
    let tasksOverdue: Int
    let focusMinutes: Int

    var habitProgress: Double {
        guard habitsTotal > 0 else { return 1.0 }
        return min(1.0, Double(habitsCompleted) / Double(habitsTotal))
    }

    /// Overall daily score weighted: 60% habits, 30% tasks (no overdue = good), 10% focus
    var score: Double {
        let habitScore = habitProgress

        // Task score: 1.0 if no overdue, decreases with overdue tasks
        let taskScore: Double
        if tasksOverdue == 0 {
            taskScore = 1.0
        } else {
            taskScore = max(0, 1.0 - Double(tasksOverdue) * 0.2)
        }

        // Focus score: 1.0 at 60+ minutes, scales linearly
        let focusScore = min(1.0, Double(focusMinutes) / 60.0)

        return habitScore * 0.6 + taskScore * 0.3 + focusScore * 0.1
    }

    var scorePercent: Int {
        Int(score * 100)
    }
}

struct DailyScoreProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyScoreEntry {
        DailyScoreEntry(
            date: .now, habitsCompleted: 4, habitsTotal: 6,
            tasksDue: 5, tasksOverdue: 1, focusMinutes: 45
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyScoreEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyScoreEntry>) -> Void) {
        let entry = makeEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: .now)!
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func makeEntry() -> DailyScoreEntry {
        let summary = ComplicationData.loadSummary()
        let focus = ComplicationData.loadFocusState()
        return DailyScoreEntry(
            date: .now,
            habitsCompleted: summary.habitsCompletedToday,
            habitsTotal: summary.activeHabits,
            tasksDue: summary.tasksDueToday,
            tasksOverdue: summary.tasksOverdue,
            focusMinutes: focus.focusedMinutes
        )
    }
}

// MARK: - Widget Definition

struct DailyScoreComplication: Widget {
    let kind = "DailyScoreComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyScoreProvider()) { entry in
            DailyScoreView(entry: entry)
                .containerBackground(.black, for: .widget)
                .widgetURL(URL(string: "polymath-watch://pulse"))
        }
        .configurationDisplayName("Daily Score")
        .description("Your overall productivity score for today.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCorner
        ])
    }
}

// MARK: - Views

struct DailyScoreView: View {
    let entry: DailyScoreEntry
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

    private var scoreColor: Color {
        if entry.score >= 0.8 { return .green }
        if entry.score >= 0.5 { return .yellow }
        return .orange
    }

    // MARK: - Circular: Score gauge

    private var circularView: some View {
        Gauge(value: entry.score) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 10))
        } currentValueLabel: {
            Text("\(entry.scorePercent)")
                .font(.system(.title3, design: .rounded, weight: .bold))
        }
        .gaugeStyle(.accessoryCircular)
        .tint(scoreColor)
    }

    // MARK: - Rectangular: Mini dashboard

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Image(systemName: "chart.bar.fill")
                    .font(.caption2)
                Text("Today")
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                Spacer()
                Text("\(entry.scorePercent)%")
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .foregroundStyle(scoreColor)
            }

            HStack(spacing: 12) {
                miniMetric(
                    icon: "leaf.fill",
                    value: "\(entry.habitsCompleted)/\(entry.habitsTotal)",
                    color: .green
                )
                miniMetric(
                    icon: "checklist",
                    value: "\(entry.tasksDue)",
                    color: entry.tasksOverdue > 0 ? .red : .blue
                )
                miniMetric(
                    icon: "brain.head.profile",
                    value: "\(entry.focusMinutes)m",
                    color: Color(hex: "5B5FE3")
                )
            }

            Gauge(value: entry.score) {
                EmptyView()
            }
            .gaugeStyle(.accessoryLinear)
            .tint(scoreColor)
        }
    }

    private func miniMetric(icon: String, value: String, color: Color) -> some View {
        HStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 8))
                .foregroundStyle(color)
            Text(value)
                .font(.system(.caption2, design: .rounded, weight: .medium))
        }
    }

    // MARK: - Inline

    private var inlineView: some View {
        HStack(spacing: 4) {
            Image(systemName: "chart.bar.fill")
            Text("\(entry.scorePercent)% today")
        }
    }

    // MARK: - Corner

    private var cornerView: some View {
        Text("\(entry.scorePercent)%")
            .font(.system(.caption, design: .rounded, weight: .bold))
            .foregroundStyle(scoreColor)
            .widgetLabel {
                Gauge(value: entry.score) {
                    Text("Score")
                }
                .gaugeStyle(.accessoryLinear)
                .tint(scoreColor)
            }
    }
}

#Preview(as: .accessoryRectangular) {
    DailyScoreComplication()
} timeline: {
    DailyScoreEntry(
        date: .now, habitsCompleted: 4, habitsTotal: 6,
        tasksDue: 5, tasksOverdue: 1, focusMinutes: 45
    )
}
