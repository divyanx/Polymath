import SwiftUI
import SwiftData
import Combine

// MARK: - Active Project Card

struct ActiveProjectCard: View {
    let project: Project
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header with domain indicator
            HStack {
                if let domain = project.domain {
                    Circle()
                        .fill(domain.type.accentColor)
                        .frame(width: 8, height: 8)
                    
                    Text(domain.name)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                // Priority indicator
                Image(systemName: priorityIcon)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(priorityColor)
            }
            
            // Project title
            Text(project.title)
                .font(AppTypography.callout)
                .fontWeight(.medium)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            
            // Progress and deadline
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: AppRadius.xs)
                            .fill(AppColors.surface)
                            .frame(height: 3)
                        
                        RoundedRectangle(cornerRadius: AppRadius.xs)
                            .fill(project.domain?.type.accentColor ?? AppColors.careerAccent)
                            .frame(width: geometry.size.width * project.progress, height: 3)
                    }
                }
                .frame(height: 3)
                
                // Progress percentage and deadline
                HStack {
                    Text("\(Int(project.progress * 100))%")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Spacer()
                    
                    if let days = project.daysUntilDeadline {
                        Text("\(days)d")
                            .font(AppTypography.caption)
                            .fontWeight(.medium)
                            .foregroundStyle(deadlineColor)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .frame(width: 180, height: 120)
        .background(
            ZStack {
                // Card background
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.4))
                
                // Accent border
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(
                        LinearGradient(
                            colors: [
                                project.domain?.type.accentColor.opacity(0.4) ?? Color.white.opacity(0.15),
                                project.domain?.type.accentColor.opacity(0.2) ?? Color.white.opacity(0.08),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
            }
        )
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

// MARK: - Empty Slot Card

struct EmptySlotCard: View {
    var body: some View {
        VStack(spacing: AppSpacing.sm) {
            Image(systemName: "plus.circle.dotted")
                .font(.title2)
                .foregroundStyle(AppColors.textTertiary)
            
            Text("Add Project")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(width: 180, height: 120)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(
                    style: StrokeStyle(
                        lineWidth: 2,
                        lineCap: .round,
                        dash: [8, 6]
                    )
                )
                .foregroundStyle(Color.white.opacity(0.15))
        )
    }
}

// MARK: - Active Stack Section

struct ActiveStackSection: View {
    @ObservedObject var stackManager: ActiveStackManager
    @State private var showAddProjectSheet = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            // Header
            HStack {
                Text("Active Stack")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("(\(stackManager.activeProjects.count)/3)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
                
                Spacer()
                
                if stackManager.hasAvailableSlots {
                    Button {
                        showAddProjectSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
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
        .padding(AppSpacing.lg)
        .background(
            ZStack {
                // Subtle background fill
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.12))
                
                // Visible border
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.12),
                                Color.white.opacity(0.05),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
        )
        .sheet(isPresented: $showAddProjectSheet) {
            ProjectPickerSheet { project in
                _ = stackManager.addToStack(project)
            }
        }
        .alert("Active Stack Full", isPresented: $stackManager.showingFullWarning) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You can only have 3 active projects at once. Complete or remove a project first.")
        }
    }
    
    private var emptyActiveStackView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "tray.2")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.textTertiary)
            
            VStack(spacing: AppSpacing.xs) {
                Text("Your Active Stack is Empty")
                    .font(AppTypography.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                
                Text("Add up to 3 projects to focus on")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            Button {
                showAddProjectSheet = true
            } label: {
                Text("Add First Project")
                    .font(AppTypography.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, AppSpacing.lg)
                    .padding(.vertical, AppSpacing.sm)
                    .background(
                        Capsule()
                            .fill(AppColors.careerAccent)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.xl)
    }
    
    private var activeStackGrid: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.md) {
                // Active projects
                ForEach(stackManager.activeProjects) { project in
                    ActiveProjectCard(project: project)
                        .contextMenu {
                            Button(role: .destructive) {
                                withAnimation(.spring()) {
                                    stackManager.removeFromStack(project)
                                }
                            } label: {
                                Label("Remove from Stack", systemImage: "minus.circle")
                            }
                        }
                }
                
                // Empty slots
                ForEach(0..<stackManager.availableSlots, id: \.self) { _ in
                    EmptySlotCard()
                        .onTapGesture {
                            showAddProjectSheet = true
                        }
                }
            }
            .padding(.horizontal, AppSpacing.xs)
        }
    }
}

// MARK: - Preview

#Preview {
    ActiveStackSection(
        stackManager: ActiveStackManager(
            modelContext: SampleDataProvider.previewContainer.mainContext
        )
    )
    .previewWithSampleData()
}
