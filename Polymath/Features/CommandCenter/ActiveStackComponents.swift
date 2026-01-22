import SwiftUI
import SwiftData
import Combine

// MARK: - Active Project Card

struct ActiveProjectCard: View {
    let project: Project
    var isFocusActive: Bool = false
    @State private var isHovered = false
    @State private var pulse = false
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            headerView
            
            // Project title - with tooltip for full text
            Text(project.title)
                .font(AppTypography.footnote)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(2)
                .help(project.title) // Tooltip on hover (macOS)
            
            Spacer()
            
            progressBar
            
            // Progress percentage and deadline
            progressMeta
        }
        .padding(10)
        .frame(minWidth: 150, idealWidth: 180, maxWidth: 210)
        .frame(minHeight: 100)
        .background(cardBackground)
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .animation(.easeOut(duration: 0.1), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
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
    }

    private var accentColor: Color {
        project.domain?.type.accentColor ?? AppColors.careerAccent
    }

    private var backgroundFill: Color {
        colorScheme == .dark
            ? (isHovered ? AppColors.surface.opacity(0.56) : AppColors.surface.opacity(0.46))
            : Color.white
    }

    private var borderStrokeColor: Color {
        colorScheme == .dark ? accentColor.opacity(0.2) : Color.black.opacity(0.08)
    }

    private var focusStrokeColor: Color {
        accentColor.opacity(pulse ? 0.8 : 0.4)
    }

    private var focusStrokeWidth: CGFloat {
        isFocusActive ? 2.5 : 1
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: AppRadius.lg)
            .fill(backgroundFill)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(
                        LinearGradient(
                            colors: [
                                accentColor.opacity(colorScheme == .dark ? 0.12 : 0.08),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .shadow(
                color: colorScheme == .dark ? Color.black.opacity(0.35) : Color.black.opacity(0.08),
                radius: colorScheme == .dark ? 14 : 10,
                x: 0,
                y: colorScheme == .dark ? 8 : 4
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(isFocusActive ? focusStrokeColor : borderStrokeColor, lineWidth: focusStrokeWidth)
            )
    }

    @ViewBuilder
    private var headerView: some View {
        HStack(spacing: 6) {
            if let domain = project.domain {
                Circle()
                    .fill(domain.type.accentColor)
                    .frame(width: 6, height: 6)

                Text(domain.name)
                    .font(AppTypography.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Image(systemName: priorityIcon)
                .font(AppTypography.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(priorityColor)
        }
    }

    private var progressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.5) : Color.black.opacity(0.1))
                    .frame(height: 4)

                RoundedRectangle(cornerRadius: 2)
                    .fill(accentColor)
                    .frame(width: max(0, geometry.size.width * project.progress), height: 4)
            }
        }
        .frame(height: 4)
    }

    private var progressMeta: some View {
        HStack {
            Text("\(Int(project.progress * 100))%")
                .font(AppTypography.caption2)
                .fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)

            Spacer()

            if let days = project.daysUntilDeadline {
                Text("\(days)d")
                    .font(AppTypography.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(deadlineColor)
            }
        }
    }

    private func startPulse() {
        pulse = false
        withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
            pulse = true
        }
    }
    
    private var priorityIcon: String {
        switch project.priority {
        case .low: return "arrow.down"
        case .medium: return "minus"
        case .high: return "arrow.up"
        case .critical: return "exclamationmark"
        }
    }
    
    private var priorityColor: Color {
        switch project.priority {
        case .low: return AppColors.textTertiary
        case .medium: return AppColors.textSecondary
        case .high: return AppColors.warning
        case .critical: return AppColors.error
        }
    }
    
    private var deadlineColor: Color {
        guard let days = project.daysUntilDeadline else { return AppColors.textSecondary }
        
        switch days {
        case ...3: return AppColors.error
        case 4...7: return AppColors.warning
        default: return AppColors.textSecondary
        }
    }
}

// MARK: - Active Task Card

struct ActiveTaskCard: View {
    let task: ProjectTask
    let isActive: Bool
    var onOpen: (() -> Void)? = nil
    var onFocusTap: (() -> Void)? = nil
    
    @State private var isHovered = false
    @State private var pulse = false
    @Environment(\.colorScheme) private var colorScheme
    
    private var accentColor: Color {
        task.project?.domain?.type.accentColor ?? task.domain?.type.accentColor ?? AppColors.careerAccent
    }
    
    private var focusedMinutes: Int {
        task.actualMinutes ?? 0
    }
    
    private var expectedMinutes: Int? {
        task.estimatedMinutes
    }
    
    private var focusProgress: Double {
        guard let expectedMinutes, expectedMinutes > 0 else { return 0 }
        return min(1.0, Double(focusedMinutes) / Double(expectedMinutes))
    }

    private var baseFill: Color {
        colorScheme == .dark
            ? (isHovered ? AppColors.surface.opacity(0.58) : AppColors.surface.opacity(0.46))
            : Color.white
    }

    private var borderStrokeColor: Color {
        isActive
            ? accentColor.opacity(colorScheme == .dark ? 0.9 : 0.6)
            : (colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08))
    }

    private var focusStrokeColor: Color {
        accentColor.opacity(pulse ? 0.85 : 0.5)
    }

    private var focusStrokeWidth: CGFloat {
        isActive ? 2.5 : 1
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle()
                    .fill(accentColor)
                    .frame(width: 6, height: 6)
                
                Text(task.project?.title ?? task.domain?.name ?? "Task")
                    .font(AppTypography.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)
                
                Spacer(minLength: 4)
                
                if isActive {
                    Label("Now", systemImage: "bolt.fill")
                        .font(AppTypography.caption2)
                        .foregroundStyle(accentColor)
                }
            }
            
            Text(task.title)
                .font(AppTypography.footnote)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(2)
                .help(task.title)
            
            Spacer()
            
            // Focus progress
            if let expectedMinutes {
                VStack(spacing: 4) {
                    ProgressView(value: focusProgress)
                        .tint(accentColor)
                    
                    HStack {
                        Text("Focused \(focusedMinutes)m")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textSecondary)
                        
                        Spacer()
                        
                        Text("Expected \(expectedMinutes)m")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            } else if focusedMinutes > 0 {
                Text("Focused \(focusedMinutes)m")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            if let onFocusTap, !isActive {
                Button {
                    onFocusTap()
                } label: {
                    Label("Start Focus", systemImage: "timer")
                        .font(AppTypography.caption2)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(accentColor))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(minWidth: 170, idealWidth: 200, maxWidth: 230)
        .frame(minHeight: 120)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(baseFill)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .fill(
                            LinearGradient(
                                colors: [
                                    accentColor.opacity(colorScheme == .dark ? 0.12 : 0.08),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(
                    color: colorScheme == .dark ? Color.black.opacity(0.35) : Color.black.opacity(0.08),
                    radius: colorScheme == .dark ? 14 : 10,
                    x: 0,
                    y: colorScheme == .dark ? 8 : 4
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(
                            isActive ? focusStrokeColor : borderStrokeColor,
                            lineWidth: focusStrokeWidth
                        )
                )
        )
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .animation(.easeOut(duration: 0.1), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onAppear {
            if isActive {
                startPulse()
            }
        }
        .onChange(of: isActive) { _, newValue in
            if newValue {
                startPulse()
            } else {
                pulse = false
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: AppRadius.lg))
        .onTapGesture {
            onOpen?()
        }
    }

    private func startPulse() {
        pulse = false
        withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
            pulse = true
        }
    }
}

// MARK: - Empty Slot Card

struct EmptySlotCard: View {
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "plus.circle.fill")
                .font(AppTypography.title2)
                .foregroundStyle(isHovered ? AppColors.careerAccent : AppColors.textTertiary)
            
            Text("Add Item")
                .font(AppTypography.caption2)
                .fontWeight(.medium)
                .foregroundStyle(isHovered ? AppColors.textSecondary : AppColors.textTertiary)
        }
        .frame(minWidth: 150, idealWidth: 180, maxWidth: 210)
        .frame(minHeight: 100)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(
                    style: StrokeStyle(lineWidth: 1.5, dash: [8, 5])
                )
                .foregroundStyle(isHovered ? AppColors.careerAccent.opacity(0.4) : Color.white.opacity(0.12))
        )
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .animation(.easeOut(duration: 0.1), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Active Stack Section

struct ActiveStackSection: View {
    @ObservedObject var stackManager: ActiveStackManager
    @ObservedObject var focusManager: FocusSessionManager
    let onProjectTap: (Project) -> Void
    let onTaskTap: (ProjectTask) -> Void
    let onTaskFocus: (ProjectTask) -> Void
    @State private var showAddItemSheet = false
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header
            HStack {
                Text("Active Stack")
                    .font(AppTypography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("(\(stackManager.activeItems.count)/\(stackManager.maxSlots))")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
                
                Spacer()
                
                if stackManager.hasAvailableSlots {
                    Button {
                        showAddItemSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(AppTypography.callout)
                            .foregroundStyle(AppColors.careerAccent)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Content
            if stackManager.activeProjects.isEmpty {
                emptyActiveStackView
            } else {
                activeStackGrid
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark
                    ? AppColors.surface.opacity(0.22)
                    : Color.white.opacity(0.95)
                )
                .shadow(
                    color: colorScheme == .dark
                        ? Color.black.opacity(0.4)
                        : Color.black.opacity(0.06),
                    radius: 12, x: 0, y: 4
                )
        )
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle()) // Keeps hit testing area intact
        .sheet(isPresented: $showAddItemSheet) {
            ActiveStackPickerSheet(
                onSelectProject: { project in
                    _ = stackManager.addToStack(project)
                },
                onSelectTask: { task in
                    _ = stackManager.addToStack(task)
                }
            )
        }
        .alert("Active Stack Full", isPresented: $stackManager.showingFullWarning) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You can only have \(stackManager.maxSlots) active items. Remove one first.")
        }
    }
    
    private var emptyActiveStackView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "tray.2")
                .font(AppTypography.largeTitle)
                .foregroundStyle(AppColors.textTertiary)
            
            VStack(spacing: 4) {
                Text("No Active Items")
                    .font(AppTypography.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                
                Text("Add up to \(stackManager.maxSlots) items to focus on")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            Button {
                showAddItemSheet = true
            } label: {
                Text("Add Item")
                    .font(AppTypography.footnote)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, AppSpacing.sm)
                    .background(Capsule().fill(AppColors.careerAccent))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
    
    private var activeStackGrid: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(stackManager.activeItems) { item in
                    switch item {
                    case .project(let project):
                        ActiveProjectCard(
                            project: project,
                            isFocusActive: isProjectFocusActive(project)
                        )
                            .onTapGesture {
                                onProjectTap(project)
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    withAnimation(.spring()) {
                                        stackManager.removeFromStack(project)
                                    }
                                } label: {
                                    Label("Remove from Stack", systemImage: "minus.circle")
                                }
                            }
                    case .task(let task):
                        let isActive = focusManager.activeTaskID == task.id && focusManager.isActive
                        let canStartFocus = !focusManager.isActive
                        ActiveTaskCard(
                            task: task,
                            isActive: isActive,
                            onOpen: {
                                onTaskTap(task)
                            },
                            onFocusTap: canStartFocus ? { onTaskFocus(task) } : nil
                        )
                        .contextMenu {
                            if canStartFocus {
                                Button {
                                    onTaskFocus(task)
                                } label: {
                                    Label("Start Focus", systemImage: "timer")
                                }
                            }
                            
                            Button(role: .destructive) {
                                withAnimation(.spring()) {
                                    stackManager.removeFromStack(task)
                                }
                            } label: {
                                Label("Remove from Stack", systemImage: "minus.circle")
                            }
                        }
                    }
                }
                
                ForEach(0..<stackManager.availableSlots, id: \.self) { _ in
                    EmptySlotCard()
                        .onTapGesture {
                            showAddItemSheet = true
                        }
                }
            }
            .padding(.horizontal, 4) // Minimal space for hover scale
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func isProjectFocusActive(_ project: Project) -> Bool {
        guard focusManager.isActive, let activeTaskID = focusManager.activeTaskID else { return false }
        return project.tasks?.contains { $0.id == activeTaskID } ?? false
    }
}

// MARK: - Preview

#Preview {
    ActiveStackSection(
        stackManager: ActiveStackManager(
            modelContext: SampleDataProvider.previewContainer.mainContext
        ),
        focusManager: FocusSessionManager.shared,
        onProjectTap: { _ in },
        onTaskTap: { _ in },
        onTaskFocus: { _ in }
    )
    .padding()
    .background(Color.black)
    .previewWithSampleData()
}
