import SwiftUI
import SwiftData

struct DomainDetailView: View {
    let domain: Domain
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: DomainTab = .projects
    
    private var initialTab: DomainTab {
        domain.type == .academic ? .overview : .projects
    }
    @State private var showAddProject = false
    @State private var showAddHabit = false
    @State private var showAddSkill = false
    
    // Delete state - using optional item as trigger
    @State private var projectToDelete: Project?
    @State private var habitToDelete: Habit?
    @State private var skillToDelete: Skill?
    
    enum DomainTab: String, CaseIterable {
        case overview = "Overview"
        case projects = "Projects"
        case habits = "Habits"
        case skills = "Skills"
        
        var icon: String {
            switch self {
            case .overview: return "chart.bar"
            case .projects: return "folder"
            case .habits: return "repeat.circle"
            case .skills: return "star"
            }
        }
        
        static func tabs(for domain: Domain) -> [DomainTab] {
            switch domain.type {
            case .academic:
                return [.overview, .projects, .habits, .skills]
            case .fitness:
                return [.overview, .projects, .habits, .skills]
            case .creative:
                return [.overview, .projects, .habits, .skills]
            default:
                return [.projects, .habits, .skills]
            }
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                domainHeader
                
                // Tab bar
                tabBar
                
                // Tab content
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
            ToolbarItem(placement: .primaryAction) {
                addButton
            }
        }
        .sheet(isPresented: $showAddProject) {
            DomainAddProjectSheet(domain: domain)
        }
        .sheet(isPresented: $showAddHabit) {
            DomainAddHabitSheet(domain: domain)
        }
        .sheet(isPresented: $showAddSkill) {
            DomainAddSkillSheet(domain: domain)
        }
        .onAppear {
            if (domain.type == .academic || domain.type == .fitness || domain.type == .creative) && selectedTab == .projects {
                selectedTab = .overview
            }
        }
    }
    
    // MARK: - Background
    
    private var domainBackground: some View {
        ZStack(alignment: .top) {
            AppColors.background
                .ignoresSafeArea()
            
            // Domain-tinted gradient glow
            Rectangle()
                .fill(domain.type.gradient)
                .opacity(colorScheme == .dark ? 0.32 : 0.24)
                .blur(radius: 90)
                .frame(height: 380)
                .offset(y: -140)
                .ignoresSafeArea()
            
            // Soft accent orb for extra depth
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
        VStack(spacing: AppSpacing.lg) {
            // Icon and progress
            HStack(spacing: AppSpacing.lg) {
                // Domain icon
                Circle()
                    .fill(domain.type.gradient)
                    .frame(width: 64, height: 64)
                    .overlay(
                        Circle()
                            .strokeBorder(.white.opacity(0.2), lineWidth: 1)
                    )
                    .overlay(
                        Image(systemName: domain.icon)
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
                    
                    Text(domain.successMetric)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    // Progress
                    HStack(spacing: 8) {
                        Text("\(Int(domain.progress * 100))%")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                        
                        Text("of goal")
                            .font(AppTypography.footnote)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                Spacer()
                
                // Progress ring
                ZStack {
                    Circle()
                        .stroke(AppColors.borderSubtle, lineWidth: 6)
                        .frame(width: 70, height: 70)
                    
                    Circle()
                        .trim(from: 0, to: domain.progress)
                        .stroke(
                            domain.type.accentColor,
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .frame(width: 70, height: 70)
                        .rotationEffect(.degrees(-90))
                    
                    VStack(spacing: 0) {
                        Text(String(format: "%.0f", domain.currentValue ?? 0))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                        Text("/\(String(format: "%.0f", domain.targetValue ?? 100))")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }
            
            // Stats row
            HStack(spacing: 0) {
                statItem(
                    value: "\(domain.projects.count)",
                    label: "Projects",
                    icon: "folder.fill"
                )
                
                Divider()
                    .frame(height: 40)
                    .background(AppColors.borderSubtle)
                
                statItem(
                    value: "\(domain.habits.count)",
                    label: "Habits",
                    icon: "repeat.circle.fill"
                )
                
                Divider()
                    .frame(height: 40)
                    .background(AppColors.borderSubtle)
                
                statItem(
                    value: "\(domain.skills.count)",
                    label: "Skills",
                    icon: "star.fill"
                )
                
                Divider()
                    .frame(height: 40)
                    .background(AppColors.borderSubtle)
                
                statItem(
                    value: "\(domain.totalXP)",
                    label: "Total XP",
                    icon: "bolt.fill"
                )
            }
            .padding(.vertical, AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark 
                        ? AppColors.surface.opacity(0.25)
                        : Color.white.opacity(0.85)  // More opaque in light mode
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
        case .skills:
            skillsTab
        }
    }
    
    // MARK: - Overview Tab (Domain-specific)
    
    @ViewBuilder
    private var overviewTab: some View {
        switch domain.type {
        case .academic:
            AcademicDashboardView(domain: domain)
        case .fitness:
            FitnessDashboardView(domain: domain)
        case .creative:
            CreativeDashboardView(domain: domain)
        default:
            // Generic overview for other domain types
            Text("Overview coming soon")
                .foregroundStyle(AppColors.textTertiary)
                .padding()
        }
    }
    
    // MARK: - Projects Tab
    
    private var projectsTab: some View {
        VStack(spacing: AppSpacing.md) {
            if domain.projects.isEmpty {
                emptyTabView(
                    icon: "folder.badge.plus",
                    title: "No Projects Yet",
                    subtitle: "Create your first project to start tracking progress"
                )
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 250, maximum: 350), spacing: AppSpacing.md)],
                    spacing: AppSpacing.md
                ) {
                    ForEach(domain.projects) { project in
                        ProjectCard(
                            project: project, 
                            accentColor: domain.type.accentColor,
                            onDelete: {
                                projectToDelete = project
                            }
                        )
                    }
                }
            }
        }
        .padding(AppSpacing.lg)
        .confirmationDialog(
            "Delete Project?",
            isPresented: Binding(
                get: { projectToDelete != nil },
                set: { if !$0 { projectToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let project = projectToDelete {
                    withAnimation {
                        modelContext.delete(project)
                        try? modelContext.save()
                    }
                }
                projectToDelete = nil
            }
            Button("Cancel", role: .cancel) {
                projectToDelete = nil
            }
        } message: {
            Text("This will permanently delete the project and all its tasks.")
        }
    }
    
    // MARK: - Habits Tab
    
    private var habitsTab: some View {
        VStack(spacing: AppSpacing.md) {
            if domain.habits.isEmpty {
                emptyTabView(
                    icon: "repeat.circle",
                    title: "No Habits Yet",
                    subtitle: "Create habits to build consistent routines"
                )
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(domain.habits) { habit in
                        HabitRow(
                            habit: habit, 
                            accentColor: domain.type.accentColor,
                            onDelete: {
                                habitToDelete = habit
                            }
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
    
    // MARK: - Skills Tab
    
    private var skillsTab: some View {
        VStack(spacing: AppSpacing.md) {
            if domain.skills.isEmpty {
                emptyTabView(
                    icon: "star",
                    title: "No Skills Yet",
                    subtitle: "Track skills to visualize your growth"
                )
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(domain.skills) { skill in
                        SkillRow(
                            skill: skill, 
                            accentColor: domain.type.accentColor,
                            onDelete: {
                                skillToDelete = skill
                            }
                        )
                    }
                }
            }
        }
        .padding(AppSpacing.lg)
        .confirmationDialog(
            "Delete Skill?",
            isPresented: Binding(
                get: { skillToDelete != nil },
                set: { if !$0 { skillToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let skill = skillToDelete {
                    withAnimation {
                        modelContext.delete(skill)
                        try? modelContext.save()
                    }
                }
                skillToDelete = nil
            }
            Button("Cancel", role: .cancel) {
                skillToDelete = nil
            }
        } message: {
            Text("This will permanently delete the skill and its progress.")
        }
    }
    
    // MARK: - Empty State
    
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
    
    // MARK: - Add Button
    
    private var addButton: some View {
        Group {
            if selectedTab != .overview {
                Button {
                    switch selectedTab {
                    case .overview: break // Handled by overview view
                    case .projects: showAddProject = true
                    case .habits: showAddHabit = true
                    case .skills: showAddSkill = true
                    }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

// MARK: - Project Card

struct ProjectCard: View {
    let project: Project
    let accentColor: Color
    var onDelete: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header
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
                
                // Delete button
                if let onDelete = onDelete {
                    Button {
                        onDelete()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Title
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
            
            // Progress
            VStack(spacing: 4) {
                ProgressView(value: project.progress)
                    .tint(accentColor)
                    .scaleEffect(y: 0.6)
                
                HStack {
                    Text("\(Int(project.progress * 100))%")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Spacer()
                    
                    Text("\(project.tasks.filter { $0.isCompleted }.count)/\(project.tasks.count) tasks")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.26) 
                    : Color.white
                )
                .shadow(
                    color: colorScheme == .light ? Color.black.opacity(0.08) : Color.clear,
                    radius: 8, x: 0, y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.1),
                    lineWidth: 1
                )
        )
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

// MARK: - Habit Row

struct HabitRow: View {
    let habit: Habit
    let accentColor: Color
    var onDelete: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            // Completion indicator
            Circle()
                .fill(habit.isCompletedToday ? AppColors.success : (colorScheme == .dark ? AppColors.surface.opacity(0.3) : Color.gray.opacity(0.2)))
                .frame(width: 24, height: 24)
                .overlay(
                    Image(systemName: habit.isCompletedToday ? "checkmark" : "")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                )
            
            // Info
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                
                HStack(spacing: 8) {
                    Text(habit.frequency.rawValue)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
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
            
            // Best streak
            VStack(alignment: .trailing, spacing: 2) {
                Text("Best")
                    .font(.system(size: 9))
                    .foregroundStyle(AppColors.textTertiary)
                Text("\(habit.bestStreak)")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(accentColor)
            }
            
            // Delete button
            if let onDelete = onDelete {
                Button {
                    onDelete()
                } label: {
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
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.22) 
                    : Color.white
                )
                .shadow(
                    color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                    radius: 6, x: 0, y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.08),
                    lineWidth: 1
                )
        )
    }
}

// MARK: - Skill Row

struct SkillRow: View {
    let skill: Skill
    let accentColor: Color
    var onDelete: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            // Level badge
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.15))
                    .frame(width: 40, height: 40)
                
                Text("L\(skill.level)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(accentColor)
            }
            .fixedSize()
            
            // Skill name and progress - takes remaining space
            VStack(alignment: .leading, spacing: 6) {
                Text(skill.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                // XP progress bar - fixed height, uses full width of parent
                ProgressView(value: skill.levelProgress)
                    .tint(accentColor)
                    .scaleEffect(y: 0.6)
            }
            
            // XP info - fixed width to prevent overlap
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(skill.currentXP) XP")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("\(skill.xpForNextLevel) to next")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            // Delete button
            if let onDelete = onDelete {
                Button {
                    onDelete()
                } label: {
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
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.22) 
                    : Color.white
                )
                .shadow(
                    color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                    radius: 6, x: 0, y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.08),
                    lineWidth: 1
                )
        )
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
        project.domain = domain
        modelContext.insert(project)
        try? modelContext.save()
        dismiss()
    }
}

struct DomainAddHabitSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var name = ""
    @State private var frequency: HabitFrequency = .daily
    @State private var targetCount = 1
    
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
                    
                    Stepper("Target: \(targetCount) per day", value: $targetCount, in: 1...10)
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
    }
    
    private func createHabit() {
        let habit = Habit(
            name: name,
            icon: "checkmark.circle",
            frequency: frequency,
            targetCount: targetCount
        )
        habit.domain = domain
        habit.isActive = true
        modelContext.insert(habit)
        try? modelContext.save()
        dismiss()
    }
}

struct DomainAddSkillSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var name = ""
    @State private var details = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Skill Info") {
                    TextField("Skill Name", text: $name)
                    TextField("Description", text: $details, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Skill")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { createSkill() }
                        .disabled(name.isEmpty)
                }
            }
        }
        .frame(minWidth: 350, minHeight: 200)
    }
    
    private func createSkill() {
        let skill = Skill(name: name, details: details)
        skill.domain = domain
        modelContext.insert(skill)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        DomainDetailView(domain: Domain.previews[0])
    }
    .modelContainer(SampleDataProvider.previewContainer)
}
