import SwiftUI
import SwiftData

struct DomainDetailView: View {
    let domain: Domain
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#endif
    @Namespace private var taskFilterNamespace
    @State private var selectedTab: DomainTab = .projects
    
    private var initialTab: DomainTab {
        domain.type == .academic ? .overview : .projects
    }
    @State private var showAddProject = false
    @State private var showAddHabit = false
    @State private var showAddTask = false
    @State private var showEditDomain = false
    @State private var showLogMetric = false
    @State private var showMetricHistory = false
    @State private var selectedTaskItem: SelectedTaskItem?
    @State private var projectToEdit: Project?
    @State private var showProgressInfo = false
    @State private var taskToDelete: ProjectTask?
    @StateObject private var focusManager = FocusSessionManager.shared
    @State private var showFocusSession = false
    @State private var taskFilter: TaskFilter = .all
    
    // Delete state
    @State private var projectToDelete: Project?
    @State private var habitToDelete: Habit?
    
    enum DomainTab: String, CaseIterable {
        case overview = "Overview"
        case projects = "Projects"
        case habits = "Habits"
        case tasks = "Tasks"
        
        var icon: String {
            switch self {
            case .overview: return "chart.bar"
            case .projects: return "folder"
            case .habits: return "repeat.circle"
            case .tasks: return "checkmark.circle"
            }
        }
        
        static func tabs(for domain: Domain) -> [DomainTab] {
            switch domain.type {
            case .academic, .fitness, .creative, .career, .mastery:
                return [.overview, .projects, .habits, .tasks]
            default:
                return [.projects, .habits, .tasks]
            }
        }
    }

    enum TaskFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case domain = "Domain"
        case project = "Projects"

        var id: String { rawValue }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                domainHeader
                tabBar
                tabContent
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(domainBackground)
        .navigationTitle(domain.name)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    showEditDomain = true
                } label: {
                    Image(systemName: "pencil")
                }
                if selectedTab != .overview {
                    Button {
                        switch selectedTab {
                        case .overview: break
                        case .projects: showAddProject = true
                        case .habits: showAddHabit = true
                        case .tasks: showAddTask = true
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showAddProject) {
            DomainAddProjectSheet(domain: domain)
        }
        .sheet(isPresented: $showAddHabit) {
            DomainAddHabitSheet(domain: domain)
        }
        .sheet(isPresented: $showAddTask) {
            AddScheduledTaskSheet(selectedDate: Date(), presetDomain: domain)
        }
        .sheet(isPresented: $showEditDomain) {
            DomainGoalEditSheet(domain: domain)
        }
        .sheet(item: $projectToEdit) { project in
            DomainEditProjectSheet(domain: domain, project: project)
        }
        .sheet(isPresented: $showLogMetric) {
            DomainLogMetricSheet(domain: domain)
        }
        .sheet(isPresented: $showMetricHistory) {
            DomainMetricHistorySheet(domain: domain, showLogMetric: $showLogMetric)
        }
        .sheet(item: $selectedTaskItem, onDismiss: {
            // refresh if needed
        }) { item in
            SimpleTaskEditSheet(task: item.task, selectedDate: item.task.scheduledDate ?? Date())
        }
        .sheet(isPresented: $showFocusSession) {
            FocusSessionView(manager: focusManager)
        }
        .alert("Domain Progress", isPresented: $showProgressInfo) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(progressInfoMessage)
        }
        .onAppear {
            if (domain.type == .academic || domain.type == .fitness || domain.type == .creative || domain.type == .career || domain.type == .mastery) && selectedTab == .projects {
                selectedTab = .overview
            }
            if (domain.successMetric ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || domain.targetValue == nil {
                showEditDomain = true
            }
        }
    }
    
    // MARK: - Background
    
    private var domainBackground: some View {
        ZStack(alignment: .top) {
            AppColors.background
                .ignoresSafeArea()
            
            Rectangle()
                .fill(domain.type.gradient)
                .opacity(colorScheme == .dark ? 0.32 : 0.24)
                .blur(radius: 90)
                .frame(height: 380)
                .offset(y: -140)
                .ignoresSafeArea()
            
            Circle()
                .fill(domain.type.accentColor.opacity(colorScheme == .dark ? 0.2 : 0.16))
                .frame(width: 320, height: 320)
                .blur(radius: 120)
                .offset(x: -120, y: -180)
                .blendMode(.screen)
                .ignoresSafeArea()
        }
    }
    
    // MARK: - Header
    
    private var domainHeader: some View {
        let isFocusActiveDomain = isFocusActiveDomain()
        return VStack(spacing: AppSpacing.lg) {
            HStack(spacing: AppSpacing.lg) {
                Circle()
                    .fill(domain.type.gradient)
                    .frame(width: 64, height: 64)
                    .overlay(
                        Circle().strokeBorder(.white.opacity(0.2), lineWidth: 1)
                    )
                    .overlay(
                        Image(systemName: domain.displayIcon)
                            .font(.system(size: 28))
                            .foregroundStyle(.white)
                    )
                    .shadow(color: domain.type.accentColor.opacity(0.25), radius: 10, x: 0, y: 6)
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(domain.type.rawValue.capitalized)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(domain.type.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(domain.type.accentColor.opacity(0.15))
                        )
                    
                    Text(domain.displaySuccessMetric)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    HStack(spacing: 8) {
                        Text("\(formattedValue(domain.latestMetricValue))/\(formattedValue(domain.targetValue))")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                    }
                    
                    if let changeText = latestChangeText {
                        HStack(spacing: 6) {
                            Image(systemName: changePrefixSymbol)
                                .font(AppTypography.caption2)
                            Text(changeText)
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(changeColor.opacity(0.9))
                    }
                    
                    HStack(spacing: 8) {
                        miniPillButton(title: "Log", icon: "plus.circle.fill", filled: true) {
                            showLogMetric = true
                        }
                        miniPillButton(title: "Trend", icon: "chart.line.uptrend.xyaxis", filled: false) {
                            showMetricHistory = true
                        }
                    }
                }
                
                Spacer()
                
                ZStack {
                    Circle()
                        .stroke(AppColors.borderSubtle, lineWidth: 6)
                        .frame(width: 70, height: 70)
                    
                    if hasProgressData {
                        Circle()
                            .trim(from: 0, to: domain.progress)
                            .stroke(
                                domain.type.accentColor,
                                style: StrokeStyle(lineWidth: 6, lineCap: .round)
                            )
                            .frame(width: 70, height: 70)
                            .rotationEffect(.degrees(-90))
                    } else {
                        Circle()
                            .stroke(AppColors.borderSubtle.opacity(0.5), lineWidth: 6)
                            .frame(width: 70, height: 70)
                    }
                    
                    if hasProgressData {
                        VStack(spacing: 0) {
                            Text(progressPercentText)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(AppColors.textPrimary)
                            Text(progressSubtext)
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .frame(width: 72)
                        }
                    } else {
                        Text("N/A")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(AppColors.textTertiary.opacity(0.8))
                    }
                }
                .onTapGesture {
                    showProgressInfo = true
                }
            }
            
            HStack(spacing: 0) {
                statItem(
                    value: "\(domainProjects.count)",
                    label: "Projects",
                    icon: "folder.fill"
                )
                
                Divider()
                    .frame(height: 40)
                    .background(AppColors.borderSubtle)
                
                statItem(
                    value: "\(domainHabits.count)",
                    label: "Habits",
                    icon: "repeat.circle.fill"
                )
            }
            .padding(.vertical, AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark
                        ? AppColors.surface.opacity(0.25)
                        : Color.white.opacity(0.85)
                    )
                    .shadow(
                        color: colorScheme == .dark
                            ? Color.clear
                            : Color.black.opacity(0.04),
                        radius: 4, x: 0, y: 2
                    )
            )
        }
        .padding(AppSpacing.lg)
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(isFocusActiveDomain ? domain.type.accentColor.opacity(0.7) : .clear, lineWidth: 1.5)
        )
        .shadow(
            color: isFocusActiveDomain ? domain.type.accentColor.opacity(0.25) : .clear,
            radius: isFocusActiveDomain ? 16 : 0, x: 0, y: 6
        )
    }

    private func isFocusActiveDomain() -> Bool {
        guard focusManager.isActive, let activeTaskID = focusManager.activeTaskID else { return false }
        return domainTasks.contains { $0.id == activeTaskID }
    }

    private func isProjectFocused(_ project: Project) -> Bool {
        guard focusManager.isActive, let activeTaskID = focusManager.activeTaskID else { return false }
        return project.tasks?.contains { $0.id == activeTaskID } ?? false
    }
    
    private func statItem(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(domain.type.accentColor)
                
                Text(value)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
            }
            
            Text(label)
                .font(AppTypography.footnote)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Tab Bar
    
    private var availableTabs: [DomainTab] {
        DomainTab.tabs(for: domain)
    }
    
    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(availableTabs, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(AppTypography.caption)
                            
                            Text(tab.rawValue)
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundStyle(selectedTab == tab ? domain.type.accentColor : AppColors.textSecondary)
                        
                        Rectangle()
                            .fill(selectedTab == tab ? domain.type.accentColor : Color.clear)
                            .frame(height: 2)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, AppSpacing.lg)
        .background(
            VStack {
                Spacer()
                Rectangle()
                    .fill(AppColors.borderSubtle)
                    .frame(height: 1)
            }
        )
    }
    
    // MARK: - Tab Content
    
    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .overview:
            overviewTab
        case .projects:
            projectsTab
        case .habits:
            habitsTab
        case .tasks:
            tasksTab
        }
    }
    
    // MARK: - Overview Tab
    
    @ViewBuilder
    private var overviewTab: some View {
        switch domain.type {
        case .academic:
            AcademicDashboardView(domain: domain)
        case .fitness:
            FitnessDashboardView(domain: domain)
        case .creative:
            CreativeDashboardView(domain: domain)
        case .career:
            CareerDashboardView(domain: domain)
        case .mastery:
            MasteryDashboardView(domain: domain)
        default:
            Text("Overview coming soon")
                .foregroundStyle(AppColors.textTertiary)
                .padding()
        }
    }
    
    // MARK: - Projects Tab
    
    private var projectsTab: some View {
        VStack(spacing: AppSpacing.md) {
            if domainProjects.isEmpty {
                emptyTabView(
                    icon: "folder.badge.plus",
                    title: "No Projects Yet",
                    subtitle: "Create your first project to start tracking progress"
                )
            } else {
                LazyVGrid(
                    columns: gridColumns,
                    alignment: .leading,
                    spacing: AppSpacing.md
                ) {
                    ForEach(domainProjects) { project in
                        NavigationLink {
                            ProjectDetailView(project: project)
                        } label: {
                            ProjectCard(
                                project: project,
                                accentColor: domain.type.accentColor,
                                isFocusActive: isProjectFocused(project),
                                onDelete: { projectToDelete = project },
                                onEdit: { projectToEdit = project }
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(AppSpacing.lg)
        .sheet(item: $projectToDelete) { project in
            ProjectDeleteOptionsSheet(
                project: project,
                onMoveToDomain: {
                    withAnimation { moveProjectContentsToDomain(project) }
                },
                onDelete: {
                    withAnimation { deleteProjectAndChildren(project) }
                }
            )
        }
    }
    
    // MARK: - Habits Tab
    
    private var habitsTab: some View {
        VStack(spacing: AppSpacing.md) {
            if domainHabits.isEmpty {
                emptyTabView(
                    icon: "repeat.circle",
                    title: "No Habits Yet",
                    subtitle: "Create habits to build consistent routines"
                )
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(domainHabits) { habit in
                        HabitRow(
                            habit: habit,
                            accentColor: domain.type.accentColor,
                            onToggleCompletion: { toggleHabitCompletion(habit) },
                            onDelete: { habitToDelete = habit }
                        )
                    }
                }
            }
        }
        .padding(AppSpacing.lg)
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
                    withAnimation {
                        modelContext.delete(habit)
                        try? modelContext.save()
                    }
                }
                habitToDelete = nil
            }
            Button("Cancel", role: .cancel) {
                habitToDelete = nil
            }
        } message: {
            Text("This will permanently delete the habit and its history.")
        }
    }

    // MARK: - Tasks Tab
    
    private var tasksTab: some View {
        VStack(spacing: AppSpacing.md) {
            if domainTasks.isEmpty {
                emptyTabView(
                    icon: "checkmark.circle",
                    title: "No Tasks Yet",
                    subtitle: "Create tasks for this domain or its projects"
                )
            } else {
                taskFilterBar

                if filteredDomainTasks.isEmpty {
                    emptyTabView(
                        icon: "line.3.horizontal.decrease.circle",
                        title: "No Tasks in This Filter",
                        subtitle: "Try a different filter to see other tasks"
                    )
                } else {
                ResponsiveTaskList(
                    tasks: filteredDomainTasks,
                    accentColor: domain.type.accentColor,
                    activeTaskID: focusManager.activeTaskID,
                    isFocusRunning: focusManager.isActive,
                    onTap: { task in
                        selectedTaskItem = SelectedTaskItem(task: task)
                    },
                    onDelete: { task in
                        taskToDelete = task
                    },
                    onToggleCompletion: { task in
                        toggleTaskCompletion(task)
                    },
                    onStartFocus: { task in
                        focusManager.setActiveTask(task, modelContext: modelContext)
                        focusManager.sessionType = .focus
                        focusManager.previewDuration(minutes: FocusDurationDefaults.minutes(for: .focus))
                        showFocusSession = true
                    }
                )
                }
            }
        }
        .padding(AppSpacing.lg)
        .confirmationDialog(
            "Delete Task?",
            isPresented: Binding(
                get: { taskToDelete != nil },
                set: { if !$0 { taskToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let task = taskToDelete {
                    withAnimation {
                        modelContext.delete(task)
                        try? modelContext.save()
                    }
                }
                taskToDelete = nil
            }
            Button("Cancel", role: .cancel) {
                taskToDelete = nil
            }
        } message: {
            Text("This will permanently delete the task.")
        }
    }
    
    // MARK: - Empty state
    
    private func emptyTabView(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(AppColors.textTertiary)
            
            VStack(spacing: 4) {
                Text(title)
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text(subtitle)
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    struct SelectedTaskItem: Identifiable {
        let id = UUID()
        let task: ProjectTask
    }
}

private func formattedValue(_ value: Double?) -> String {
    guard let value else { return "0" }
    if value.rounded() == value {
        return String(format: "%.0f", value)
    } else {
        return String(format: "%.1f", value)
    }
}

// MARK: - Progress helpers

private extension DomainDetailView {
    var domainProjects: [Project] {
        domain.projects ?? []
    }
    
    var domainHabits: [Habit] {
        domain.habits ?? []
    }
    
    var hasProgressData: Bool {
        !(domainProjects.isEmpty && domainHabits.isEmpty)
    }
    
    var progressPercentText: String {
        hasProgressData ? "\(Int(domain.progress * 100))%" : ""
    }
    
    var progressSubtext: String {
        hasProgressData ? "of goal" : ""
    }
    
    var projectAverage: Double? {
        guard !domainProjects.isEmpty else { return nil }
        let total = domainProjects.map(\.progress).reduce(0, +)
        return total / Double(domainProjects.count)
    }
    
    var habitAverage: Double? {
        guard !domainHabits.isEmpty else { return nil }
        let total = domainHabits.map(\.completionRate).reduce(0, +)
        return total / Double(domainHabits.count)
    }
    
    var progressInfoMessage: String {
        guard hasProgressData else {
            return "No projects or habits yet, so progress is N/A. Add a project or habit to start tracking."
        }
        
        var lines: [String] = []
        if let projectAverage {
            lines.append("Projects: average \(Int(projectAverage * 100))% across \(domainProjects.count) projects.")
        }
        if let habitAverage {
            lines.append("Habits: average \(Int(habitAverage * 100))% across \(domainHabits.count) habits.")
        }
        
        if let projectAverage, let habitAverage {
            lines.append("Combined progress = (\(Int(projectAverage * 100))% + \(Int(habitAverage * 100))%) / 2 = \(Int(domain.progress * 100))%.")
        } else if let projectAverage {
            lines.append("Progress equals the projects average: \(Int(projectAverage * 100))%.")
        } else if let habitAverage {
            lines.append("Progress equals the habits average: \(Int(habitAverage * 100))%.")
        }
        
        return lines.joined(separator: "\n")
    }
    
    var metricEntries: [DomainMetricEntry] {
        (domain.metricEntries ?? []).sorted { $0.date > $1.date }
    }
    
    var domainTasks: [ProjectTask] {
        let directTasks = domain.tasks ?? []
        let projectTasks = (domain.projects ?? []).flatMap { $0.tasks ?? [] }
        let mergedTasks = directTasks + projectTasks
        let uniqueTasks = Dictionary(grouping: mergedTasks, by: \.id)
            .compactMap { $0.value.first }
        return uniqueTasks.sorted { (a, b) in
            let aDate = a.scheduledDate ?? Date.distantFuture
            let bDate = b.scheduledDate ?? Date.distantFuture
            return aDate < bDate
        }
    }

    var filteredDomainTasks: [ProjectTask] {
        switch taskFilter {
        case .all:
            return domainTasks
        case .domain:
            return domainTasks.filter { $0.project == nil }
        case .project:
            return domainTasks.filter { $0.project != nil }
        }
    }

    @ViewBuilder
    private var taskFilterBar: some View {
        HStack(spacing: 6) {
            ForEach(TaskFilter.allCases) { filter in
                taskFilterButton(filter)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.35) : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(domain.type.accentColor.opacity(colorScheme == .dark ? 0.28 : 0.2), lineWidth: 1)
                )
        )
    }

    private func taskFilterButton(_ filter: TaskFilter) -> some View {
        let isSelected = taskFilter == filter
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                taskFilter = filter
            }
        } label: {
            ZStack {
                if isSelected {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(domain.type.accentColor.opacity(colorScheme == .dark ? 0.32 : 0.2))
                        .matchedGeometryEffect(id: "taskFilterSelection", in: taskFilterNamespace)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(domain.type.accentColor.opacity(0.45), lineWidth: 1)
                        )
                }
                Text(filter.rawValue)
                    .font(AppTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(isSelected ? AppColors.textPrimary : AppColors.textSecondary)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
            }
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private func moveProjectContentsToDomain(_ project: Project) {
        let targetDomain = project.domain
        
        for task in project.tasks ?? [] {
            task.project = nil
            if task.domain == nil {
                task.domain = targetDomain
            }
        }
        
        for habit in project.habits ?? [] {
            habit.project = nil
            if habit.domain == nil {
                habit.domain = targetDomain
            }
        }
        
        modelContext.delete(project)
        try? modelContext.save()
    }
    
    private func deleteProjectAndChildren(_ project: Project) {
        project.isInActiveStack = false
        (project.tasks ?? []).forEach { task in
            modelContext.delete(task)
        }
        (project.habits ?? []).forEach { modelContext.delete($0) }
        modelContext.delete(project)
        try? modelContext.save()
    }

    // Completion helpers
    func toggleTaskCompletion(_ task: ProjectTask) {
        task.isCompleted.toggle()
        if task.isCompleted {
            task.isInActiveStack = false
        }
        task.completedAt = task.isCompleted ? Date() : nil
        try? modelContext.save()
        HapticsManager.shared.play(task.isCompleted ? .taskComplete : .selection)
    }

    func toggleHabitCompletion(_ habit: Habit) {
        let calendar = Calendar.current
        if let completion = (habit.completions ?? []).first(where: { calendar.isDateInToday($0.completedAt) }) {
            modelContext.delete(completion)
            habit.currentStreak = max(0, habit.currentStreak - 1)
        } else {
            let completion = HabitCompletion()
            modelContext.insert(completion)
            completion.habit = habit
            habit.currentStreak += 1
            if habit.currentStreak > habit.bestStreak {
                habit.bestStreak = habit.currentStreak
            }
        }
        try? modelContext.save()
        WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
        HapticsManager.shared.play(.selection)
    }

    // Grid columns tuned per platform to stay centered on iPhone
    var gridColumns: [GridItem] {
        #if os(iOS)
        if horizontalSizeClass == .compact {
            // Single full-width column on iPhone
            return [GridItem(.flexible(minimum: 0), spacing: AppSpacing.md, alignment: .top)]
        } else {
            return [GridItem(.adaptive(minimum: 240, maximum: 340), spacing: AppSpacing.md, alignment: .top)]
        }
        #else
        return [GridItem(.adaptive(minimum: 260, maximum: 360), spacing: AppSpacing.md, alignment: .top)]
        #endif
    }
    
    var latestMetricSubtitle: String {
        if let latest = domain.latestMetricEntry {
            return "Last logged \(formattedDate(latest.date))"
        }
        return "Log to track \((domain.successMetric ?? "").isEmpty ? "progress" : (domain.successMetric ?? "").lowercased()) over time"
    }
    
    var latestChangeText: String? {
        guard let latest = domain.latestMetricEntry, let prior = domain.priorMetricEntry else { return nil }
        let diff = latest.value - prior.value
        let sign = diff > 0 ? "+" : ""
        let direction = diff == 0 ? "no change" : (diff > 0 ? "up" : "down")
        return "\(sign)\(formattedValue(diff)) (\(direction)) vs last"
    }
    
    var changeColor: Color {
        guard let latest = domain.latestMetricEntry, let prior = domain.priorMetricEntry else { return AppColors.textSecondary }
        let diff = latest.value - prior.value
        guard diff != 0 else { return AppColors.textSecondary }
        let isImprovement = domain.isHigherBetter ? diff > 0 : diff < 0
        return isImprovement ? AppColors.success : AppColors.error
    }
    
    var changePrefixSymbol: String {
        guard let latest = domain.latestMetricEntry, let prior = domain.priorMetricEntry else { return "" }
        let diff = latest.value - prior.value
        guard diff != 0 else { return "arrow.right" }
        let isImprovement = domain.isHigherBetter ? diff > 0 : diff < 0
        return isImprovement ? "arrow.up" : "arrow.down"
    }
    
    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
    
}

// MARK: - Small Pill Button

private extension DomainDetailView {
    func miniPillButton(title: String, icon: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(filled ? domain.type.accentColor.opacity(colorScheme == .dark ? 0.25 : 0.2) : domain.type.accentColor.opacity(colorScheme == .dark ? 0.12 : 0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(domain.type.accentColor.opacity(0.45), lineWidth: filled ? 0 : 1)
            )
        }
        .buttonStyle(.plain)
        .foregroundStyle(domain.type.accentColor)
    }
}

// MARK: - Project Card

struct ProjectCard: View {
    let project: Project
    let accentColor: Color
    var isFocusActive: Bool = false
    var onDelete: (() -> Void)? = nil
    var onTap: (() -> Void)? = nil
    var onEdit: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    @State private var pulse = false
    
    var body: some View {
        let taskList = project.tasks ?? []
        let card = VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text(project.status.rawValue)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(statusColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(statusColor.opacity(0.15))
                    )
                
                Spacer()
                
                if let deadline = project.deadline {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(AppTypography.caption2)
                        Text(deadline, style: .date)
                            .font(AppTypography.caption2)
                    }
                    .foregroundStyle(AppColors.textTertiary)
                }

                if onEdit != nil || onDelete != nil {
                    Menu {
                        if let onEdit {
                            Button("Edit") { onEdit() }
                        }
                        if let onDelete {
                            Button("Delete", role: .destructive) { onDelete() }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textTertiary)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(AppColors.surface.opacity(colorScheme == .dark ? 0.35 : 0.12))
                            )
                    }
                    .buttonStyle(.plain)
                    .contentShape(Circle())
                }
            }
            
            Text(project.title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(2)
            
            if !project.details.isEmpty {
                Text(project.details)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(2)
            }
            
            Spacer(minLength: 4)
            
            VStack(spacing: 4) {
                ProgressView(value: project.progress)
                    .tint(accentColor)
                    .frame(height: 8)
                
                HStack {
                    Text("\(Int(project.progress * 100))%")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Spacer()
                    
                    Text("\(taskList.filter { $0.isCompleted }.count)/\(taskList.count) tasks")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
        }
        .padding(AppSpacing.md)
        .elevatedCard(cornerRadius: AppRadius.md, accent: accentColor)
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    isFocusActive ? accentColor.opacity(pulse ? 0.85 : 0.45) : (colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.1)),
                    lineWidth: isFocusActive ? 2.5 : 1
                )
        )
        .contentShape(Rectangle())
        .onAppear {
            if isFocusActive {
                startPulse()
            }
        }
        .onChange(of: isFocusActive) { _, newValue in
            if newValue {
                startPulse()
            } else {
                pulse = false
            }
        }
        
        return Group {
            if let onTap = onTap {
                card.onTapGesture { onTap() }
            } else {
                card
            }
        }
    }

    private func startPulse() {
        pulse = false
        withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
            pulse = true
        }
    }
    
    private var statusColor: Color {
        switch project.status {
        case .planning: return AppColors.textTertiary
        case .inProgress: return AppColors.academicAccent
        case .onHold: return AppColors.warning
        case .completed: return AppColors.success
        case .cancelled: return AppColors.error
        }
    }

}

// MARK: - Responsive Task List/Grid for iPhone/iPad/Mac

private struct ResponsiveTaskList: View {
    let tasks: [ProjectTask]
    let accentColor: Color
    let activeTaskID: UUID?
    let isFocusRunning: Bool
    let onTap: (ProjectTask) -> Void
    var onDelete: ((ProjectTask) -> Void)? = nil
    var onToggleCompletion: ((ProjectTask) -> Void)? = nil
    var onStartFocus: ((ProjectTask) -> Void)? = nil
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    var body: some View {
#if os(iOS)
        LazyVStack(spacing: AppSpacing.sm) {
            ForEach(tasks) { task in
                TaskRow(
                    task: task,
                    accentColor: accentColor,
                    isFocusActive: isActiveTask(task),
                    onToggleCompletion: { onToggleCompletion?(task) },
                    onTap: { onTap(task) },
                    onStartFocus: task.isCompleted ? nil : { onStartFocus?(task) }
                )
                    .contextMenu {
                        if let onDelete {
                            Button(role: .destructive) {
                                onDelete(task)
                            } label: {
                                Label("Delete Task", systemImage: "trash")
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        #else
        LazyVStack(spacing: AppSpacing.sm) {
            ForEach(tasks) { task in
                TaskRow(
                    task: task,
                    accentColor: accentColor,
                    isFocusActive: isActiveTask(task),
                    onToggleCompletion: { onToggleCompletion?(task) },
                    onTap: { onTap(task) },
                    onStartFocus: task.isCompleted ? nil : { onStartFocus?(task) }
                )
                    .contextMenu {
                        if let onDelete {
                            Button(role: .destructive) {
                                onDelete(task)
                            } label: {
                                Label("Delete Task", systemImage: "trash")
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        #endif
    }

    private func isActiveTask(_ task: ProjectTask) -> Bool {
        guard isFocusRunning, let activeTaskID else { return false }
        return task.id == activeTaskID
    }
}

// MARK: - Habit Row

struct HabitRow: View {
    let habit: Habit
    let accentColor: Color
    var onToggleCompletion: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            Button {
                onToggleCompletion?()
            } label: {
                ZStack {
                    Circle()
                        .fill(habit.isCompletedToday
                              ? AppColors.success.opacity(colorScheme == .dark ? 0.25 : 0.18)
                              : (colorScheme == .dark ? AppColors.surface.opacity(0.3) : Color.gray.opacity(0.2)))
                    Circle()
                        .strokeBorder(habit.isCompletedToday ? AppColors.success : Color.white.opacity(colorScheme == .dark ? 0.2 : 0.0), lineWidth: 1)
                    if habit.isCompletedToday {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                
                HStack(spacing: 8) {
                    Text(habit.frequency.rawValue)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Text("• \(habit.targetCount) \(habit.frequency == .daily ? "per day" : "per week")")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    if let project = habit.project {
                        Text("• Project: \(project.title)")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textSecondary)
                            .lineLimit(1)
                    } else if let domain = habit.domain {
                        Text("• Domain: \(domain.name)")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textSecondary)
                            .lineLimit(1)
                    }
                    
                    if habit.currentStreak > 0 {
                        HStack(spacing: 2) {
                            Image(systemName: "flame.fill")
                                .font(AppTypography.caption2)
                            Text("\(habit.currentStreak) day streak")
                                .font(AppTypography.caption2)
                        }
                        .foregroundStyle(AppColors.healthAccent)
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("Best")
                    .font(.system(size: 9))
                    .foregroundStyle(AppColors.textTertiary)
                Text("\(habit.bestStreak)")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(accentColor)
            }
            
            if let onDelete = onDelete {
                Button { onDelete() } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundStyle(AppColors.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : Color.white)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 6, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.08),
                    lineWidth: 1
                )
        )
        .contextMenu {
            if let onToggleCompletion {
                Button {
                    onToggleCompletion()
                } label: {
                    Label(habit.isCompletedToday ? "Mark Incomplete" : "Mark Complete",
                          systemImage: habit.isCompletedToday ? "arrow.uturn.backward" : "checkmark.circle")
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

}

// MARK: - Add Sheets

struct DomainAddProjectSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var title = ""
    @State private var details = ""
    @State private var priority: Priority = .medium
    @State private var hasDeadline = false
    @State private var deadline = Date().addingTimeInterval(7 * 24 * 60 * 60)
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Project Info") {
                    TextField("Project Title", text: $title)
                    TextField("Description", text: $details, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section("Settings") {
                    Picker("Priority", selection: $priority) {
                        ForEach([Priority.low, .medium, .high, .critical], id: \.self) { p in
                            Text(p.rawValue).tag(p)
                        }
                    }
                    
                    Toggle("Has Deadline", isOn: $hasDeadline)
                    
                    if hasDeadline {
                        DatePicker("Deadline", selection: $deadline, displayedComponents: .date)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Project")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
#if os(macOS)
                ToolbarItem(placement: .principal) {
                    Text("New Project")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppColors.textPrimary)
                }
#endif
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { createProject() }
                        .disabled(title.isEmpty)
                }
            }
        }
        .frame(minWidth: 350, minHeight: 300)
    }
    
    private func createProject() {
        let project = Project(
            title: title,
            details: details,
            deadline: hasDeadline ? deadline : nil,
            priority: priority
        )
        modelContext.insert(project)
        project.domain = domain
        try? modelContext.save()
        dismiss()
    }
}

struct DomainAddHabitSheet: View {
    let domain: Domain
    let preselectedProject: Project?
    let lockProject: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]
    
    @State private var name = ""
    @State private var frequency: HabitFrequency = .daily
    @State private var targetCount = 1
    @State private var selectedProject: Project?
    
    init(domain: Domain, preselectedProject: Project? = nil, lockProject: Bool = false) {
        self.domain = domain
        self.preselectedProject = preselectedProject
        self.lockProject = lockProject
        _selectedProject = State(initialValue: preselectedProject)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Habit Info") {
                    TextField("Habit Name", text: $name)
                }
                
                Section("Schedule") {
                    Picker("Frequency", selection: $frequency) {
                        ForEach(HabitFrequency.allCases, id: \.self) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    
                    if frequency == .weekly {
                        Stepper("Target: \(targetCount) per week", value: $targetCount, in: 1...10)
                    }
                    
                    if lockProject, let project = selectedProject {
                        Label(project.title, systemImage: "tray.full")
                            .foregroundStyle(AppColors.textSecondary)
                    } else {
                        Picker("Project (optional)", selection: $selectedProject) {
                            Text("None").tag(nil as Project?)
                            ForEach(domainProjects) { project in
                                Text(project.title).tag(project as Project?)
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Habit")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { createHabit() }
                        .disabled(name.isEmpty)
                }
            }
        }
        .frame(minWidth: 350, minHeight: 250)
        .onChange(of: frequency) { _, newValue in
            if newValue != .weekly {
                targetCount = 1
            }
        }
    }
    
    private func createHabit() {
        let habit = Habit(
            name: name,
            icon: "checkmark.circle",
            frequency: frequency,
            targetCount: targetCount
        )
        habit.isActive = true
        modelContext.insert(habit)
        habit.domain = domain
        habit.project = selectedProject
        try? modelContext.save()
        dismiss()
    }
    
    private var domainProjects: [Project] {
        projects.filter { $0.domain?.id == domain.id }
    }
}

// MARK: - Edit Domain Goal

struct DomainGoalEditSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var successMetric: String
    @State private var currentValue: String
    @State private var targetValue: String
    @State private var goalDirection: GoalDirection
    
    init(domain: Domain) {
        self.domain = domain
        _successMetric = State(initialValue: domain.successMetric ?? "")
        _currentValue = State(initialValue: domain.currentValue.map { "\($0)" } ?? "")
        _targetValue = State(initialValue: domain.targetValue.map { "\($0)" } ?? "")
        _goalDirection = State(initialValue: domain.goalDirection)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Goal") {
                    TextField("Success metric (e.g., Hours Practiced)", text: $successMetric)
                    TextField("Current value", text: $currentValue)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                    TextField("Target value", text: $targetValue)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                    Picker("Goal Direction", selection: $goalDirection) {
                        Text("Auto (metric-based)").tag(GoalDirection.auto)
                        Text("Higher is better").tag(GoalDirection.higher)
                        Text("Lower is better").tag(GoalDirection.lower)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Domain Goal")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(successMetric.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .frame(minWidth: 360, minHeight: 260)
    }
    
    private func save() {
        domain.successMetric = successMetric.trimmingCharacters(in: .whitespacesAndNewlines)
        if let current = Double(currentValue) { domain.currentValue = current }
        if let target = Double(targetValue) { domain.targetValue = target }
        domain.goalDirection = goalDirection
        domain.updatedAt = Date()
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Edit Project Sheet

struct DomainEditProjectSheet: View {
    let domain: Domain
    let project: Project
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var title: String
    @State private var details: String
    @State private var deadline: Date?
    @State private var status: ProjectStatus
    @State private var priority: Priority
    @State private var hasDeadline: Bool
    
    init(domain: Domain, project: Project) {
        self.domain = domain
        self.project = project
        _title = State(initialValue: project.title)
        _details = State(initialValue: project.details)
        _deadline = State(initialValue: project.deadline)
        _status = State(initialValue: project.status)
        _priority = State(initialValue: project.priority)
        _hasDeadline = State(initialValue: project.deadline != nil)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Basics") {
                    TextField("Title", text: $title)
                    TextField("Details", text: $details, axis: .vertical)
                        .lineLimit(2...4)
                }
                
                Section("Status & Priority") {
                    Picker("Status", selection: $status) {
                        ForEach(ProjectStatus.allCases, id: \.self) { status in
                            Text(status.rawValue.capitalized).tag(status)
                        }
                    }
                    Picker("Priority", selection: $priority) {
                        ForEach([Priority.low, .medium, .high, .critical], id: \.self) { p in
                            Text(p.rawValue.capitalized).tag(p)
                        }
                    }
                }
                
                Section("Deadline") {
                    Toggle("Has deadline", isOn: $hasDeadline)
                    if hasDeadline {
                        DatePicker(
                            "Due",
                            selection: Binding(
                                get: { deadline ?? Date() },
                                set: { deadline = $0 }
                            ),
                            displayedComponents: .date
                        )
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Edit Project")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .frame(minWidth: 380, minHeight: 360)
    }
    
    private func save() {
        project.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        project.details = details
        project.deadline = hasDeadline ? deadline : nil
        project.status = status
        project.priority = priority
        project.updatedAt = Date()
        project.domain = domain
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Log Metric Sheet

struct DomainLogMetricSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var value: String = ""
    @State private var note: String = ""
    @State private var date: Date = Date()
    
    var body: some View {
        NavigationStack {
            Form {
                Section((domain.successMetric ?? "").isEmpty ? "Value" : (domain.successMetric ?? "")) {
                    TextField("Enter value", text: $value)
                        #if os(iOS)
                        .keyboardType(.decimalPad)
                        #endif
                    
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
                
                Section("Notes") {
                    TextField("Optional note", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Log Value")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveEntry() }
                        .disabled(Double(value) == nil)
                }
            }
        }
        .frame(minWidth: 340, minHeight: 260)
    }
    
    private func saveEntry() {
        guard let numericValue = Double(value) else { return }
        let entry = DomainMetricEntry(value: numericValue, note: note, date: date)
        domain.currentValue = numericValue
        domain.updatedAt = Date()
        modelContext.insert(entry)
        entry.domain = domain
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Metric History Sheet

struct DomainMetricHistorySheet: View {
    let domain: Domain
    @Binding var showLogMetric: Bool
    @Environment(\.dismiss) private var dismiss
    
    private var entries: [DomainMetricEntry] {
        (domain.metricEntries ?? []).sorted { $0.date > $1.date }
    }
    
    private var latest: DomainMetricEntry? { entries.first }
    private var prior: DomainMetricEntry? {
        guard entries.count > 1 else { return nil }
        return entries[1]
    }
    
    private var changeText: (text: String, color: Color, icon: String)? {
        guard let latest, let prior else { return nil }
        let diff = latest.value - prior.value
        if diff == 0 { return ("No change vs last", AppColors.textSecondary, "arrow.right") }
        let isImprovement = domain.isHigherBetter ? diff > 0 : diff < 0
        let sign = diff > 0 ? "+" : ""
        let text = "\(sign)\(formattedValue(diff)) vs last"
        return (text, isImprovement ? AppColors.success : AppColors.error, isImprovement ? "arrow.up" : "arrow.down")
    }
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Goal Log")
                            .font(.system(size: 15, weight: .semibold))
                        Text(latestSubtitle)
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    Spacer()
                    Button {
                        showLogMetric = true
                        dismiss()
                    } label: {
                        Label("Log", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(domain.type.accentColor)
                }
                
                if let latest {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Latest")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                        Text(formattedValue(latest.value))
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                        
                        if let change = changeText {
                            HStack(spacing: 6) {
                                Image(systemName: change.icon)
                                Text(change.text)
                            }
                            .font(AppTypography.caption2).fontWeight(.medium)
                            .foregroundStyle(change.color)
                        }
                        
                        Text(latest.date, style: .date)
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                } else {
                    Text("No entries yet.")
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                Divider()
                
                ScrollView {
                    VStack(spacing: AppSpacing.sm) {
                        ForEach(entries) { entry in
                            HStack {
                                Text(formattedDate(entry.date))
                                    .font(AppTypography.caption2)
                                    .foregroundStyle(AppColors.textSecondary)
                                
                                Spacer()
                                
                                Text(formattedValue(entry.value))
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(AppColors.textPrimary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            
                            if !entry.note.isEmpty {
                                HStack {
                                    Text(entry.note)
                                        .font(AppTypography.caption2)
                                        .foregroundStyle(AppColors.textTertiary)
                                    Spacer()
                                }
                            }
                            
                            Divider()
                        }
                    }
                }
            }
            .padding()
            .navigationTitle("Goal Log")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 480)
    }
    
    private var latestSubtitle: String {
        if let latest { return "Last logged \(formattedDate(latest.date))" }
        return "Log to start tracking"
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

// MARK: - Project Delete Options Sheet

private struct ProjectDeleteOptionsSheet: View {
    let project: Project
    let onMoveToDomain: () -> Void
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: AppSpacing.md) {
                Text("Delete Project?")
                    .font(AppTypography.title3.weight(.semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Choose whether to keep tasks and habits by moving them to the domain, or delete everything.")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                VStack(spacing: AppSpacing.sm) {
                    Button {
                        onMoveToDomain()
                        dismiss()
                    } label: {
                        Label("Move Tasks & Habits to Domain", systemImage: "arrow.turn.down.left")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.careerAccent)
                    
                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("Delete Project & Children", systemImage: "trash")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                
                Button("Cancel", role: .cancel) { dismiss() }
                    .padding(.top, AppSpacing.sm)
            }
            .padding(AppSpacing.lg)
            .frame(maxWidth: 420)
        }
    }
}

#Preview {
    NavigationStack {
        DomainDetailView(domain: Domain.previews[0])
    }
    .modelContainer(SampleDataProvider.previewContainer)
}
