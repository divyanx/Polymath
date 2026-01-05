import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var allTasks: [ProjectTask]
    @Query private var allHabits: [Habit]
    @Query private var domains: [Domain]
    
    @State private var selectedDate = Date()
    @State private var showAddTask = false
    @State private var energyLevel: Int = 3
    @State private var focusHours: Double = 0
    
    private var todaysTasks: [ProjectTask] {
        allTasks.filter { task in
            guard let scheduled = task.scheduledDate else { return false }
            return Calendar.current.isDate(scheduled, inSameDayAs: selectedDate)
        }.sorted { 
            ($0.scheduledStartTime ?? Date.distantFuture) < ($1.scheduledStartTime ?? Date.distantFuture)
        }
    }
    
    private var overdueTasks: [ProjectTask] {
        allTasks.filter { task in
            guard let due = task.dueDate, !task.isCompleted else { return false }
            return due < Calendar.current.startOfDay(for: Date())
        }
    }
    
    private var todaysHabits: [Habit] {
        allHabits.filter { $0.isActive && shouldShowHabit($0, on: selectedDate) }
    }
    
    private var completedHabitsCount: Int {
        todaysHabits.filter { $0.isCompletedToday }.count
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                // Header
                headerSection
                
                // Quick Stats
                quickStatsSection
                
                // Schedule Timeline
                scheduleSection
                
                // Today's Habits
                habitsSection
                
                // Overdue Tasks
                if !overdueTasks.isEmpty {
                    overdueSection
                }
            }
            .padding(AppSpacing.lg)
        }
        .background(
            LinearGradient(
                colors: [AppColors.background, AppColors.background.opacity(0.95)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .sheet(isPresented: $showAddTask) {
            AddScheduledTaskSheet(selectedDate: selectedDate)
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(greeting)
                        .font(.system(size: 14))
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Text(formattedDate)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(AppColors.textPrimary)
                }
                
                Spacer()
                
                // Date navigation
                HStack(spacing: AppSpacing.sm) {
                    Button {
                        withAnimation { selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(AppColors.surface.opacity(0.2)))
                    }
                    .buttonStyle(.plain)
                    
                    Button {
                        withAnimation { selectedDate = Date() }
                    } label: {
                        Text("Today")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Calendar.current.isDateInToday(selectedDate) ? AppColors.textTertiary : AppColors.careerAccent)
                    }
                    .buttonStyle(.plain)
                    .disabled(Calendar.current.isDateInToday(selectedDate))
                    
                    Button {
                        withAnimation { selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(AppColors.surface.opacity(0.2)))
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Week strip
            weekStrip
        }
    }
    
    private var weekStrip: some View {
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate))!
        
        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { dayOffset in
                let date = calendar.date(byAdding: .day, value: dayOffset, to: weekStart)!
                let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                let isToday = calendar.isDateInToday(date)
                let hasEvents = hasEventsOn(date)
                
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        selectedDate = date
                    }
                } label: {
                    VStack(spacing: 4) {
                        Text(dayLabel(for: date))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(isSelected ? .white : AppColors.textTertiary)
                        
                        Text("\(calendar.component(.day, from: date))")
                            .font(.system(size: 16, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? .white : (isToday ? AppColors.careerAccent : AppColors.textPrimary))
                        
                        // Event indicator
                        Circle()
                            .fill(hasEvents ? (isSelected ? .white : AppColors.careerAccent) : Color.clear)
                            .frame(width: 4, height: 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(isSelected ? AppColors.careerAccent : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Quick Stats
    
    private var quickStatsSection: some View {
        HStack(spacing: AppSpacing.md) {
            // Tasks progress
            quickStatCard(
                icon: "checkmark.circle",
                value: "\(todaysTasks.filter { $0.isCompleted }.count)/\(todaysTasks.count)",
                label: "Tasks",
                color: .blue
            )
            
            // Habits progress
            quickStatCard(
                icon: "repeat.circle",
                value: "\(completedHabitsCount)/\(todaysHabits.count)",
                label: "Habits",
                color: .green
            )
            
            // Energy level
            energyCard
            
            // Focus time
            quickStatCard(
                icon: "brain.head.profile",
                value: String(format: "%.1fh", focusHours),
                label: "Focus",
                color: .purple
            )
        }
    }
    
    private func quickStatCard(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(color)
            
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(0.1))
        )
    }
    
    private var energyCard: some View {
        VStack(spacing: 6) {
            HStack(spacing: 2) {
                ForEach(1...5, id: \.self) { level in
                    Image(systemName: level <= energyLevel ? "bolt.fill" : "bolt")
                        .font(.system(size: 10))
                        .foregroundStyle(level <= energyLevel ? .yellow : AppColors.textTertiary)
                        .onTapGesture {
                            withAnimation { energyLevel = level }
                        }
                }
            }
            
            Text(energyLabel)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textPrimary)
            
            Text("Energy")
                .font(.system(size: 10))
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(Color.yellow.opacity(0.1))
        )
    }
    
    // MARK: - Schedule Section
    
    private var scheduleSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Schedule")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Button {
                    showAddTask = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(AppColors.careerAccent)
                }
                .buttonStyle(.plain)
            }
            
            if todaysTasks.isEmpty {
                emptyScheduleView
            } else {
                // Timeline view
                VStack(spacing: 0) {
                    ForEach(todaysTasks) { task in
                        ScheduleTaskRow(task: task)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.surface.opacity(0.15))
        )
    }
    
    private var emptyScheduleView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 32))
                .foregroundStyle(AppColors.textTertiary)
            
            Text("No tasks scheduled")
                .font(.system(size: 14))
                .foregroundStyle(AppColors.textSecondary)
            
            Button {
                showAddTask = true
            } label: {
                Text("Schedule Task")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppColors.careerAccent))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.xl)
    }
    
    // MARK: - Habits Section
    
    private var habitsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Daily Habits")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                // Progress ring
                ZStack {
                    Circle()
                        .stroke(AppColors.surface.opacity(0.3), lineWidth: 3)
                        .frame(width: 28, height: 28)
                    
                    Circle()
                        .trim(from: 0, to: todaysHabits.isEmpty ? 0 : Double(completedHabitsCount) / Double(todaysHabits.count))
                        .stroke(AppColors.success, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 28, height: 28)
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(completedHabitsCount)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            
            if todaysHabits.isEmpty {
                Text("No habits for today")
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.vertical, AppSpacing.md)
            } else {
                LazyVStack(spacing: AppSpacing.xs) {
                    ForEach(todaysHabits) { habit in
                        TodayHabitRow(habit: habit)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Overdue Section
    
    private var overdueSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(AppColors.error)
                
                Text("Overdue")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.error)
                
                Spacer()
                
                Text("\(overdueTasks.count) tasks")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            LazyVStack(spacing: AppSpacing.xs) {
                ForEach(overdueTasks.prefix(5)) { task in
                    OverdueTaskRow(task: task)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.error.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(AppColors.error.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    // MARK: - Helpers
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<21: return "Good evening"
        default: return "Good night"
        }
    }
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: selectedDate)
    }
    
    private func dayLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date).prefix(3).uppercased()
    }
    
    private func hasEventsOn(_ date: Date) -> Bool {
        allTasks.contains { task in
            guard let scheduled = task.scheduledDate else { return false }
            return Calendar.current.isDate(scheduled, inSameDayAs: date)
        }
    }
    
    private func shouldShowHabit(_ habit: Habit, on date: Date) -> Bool {
        switch habit.frequency {
        case .daily: return true
        case .weekly: 
            // Show on specific day of week (simplified: always show)
            return true
        case .custom:
            return true
        }
    }
    
    private var energyLabel: String {
        switch energyLevel {
        case 1: return "Low"
        case 2: return "Tired"
        case 3: return "Normal"
        case 4: return "Good"
        case 5: return "Peak"
        default: return "Normal"
        }
    }
}

// MARK: - Schedule Task Row

struct ScheduleTaskRow: View {
    let task: ProjectTask
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            // Time column - fixed width, right aligned
            VStack(alignment: .trailing, spacing: 2) {
                if let start = task.scheduledStartTime {
                    Text(start, style: .time)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                if let duration = task.scheduledDuration {
                    let minutes = Int(duration / 60)
                    Text("\(minutes)m")
                        .font(.system(size: 10))
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            .frame(width: 65, alignment: .trailing)
            .padding(.top, 4)
            
            // Timeline dot - vertically centered with time
            Circle()
                .fill(task.isCompleted ? AppColors.success : priorityColor)
                .frame(width: 10, height: 10)
                .padding(.top, 6)
            
            // Task content card
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(task.isCompleted ? AppColors.textTertiary : AppColors.textPrimary)
                        .strikethrough(task.isCompleted)
                    
                    if let project = task.project {
                        Text(project.title)
                            .font(.system(size: 11))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                Spacer()
                
                // Complete button - more visible in light mode
                Button {
                    toggleComplete()
                } label: {
                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22))
                        .foregroundStyle(task.isCompleted 
                            ? AppColors.success 
                            : (colorScheme == .dark ? AppColors.textTertiary : Color.gray.opacity(0.4))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark 
                        ? (task.isCompleted ? AppColors.success.opacity(0.12) : AppColors.surface.opacity(0.25))
                        : (task.isCompleted ? AppColors.success.opacity(0.08) : Color.white)
                    )
                    .shadow(
                        color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                        radius: 4, x: 0, y: 2
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(
                        colorScheme == .dark 
                            ? Color.white.opacity(0.08) 
                            : Color.black.opacity(0.08),
                        lineWidth: 1
                    )
            )
        }
        .padding(.bottom, 4)
    }
    
    private var priorityColor: Color {
        switch task.priority {
        case .critical: return AppColors.error
        case .high: return .orange
        case .medium: return .yellow
        case .low: return AppColors.textTertiary
        }
    }
    
    private func toggleComplete() {
        task.isCompleted.toggle()
        task.completedAt = task.isCompleted ? Date() : nil
        try? modelContext.save()
    }
}

// MARK: - Today Habit Row

struct TodayHabitRow: View {
    let habit: Habit
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            // Habit icon
            Image(systemName: habit.icon)
                .font(.system(size: 18))
                .foregroundStyle(AppColors.healthAccent)
                .frame(width: 24)
            
            // Info
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(habit.isCompletedToday ? AppColors.textTertiary : AppColors.textPrimary)
                
                if habit.currentStreak > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 9))
                        Text("\(habit.currentStreak) day streak")
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(.orange)
                }
            }
            
            Spacer()
            
            // Complete button
            Button {
                toggleHabitCompletion()
            } label: {
                Image(systemName: habit.isCompletedToday ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundStyle(habit.isCompletedToday ? AppColors.success : AppColors.textTertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.sm)
                .fill(habit.isCompletedToday ? AppColors.success.opacity(0.08) : Color.clear)
        )
    }
    
    private func toggleHabitCompletion() {
        if habit.isCompletedToday {
            // Remove today's completion
            if let todayCompletion = habit.completions.first(where: { Calendar.current.isDateInToday($0.completedAt) }) {
                modelContext.delete(todayCompletion)
                habit.currentStreak = max(0, habit.currentStreak - 1)
            }
        } else {
            // Add completion
            let completion = HabitCompletion()
            completion.habit = habit
            modelContext.insert(completion)
            habit.currentStreak += 1
            if habit.currentStreak > habit.bestStreak {
                habit.bestStreak = habit.currentStreak
            }
        }
        try? modelContext.save()
    }
}

// MARK: - Overdue Task Row

struct OverdueTaskRow: View {
    let task: ProjectTask
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Button {
                task.isCompleted = true
                task.completedAt = Date()
                try? modelContext.save()
            } label: {
                Image(systemName: "circle")
                    .font(.system(size: 18))
                    .foregroundStyle(AppColors.error)
            }
            .buttonStyle(.plain)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                if let due = task.dueDate {
                    Text("Due \(due, style: .relative) ago")
                        .font(.system(size: 10))
                        .foregroundStyle(AppColors.error)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Add Scheduled Task Sheet

struct AddScheduledTaskSheet: View {
    let selectedDate: Date
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]
    
    @State private var title = ""
    @State private var selectedProject: Project?
    @State private var priority: Priority = .medium
    @State private var hasTime = true
    @State private var startTime = Date()
    @State private var duration = 30
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("What needs to be done?", text: $title)
                    
                    Picker("Project", selection: $selectedProject) {
                        Text("No Project").tag(nil as Project?)
                        ForEach(projects) { project in
                            Text(project.title).tag(project as Project?)
                        }
                    }
                    
                    Picker("Priority", selection: $priority) {
                        ForEach([Priority.low, .medium, .high, .critical], id: \.self) { p in
                            Text(p.rawValue).tag(p)
                        }
                    }
                }
                
                Section("Schedule") {
                    Toggle("Set Time", isOn: $hasTime)
                    
                    if hasTime {
                        DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)
                        
                        Stepper("Duration: \(duration) min", value: $duration, in: 5...480, step: 5)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Schedule Task")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addTask() }
                        .disabled(title.isEmpty)
                }
            }
        }
        .frame(minWidth: 350, minHeight: 350)
    }
    
    private func addTask() {
        let task = ProjectTask(title: title, priority: priority)
        task.scheduledDate = selectedDate
        if hasTime {
            task.scheduledStartTime = startTime
            task.scheduledEndTime = Calendar.current.date(byAdding: .minute, value: duration, to: startTime)
        }
        task.project = selectedProject
        modelContext.insert(task)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    TodayView()
        .modelContainer(SampleDataProvider.previewContainer)
}
