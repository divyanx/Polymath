import SwiftUI
import SwiftData

struct ProjectDetailView: View {
    let project: Project
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var allTasks: [ProjectTask]
    @StateObject private var focusManager = FocusSessionManager.shared
    @State private var showFocusSession = false
    
    @State private var showAddTask = false
    @State private var showAddHabit = false
    @State private var selectedTaskItem: SelectedTaskItem?
    @State private var taskToDelete: ProjectTask?
    @State private var habitToDelete: Habit?
    
    private var accentColor: Color { project.domain?.type.accentColor ?? AppColors.careerAccent }
    
    private var projectTasks: [ProjectTask] {
        allTasks
            .filter { $0.project?.id == project.id }
            .sorted { ($0.scheduledDate ?? Date.distantFuture) < ($1.scheduledDate ?? Date.distantFuture) }
    }

    private func toggleTaskCompletion(_ task: ProjectTask) {
        task.isCompleted.toggle()
        if task.isCompleted {
            task.isInActiveStack = false
        }
        task.completedAt = task.isCompleted ? Date() : nil
        try? modelContext.save()
        HapticsManager.shared.play(task.isCompleted ? .taskComplete : .selection)
    }

    private func toggleHabitCompletion(_ habit: Habit) {
        let calendar = Calendar.current
        if let completion = (habit.completions ?? []).first(where: { calendar.isDateInToday($0.completedAt) }) {
            modelContext.delete(completion)
            habit.currentStreak = max(0, habit.currentStreak - 1)
        } else {
            let completion = HabitCompletion()
            completion.habit = habit
            modelContext.insert(completion)
            habit.currentStreak += 1
            if habit.currentStreak > habit.bestStreak {
                habit.bestStreak = habit.currentStreak
            }
        }
        try? modelContext.save()
        WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
        HapticsManager.shared.play(.selection)
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                header
                tasksSection
                habitsSection
            }
            .padding(AppSpacing.lg)
        }
        .background(AppColors.background)
        .navigationTitle(project.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .sheet(isPresented: $showAddTask, onDismiss: {
            // refresh handled by Query
        }) {
            AddScheduledTaskSheet(
                selectedDate: Date(),
                presetDomain: project.domain,
                presetProject: project,
                lockAssignments: true
            )
        }
        .sheet(isPresented: $showAddHabit) {
            if let domain = project.domain {
                DomainAddHabitSheet(domain: domain, preselectedProject: project, lockProject: true)
            } else {
                // fallback without domain
                DomainAddHabitSheet(domain: Domain(name: "General", type: .custom))
            }
        }
        .sheet(item: $selectedTaskItem) { item in
            SimpleTaskEditSheet(task: item.task, selectedDate: item.task.scheduledDate ?? Date())
        }
        .sheet(isPresented: $showFocusSession) {
            FocusSessionView(manager: focusManager)
        }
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
            Button("Cancel", role: .cancel) { taskToDelete = nil }
        } message: {
            Text("This will permanently delete the task.")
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
                    withAnimation {
                        modelContext.delete(habit)
                        try? modelContext.save()
                    }
                }
                habitToDelete = nil
            }
            Button("Cancel", role: .cancel) { habitToDelete = nil }
        } message: {
            Text("This will permanently delete the habit and its history.")
        }
    }
    
    // MARK: - Sections
    
    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(project.status.rawValue)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(accentColor.opacity(0.12)))
                    
                    if !project.details.isEmpty {
                        Text(project.details)
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    
                    HStack(spacing: AppSpacing.sm) {
                        miniPill(icon: "checkmark.circle", text: "\(Int(project.progress * 100))%")
                        miniPill(icon: "list.clipboard", text: "\((project.tasks?.count ?? 0)) tasks")
                        if let domain = project.domain {
                        miniPill(icon: domain.displayIcon, text: domain.name)
                        }
                    }
                }
                
                Spacer()
                
                if let deadline = project.deadline {
                    VStack(alignment: .trailing, spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                        Text(deadline, style: .date)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.3) : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(accentColor.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
    }
    
    private var tasksSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Tasks")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Button {
                    showAddTask = true
                } label: {
                    Label("Add Task", systemImage: "plus.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(accentColor)
                .controlSize(.small)
            }
            
            if projectTasks.isEmpty {
                Text("No tasks yet.")
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.vertical, AppSpacing.sm)
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(projectTasks) { task in
                        TaskRow(
                            task: task,
                            accentColor: accentColor,
                            isFocusActive: focusManager.isActive && focusManager.activeTaskID == task.id,
                            showOriginTag: false,
                            onToggleCompletion: { toggleTaskCompletion(task) },
                            onStartFocus: task.isCompleted ? nil : {
                                focusManager.startSession(type: .focus, task: task, modelContext: modelContext)
                                showFocusSession = true
                            }
                        )
                            .onTapGesture {
                                selectedTaskItem = SelectedTaskItem(task: task)
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    taskToDelete = task
                                } label: {
                                    Label("Delete Task", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    taskToDelete = task
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.25) : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.05), lineWidth: 1)
                )
        )
    }
    
    private var habitsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Habits")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Button {
                    showAddHabit = true
                } label: {
                    Label("Add Habit", systemImage: "plus.circle.fill")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            
            if (project.habits ?? []).isEmpty {
                Text("No habits linked to this project.")
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.vertical, AppSpacing.sm)
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(project.habits ?? []) { habit in
                        HabitRow(
                            habit: habit,
                            accentColor: accentColor,
                            onToggleCompletion: { toggleHabitCompletion(habit) },
                            onDelete: {
                                habitToDelete = habit
                            }
                        )
                        .contextMenu {
                            Button(role: .destructive) {
                                habitToDelete = habit
                            } label: {
                                Label("Delete Habit", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                habitToDelete = habit
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.25) : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.05), lineWidth: 1)
                )
        )
    }
    
    private func miniPill(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(text)
        }
        .font(AppTypography.caption2)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule().fill(accentColor.opacity(colorScheme == .dark ? 0.16 : 0.12))
        )
        .foregroundStyle(accentColor)
    }
    
    struct SelectedTaskItem: Identifiable {
        let id = UUID()
        let task: ProjectTask
    }
}

#Preview {
    NavigationStack {
        ProjectDetailView(project: Project.preview)
    }
    .modelContainer(SampleDataProvider.previewContainer)
}
