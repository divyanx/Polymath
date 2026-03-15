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
        // When running with an endDate, compute live progress from wall clock
        if let endDate = state.endDate, !state.isPaused {
            let remaining = max(0, endDate.timeIntervalSince(date))
            let elapsed = Double(state.totalSeconds) - remaining
            return min(1, max(0, elapsed / Double(state.totalSeconds)))
        }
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

        // When a session is actively running, generate per-minute entries so the progress
        // ring stays accurate. Text(endDate, style: .timer) handles the second-level countdown.
        if state.isActive, !state.isPaused, let endDate = state.endDate, endDate > Date() {
            var entries: [FocusEntry] = []
            var cursor = Date()
            while cursor < endDate {
                var s = state
                s.remainingSeconds = max(0, Int(endDate.timeIntervalSince(cursor)))
                entries.append(FocusEntry(date: cursor, state: s))
                cursor = cursor.addingTimeInterval(60)
            }
            // Final entry at session end
            var finalState = state
            finalState.remainingSeconds = 0
            finalState.endDate = nil
            entries.append(FocusEntry(date: endDate, state: finalState))
            completion(Timeline(entries: entries, policy: .atEnd))
        } else {
            // If endDate is stale (session ended without app clearing state), treat as finished
            var displayState = state
            if let endDate = state.endDate, endDate <= Date() {
                displayState = .empty
            }
            let entry = FocusEntry(date: Date(), state: displayState)
            let next = Date().addingTimeInterval(displayState.isActive ? 60 : 900)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

private struct FocusWidgetView: View {
    var entry: FocusEntry

    var body: some View {
        VStack(spacing: 0) {
            // Header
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
                // Ring with time inside, centered
                let ringColor = entry.state.isPaused ? Color.orange : Color.polymathAccent
                ZStack {
                    Circle()
                        .stroke(ringColor.opacity(0.18), lineWidth: 8)
                        .frame(width: 80, height: 80)
                    Circle()
                        .trim(from: 0, to: entry.sessionProgress)
                        .stroke(ringColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 80, height: 80)
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 1) {
                        if let endDate = entry.state.endDate, !entry.state.isPaused, endDate > entry.date {
                            Text(endDate, style: .timer)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                        } else {
                            Text(entry.remainingText)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                        }
                    }
                }

                if let title = entry.state.taskTitle {
                    Text(title)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                }
            } else {
                VStack(spacing: 2) {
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
                        .padding(.top, 2)
                    }
                }
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

// MARK: - Focus Live Activity Widget

#if canImport(ActivityKit) && os(iOS) && !targetEnvironment(macCatalyst)
import ActivityKit

@available(iOS 16.2, *)
struct FocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusLiveActivityAttributes.self) { context in
            FocusLockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    FocusDIExpandedLeading(context: context)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    FocusDIExpandedTrailing(context: context)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    FocusDIExpandedBottom(context: context)
                }
            } compactLeading: {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.polymathAccent)
            } compactTrailing: {
                FocusDICompactTrailing(context: context)
            } minimal: {
                Image(systemName: "timer")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.polymathAccent)
            }
        }
    }
}

// MARK: Lock Screen Banner

@available(iOS 16.2, *)
private struct FocusLockScreenView: View {
    let context: ActivityViewContext<FocusLiveActivityAttributes>

    private var state: FocusLiveActivityAttributes.ContentState { context.state }
    private var isRunning: Bool { state.phase == .running }

    private var progress: Double {
        guard state.totalSeconds > 0 else { return 0 }
        let elapsed = state.totalSeconds - max(0, state.remainingSeconds)
        return min(1, max(0, Double(elapsed) / Double(state.totalSeconds)))
    }

    private var remainingText: String {
        let s = max(0, state.remainingSeconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header row
            HStack {
                Label {
                    Text(state.sessionName)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                } icon: {
                    Image(systemName: "brain.head.profile")
                        .foregroundStyle(Color.polymathAccent)
                }

                Spacer()

                // Live timer or paused badge
                if isRunning {
                    Text(state.endDate, style: .timer)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color.polymathAccent)
                        .monospacedDigit()
                } else if state.phase == .paused {
                    HStack(spacing: 4) {
                        Image(systemName: "pause.fill")
                            .font(.caption2)
                        Text(remainingText)
                            .font(.headline.weight(.bold))
                            .monospacedDigit()
                    }
                    .foregroundStyle(.orange)
                } else {
                    Text("Done")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color.polymathGreen)
                }
            }

            // Task title (if present)
            if let taskTitle = state.taskTitle, taskTitle.isEmpty == false {
                Text(taskTitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.polymathAccent.opacity(0.18))
                        .frame(height: 5)
                    Capsule()
                        .fill(isRunning ? Color.polymathAccent : (state.phase == .paused ? Color.orange : Color.polymathGreen))
                        .frame(width: geo.size.width * progress, height: 5)
                }
            }
            .frame(height: 5)

            // Action buttons (iOS 17+)
            if #available(iOS 17.0, *), state.phase != .ended {
                FocusLockScreenButtons(context: context, state: state)
            }
        }
        .padding(16)
        .background {
            PolymathGlassBackground(
                accentOpacity: isRunning ? 0.18 : 0.10,
                secondaryOpacity: 0.06
            )
        }
    }
}

// MARK: Lock Screen Action Buttons (iOS 17+)

@available(iOS 17.0, *)
private struct FocusLockScreenButtons: View {
    let context: ActivityViewContext<FocusLiveActivityAttributes>
    let state: FocusLiveActivityAttributes.ContentState

    var body: some View {
        let actID = context.activityID
        HStack(spacing: 12) {
            if state.phase == .running {
                Button(intent: FocusPauseIntent(activityID: actID)) {
                    Label("Pause", systemImage: "pause.fill")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.orange)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.orange.opacity(0.15), in: Capsule())
            } else {
                Button(intent: FocusResumeIntent(activityID: actID)) {
                    Label("Resume", systemImage: "play.fill")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.polymathAccent)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.polymathAccent.opacity(0.15), in: Capsule())
            }

            Spacer()

            if state.isCancellable {
                Button(intent: FocusEndIntent(activityID: actID)) {
                    Label("End", systemImage: "xmark.circle.fill")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.secondary.opacity(0.12), in: Capsule())
            }
        }
    }
}

// MARK: Dynamic Island — Expanded Regions

@available(iOS 16.2, *)
private struct FocusDIExpandedLeading: View {
    let context: ActivityViewContext<FocusLiveActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label {
                Text(context.state.sessionName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            } icon: {
                Image(systemName: "brain.head.profile")
                    .font(.caption2)
                    .foregroundStyle(Color.polymathAccent)
            }

            if let task = context.state.taskTitle, task.isEmpty == false {
                Text(task)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if context.state.phase == .paused {
                Text("Paused")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.orange)
            }
        }
        .padding(.leading, 4)
    }
}

@available(iOS 16.2, *)
private struct FocusDIExpandedTrailing: View {
    let context: ActivityViewContext<FocusLiveActivityAttributes>

    private var state: FocusLiveActivityAttributes.ContentState { context.state }

    private var progress: Double {
        guard state.totalSeconds > 0 else { return 0 }
        let elapsed = state.totalSeconds - max(0, state.remainingSeconds)
        return min(1, max(0, Double(elapsed) / Double(state.totalSeconds)))
    }

    private var remainingText: String {
        let s = max(0, state.remainingSeconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.polymathAccent.opacity(0.18), lineWidth: 4)
                .frame(width: 44, height: 44)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    state.phase == .paused ? Color.orange : Color.polymathAccent,
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                )
                .frame(width: 44, height: 44)
                .rotationEffect(.degrees(-90))

            if state.phase == .running {
                Text(state.endDate, style: .timer)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
            } else {
                Text(remainingText)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(state.phase == .paused ? .orange : Color.polymathGreen)
                    .monospacedDigit()
            }
        }
        .padding(.trailing, 4)
    }
}

@available(iOS 16.2, *)
private struct FocusDIExpandedBottom: View {
    let context: ActivityViewContext<FocusLiveActivityAttributes>

    var body: some View {
        if #available(iOS 17.0, *), context.state.phase != .ended {
            FocusDIButtons(context: context)
                .padding(.horizontal, 4)
        } else {
            EmptyView()
        }
    }
}

@available(iOS 17.0, *)
private struct FocusDIButtons: View {
    let context: ActivityViewContext<FocusLiveActivityAttributes>

    var body: some View {
        let actID = context.activityID
        HStack(spacing: 10) {
            if context.state.phase == .running {
                Button(intent: FocusPauseIntent(activityID: actID)) {
                    Label("Pause", systemImage: "pause.fill")
                        .font(.caption2.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.orange)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.orange.opacity(0.15), in: Capsule())
            } else {
                Button(intent: FocusResumeIntent(activityID: actID)) {
                    Label("Resume", systemImage: "play.fill")
                        .font(.caption2.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.polymathAccent)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.polymathAccent.opacity(0.15), in: Capsule())
            }

            Spacer()

            if context.state.isCancellable {
                Button(intent: FocusEndIntent(activityID: actID)) {
                    Label("End", systemImage: "xmark")
                        .font(.caption2.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.secondary.opacity(0.12), in: Capsule())
            }
        }
    }
}

// MARK: Dynamic Island — Compact Trailing

@available(iOS 16.2, *)
private struct FocusDICompactTrailing: View {
    let context: ActivityViewContext<FocusLiveActivityAttributes>

    private var remainingText: String {
        let s = max(0, context.state.remainingSeconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    var body: some View {
        if context.state.phase == .running {
            Text(context.state.endDate, style: .timer)
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.polymathAccent)
                .monospacedDigit()
        } else {
            Text(remainingText)
                .font(.caption2.weight(.bold))
                .foregroundStyle(context.state.phase == .paused ? .orange : Color.polymathGreen)
                .monospacedDigit()
        }
    }
}
#endif

// MARK: - Widget Bundle

@main
struct PolymathWidgetBundle: WidgetBundle {
    var body: some Widget {
        SummaryWidget()
        NextTaskWidget()
        FocusWidget()
        #if canImport(ActivityKit) && os(iOS) && !targetEnvironment(macCatalyst)
        FocusLiveActivityWidget()
        #endif
    }
}
