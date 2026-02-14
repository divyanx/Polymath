import WidgetKit
import SwiftUI

// MARK: - Next Task Complication

struct TaskComplicationEntry: TimelineEntry {
    let date: Date
    let taskTitle: String?
    let priorityRaw: String
    let scheduledTime: Date?
    let estimatedMinutes: Int?
    let pendingCount: Int

    var priority: WatchPriority {
        WatchPriority(rawValue: priorityRaw) ?? .medium
    }

    var hasTask: Bool { taskTitle != nil && !(taskTitle?.isEmpty ?? true) }

    var formattedTime: String? {
        guard let time = scheduledTime else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm"
        return formatter.string(from: time)
    }

    var priorityColor: Color {
        switch priority {
        case .critical: return .red
        case .high: return .orange
        case .medium: return .yellow
        case .low: return .gray
        }
    }
}

struct TaskComplicationProvider: TimelineProvider {
    func placeholder(in context: Context) -> TaskComplicationEntry {
        TaskComplicationEntry(
            date: .now, taskTitle: "Review PR",
            priorityRaw: "High", scheduledTime: nil,
            estimatedMinutes: 30, pendingCount: 5
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (TaskComplicationEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TaskComplicationEntry>) -> Void) {
        let entry = makeEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: .now)!
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func makeEntry() -> TaskComplicationEntry {
        let summary = ComplicationData.loadSummary()
        let nextTask = ComplicationData.loadNextTask()
        return TaskComplicationEntry(
            date: .now,
            taskTitle: nextTask?.title,
            priorityRaw: nextTask?.priorityRaw ?? "Medium",
            scheduledTime: nextTask?.scheduledTime,
            estimatedMinutes: nextTask?.estimatedMinutes,
            pendingCount: summary.tasksDueToday + summary.tasksOverdue
        )
    }
}

// MARK: - Widget Definition

struct TaskComplication: Widget {
    let kind = "TaskComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TaskComplicationProvider()) { entry in
            TaskComplicationView(entry: entry)
                .containerBackground(.black, for: .widget)
                .widgetURL(URL(string: "polymath-watch://tasks"))
        }
        .configurationDisplayName("Next Task")
        .description("See your next upcoming task.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCorner
        ])
    }
}

// MARK: - Views

struct TaskComplicationView: View {
    let entry: TaskComplicationEntry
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

    // MARK: - Circular

    private var circularView: some View {
        ZStack {
            AccessoryWidgetBackground()

            if entry.hasTask {
                VStack(spacing: 0) {
                    Image(systemName: "checklist")
                        .font(.system(size: 12))
                    Text("\(entry.pendingCount)")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                }
            } else {
                VStack(spacing: 0) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 14))
                    Text("0")
                        .font(.system(.caption, design: .rounded))
                }
            }
        }
    }

    // MARK: - Rectangular

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Image(systemName: "checklist")
                    .font(.caption2)
                Text("Next Task")
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                Spacer()
                if entry.pendingCount > 0 {
                    Text("+\(entry.pendingCount)")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }

            if let title = entry.taskTitle, !title.isEmpty {
                HStack(spacing: 4) {
                    Circle()
                        .fill(entry.priorityColor)
                        .frame(width: 6, height: 6)
                    Text(title)
                        .font(.system(.body, design: .rounded, weight: .medium))
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    if let time = entry.formattedTime {
                        Label(time, systemImage: "clock")
                            .font(.system(.caption2, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    if let min = entry.estimatedMinutes {
                        Text("\(min)m")
                            .font(.system(.caption2, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("No tasks remaining")
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Inline

    private var inlineView: some View {
        HStack(spacing: 4) {
            Image(systemName: "checklist")
            if let title = entry.taskTitle, !title.isEmpty {
                Text(title)
            } else {
                Text("No tasks")
            }
        }
    }

    // MARK: - Corner

    private var cornerView: some View {
        Text("\(entry.pendingCount)")
            .font(.system(.title3, design: .rounded, weight: .bold))
            .widgetLabel {
                Label(
                    entry.taskTitle ?? "No tasks",
                    systemImage: "checklist"
                )
            }
    }
}

#Preview(as: .accessoryRectangular) {
    TaskComplication()
} timeline: {
    TaskComplicationEntry(
        date: .now, taskTitle: "Review PR from Alex",
        priorityRaw: "High", scheduledTime: Calendar.current.date(bySettingHour: 14, minute: 30, second: 0, of: .now),
        estimatedMinutes: 30, pendingCount: 5
    )
}
