import WidgetKit
import SwiftUI

// MARK: - Brand Colors

private extension Color {
    static let polymathAccent = Color(red: 0.357, green: 0.373, blue: 0.890)
    static let polymathGreen  = Color(red: 0.20,  green: 0.78,  blue: 0.35)
}

// MARK: - Shared Widget Background

private struct PolymathGlassBackground: View {
    var accentOpacity: Double = 0.14
    var secondaryOpacity: Double = 0.09

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.polymathAccent.opacity(accentOpacity), Color.clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            LinearGradient(
                colors: [Color.clear, Color.polymathGreen.opacity(secondaryOpacity)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

// MARK: - Helpers

private func priorityColor(for raw: String?) -> Color {
    switch raw {
    case "Critical": return .red
    case "High":     return .orange
    case "Medium":   return Color.polymathAccent
    default:         return .secondary
    }
}

// MARK: - Summary Widget

private struct SummaryEntry: TimelineEntry {
    let date: Date
    let summary: WidgetSummary
    let focusedMinutes: Int

    var habitRate: Double {
        guard summary.activeHabits > 0 else { return 0 }
        return min(1, Double(summary.habitsCompletedToday) / Double(summary.activeHabits))
    }

    var dailyScore: Double {
        let habitScore = summary.activeHabits > 0
            ? habitRate * 0.6
            : 0
        let taskScore: Double
        if summary.tasksDueToday > 0 {
            let penalty = Double(summary.tasksOverdue) / Double(summary.tasksDueToday) * 0.3
            taskScore = max(0, 0.3 - penalty)
        } else {
            taskScore = 0.3
        }
        let focusScore = min(Double(focusedMinutes) / 60.0, 1.0) * 0.1
        return min(1, habitScore + taskScore + focusScore)
    }
}

private struct SummaryProvider: TimelineProvider {
    func placeholder(in context: Context) -> SummaryEntry {
        SummaryEntry(date: Date(),
                     summary: WidgetSummary(tasksDueToday: 4, tasksOverdue: 1,
                                            habitsCompletedToday: 3, activeHabits: 5,
                                            lastUpdated: Date()),
                     focusedMinutes: 45)
    }
    func getSnapshot(in context: Context, completion: @escaping (SummaryEntry) -> Void) {
        completion(SummaryEntry(date: Date(),
                                summary: WidgetDataStore.loadSummary(),
                                focusedMinutes: WidgetDataStore.loadFocusState().focusedMinutes))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SummaryEntry>) -> Void) {
        let entry = SummaryEntry(date: Date(),
                                 summary: WidgetDataStore.loadSummary(),
                                 focusedMinutes: WidgetDataStore.loadFocusState().focusedMinutes)
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

private struct SummaryWidgetView: View {
    var entry: SummaryEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemMedium: mediumView
        default:            smallView
        }
    }

    // MARK: Small

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.caption2)
                    .foregroundStyle(Color.polymathAccent)
                Text("Polymath")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Score ring
            ZStack {
                Circle()
                    .stroke(Color.polymathAccent.opacity(0.18), lineWidth: 5)
                    .frame(width: 52, height: 52)
                Circle()
                    .trim(from: 0, to: entry.dailyScore)
                    .stroke(Color.polymathAccent,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .frame(width: 52, height: 52)
                    .rotationEffect(.degrees(-90))
                Text("\(Int(entry.dailyScore * 100))")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.primary)
            }

            Spacer()

            VStack(alignment: .leading, spacing: 5) {
                statRow(icon: "checkmark.circle.fill",
                        color: Color.polymathAccent,
                        value: "\(entry.summary.tasksDueToday)",
                        label: "tasks today")
                statRow(icon: "repeat.circle.fill",
                        color: Color.polymathGreen,
                        value: "\(entry.summary.habitsCompletedToday)/\(entry.summary.activeHabits)",
                        label: "habits done")
                if entry.summary.tasksOverdue > 0 {
                    statRow(icon: "exclamationmark.circle.fill",
                            color: .orange,
                            value: "\(entry.summary.tasksOverdue)",
                            label: "overdue")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { PolymathGlassBackground() }
    }

    private func statRow(icon: String, color: Color, value: String, label: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(color)
                .frame(width: 14)
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundStyle(.primary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Medium

    private var mediumView: some View {
        HStack(spacing: 20) {
            // Left column
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.caption2)
                        .foregroundStyle(Color.polymathAccent)
                    Text("Polymath")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(entry.summary.tasksDueToday)")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(.primary)
                Text("tasks today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if entry.summary.tasksOverdue > 0 {
                    Label("\(entry.summary.tasksOverdue) overdue",
                          systemImage: "exclamationmark.circle.fill")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.orange)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            // Right column
            VStack(alignment: .center, spacing: 6) {
                Text("Habits")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                ZStack {
                    Circle()
                        .stroke(Color.polymathGreen.opacity(0.18), lineWidth: 8)
                        .frame(width: 64, height: 64)
                    Circle()
                        .trim(from: 0, to: entry.habitRate)
                        .stroke(Color.polymathGreen,
                                style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 64, height: 64)
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(entry.summary.habitsCompletedToday)")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.primary)
                        Text("of \(entry.summary.activeHabits)")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                }
                Text(entry.habitRate >= 1.0 ? "All done!" : "\(entry.summary.activeHabits - entry.summary.habitsCompletedToday) left")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(entry.habitRate >= 1.0 ? Color.polymathGreen : Color.secondary)
            }
            .frame(maxWidth: 100)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) { PolymathGlassBackground() }
    }
}

struct SummaryWidget: Widget {
    let kind = "PolymathSummary"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SummaryProvider()) { entry in
            SummaryWidgetView(entry: entry)
        }
        .configurationDisplayName("Daily Summary")
        .description("Score, tasks, and habit progress at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Next Task Widget

private struct NextTaskEntry: TimelineEntry {
    let date: Date
    let task: NextTaskWidgetData?
    let pendingCount: Int
}

private struct NextTaskProvider: TimelineProvider {
    func placeholder(in context: Context) -> NextTaskEntry {
        NextTaskEntry(date: Date(),
                      task: NextTaskWidgetData(title: "Review pull request",
                                               priorityRaw: "High",
                                               scheduledTime: Date(),
                                               dueDate: nil,
                                               estimatedMinutes: 30,
                                               lastUpdated: Date()),
                      pendingCount: 5)
    }
    func getSnapshot(in context: Context, completion: @escaping (NextTaskEntry) -> Void) {
        let s = WidgetDataStore.loadSummary()
        completion(NextTaskEntry(date: Date(),
                                 task: WidgetDataStore.loadNextTask(),
                                 pendingCount: s.tasksDueToday))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<NextTaskEntry>) -> Void) {
        let s = WidgetDataStore.loadSummary()
        let entry = NextTaskEntry(date: Date(),
                                  task: WidgetDataStore.loadNextTask(),
                                  pendingCount: s.tasksDueToday)
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

private struct NextTaskWidgetView: View {
    var entry: NextTaskEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "list.bullet.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(Color.polymathAccent)
                    Text("Next Task")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if entry.pendingCount > 0 {
                    Text("\(entry.pendingCount)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.polymathAccent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.polymathAccent.opacity(0.15), in: Capsule())
                }
            }

            Spacer()

            if let task = entry.task {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .top, spacing: 5) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(priorityColor(for: task.priorityRaw))
                            .frame(width: 3)
                            .frame(minHeight: 16)
                        Text(task.title)
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let time = task.scheduledTime {
                        HStack(spacing: 3) {
                            Image(systemName: "clock")
                                .font(.caption2)
                            Text(time, format: .dateTime.hour().minute())
                                .font(.caption2)
                        }
                        .foregroundStyle(.secondary)
                    } else if let due = task.dueDate {
                        HStack(spacing: 3) {
                            Image(systemName: "calendar")
                                .font(.caption2)
                            Text(due, format: .dateTime.month().day())
                                .font(.caption2)
                        }
                        .foregroundStyle(.secondary)
                    }
                    if let mins = task.estimatedMinutes, mins > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "timer")
                                .font(.caption2)
                            Text("\(mins) min")
                                .font(.caption2)
                        }
                        .foregroundStyle(.tertiary)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.polymathGreen)
                    Text("All clear!")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("No tasks pending")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            PolymathGlassBackground(accentOpacity: 0.13, secondaryOpacity: 0.04)
        }
    }
}

struct NextTaskWidget: Widget {
    let kind = "PolymathNextTask"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NextTaskProvider()) { entry in
            NextTaskWidgetView(entry: entry)
        }
        .configurationDisplayName("Next Task")
        .description("Your most urgent upcoming task.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Focus Widget

private struct FocusEntry: TimelineEntry {
    let date: Date
    let state: FocusWidgetState

    var sessionProgress: Double {
        guard state.totalSeconds > 0 else { return 0 }
        let elapsed = state.totalSeconds - state.remainingSeconds
        return min(1, Double(elapsed) / Double(state.totalSeconds))
    }

    var remainingText: String {
        let mins = state.remainingSeconds / 60
        let secs = state.remainingSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

private struct FocusProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusEntry {
        FocusEntry(date: Date(),
                   state: FocusWidgetState(taskTitle: "Deep work session",
                                           expectedMinutes: 25,
                                           focusedMinutes: 78,
                                           isActive: false,
                                           isPaused: false,
                                           remainingSeconds: 0,
                                           totalSeconds: 1500,
                                           lastUpdated: Date()))
    }
    func getSnapshot(in context: Context, completion: @escaping (FocusEntry) -> Void) {
        completion(FocusEntry(date: Date(), state: WidgetDataStore.loadFocusState()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusEntry>) -> Void) {
        let state = WidgetDataStore.loadFocusState()
        let entry = FocusEntry(date: Date(), state: state)
        let interval: TimeInterval = state.isActive ? 60 : 900
        let next = Date().addingTimeInterval(interval)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

private struct FocusWidgetView: View {
    var entry: FocusEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Image(systemName: entry.state.isActive ? "timer" : "brain.head.profile")
                    .font(.caption2)
                    .foregroundStyle(entry.state.isActive ? Color.polymathAccent : .secondary)
                Text("Focus")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if entry.state.isPaused {
                    Text("Paused")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.orange.opacity(0.15), in: Capsule())
                }
            }

            Spacer()

            if entry.state.isActive {
                VStack(alignment: .leading, spacing: 6) {
                    ZStack {
                        Circle()
                            .stroke(Color.polymathAccent.opacity(0.18), lineWidth: 6)
                            .frame(width: 54, height: 54)
                        Circle()
                            .trim(from: 0, to: entry.sessionProgress)
                            .stroke(Color.polymathAccent,
                                    style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .frame(width: 54, height: 54)
                            .rotationEffect(.degrees(-90))
                        Image(systemName: entry.state.isPaused ? "pause.fill" : "timer")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.polymathAccent)
                    }
                    Text(entry.remainingText)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)
                    if let title = entry.state.taskTitle {
                        Text(title)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(entry.state.focusedMinutes)")
                            .font(.system(size: 38, weight: .bold))
                            .foregroundStyle(.primary)
                        Text("min")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text("focused today")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    if entry.state.focusedMinutes >= 60 {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(.yellow)
                            Text("Great focus day!")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            PolymathGlassBackground(
                accentOpacity: entry.state.isActive ? 0.20 : 0.11,
                secondaryOpacity: entry.state.isActive ? 0.06 : 0.03
            )
        }
    }
}

struct FocusWidget: Widget {
    let kind = "PolymathFocus"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FocusProvider()) { entry in
            FocusWidgetView(entry: entry)
        }
        .configurationDisplayName("Focus Session")
        .description("Active focus session timer or daily focused minutes.")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Widget Bundle

@main
struct PolymathWidgetBundle: WidgetBundle {
    var body: some Widget {
        SummaryWidget()
        NextTaskWidget()
        FocusWidget()
    }
}
