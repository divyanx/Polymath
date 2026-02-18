#if os(macOS)
import SwiftUI
import SwiftData

struct MenuBarView: View {
    @StateObject private var focusManager = FocusSessionManager.shared
    @Query(filter: #Predicate<ProjectTask> { task in
        task.isCompleted == false
    }, sort: \ProjectTask.scheduledStartTime) private var allTasks: [ProjectTask]
    @Query(filter: #Predicate<Habit> { habit in
        habit._isActive != false
    }) private var allHabits: [Habit]
    
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openWindow) private var openWindow
    
    @State private var selectedDuration: Int = 25 // Default Pomodoro duration
    
    private var todaysTasks: [ProjectTask] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        
        return allTasks.filter { task in
            guard let scheduledDate = task.scheduledDate else { return false }
            return scheduledDate >= today && scheduledDate < tomorrow
        }
    }
    
    private var completedTodayTasks: [ProjectTask] {
        todaysTasks.filter { $0.isCompleted ?? false }
    }
    
    private var upcomingTasks: [ProjectTask] {
        todaysTasks
            .filter { !($0.isCompleted ?? false) }
            .prefix(5)
            .map { $0 }
    }
    
    private var completedHabitsToday: Int {
        allHabits.filter { $0.isCompletedToday }.count
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Focus Timer Section
            focusTimerSection
            
            Divider()
                .padding(.horizontal, 12)
            
            // Today's Summary
            todaySummarySection
            
            Divider()
                .padding(.horizontal, 12)
            
            // Upcoming Tasks
            upcomingTasksSection
            
            Divider()
                .padding(.horizontal, 12)
            
            // Quick Actions
            quickActionsSection
        }
        .frame(width: 320)
        .background(colorScheme == .dark ? Color(nsColor: .windowBackgroundColor) : Color.white)
    }
    
    // MARK: - Focus Timer Section
    
    private var focusTimerSection: some View {
        VStack(spacing: 12) {
            if focusManager.isActive {
                // Active Timer
                HStack(spacing: 12) {
                    // Timer Display
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: focusManager.sessionType.icon)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(focusManager.sessionType.color)
                            
                            Text(focusManager.sessionType.rawValue)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                        
                        Text(focusManager.formattedTime)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                        
                        if let taskTitle = focusManager.activeTaskTitle {
                            Text(taskTitle)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    
                    Spacer()
                    
                    // Controls
                    HStack(spacing: 8) {
                        Button {
                            if focusManager.isPaused {
                                focusManager.resume()
                            } else {
                                focusManager.pause()
                            }
                        } label: {
                            Image(systemName: focusManager.isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .frame(width: 32, height: 32)
                                .background(focusManager.sessionType.color.opacity(0.15))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        
                        if focusManager.isCancellable {
                            Button {
                                focusManager.stop()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 12, weight: .semibold))
                                    .frame(width: 32, height: 32)
                                    .background(Color.red.opacity(0.15))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                
                // Progress Bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 6)
                        
                        RoundedRectangle(cornerRadius: 3)
                            .fill(focusManager.sessionType.color)
                            .frame(width: geometry.size.width * focusManager.progress, height: 6)
                    }
                }
                .frame(height: 6)
            } else {
                // Focus Session Setup
                VStack(spacing: 12) {
                    // Duration Selector
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Duration")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                        
                        HStack(spacing: 6) {
                            ForEach([15, 25, 45, 60, 90], id: \.self) { duration in
                                durationButton(duration: duration)
                            }
                        }
                    }
                    
                    // Start Focus Button
                    Button {
                        focusManager.startSession(type: .focus, durationMinutes: selectedDuration)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "brain.head.profile")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Start Focus")
                                .font(.system(size: 14, weight: .semibold))
                            Text("(\(selectedDuration)m)")
                                .font(.system(size: 12, weight: .medium))
                                .opacity(0.9)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppColors.careerAccent)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
    }
    
    // MARK: - Duration Selector Button
    
    private func durationButton(duration: Int) -> some View {
        let isSelected = selectedDuration == duration
        
        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                selectedDuration = duration
            }
        } label: {
            VStack(spacing: 4) {
                Text("\(duration)")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(isSelected ? .white : AppColors.careerAccent)
                
                Text("min")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(isSelected ? .white.opacity(0.9) : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected
                        ? AppColors.careerAccent
                        : (colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(
                                isSelected
                                    ? AppColors.careerAccent.opacity(0.5)
                                    : (colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.1)),
                                lineWidth: isSelected ? 2 : 1
                            )
                    )
            )
            .scaleEffect(isSelected ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Today's Summary
    
    private var todaySummarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
            
            HStack(spacing: 16) {
                // Tasks
                summaryItem(
                    icon: "checkmark.circle",
                    value: "\(completedTodayTasks.count)/\(todaysTasks.count)",
                    label: "Tasks",
                    color: AppColors.careerAccent
                )
                
                // Habits
                summaryItem(
                    icon: "repeat.circle",
                    value: "\(completedHabitsToday)/\(allHabits.count)",
                    label: "Habits",
                    color: AppColors.healthAccent
                )
                
                // Focus Time
                summaryItem(
                    icon: "brain.head.profile",
                    value: formatFocusTime(focusManager.activeTaskFocusedMinutes),
                    label: "Focus",
                    color: AppColors.academicAccent
                )
            }
        }
        .padding(16)
    }
    
    private func summaryItem(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundStyle(color)
                
                Text(value)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.primary)
            }
            
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
    
    private func formatFocusTime(_ minutes: Int) -> String {
        if minutes < 60 {
            return "\(minutes)m"
        } else {
            let hours = minutes / 60
            let mins = minutes % 60
            return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
        }
    }
    
    // MARK: - Upcoming Tasks
    
    private var upcomingTasksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Upcoming")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                if !upcomingTasks.isEmpty {
                    Text("\(upcomingTasks.count)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.tertiary)
                }
            }
            
            if upcomingTasks.isEmpty {
                Text("No upcoming tasks")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 6) {
                    ForEach(upcomingTasks) { task in
                        taskRow(task)
                    }
                }
            }
        }
        .padding(16)
    }
    
    private func taskRow(_ task: ProjectTask) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(task.domain?.type.accentColor ?? AppColors.careerAccent)
                .frame(width: 8, height: 8)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                
                if let startTime = task.scheduledStartTime {
                    Text(startTime, style: .time)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            if let estimatedMinutes = task.estimatedMinutes, estimatedMinutes > 0 {
                Text("\(estimatedMinutes)m")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
    
    // MARK: - Quick Actions
    
    private var quickActionsSection: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                quickActionButton(
                    title: "Focus",
                    icon: "brain.head.profile",
                    color: AppColors.careerAccent
                ) {
                    focusManager.startSession(type: .focus)
                }
                .disabled(focusManager.isActive)
                
                quickActionButton(
                    title: "Open App",
                    icon: "arrow.up.forward.app",
                    color: AppColors.academicAccent
                ) {
                    NSApp.activate(ignoringOtherApps: true)
                    if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
                        window.makeKeyAndOrderFront(nil)
                    }
                }
            }
            
            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Text("Quit Polymath")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(16)
    }
    
    private func quickActionButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(color.opacity(0.12))
            .foregroundStyle(color)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Menu Bar Label

struct MenuBarLabel: View {
    @StateObject private var focusManager = FocusSessionManager.shared
    
    var body: some View {
        HStack(spacing: 4) {
            if focusManager.isActive {
                Image(systemName: focusManager.isPaused ? "pause.fill" : "brain.head.profile")
                    .font(.system(size: 12))
                
                Text(focusManager.formattedTime)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .monospacedDigit()
            } else {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 14))
            }
        }
    }
}

#Preview {
    MenuBarView()
        .modelContainer(SampleDataProvider.previewContainer)
}
#endif
