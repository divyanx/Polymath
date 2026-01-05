import SwiftUI
import SwiftData
import Combine

// MARK: - Active Project Card

struct ActiveProjectCard: View {
    let project: Project
    @State private var isHovered = false
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Header with domain indicator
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
            
            // Project title - with tooltip for full text
            Text(project.title)
                .font(AppTypography.footnote)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(2)
                .help(project.title) // Tooltip on hover (macOS)
            
            Spacer()
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(colorScheme == .dark ? AppColors.surface.opacity(0.5) : Color.black.opacity(0.1))
                        .frame(height: 4)
                    
                    RoundedRectangle(cornerRadius: 2)
                        .fill(project.domain?.type.accentColor ?? AppColors.careerAccent)
                        .frame(width: max(0, geometry.size.width * project.progress), height: 4)
                }
            }
            .frame(height: 4)
            
            // Progress percentage and deadline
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
        .padding(10)
        .frame(width: 160)
        .frame(minHeight: 100)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(colorScheme == .dark
                        ? (isHovered ? AppColors.surface.opacity(0.4) : AppColors.surface.opacity(0.25))
                        : (isHovered ? Color.white : Color.white.opacity(0.9))
                    )
                    .shadow(
                        color: colorScheme == .light ? Color.black.opacity(0.08) : Color.clear,
                        radius: 8, x: 0, y: 2
                    )
                
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(
                        colorScheme == .dark
                            ? LinearGradient(
                                colors: [
                                    project.domain?.type.accentColor.opacity(0.5) ?? Color.white.opacity(0.15),
                                    project.domain?.type.accentColor.opacity(0.2) ?? Color.white.opacity(0.08),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                              )
                            : LinearGradient(
                                colors: [
                                    project.domain?.type.accentColor.opacity(0.3) ?? Color.black.opacity(0.08),
                                    Color.black.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                              ),
                        lineWidth: 1.5
                    )
            }
        )
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .animation(.easeOut(duration: 0.1), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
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

// MARK: - Empty Slot Card

struct EmptySlotCard: View {
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "plus.circle.dotted")
                .font(AppTypography.title2)
                .foregroundStyle(isHovered ? AppColors.careerAccent : AppColors.textTertiary)
            
            Text("Add Project")
                .font(AppTypography.caption2)
                .fontWeight(.medium)
                .foregroundStyle(isHovered ? AppColors.textSecondary : AppColors.textTertiary)
        }
        .frame(width: 160)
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
    @State private var showAddProjectSheet = false
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header
            HStack {
                Text("Active Stack")
                    .font(AppTypography.subheadline)
                    .fontWeight(.semibold)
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
                    ? AppColors.surface.opacity(0.15)
                    : Color.white.opacity(0.95)
                )
                .shadow(
                    color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                    radius: 8, x: 0, y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06),
                    lineWidth: 1
                )
        )
        .frame(maxWidth: .infinity)
        .sheet(isPresented: $showAddProjectSheet) {
            ProjectPickerSheet { project in
                _ = stackManager.addToStack(project)
            }
        }
        .alert("Active Stack Full", isPresented: $stackManager.showingFullWarning) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You can only have 3 active projects. Remove one first.")
        }
    }
    
    private var emptyActiveStackView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "tray.2")
                .font(AppTypography.largeTitle)
                .foregroundStyle(AppColors.textTertiary)
            
            VStack(spacing: 4) {
                Text("No Active Projects")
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
                Text("Add Project")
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
            HStack(spacing: 8) {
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
                
                ForEach(0..<stackManager.availableSlots, id: \.self) { _ in
                    EmptySlotCard()
                        .onTapGesture {
                            showAddProjectSheet = true
                        }
                }
            }
            .padding(.vertical, 2)
        }
        .clipped()
    }
}

// MARK: - Preview

#Preview {
    ActiveStackSection(
        stackManager: ActiveStackManager(
            modelContext: SampleDataProvider.previewContainer.mainContext
        )
    )
    .padding()
    .background(Color.black)
    .previewWithSampleData()
}
