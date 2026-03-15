#if os(macOS)
import SwiftUI
import SwiftData

// MARK: - MenuBarView

struct MenuBarView: View {
    @StateObject private var focusManager = FocusSessionManager.shared
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(filter: #Predicate<ProjectTask> { !$0.isCompleted },
           sort: \ProjectTask.scheduledStartTime)
    private var incompleteTasks: [ProjectTask]

    @Query(filter: #Predicate<Habit> { $0.isActive == true })
    private var activeHabits: [Habit]

    @State private var selectedDuration: Int = 25
    @State private var selectedType: FocusSessionManager.SessionType = .focus

    // MARK: Computed Properties

    private var todayTasks: [ProjectTask] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        return incompleteTasks.filter { task in
            if let d = task.scheduledDate { return d >= today && d < tomorrow }
            if let d = task.scheduledStartTime { return calendar.isDateInToday(d) }
            return false
        }
    }

    private var overdueTasks: [ProjectTask] {
        incompleteTasks
            .filter { $0.isOverdue }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
    }

    private var upcomingTasks: [ProjectTask] {
        todayTasks.sorted { ($0.scheduledStartTime ?? .distantFuture) < ($1.scheduledStartTime ?? .distantFuture) }
    }

    private var pendingHabits: [Habit] {
        activeHabits.filter { !$0.isCompletedToday }
    }

    private var completedHabitsCount: Int { activeHabits.filter { $0.isCompletedToday }.count }

    private var todayFocusMinutes: Int {
        let stored = UserDefaults.standard.integer(forKey: FocusDurationDefaults.dailyFocusMinutesKey)
        guard focusManager.isActive, focusManager.sessionType == .focus else { return stored }
        let elapsed = max(0, focusManager.sessionTotalSeconds - focusManager.remainingSeconds) / 60
        return stored + elapsed
    }

    private var bgColor: Color {
        colorScheme == .dark
            ? Color(nsColor: .windowBackgroundColor)
            : Color(nsColor: .controlBackgroundColor)
    }

    // MARK: Body

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                headerSection
                divider
                focusSection
                divider
                statsSection
                if overdueTasks.isEmpty == false {
                    divider
                    overdueSection
                }
                divider
                tasksSection
                if activeHabits.isEmpty == false {
                    divider
                    habitsSection
                }
                divider
                quickActionsSection
            }
        }
        .frame(width: 340)
        .frame(maxHeight: 680)
        .background(bgColor)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Polymath")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.primary)
                Text(Date(), format: .dateTime.weekday(.wide).month().day())
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            dailyScoreRing
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var dailyScoreRing: some View {
        let habitScore: Double = activeHabits.isEmpty ? 1.0
            : Double(completedHabitsCount) / Double(activeHabits.count)
        let focusScore = min(1.0, Double(todayFocusMinutes) / 60.0)
        let overduepenalty = min(0.3, Double(overdueTasks.count) * 0.1)
        let overall = max(0, (habitScore * 0.5 + focusScore * 0.3 + 0.2) - overduepenalty)

        return ZStack {
            Circle()
                .stroke(AppColors.careerAccent.opacity(0.15), lineWidth: 4)
                .frame(width: 36, height: 36)
            Circle()
                .trim(from: 0, to: overall)
                .stroke(
                    AppColors.careerAccent,
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                )
                .frame(width: 36, height: 36)
                .rotationEffect(.degrees(-90))
            Text("\(Int(overall * 100))")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.primary)
        }
    }

    // MARK: - Focus Section

    private var focusSection: some View {
        VStack(spacing: 12) {
            if focusManager.isActive {
                activeFocusView
            } else {
                idleFocusView
            }
        }
        .padding(16)
    }

    // Active session display
    private var activeFocusView: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: focusManager.sessionType.icon)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(focusManager.sessionType.color)
                        Text(focusManager.sessionType.rawValue)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                        if focusManager.isPaused {
                            Text("· Paused")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.orange)
                        }
                    }
                    Text(focusManager.formattedTime)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                    if let title = focusManager.activeTaskTitle {
                        Text(title)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                // Progress ring
                ZStack {
                    Circle()
                        .stroke(focusManager.sessionType.color.opacity(0.15), lineWidth: 5)
                        .frame(width: 52, height: 52)
                    Circle()
                        .trim(from: 0, to: focusManager.progress)
                        .stroke(
                            focusManager.sessionType.color,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .frame(width: 52, height: 52)
                        .rotationEffect(.degrees(-90))
                    Image(systemName: focusManager.isPaused ? "pause.fill" : focusManager.sessionType.icon)
                        .font(.system(size: 12))
                        .foregroundStyle(focusManager.sessionType.color)
                }
            }
            // Controls row
            HStack(spacing: 8) {
                Button {
                    if focusManager.isPaused { focusManager.resume() } else { focusManager.pause() }
                } label: {
                    Label(
                        focusManager.isPaused ? "Resume" : "Pause",
                        systemImage: focusManager.isPaused ? "play.fill" : "pause.fill"
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(focusManager.sessionType.color.opacity(0.12))
                    .foregroundStyle(focusManager.sessionType.color)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                if focusManager.isCancellable {
                    Button { focusManager.stop() } label: {
                        Label("End", systemImage: "xmark.circle.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.red.opacity(0.08))
                            .foregroundStyle(.red)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // Idle session setup
    private var idleFocusView: some View {
        VStack(spacing: 10) {
            // Session type tabs
            HStack(spacing: 6) {
                ForEach(FocusSessionManager.SessionType.allCases, id: \.self) { type in
                    sessionTypeButton(type)
                }
            }
            // Duration chips
            HStack(spacing: 6) {
                ForEach(durationsFor(selectedType), id: \.self) { duration in
                    durationChip(duration)
                }
            }
            // Start button
            Button {
                focusManager.startSession(type: selectedType, durationMinutes: selectedDuration)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: selectedType.icon)
                        .font(.system(size: 14, weight: .semibold))
                    Text("Start \(selectedType.rawValue)")
                        .font(.system(size: 13, weight: .semibold))
                    Text("(\(selectedDuration)m)")
                        .font(.system(size: 11))
                        .opacity(0.85)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(selectedType.color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)
        }
    }

    private func sessionTypeButton(_ type: FocusSessionManager.SessionType) -> some View {
        let isSelected = selectedType == type
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedType = type
                selectedDuration = type.defaultMinutes
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: type.icon)
                    .font(.system(size: 10))
                Text(type.rawValue)
                    .font(.system(size: 11, weight: .medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isSelected ? type.color : type.color.opacity(0.08))
            .foregroundStyle(isSelected ? .white : type.color)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func durationChip(_ duration: Int) -> some View {
        let isSelected = selectedDuration == duration
        return Button {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.75)) {
                selectedDuration = duration
            }
        } label: {
            Text("\(duration)m")
                .font(.system(size: 12, weight: isSelected ? .bold : .regular))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(
                    isSelected
                        ? selectedType.color
                        : (colorScheme == .dark ? Color.white.opacity(0.07) : Color.black.opacity(0.05))
                )
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
    }

    private func durationsFor(_ type: FocusSessionManager.SessionType) -> [Int] {
        switch type {
        case .focus:      return [15, 25, 45, 60, 90]
        case .shortBreak: return [5, 10, 15]
        case .longBreak:  return [15, 20, 30]
        }
    }

    // MARK: - Stats Section

    private var statsSection: some View {
        HStack(spacing: 0) {
            statCell(
                icon: "checkmark.circle.fill",
                color: AppColors.careerAccent,
                value: "\(incompleteTasks.filter { $0.isOverdue == false }.count == incompleteTasks.count ? "0" : "")\(todayTasks.filter({ _ in false }).count)",
                label: "Tasks"
            )
            statDivider
            statCell(
                icon: "repeat.circle.fill",
                color: AppColors.healthAccent,
                value: "\(completedHabitsCount)/\(activeHabits.count)",
                label: "Habits"
            )
            statDivider
            statCell(
                icon: "brain.head.profile",
                color: AppColors.academicAccent,
                value: formatMinutes(todayFocusMinutes),
                label: "Focus"
            )
        }
        .padding(.vertical, 12)
    }

    private func statCell(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.primary)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.07))
            .frame(width: 1, height: 36)
    }

    // MARK: - Overdue Tasks

    private var overdueSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.red)
                Text("\(overdueTasks.count) overdue")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.red)
                Spacer()
            }
            ForEach(overdueTasks.prefix(3)) { task in
                overdueTaskRow(task)
            }
        }
        .padding(16)
    }

    private func overdueTaskRow(_ task: ProjectTask) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.red.opacity(0.8))
                .frame(width: 3, height: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let due = task.dueDate {
                    Text(due, format: .dateTime.month().day())
                        .font(.system(size: 10))
                        .foregroundStyle(.red.opacity(0.7))
                }
            }
            Spacer()
            markCompleteButton(task)
        }
        .padding(.vertical, 2)
    }

    // MARK: - Today's Tasks

    private var tasksSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if upcomingTasks.isEmpty == false {
                    Text("\(upcomingTasks.count) left")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }
            }

            if upcomingTasks.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.healthAccent)
                    Text("All tasks done for today!")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else {
                VStack(spacing: 2) {
                    ForEach(upcomingTasks.prefix(5)) { task in
                        upcomingTaskRow(task)
                    }
                }
            }
        }
        .padding(16)
    }

    private func upcomingTaskRow(_ task: ProjectTask) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(task.domain?.type.accentColor ?? AppColors.careerAccent)
                .frame(width: 7, height: 7)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let start = task.scheduledStartTime {
                    Text(start, style: .time)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if let mins = task.estimatedMinutes, mins > 0 {
                Text("\(mins)m")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
            markCompleteButton(task)
        }
        .padding(.vertical, 3)
    }

    private func markCompleteButton(_ task: ProjectTask) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.2)) {
                task.isCompleted = true
                try? modelContext.save()
                NotificationCoordinator.shared.rescheduleAll(debounce: true)
            }
        } label: {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 15))
                .foregroundStyle(.secondary.opacity(0.55))
        }
        .buttonStyle(.plain)
        .help("Mark complete")
    }

    // MARK: - Habits Section

    private var habitsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Habits")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(completedHabitsCount)/\(activeHabits.count) done")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }

            if pendingHabits.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.healthAccent)
                    Text("All habits completed!")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            } else {
                VStack(spacing: 2) {
                    ForEach(pendingHabits.prefix(4)) { habit in
                        habitRow(habit)
                    }
                }
            }
        }
        .padding(16)
    }

    private func habitRow(_ habit: Habit) -> some View {
        HStack(spacing: 8) {
            Image(systemName: habit.displayIcon)
                .font(.system(size: 12))
                .foregroundStyle(habit.domain?.type.accentColor ?? AppColors.healthAccent)
                .frame(width: 16)
            Text(habit.name)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer()
            if habit.currentStreak > 1 {
                HStack(spacing: 2) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.orange)
                    Text("\(habit.currentStreak)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            Button {
                logHabitCompletion(habit)
            } label: {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary.opacity(0.55))
            }
            .buttonStyle(.plain)
            .help("Mark done")
        }
        .padding(.vertical, 3)
    }

    // MARK: - Quick Actions

    private var quickActionsSection: some View {
        HStack(spacing: 8) {
            quickButton(title: "Open App", icon: "arrow.up.forward.app", color: AppColors.careerAccent) {
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first(where: { $0.canBecomeMain })?.makeKeyAndOrderFront(nil)
            }
            quickButton(title: "Quit", icon: "power", color: .secondary) {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func quickButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(color.opacity(0.09))
            .foregroundStyle(color)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private var divider: some View {
        Divider().padding(.horizontal, 12)
    }

    private func formatMinutes(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes)m" }
        let h = minutes / 60
        let m = minutes % 60
        return m > 0 ? "\(h)h \(m)m" : "\(h)h"
    }

    private func logHabitCompletion(_ habit: Habit) {
        withAnimation(.easeOut(duration: 0.2)) {
            let completion = HabitCompletion(completedAt: Date())
            modelContext.insert(completion)
            completion.habit = habit
            try? modelContext.save()
        }
    }
}

// MARK: - Stats (fix with proper task count)

extension MenuBarView {
    private var todayTaskStats: (completed: Int, total: Int) {
        // Count today's tasks (both complete and incomplete)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let allDesc = FetchDescriptor<ProjectTask>()
        let all = (try? modelContext.fetch(allDesc)) ?? []
        let todays = all.filter { task in
            if let d = task.scheduledDate { return d >= today && d < tomorrow }
            if let d = task.scheduledStartTime { return calendar.isDateInToday(d) }
            return false
        }
        return (todays.filter { $0.isCompleted }.count, todays.count)
    }
}

// MARK: - Menu Bar Label

struct MenuBarLabel: View {
    @StateObject private var focusManager = FocusSessionManager.shared

    var body: some View {
        HStack(spacing: 4) {
            if focusManager.isActive {
                Image(systemName: focusManager.isPaused ? "pause.circle.fill" : focusManager.sessionType.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(focusManager.sessionType.color)
                Text(focusManager.formattedTime)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            } else {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 14))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: focusManager.isActive)
    }
}

#Preview {
    MenuBarView()
        .modelContainer(SampleDataProvider.previewContainer)
}
#endif
