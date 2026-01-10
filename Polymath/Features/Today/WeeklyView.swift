import SwiftUI
import SwiftData

// MARK: - Weekly View
/// Calendar-style week overview with task distribution

struct WeeklyView: View {
    @Binding var showWeeklyView: Bool
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var allTasks: [ProjectTask]
    @Query private var allHabits: [Habit]
    
    @State private var selectedWeekStart: Date = Date().startOfWeek
    @State private var selectedDayItem: SelectedDayItem? = nil
    
    private var weekDays: [Date] {
        (0..<7).compactMap { day in
            Calendar.current.date(byAdding: .day, value: day, to: selectedWeekStart)
        }
    }
    
    private var weekStats: WeekStats {
        var stats = WeekStats()
        for day in weekDays {
            let dayTasks = tasksForDay(day)
            stats.totalTasks += dayTasks.count
            stats.completedTasks += dayTasks.filter { $0.isCompleted }.count
            stats.deepWorkMinutes += dayTasks.filter { $0.contextTag == .deepWork }
                .compactMap { $0.estimatedMinutes }.reduce(0, +)
        }
        return stats
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Week header with navigation
            weekHeader
            
            // Week stats summary
            weekStatsSummary
            
            // Day columns
            weekGrid
            
            Spacer()
        }
        .background((colorScheme == .dark ? Color.black : AppColors.background).ignoresSafeArea())
        .sheet(item: $selectedDayItem) { item in
            DayDetailSheet(date: item.date, tasks: tasksForDay(item.date))
        }
    }
    
    // MARK: - Week Header
    
    private var weekHeader: some View {
        HStack(spacing: AppSpacing.md) {
            Button {
                withAnimation(.spring(response: 0.3)) {
                    selectedWeekStart = Calendar.current.date(byAdding: .weekOfYear, value: -1, to: selectedWeekStart) ?? selectedWeekStart
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(
                        Circle()
                            .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05))
                    )
            }
            .buttonStyle(.plain)
            
            Spacer()
            
            VStack(spacing: 2) {
                Text(weekRangeText)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                if isCurrentWeek {
                    Text("This Week")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppColors.careerAccent)
                }
            }
            
            Spacer()
            
            // Mode switch (allows returning to Daily)
            Menu {
                Button("Daily") {
                    withAnimation(.spring(response: 0.3)) {
                        showWeeklyView = false
                    }
                }
                .disabled(!showWeeklyView)
                
                Button("Weekly") {
                    // No-op; already here
                }
            } label: {
                Text("Weekly")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.05))
                    )
            }
            .menuStyle(.borderlessButton)
            
            Button {
                withAnimation(.spring(response: 0.3)) {
                    selectedWeekStart = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: selectedWeekStart) ?? selectedWeekStart
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(
                        Circle()
                            .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.md)
    }
    
    // MARK: - Week Stats Summary
    
    private var weekStatsSummary: some View {
        HStack(spacing: AppSpacing.md) {
            weekStatCard(
                icon: "checkmark.circle",
                value: "\(weekStats.completedTasks)/\(weekStats.totalTasks)",
                label: "Tasks",
                color: AppColors.success
            )
            
            weekStatCard(
                icon: "brain.head.profile",
                value: formatHours(weekStats.deepWorkMinutes),
                label: "Deep Work",
                color: .purple
            )
            
            weekStatCard(
                icon: "flame",
                value: "\(calculateStreak())d",
                label: "Streak",
                color: .orange
            )
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.bottom, AppSpacing.md)
    }
    
    private func weekStatCard(icon: String, value: String, label: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(color.opacity(0.15))
                )
            
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(AppColors.textPrimary)
                Text(label)
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(colorScheme == .dark ? Color.white.opacity(0.06) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05), lineWidth: 1)
        )
    }
    
    // MARK: - Week Grid
    
    private var weekGrid: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                // Day headers
                HStack(spacing: 0) {
                    ForEach(weekDays, id: \.self) { day in
                        dayHeaderCell(day)
                    }
                }
                .padding(.horizontal, AppSpacing.sm)
                
                Divider()
                    .padding(.horizontal, AppSpacing.md)
                
                // Day content columns
                HStack(alignment: .top, spacing: 0) {
                    ForEach(weekDays, id: \.self) { day in
                        dayColumn(day)
                    }
                }
                .padding(.horizontal, AppSpacing.sm)
            }
        }
    }
    
    private func dayHeaderCell(_ day: Date) -> some View {
        let isToday = Calendar.current.isDateInToday(day)
        let dayTasks = tasksForDay(day)
        let completedCount = dayTasks.filter { $0.isCompleted }.count
        
        return VStack(spacing: 4) {
            Text(Self.dayOfWeekFormatter.string(from: day))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(isToday ? AppColors.careerAccent : AppColors.textTertiary)
            
            Text(Self.dayNumberFormatter.string(from: day))
                .font(.system(size: 18, weight: isToday ? .bold : .semibold, design: .rounded))
                .foregroundStyle(isToday ? .white : AppColors.textPrimary)
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(isToday ? AppColors.careerAccent : Color.clear)
                )
            
            // Task count indicator
            if !dayTasks.isEmpty {
                HStack(spacing: 2) {
                    Text("\(completedCount)/\(dayTasks.count)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(completedCount == dayTasks.count ? AppColors.success : AppColors.textTertiary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            selectedDayItem = SelectedDayItem(date: day)
        }
    }
    
    private func dayColumn(_ day: Date) -> some View {
        let dayTasks = tasksForDay(day)
        let isToday = Calendar.current.isDateInToday(day)
        
        return VStack(spacing: 4) {
            ForEach(dayTasks.prefix(4)) { task in
                miniTaskCard(task)
            }
            
            if dayTasks.count > 4 {
                Text("+\(dayTasks.count - 4) more")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.vertical, 4)
            }
            
            if dayTasks.isEmpty {
                Text("No tasks")
                    .font(.system(size: 10))
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.vertical, 8)
            }
            
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 2)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isToday 
                    ? AppColors.careerAccent.opacity(0.05)
                    : Color.clear
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            selectedDayItem = SelectedDayItem(date: day)
        }
    }
    
    private func miniTaskCard(_ task: ProjectTask) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(task.isCompleted ? AppColors.success : task.priority.color)
                .frame(width: 6, height: 6)
            
            Text(task.title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(task.isCompleted ? AppColors.textTertiary : AppColors.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(colorScheme == .dark 
                    ? Color.white.opacity(0.05)
                    : Color.black.opacity(0.03)
                )
        )
        .strikethrough(task.isCompleted, color: AppColors.textTertiary)
    }
    
    // MARK: - Helpers
    
    private func tasksForDay(_ day: Date) -> [ProjectTask] {
        allTasks.filter { task in
            guard let scheduled = task.scheduledDate else { return false }
            return Calendar.current.isDate(scheduled, inSameDayAs: day)
        }.sorted {
            ($0.scheduledStartTime ?? Date.distantFuture) < ($1.scheduledStartTime ?? Date.distantFuture)
        }
    }
    
    private var weekRangeText: String {
        let endOfWeek = Calendar.current.date(byAdding: .day, value: 6, to: selectedWeekStart) ?? selectedWeekStart
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "\(formatter.string(from: selectedWeekStart)) - \(formatter.string(from: endOfWeek))"
    }
    
    private var isCurrentWeek: Bool {
        Calendar.current.isDate(Date(), equalTo: selectedWeekStart, toGranularity: .weekOfYear)
    }
    
    private func formatHours(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
        }
        return "\(mins)m"
    }
    
    private func calculateStreak() -> Int {
        // Simple streak calculation - consecutive days with completed tasks
        var streak = 0
        var checkDate = Date()
        var daysChecked = 0
        let maxDaysToCheck = 365
        
        while daysChecked < maxDaysToCheck {
            daysChecked += 1
            
            let dayTasks = tasksForDay(checkDate)
            let completedTasks = dayTasks.filter { $0.isCompleted }
            
            // If there are tasks but none completed, streak breaks
            if !dayTasks.isEmpty && completedTasks.isEmpty {
                break
            }
            
            // If there are tasks and some completed, count it
            if !dayTasks.isEmpty && !completedTasks.isEmpty {
                streak += 1
            }
            
            // Move to previous day
            guard let prevDay = Calendar.current.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = prevDay
        }
        
        return streak
    }
    
    // Static formatters to avoid recreating on every view update
    private static let dayOfWeekFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter
    }()
    
    private static let dayNumberFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter
    }()
}

// MARK: - Week Stats

struct WeekStats {
    var totalTasks: Int = 0
    var completedTasks: Int = 0
    var deepWorkMinutes: Int = 0
}

// MARK: - Selected Day Item

struct SelectedDayItem: Identifiable {
    let id = UUID()
    let date: Date
}

// MARK: - Day Detail Sheet

struct DayDetailSheet: View {
    let date: Date
    let tasks: [ProjectTask]
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var taskToEdit: ProjectTask?
    
    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    // Stats for the day
                    dayStats
                    
                    // Task list
                    if tasks.isEmpty {
                        emptyState
                    } else {
                        taskList
                    }
                }
                .padding()
            }
            .navigationTitle(dateFormatter.string(from: date))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $taskToEdit) { task in
                SimpleTaskEditSheet(task: task, selectedDate: task.scheduledDate ?? date)
            }
        }
        .presentationDetents([.medium, .large])
    }
    
    private var dayStats: some View {
        let completed = tasks.filter { $0.isCompleted }.count
        let total = tasks.count
        let deepWorkMins = tasks.filter { $0.contextTag == .deepWork }
            .compactMap { $0.estimatedMinutes }.reduce(0, +)
        
        return HStack(spacing: AppSpacing.md) {
            statPill(value: "\(completed)/\(total)", label: "Tasks", color: AppColors.success)
            statPill(value: "\(deepWorkMins)m", label: "Deep Work", color: .purple)
        }
    }
    
    private func statPill(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(color.opacity(0.1))
        )
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 40))
                .foregroundStyle(AppColors.textTertiary)
            
            Text("No tasks scheduled")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    private var taskList: some View {
        VStack(spacing: 8) {
            ForEach(tasks) { task in
                dayTaskRow(task)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        taskToEdit = task
                    }
            }
        }
    }
    
    private func dayTaskRow(_ task: ProjectTask) -> some View {
        HStack(spacing: 12) {
            // Completion indicator
            Circle()
                .fill(task.isCompleted ? AppColors.success : task.priority.color.opacity(0.3))
                .frame(width: 24, height: 24)
                .overlay {
                    if task.isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(task.isCompleted ? AppColors.textTertiary : AppColors.textPrimary)
                    .strikethrough(task.isCompleted)
                
                HStack(spacing: 8) {
                    if let startTime = task.scheduledStartTime {
                        Text(timeFormatter.string(from: startTime))
                            .font(.system(size: 12))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    
                    Label(task.contextTag.rawValue, systemImage: task.contextTag.icon)
                        .font(.system(size: 11))
                        .foregroundStyle(task.contextTag.color)
                }
            }
            
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(colorScheme == .dark ? Color.white.opacity(0.05) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05), lineWidth: 1)
        )
    }
    
    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter
    }
}

// MARK: - Date Extension

extension Date {
    var startOfWeek: Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: self)
        return calendar.date(from: components) ?? self
    }
}

// MARK: - Preview

#Preview {
    WeeklyView(showWeeklyView: .constant(true))
        .modelContainer(for: [ProjectTask.self, Habit.self])
}
