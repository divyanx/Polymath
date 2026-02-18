import SwiftUI
import SwiftData
import os.signpost
#if os(iOS)
import UIKit
#endif

// MARK: - Cached DateFormatters (expensive to create)
private enum TodayViewFormatters {
    static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMM d"
        return f
    }()
    
    static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f
    }()
}

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var tourManager: AppTourManager
    @Query private var allTasks: [ProjectTask]
    @Query private var allHabits: [Habit]
    @Query private var domains: [Domain]
    
    @State private var selectedDate = Date()
    @State private var showAddTask = false
    @State private var energyLevel: Int = 3
    @State private var focusHours: Double = 0
    @State private var showTimelineView = false
    @State private var timeBlockManager: TimeBlockManager?
    @State private var selectedTaskItem: SelectedTaskItem?
    @State private var isLoading = false
    @State private var refreshTask: Task<Void, Never>?
    
    private let refreshLog = OSLog(subsystem: "com.polymath.app", category: "TodayRefresh")
    
    // Filter state
    @State private var selectedContextFilter: ContextTag? = nil
    @State private var selectedPriorityFilter: Priority? = nil
    @State private var showCompletedTasks = false
    @AppStorage("todayViewFilter") private var savedFilter: String = ""
    
    // Initialization flag
    @State private var hasInitializedCaches = false

    #if os(iOS)
    private var isPhone: Bool { UIDevice.current.userInterfaceIdiom == .phone }
    private var isSmallPhone: Bool { isPhone && UIScreen.main.bounds.width <= 390 }
    #else
    private var isPhone: Bool { false }
    private var isSmallPhone: Bool { false }
    #endif
    
    // MARK: - Cached Computed Data
    // Cache expensive computations to avoid recalculating on every render
    
    @State private var cachedTodaysTasks: [ProjectTask] = []
    @State private var cachedFilteredTasks: [ProjectTask] = []
    @State private var cachedUnscheduledTasks: [ProjectTask] = []
    @State private var cachedOverdueTasks: [ProjectTask] = []
    @State private var cachedTodaysHabits: [Habit] = []
    @State private var cachedWeekEventDays: Set<Int> = []  // Cache which days have events
    @State private var habitToEdit: Habit?
    @State private var habitToDelete: Habit?
    
    // Use cached values for display
    private var todaysTasks: [ProjectTask] { cachedTodaysTasks }
    private var filteredTasks: [ProjectTask] { cachedFilteredTasks }
    private var unscheduledTasks: [ProjectTask] { cachedUnscheduledTasks }
    private var overdueTasks: [ProjectTask] { cachedOverdueTasks }
    private var todaysHabits: [Habit] { cachedTodaysHabits }
    
    // All tasks to show in timeline (today's filtered + unscheduled filtered)
    private var timelineTasks: [ProjectTask] {
        cachedFilteredTasks + cachedUnscheduledTasks
    }
    
    // Check if any filter is active
    private var hasActiveFilter: Bool {
        selectedContextFilter != nil || selectedPriorityFilter != nil || showCompletedTasks
    }

    private var hasScheduleTasks: Bool {
        !filteredTasks.isEmpty || !unscheduledTasks.isEmpty
    }
    
    private var completedHabitsCount: Int {
        cachedTodaysHabits.filter { $0.isCompletedToday }.count
    }
    
    // MARK: - Recalculate Caches
    
    private func recalculateTaskCaches() {
        let calendar = Calendar.current
        let startOfSelectedDay = calendar.startOfDay(for: selectedDate)
        
        var todays: [ProjectTask] = []
        var filteredToday: [ProjectTask] = []
        var unscheduled: [ProjectTask] = []
        var overdue: [ProjectTask] = []
        
        for task in allTasks {
            let isCompleted = task.isCompleted ?? false
            let passesCompletionFilter = showCompletedTasks || !isCompleted
            
            // Overdue (based on due date)
            if let due = task.dueDate, !isCompleted, due < startOfSelectedDay {
                overdue.append(task)
            }
            
            // Scheduled today?
            if let scheduled = task.scheduledDate, calendar.isDate(scheduled, inSameDayAs: selectedDate), passesCompletionFilter {
                todays.append(task)
                // Apply filters
                var passesFilters = true
                if let contextFilter = selectedContextFilter {
                    passesFilters = passesFilters && task.contextTag == contextFilter
                }
                if let priorityFilter = selectedPriorityFilter {
                    passesFilters = passesFilters && task.priority == priorityFilter
                }
                if passesFilters {
                    filteredToday.append(task)
                }
            } else if task.scheduledDate == nil && passesCompletionFilter {
                // Unscheduled backlog
                var passesFilters = true
                if let contextFilter = selectedContextFilter {
                    passesFilters = passesFilters && task.contextTag == contextFilter
                }
                if let priorityFilter = selectedPriorityFilter {
                    passesFilters = passesFilters && task.priority == priorityFilter
                }
                if passesFilters {
                    unscheduled.append(task)
                }
            }
        }
        
        // Sort lists once
        todays.sort {
            ($0.scheduledStartTime ?? Date.distantFuture) < ($1.scheduledStartTime ?? Date.distantFuture)
        }
        filteredToday.sort {
            ($0.scheduledStartTime ?? Date.distantFuture) < ($1.scheduledStartTime ?? Date.distantFuture)
        }
        cachedTodaysTasks = todays
        cachedFilteredTasks = filteredToday
        cachedUnscheduledTasks = unscheduled
        cachedOverdueTasks = overdue
    }
    
    private func recalculateHabitCache() {
        cachedTodaysHabits = allHabits.filter { $0.isActive && shouldShowHabit($0, on: selectedDate) }
    }
    
    private func recalculateWeekEventCache() {
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate))!
        
        var eventDays = Set<Int>()
        for dayOffset in 0..<7 {
            let date = calendar.date(byAdding: .day, value: dayOffset, to: weekStart)!
            let hasEvent = allTasks.contains { task in
                guard let scheduled = task.scheduledDate else { return false }
                return calendar.isDate(scheduled, inSameDayAs: date)
            }
            if hasEvent {
                eventDays.insert(dayOffset)
            }
        }
        cachedWeekEventDays = eventDays
    }

    // MARK: - Cached refresh with lightweight loading state
    private func triggerCacheRefresh(debounce: Bool = false) {
        refreshTask?.cancel()
        isLoading = true
        
        let delay: UInt64 = debounce ? 200_000_000 : 0 // nanoseconds
        let signpostID = OSSignpostID(log: refreshLog)
        os_signpost(.begin, log: refreshLog, name: "CacheRefresh", signpostID: signpostID)
        refreshTask = Task { @MainActor in
            if delay > 0 { try? await Task.sleep(nanoseconds: delay) }
            
            // Take lightweight snapshots for background processing (avoid cross-actor model use)
            let taskSnapshots = allTasks.map {
                TaskSnapshot(
                    id: $0.id,
                    scheduledDate: $0.scheduledDate,
                    scheduledStartTime: $0.scheduledStartTime,
                    dueDate: $0.dueDate,
                    isCompleted: $0.isCompleted ?? false,
                    contextTagRaw: $0.contextTagRaw ?? ContextTag.shallow.rawValue,
                    priorityRaw: $0.priorityRaw ?? Priority.medium.rawValue
                )
            }
            let taskById = Dictionary(uniqueKeysWithValues: allTasks.map { ($0.id, $0) })
            let habitSnapshots = allHabits.map { HabitSnapshot(id: $0.id, isActive: $0.isActive, frequencyRaw: $0.frequencyRaw ?? HabitFrequency.daily.rawValue) }
            let habitById = Dictionary(uniqueKeysWithValues: allHabits.map { ($0.id, $0) })
            
            let selectedDateSnapshot = selectedDate
            let showCompletedSnapshot = showCompletedTasks
            let contextFilterSnapshot = selectedContextFilter
            let priorityFilterSnapshot = selectedPriorityFilter
            let computeTask = Task(priority: .userInitiated) { () -> (todayIds: [UUID], filteredIds: [UUID], unscheduledIds: [UUID], overdueIds: [UUID], habitIds: [UUID], eventDays: Set<Int>) in
                try Task.checkCancellation()
                let calendar = Calendar.current
                let startOfSelectedDay = calendar.startOfDay(for: selectedDateSnapshot)
                let startTimes: [UUID: Date] = Dictionary(uniqueKeysWithValues: taskSnapshots.map { ($0.id, $0.scheduledStartTime ?? Date.distantFuture) })
                
                var todays: [UUID] = []
                var filteredToday: [UUID] = []
                var unscheduled: [UUID] = []
                var overdue: [UUID] = []
                
                for task in taskSnapshots {
                    if Task.isCancelled { break }
                    let isCompleted = task.isCompleted ?? false
                    let passesCompletionFilter = showCompletedSnapshot || !isCompleted
                    
                    if let due = task.dueDate, !isCompleted, due < startOfSelectedDay {
                        overdue.append(task.id)
                    }
                    
                    if let scheduled = task.scheduledDate, calendar.isDate(scheduled, inSameDayAs: selectedDateSnapshot), passesCompletionFilter {
                        todays.append(task.id)
                        var passesFilters = true
                        if let contextFilter = contextFilterSnapshot {
                            passesFilters = passesFilters && task.contextTagRaw == contextFilter.rawValue
                        }
                        if let priorityFilter = priorityFilterSnapshot {
                            passesFilters = passesFilters && task.priorityRaw == priorityFilter.rawValue
                        }
                        if passesFilters {
                            filteredToday.append(task.id)
                        }
                    } else if task.scheduledDate == nil && passesCompletionFilter {
                        var passesFilters = true
                        if let contextFilter = contextFilterSnapshot {
                            passesFilters = passesFilters && task.contextTagRaw == contextFilter.rawValue
                        }
                        if let priorityFilter = priorityFilterSnapshot {
                            passesFilters = passesFilters && task.priorityRaw == priorityFilter.rawValue
                        }
                        if passesFilters {
                            unscheduled.append(task.id)
                        }
                    }
                }
                
                if Task.isCancelled { throw CancellationError() }
                
                let sortedToday = todays.sorted { (startTimes[$0] ?? Date.distantFuture) < (startTimes[$1] ?? Date.distantFuture) }
                let sortedFiltered = filteredToday.sorted { (startTimes[$0] ?? Date.distantFuture) < (startTimes[$1] ?? Date.distantFuture) }
                
                let habitsToday = habitSnapshots
                    .filter { $0.isActive }
                    .map { $0.id }
                
                // Week event cache
                let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDateSnapshot))!
                var eventDays = Set<Int>()
                for dayOffset in 0..<7 {
                    let date = calendar.date(byAdding: .day, value: dayOffset, to: weekStart)!
                    let hasEvent = taskSnapshots.contains { task in
                        guard let scheduled = task.scheduledDate else { return false }
                        return calendar.isDate(scheduled, inSameDayAs: date)
                    }
                    if hasEvent { eventDays.insert(dayOffset) }
                }
                
                return (sortedToday, sortedFiltered, unscheduled, overdue, habitsToday, eventDays)
            }
            
            do {
                let result = try await computeTask.value
                
                // Publish results on main
                cachedTodaysTasks = result.todayIds.compactMap { taskById[$0] }
                cachedFilteredTasks = result.filteredIds.compactMap { taskById[$0] }
                cachedUnscheduledTasks = result.unscheduledIds.compactMap { taskById[$0] }
                cachedOverdueTasks = result.overdueIds.compactMap { taskById[$0] }
                cachedTodaysHabits = result.habitIds.compactMap { habitById[$0] }
                cachedWeekEventDays = result.eventDays
            } catch {
                // Cancelled; no updates
            }
            
            isLoading = false
            os_signpost(.end, log: refreshLog, name: "CacheRefresh", signpostID: signpostID)
        }
    }
    
    var body: some View {
        dailyContent
        .overlay(alignment: .center) {
            if isLoading {
                ProgressView("Refreshing...")
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .fill(Color.black.opacity(colorScheme == .dark ? 0.4 : 0.15))
                    )
            }
        }
        .onAppear {
            if !hasInitializedCaches {
                triggerCacheRefresh()
                hasInitializedCaches = true
            }
        }
    }
    
    // MARK: - Daily Content
    
    private var dailyContent: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    // Header
                    headerSection
                    
                    // Quick Stats
                    quickStatsSection
                    
                    // Schedule Timeline
                    scheduleSection
                    
                    // Today's Habits
                    habitsSection
                    
                    // Overdue Tasks
                    if !cachedOverdueTasks.isEmpty {
                        overdueSection
                    }
                }
                .padding(.horizontal, isSmallPhone ? AppSpacing.sm : AppSpacing.md)
                .padding(.vertical, isSmallPhone ? AppSpacing.sm : AppSpacing.md)
            }
            .background(
                LinearGradient(
                    colors: [AppColors.background, AppColors.background.opacity(0.95)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .onAppear {
                if tourManager.isActive {
                    scrollToTourStep(using: scrollProxy)
                }
            }
            .sheet(isPresented: $showAddTask, onDismiss: {
                // Refresh caches after adding a task
                triggerCacheRefresh(debounce: true)
                timeBlockManager?.refreshTasks()
            }) {
                AddScheduledTaskSheet(selectedDate: selectedDate)
            }
            .sheet(item: $habitToEdit) { habit in
                HabitEditSheet(habit: habit)
            }
            .confirmationDialog(
                "Delete Habit?",
                isPresented: Binding(
                    get: { habitToDelete != nil },
                    set: { if !$0 { habitToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    if let habit = habitToDelete {
                        modelContext.delete(habit)
                        try? modelContext.save()
                        triggerCacheRefresh(debounce: true)
                    }
                    habitToDelete = nil
                }
                Button("Cancel", role: .cancel) { habitToDelete = nil }
            } message: {
                Text("This will permanently delete the habit and its history.")
            }
            .onChange(of: selectedDate) { _, _ in
                triggerCacheRefresh()
            }
            .onChange(of: allTasks.count) { _, _ in
                triggerCacheRefresh(debounce: true)
            }
            .onChange(of: allHabits.count) { _, _ in
                triggerCacheRefresh(debounce: true)
            }
            .onChange(of: selectedContextFilter) { _, _ in
                triggerCacheRefresh(debounce: true)
            }
            .onChange(of: selectedPriorityFilter) { _, _ in
                triggerCacheRefresh(debounce: true)
            }
            .onChange(of: showCompletedTasks) { _, _ in
                triggerCacheRefresh(debounce: true)
            }
            .onChange(of: tourManager.currentIndex) { _, _ in
                scrollToTourStep(using: scrollProxy)
            }
            .onChange(of: tourManager.isActive) { _, isActive in
                if isActive {
                    scrollToTourStep(using: scrollProxy)
                }
            }
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(greeting)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Text(formattedDate)
                        .font(AppTypography.title)
                        .fontWeight(.bold)
                        .foregroundStyle(AppColors.textPrimary)
                }
                
                Spacer()
            }
            
            // Date navigation, right aligned
            HStack(spacing: AppSpacing.sm) {
                Button {
                    withAnimation { selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(AppTypography.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(AppColors.surface.opacity(0.2)))
                }
                .buttonStyle(.plain)
                
                Button {
                    withAnimation { selectedDate = Date() }
                } label: {
                    Text("Today")
                        .font(AppTypography.caption).fontWeight(.medium)
                        .foregroundStyle(Calendar.current.isDateInToday(selectedDate) ? AppColors.textTertiary : AppColors.careerAccent)
                }
                .buttonStyle(.plain)
                .disabled(Calendar.current.isDateInToday(selectedDate))
                
                Button {
                    withAnimation { selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(AppTypography.subheadline).fontWeight(.medium)
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(AppColors.surface.opacity(0.2)))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            
            // Week strip
            weekStrip
        }
    }
    
    private var weekStrip: some View {
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate))!
        
        return HStack(spacing: 2) {
            ForEach(0..<7, id: \.self) { dayOffset in
                let date = calendar.date(byAdding: .day, value: dayOffset, to: weekStart)!
                let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                let isToday = calendar.isDateInToday(date)
                let hasEvents = hasEventsOn(dayOffset: dayOffset)  // Use cached data
                
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        selectedDate = date
                    }
                } label: {
                    VStack(spacing: 3) {
                        Text(dayLabel(for: date))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(isSelected ? .white : AppColors.textTertiary)
                        
                        Text("\(calendar.component(.day, from: date))")
                            .font(.system(size: 15, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? .white : (isToday ? AppColors.careerAccent : AppColors.textPrimary))
                        
                        // Event indicator
                        Circle()
                            .fill(hasEvents ? (isSelected ? .white : AppColors.careerAccent) : Color.clear)
                            .frame(width: 4, height: 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(isSelected ? AppColors.careerAccent : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - Quick Stats
    
    private var quickStatsSection: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: AppSpacing.md) {
                quickStatsContent
            }
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: AppSpacing.md)], spacing: AppSpacing.md) {
                quickStatsContent
            }
        }
    }

    private var quickStatsContent: some View {
        Group {
            // Tasks progress
            quickStatCard(
                icon: "checkmark.circle",
                value: "\(todaysTasks.filter { $0.isCompleted ?? false }.count)/\(todaysTasks.count)",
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
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)
                .frame(height: 24)
            
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(AppColors.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 80)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(0.1))
        )
    }
    
    private var energyCard: some View {
        VStack(spacing: 4) {
            HStack(spacing: 2) {
                ForEach(1...5, id: \.self) { level in
                    Image(systemName: level <= energyLevel ? "bolt.fill" : "bolt")
                        .font(.system(size: 11))
                        .foregroundStyle(level <= energyLevel ? .yellow : AppColors.textTertiary)
                        .onTapGesture {
                            withAnimation { energyLevel = level }
                            HapticsManager.shared.play(.selection)
                        }
                }
            }
            .frame(height: 24)
            
            Text(energyLabel)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text("Energy")
                .font(.system(size: 11))
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 80)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(Color.yellow.opacity(0.1))
        )
    }
    
    // MARK: - Schedule Section
    
    private var scheduleHeaderRow: some View {
        Group {
            if isSmallPhone {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text("Schedule")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)

                        if !filteredTasks.isEmpty {
                            Text("\(filteredTasks.count)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(AppColors.textTertiary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule()
                                        .fill(colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.06))
                                )
                        }

                        Spacer()
                    }

                    HStack(spacing: 6) {
                        viewModeToggle
                        filterMenuButton
                        addTaskButtonCompact
                        Spacer(minLength: 0)
                    }
                }
            } else {
                HStack(spacing: 12) {
                    // Title with count
                    HStack(spacing: 8) {
                        Text("Schedule")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)

                        if !filteredTasks.isEmpty {
                            Text("\(filteredTasks.count)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(AppColors.textTertiary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule()
                                        .fill(colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.06))
                                )
                        }
                    }

                    Spacer()

                    // Controls - grouped together
                    HStack(spacing: 8) {
                        viewModeToggle
                        filterMenuButton
                        addTaskButtonCompact
                    }
                }
            }
        }
    }
    
    private var addTaskButtonCompact: some View {
        Button {
            showAddTask = true
            HapticsManager.shared.play(.buttonTap)
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(AppColors.careerAccent)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Filter UI
    
    private var filterMenuButton: some View {
        Menu {
            // Context filters
            Section("Context") {
                ForEach(ContextTag.allCases, id: \.self) { tag in
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            if selectedContextFilter == tag {
                                selectedContextFilter = nil
                            } else {
                                selectedContextFilter = tag
                            }
                        }
                    } label: {
                        Label {
                            Text(tag.rawValue)
                        } icon: {
                            Image(systemName: tag.icon)
                        }
                        if selectedContextFilter == tag {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
            
            // Priority filters
            Section("Priority") {
                ForEach(Priority.allCases, id: \.self) { priority in
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            if selectedPriorityFilter == priority {
                                selectedPriorityFilter = nil
                            } else {
                                selectedPriorityFilter = priority
                            }
                        }
                    } label: {
                        HStack {
                            Circle()
                                .fill(priority.color)
                                .frame(width: 8, height: 8)
                            Text(priority.rawValue)
                        }
                        if selectedPriorityFilter == priority {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
            
            Divider()
            
            // Show completed toggle
            Button {
                withAnimation(.spring(response: 0.3)) {
                    showCompletedTasks.toggle()
                }
            } label: {
                Label(showCompletedTasks ? "Hide Completed" : "Show Completed", 
                      systemImage: showCompletedTasks ? "eye.slash" : "eye")
            }
            
            // Clear filters
            if hasActiveFilter {
                Button(role: .destructive) {
                    withAnimation(.spring(response: 0.3)) {
                        selectedContextFilter = nil
                        selectedPriorityFilter = nil
                        showCompletedTasks = false
                    }
                } label: {
                    Label("Clear Filters", systemImage: "xmark.circle")
                }
            }
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(hasActiveFilter ? AppColors.careerAccent : AppColors.textSecondary)
                    .frame(width: 32, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(hasActiveFilter 
                                ? AppColors.careerAccent.opacity(0.15)
                                : (colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                            )
                    )
                    .contentShape(Rectangle())
                
                if hasActiveFilter {
                    Circle()
                        .fill(AppColors.careerAccent)
                        .frame(width: 6, height: 6)
                        .offset(x: 2, y: -2)
                }
            }
        }
    }
    
    private var filterChipsRow: some View {
        Group {
            if hasActiveFilter {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        // Active context filter chip
                        if let context = selectedContextFilter {
                            filterChip(
                                label: context.rawValue,
                                icon: context.icon,
                                color: context.color
                            ) {
                                withAnimation(.spring(response: 0.3)) {
                                    selectedContextFilter = nil
                                }
                            }
                        }
                        
                        // Active priority filter chip
                        if let priority = selectedPriorityFilter {
                            filterChip(
                                label: priority.rawValue,
                                icon: nil,
                                color: priority.color
                            ) {
                                withAnimation(.spring(response: 0.3)) {
                                    selectedPriorityFilter = nil
                                }
                            }
                        }
                        
                        // Show completed chip
                        if showCompletedTasks {
                            filterChip(
                                label: "Showing Completed",
                                icon: "checkmark.circle",
                                color: AppColors.success
                            ) {
                                withAnimation(.spring(response: 0.3)) {
                                    showCompletedTasks = false
                                }
                            }
                        }
                        
                        // Clear all button
                        Button {
                            withAnimation(.spring(response: 0.3)) {
                                selectedContextFilter = nil
                                selectedPriorityFilter = nil
                                showCompletedTasks = false
                            }
                        } label: {
                            Text("Clear all")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(AppColors.error)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
    
    private func filterChip(label: String, icon: String?, color: Color, onRemove: @escaping () -> Void) -> some View {
        HStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 11))
            }
            Text(label)
                .font(.system(size: 12, weight: .medium))
            
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(color.opacity(0.15))
        )
        .overlay(
            Capsule()
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
    
    private var viewModeToggle: some View {
        HStack(spacing: 0) {
            toggleButton(icon: "list.bullet", isActive: !showTimelineView) {
                showTimelineView = false
            }
            toggleButton(icon: "calendar.day.timeline.left", isActive: showTimelineView) {
                showTimelineView = true
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
        )
        .fixedSize()
    }
    
    private func toggleButton(icon: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button {
            HapticsManager.shared.play(.selection)
            
            // Defer state change to allow gesture to complete
            DispatchQueue.main.async {
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    action()
                }
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isActive ? Color.white : AppColors.textSecondary)
                .frame(width: 32, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isActive ? AppColors.careerAccent : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private var addTaskButton: some View {
        Button {
            showAddTask = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .semibold))
                Text("Add")
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(AppColors.careerAccent)
            )
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private var scheduleContentView: some View {
        if showTimelineView {
            timelineContent
        } else {
            listContent
        }
    }
    
    @ViewBuilder
    private var listContent: some View {
        if !hasScheduleTasks {
            if hasActiveFilter && !todaysTasks.isEmpty {
                // No tasks match the filter
                noFilterResultsView
            } else {
                emptyScheduleView
            }
        } else {
            VStack(spacing: AppSpacing.sm) {
                if !filteredTasks.isEmpty {
                    ForEach(filteredTasks) { task in
                        ScheduleTaskRow(task: task) {
                            selectedTaskItem = SelectedTaskItem(task: task)
                        }
                    }
                }

                if !unscheduledTasks.isEmpty {
                    if !filteredTasks.isEmpty {
                        Divider()
                            .padding(.vertical, AppSpacing.xs)
                    }

                    unscheduledListSection
                }
            }
        }
    }

    private var unscheduledListSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack(spacing: 6) {
                Text("Unscheduled")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)

                Text("\(unscheduledTasks.count)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.06))
                    )

                Spacer()
            }

            ForEach(unscheduledTasks) { task in
                ScheduleTaskRow(task: task) {
                    selectedTaskItem = SelectedTaskItem(task: task)
                }
            }
        }
    }
    
    private var noFilterResultsView: some View {
        VStack(spacing: 12) {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .font(.system(size: 32))
                .foregroundStyle(AppColors.textTertiary)
            
            Text("No tasks match filters")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            Button {
                withAnimation(.spring(response: 0.3)) {
                    selectedContextFilter = nil
                    selectedPriorityFilter = nil
                    showCompletedTasks = false
                }
            } label: {
                Text("Clear Filters")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.careerAccent)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
    
    private var scheduleSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            scheduleHeaderRow
            filterChipsRow
            scheduleContentView
        }
        .padding(isSmallPhone ? AppSpacing.md : AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.22)
                    : Color.white  // Fully opaque
                )
                .shadow(
                    color: colorScheme == .dark 
                        ? Color.black.opacity(0.4)
                        : Color.black.opacity(0.06),
                    radius: 12, x: 0, y: 4
                )
        )
        .tourAnchor(AppTourAnchors.todaySchedule)
        .id(AppTourAnchors.todaySchedule)
        .onAppear {
            if timeBlockManager == nil {
                timeBlockManager = TimeBlockManager(modelContext: modelContext, selectedDate: selectedDate)
            }
        }
        .onChange(of: selectedDate) { _, newDate in
            timeBlockManager?.updateDate(newDate)
        }
        .onChange(of: showTimelineView) { _, isTimeline in
            if isTimeline {
                DispatchQueue.main.async {
                    timeBlockManager?.refreshTasks()
                }
            }
        }
        .sheet(item: $selectedTaskItem, onDismiss: {
            // Refresh tasks after editing
            timeBlockManager?.refreshTasks()
        }) { item in
            SimpleTaskEditSheet(task: item.task, selectedDate: selectedDate)
        }
    }
    
    // Helper struct for sheet item binding
    struct SelectedTaskItem: Identifiable {
        let id = UUID()
        let task: ProjectTask
    }
    
    @ViewBuilder
    private var timelineContent: some View {
        VStack(spacing: AppSpacing.md) {
            // Show all relevant tasks (today's scheduled + unscheduled)
            SimpleTimelineView(
                tasks: timelineTasks,
                selectedDate: selectedDate,
                onTaskTap: { task in
                    selectedTaskItem = SelectedTaskItem(task: task)
                }
            )
            .frame(minHeight: 450)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark 
                        ? Color.black.opacity(0.15)
                        : Color.gray.opacity(0.03)
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md))
        }
    }

    private func scrollToTourStep(using proxy: ScrollViewProxy) {
        guard tourManager.isActive, let step = tourManager.currentStep, step.tab == .today else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                proxy.scrollTo(step.anchorID, anchor: .center)
            }
        }
    }
    
    private func unscheduledTasksSection(manager: TimeBlockManager) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text("Unscheduled")
                    .font(AppTypography.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                
                Text("(\(manager.unscheduledTasks.count))")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
                
                Spacer()
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    ForEach(manager.unscheduledTasks.prefix(5)) { task in
                        UnscheduledTaskCard(
                            task: task,
                            onSchedule: {
                                manager.quickSchedule(task)
                            },
                            onTap: {
                                selectedTaskItem = SelectedTaskItem(task: task)
                            }
                        )
                        .frame(width: 200)
                    }
                }
            }
        }
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.1)
                    : Color.gray.opacity(0.05)
                )
        )
    }
    
    private var emptyScheduleView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "calendar.badge.plus")
                .font(AppTypography.largeTitle)
                .foregroundStyle(AppColors.textTertiary)
            
            Text("No tasks scheduled")
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.textSecondary)
            
            Button {
                showAddTask = true
            } label: {
                Text("Schedule Task")
                    .font(AppTypography.footnote).fontWeight(.medium)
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
            // Header with progress
            HStack(alignment: .center, spacing: AppSpacing.sm) {
                Text("Daily Habits")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                // Progress indicator - cleaner design
                HStack(spacing: 6) {
                    Text("\(completedHabitsCount)/\(todaysHabits.count)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppColors.success)
                    
                    // Circular progress
                    ZStack {
                        Circle()
                            .stroke(
                                colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.08),
                                lineWidth: 3
                            )
                        
                        Circle()
                            .trim(from: 0, to: todaysHabits.isEmpty ? 0 : Double(completedHabitsCount) / Double(todaysHabits.count))
                            .stroke(AppColors.success, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 24, height: 24)
                }
            }
            
            if todaysHabits.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "repeat.circle")
                            .font(.system(size: 28))
                            .foregroundStyle(AppColors.textTertiary)
                        Text("No habits for today")
                            .font(.system(size: 14))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    .padding(.vertical, AppSpacing.lg)
                    Spacer()
                }
            } else {
                VStack(spacing: 2) {
                    ForEach(todaysHabits) { habit in
                        TodayHabitRow(
                            habit: habit,
                            onEdit: { habitToEdit = habit },
                            onDelete: { habitToDelete = habit },
                            onChange: { triggerCacheRefresh(debounce: true) }
                        )
                    }
                }
            }
        }
        .padding(isSmallPhone ? AppSpacing.sm : AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.22)
                    : Color.white  // Fully opaque
                )
                .shadow(
                    color: colorScheme == .dark 
                        ? Color.black.opacity(0.4)
                        : Color.black.opacity(0.06),
                    radius: 12, x: 0, y: 4
                )
        )
    }
    
    // MARK: - Overdue Section
    
    private var overdueSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(AppColors.error)
                
                Text("Overdue")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.error)
                
                Spacer()
                
                Text("\(overdueTasks.count) tasks")
                    .font(AppTypography.caption)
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
        TodayViewFormatters.dateFormatter.string(from: selectedDate)
    }
    
    private func dayLabel(for date: Date) -> String {
        String(TodayViewFormatters.dayFormatter.string(from: date).prefix(3)).uppercased()
    }
    
    // Uses cached week event data instead of iterating all tasks
    private func hasEventsOn(dayOffset: Int) -> Bool {
        cachedWeekEventDays.contains(dayOffset)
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
private struct TaskSnapshot {
    let id: UUID
    let scheduledDate: Date?
    let scheduledStartTime: Date?
    let dueDate: Date?
    let isCompleted: Bool
    let contextTagRaw: String
    let priorityRaw: String
}

private struct HabitSnapshot {
    let id: UUID
    let isActive: Bool
    let frequencyRaw: String
}

struct ScheduleTaskRow: View {
    let task: ProjectTask
    var onTap: (() -> Void)? = nil
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    private var hasTime: Bool {
        task.scheduledStartTime != nil
    }
    
    var body: some View {
        HStack(alignment: .center, spacing: AppSpacing.sm) {
            // Time column - only show if task has scheduled time
            if hasTime {
                VStack(alignment: .trailing, spacing: 2) {
                    if let start = task.scheduledStartTime {
                        Text(start, style: .time)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    
                    if let duration = task.scheduledDuration {
                        let minutes = Int(duration / 60)
                        Text("\(minutes)m")
                            .font(.system(size: 11))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                .frame(width: 55, alignment: .trailing)
            }
            
            // Timeline dot
            Circle()
                .fill((task.isCompleted ?? false) ? AppColors.success : priorityColor)
                .frame(width: 8, height: 8)
            
            // Task content card - tappable
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(task.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle((task.isCompleted ?? false) ? AppColors.textTertiary : AppColors.textPrimary)
                        .strikethrough(task.isCompleted ?? false)
                        .lineLimit(1)
                    
                if let project = task.project {
                        HStack(spacing: 6) {
                            Text(project.title)
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.textTertiary)
                                .lineLimit(1)
                            
                            if task.isCompleted == false, task.trajectoryStatus != .unknown {
                                Text(task.trajectoryStatus.rawValue)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(task.trajectoryStatus.color)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        Capsule()
                                            .fill(task.trajectoryStatus.color.opacity(colorScheme == .dark ? 0.15 : 0.1))
                                    )
                            }
                        }
                }
                }
                
                Spacer(minLength: 8)
                
                // Complete button
                Button {
                    toggleComplete()
                } label: {
                    Image(systemName: (task.isCompleted ?? false) ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22))
                        .foregroundStyle((task.isCompleted ?? false) 
                            ? AppColors.success 
                            : (colorScheme == .dark ? AppColors.textTertiary : Color.gray.opacity(0.4))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark 
                        ? ((task.isCompleted ?? false) 
                            ? AppColors.success.opacity(0.12) 
                            : Color.white.opacity(0.06))
                        : ((task.isCompleted ?? false) 
                            ? AppColors.success.opacity(0.08) 
                            : Color.white)
                    )
                    .shadow(
                        color: colorScheme == .dark 
                            ? Color.black.opacity(0.3) 
                            : Color.black.opacity(0.06),
                        radius: 6, x: 0, y: 2
                    )
            )
            .contentShape(Rectangle())
            .gesture(
                TapGesture().onEnded {
                    onTap?()
                },
                including: .gesture
            )
        }
        .padding(.vertical, 2)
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
        withAnimation(.spring(response: 0.3)) {
            task.isCompleted = !(task.isCompleted ?? false)
            task.completedAt = (task.isCompleted ?? false) ? Date() : nil
            try? modelContext.save()
        }
        
        // Play haptic feedback
        if task.isCompleted == true {
            HapticsManager.shared.play(.taskComplete)
        } else {
            HapticsManager.shared.play(.selection)
        }
    }
}

// MARK: - Today Habit Row

struct TodayHabitRow: View {
    let habit: Habit
    var onEdit: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil
    var onChange: (() -> Void)? = nil
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(spacing: 12) {
            // Habit icon
            Image(systemName: habit.displayIcon)
                .font(.system(size: 18))
                .foregroundStyle(AppColors.healthAccent)
                .frame(width: 28, height: 28)
            
            // Info
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(habit.isCompletedToday ? AppColors.textTertiary : AppColors.textPrimary)
                    .strikethrough(habit.isCompletedToday)
                    .lineLimit(1)
                
                if habit.currentStreak > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10))
                        Text("\(habit.currentStreak) day streak")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(.orange)
                }
            }
            
            Spacer(minLength: 8)
            
            // Complete button
            Button {
                toggleHabitCompletion()
            } label: {
                Image(systemName: habit.isCompletedToday ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundStyle(habit.isCompletedToday 
                        ? AppColors.success 
                        : (colorScheme == .dark ? AppColors.textTertiary : Color.gray.opacity(0.4))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(habit.isCompletedToday 
                    ? AppColors.success.opacity(0.1) 
                    : (colorScheme == .dark ? Color.white.opacity(0.03) : Color.gray.opacity(0.03))
                )
        )
        .contextMenu {
            if let onEdit {
                Button {
                    onEdit()
                } label: {
                    Label("Edit Habit", systemImage: "pencil")
                }
            }
            if let onDelete {
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Delete Habit", systemImage: "trash")
                }
            }
        }
    }
    
    private func toggleHabitCompletion() {
        let wasCompleted = habit.isCompletedToday
        
        // Play haptic IMMEDIATELY (before any DB work)
        if wasCompleted {
            HapticsManager.shared.play(.selection)
        } else {
            HapticsManager.shared.play(.habitComplete)
        }
        
        let repository = HabitRepository(modelContext: modelContext)
        if wasCompleted {
            try? repository.removeCompletion(for: habit)
        } else {
            try? repository.logCompletion(for: habit)
        }
        onChange?()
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
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.error)
            }
            .buttonStyle(.plain)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                if let due = task.dueDate {
                    Text("Due \(due, style: .relative) ago")
                        .font(AppTypography.caption2)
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
    var presetDomain: Domain? = nil
    var presetProject: Project? = nil
    var lockAssignments: Bool = false
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]
    @Query private var domains: [Domain]
    
    @State private var title = ""
    @State private var selectedProject: Project?
    @State private var selectedDomain: Domain?
    @State private var priority: Priority = .medium
    @State private var contextTag: ContextTag = .shallow
    @State private var hasTime = true
    @State private var hasDeadline = false
    @State private var deadline = Date().addingTimeInterval(7 * 24 * 60 * 60)
    @State private var showDeadlinePicker = false
    @State private var startTime = Date()
    @State private var duration = 30
    @State private var recurrence: TaskRecurrence = .none
    @State private var targetCount = 1
    @FocusState private var isTitleFocused: Bool
    
    private var availableProjects: [Project] {
        if let domain = selectedDomain {
            return projects.filter { $0.domain?.id == domain.id }
        }
        return Array(projects)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("What needs to be done?", text: $title)
                        .focused($isTitleFocused)
                    
                    if lockAssignments {
                        if let domain = selectedDomain {
                            Label(domain.name, systemImage: "folder")
                                .foregroundStyle(AppColors.textSecondary)
                        }
                        if let project = selectedProject {
                            Label(project.title, systemImage: "tray.full")
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    } else {
                        Picker("Domain", selection: $selectedDomain) {
                            Text("No Domain").tag(nil as Domain?)
                            ForEach(domains) { domain in
                                Text(domain.name).tag(domain as Domain?)
                            }
                        }
                        
                        Picker("Project", selection: $selectedProject) {
                            Text("No Project").tag(nil as Project?)
                            ForEach(availableProjects) { project in
                                Text(project.title).tag(project as Project?)
                            }
                        }
                    }
                    
                    Picker("Priority", selection: $priority) {
                        ForEach([Priority.low, .medium, .high, .critical], id: \.self) { p in
                            Text(p.rawValue).tag(p)
                        }
                    }
                    
                    Picker("Context", selection: $contextTag) {
                        ForEach(ContextTag.allCases, id: \.self) { tag in
                            Label(tag.rawValue, systemImage: tag.icon).tag(tag)
                        }
                    }
                }
                
                Section("Recurrence") {
                    Picker("Repeats", selection: $recurrence) {
                        ForEach(TaskRecurrence.allCases, id: \.self) { recur in
                            Text(recur.rawValue).tag(recur)
                        }
                    }
                    if recurrence != .none {
                        Stepper("Target: \(targetCount) per \(recurrence == .daily ? "day" : "week")", value: $targetCount, in: 1...10)
                    }
                }
                
                Section("Schedule") {
                    Toggle("Set Time", isOn: $hasTime)
                    
                    if hasTime {
                        DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)
                        
                        Stepper("Duration: \(duration) min", value: $duration, in: 5...480, step: 5)
                    }
                }
                
                Section("Deadline") {
                    HStack {
                        Text("Has Deadline")
                        Spacer()
                        Toggle("", isOn: $hasDeadline)
                            .labelsHidden()
                    }
                    
                    if hasDeadline {
                        Button {
                            showDeadlinePicker = true
                        } label: {
                            HStack {
                                Text(deadlineSummary)
                                    .foregroundStyle(AppColors.textPrimary)
                                Spacer()
                                Text(deadlineRelative)
                                    .foregroundStyle(AppColors.textTertiary)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppColors.textTertiary)
                            }
                        }
                        .buttonStyle(.plain)
                        .sheet(isPresented: $showDeadlinePicker) {
                            DeadlinePickerSheet(title: "Deadline", selection: $deadline)
                        }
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
            .onAppear {
                // Auto-focus the title field so keyboard appears with the sheet
                // This makes the keyboard appear as part of sheet animation
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    isTitleFocused = true
                }
                
            // Pre-fill domain/project when provided
            if let presetProject {
                selectedProject = presetProject
                selectedDomain = presetProject.domain
            }
            if let presetDomain {
                selectedDomain = presetDomain
            } else if let existing = selectedProject?.domain {
                selectedDomain = existing
            }
            if let due = presetProject?.deadline {
                hasDeadline = true
                deadline = due
            } else if let due = selectedProject?.deadline {
                hasDeadline = true
                deadline = due
            }
        }
        .onChange(of: selectedDomain) { _, newDomain in
            if let project = selectedProject, let domainId = newDomain?.id, project.domain?.id != domainId {
                selectedProject = nil
            }
        }
        .onChange(of: selectedProject) { _, newProject in
            if let projDomain = newProject?.domain {
                selectedDomain = projDomain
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
        task.estimatedMinutes = duration
        task.recurrence = recurrence
        task.targetCountPerPeriod = targetCount
        task.contextTag = contextTag
        task.dueDate = hasDeadline ? deadline : nil
        // Insert into context BEFORE setting relationships to avoid inverse-relationship faults
        modelContext.insert(task)
        task.project = selectedProject
        if let projectDomain = selectedProject?.domain {
            task.domain = projectDomain
        } else {
            task.domain = selectedDomain
        }
        try? modelContext.save()
        dismiss()
    }

    private var deadlineSummary: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: deadline)
    }
    
    private var deadlineRelative: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.year, .month, .weekOfMonth, .day, .hour]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        let interval = deadline.timeIntervalSince(Date())
        if interval <= 0 {
            return "Due now"
        }
        return "In \(formatter.string(from: interval) ?? "0d")"
    }
}

private struct DeadlinePickerSheet: View {
    let title: String
    @Binding var selection: Date
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Button("Done") { dismiss() }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.careerAccent)
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.top, AppSpacing.md)
            
            Divider()
                .overlay(AppColors.borderSubtle.opacity(0.6))
            
            DatePicker(
                "",
                selection: $selection,
                displayedComponents: [.date, .hourAndMinute]
            )
            .labelsHidden()
            .datePickerStyle(.graphical)
            .padding(AppSpacing.md)
            
            Spacer()
        }
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.8) : Color.white)
        )
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}

#Preview {
    TodayView()
        .modelContainer(SampleDataProvider.previewContainer)
        .environmentObject(AppTourManager())
}
