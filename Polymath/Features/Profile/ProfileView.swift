import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var domains: [Domain]
    @Query private var allProjects: [Project]
    @Query private var allHabits: [Habit]
    @Query private var allSkills: [Skill]
    @Query private var visions: [Vision]
    
    @State private var showSettings = false
    @State private var showExportSheet = false
    
    // Computed stats
    private var totalProjects: Int { allProjects.count }
    private var completedProjects: Int { allProjects.filter { $0.status == .completed }.count }
    private var activeHabits: Int { allHabits.filter { $0.isActive }.count }
    private var totalSkillLevels: Int { allSkills.reduce(0) { $0 + $1.level } }
    private var totalXP: Int { allSkills.reduce(0) { $0 + $1.currentXP } }
    
    private var memberSince: String {
        let earliest = [
            domains.map(\.createdAt).min(),
            allProjects.map(\.createdAt).min(),
            allHabits.map(\.createdAt).min()
        ].compactMap { $0 }.min() ?? Date()
        
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: earliest)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                // Profile Header
                profileHeader
                
                // Overall Stats
                overallStatsSection
                
                // Domain Breakdown
                domainBreakdownSection
                
                // Achievements
                achievementsSection
                
                // Activity Timeline
                activityTimelineSection
                
                // Quick Actions
                quickActionsSection
            }
            .padding(AppSpacing.lg)
        }
        .background(AppColors.background)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showExportSheet) {
            DataExportSheet()
        }
    }
    
    // MARK: - Profile Header
    
    private var profileHeader: some View {
        VStack(spacing: AppSpacing.md) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppColors.careerAccent, AppColors.creativeAccent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                
                Text(polymathRank.prefix(1))
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(.white)
            }
            
            // Rank
            VStack(spacing: 4) {
                Text(polymathRank)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Member since \(memberSince)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            // XP Badge
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(AppTypography.caption)
                Text("\(totalXP) Total XP")
                    .font(.system(size: 13, weight: .medium))
            }
            .foregroundStyle(AppColors.masteryAccent)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(AppColors.masteryAccent.opacity(0.15))
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
    
    // MARK: - Overall Stats
    
    private var overallStatsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Overview")
                .font(AppTypography.callout).fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: AppSpacing.md) {
                statCard(value: "\(domains.count)", label: "Domains", icon: "square.grid.2x2.fill", color: .blue)
                statCard(value: "\(totalProjects)", label: "Projects", icon: "folder.fill", color: .purple)
                statCard(value: "\(completedProjects)", label: "Completed", icon: "checkmark.circle.fill", color: .green)
                statCard(value: "\(activeHabits)", label: "Habits", icon: "repeat.circle.fill", color: .orange)
                statCard(value: "\(allSkills.count)", label: "Skills", icon: "star.fill", color: .yellow)
                statCard(value: "\(totalSkillLevels)", label: "Levels", icon: "arrow.up.circle.fill", color: .cyan)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)
            
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(0.08))
        )
    }
    
    // MARK: - Domain Breakdown
    
    private var domainBreakdownSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Domain Progress")
                .font(AppTypography.callout).fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            if domains.isEmpty {
                Text("No domains yet")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.vertical, AppSpacing.md)
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(domains.sorted { $0.progress > $1.progress }) { domain in
                        DomainProgressRow(domain: domain)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Achievements
    
    private var achievementsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Achievements")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(earnedAchievements.count)/\(Achievement.all.count)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 70, maximum: 90), spacing: AppSpacing.sm)
            ], spacing: AppSpacing.sm) {
                ForEach(Achievement.all) { achievement in
                    AchievementBadge(
                        achievement: achievement,
                        isEarned: isAchievementEarned(achievement)
                    )
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Activity Timeline
    
    private var activityTimelineSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Recent Activity")
                .font(AppTypography.callout).fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            let recentItems = getRecentActivity()
            
            if recentItems.isEmpty {
                Text("No recent activity")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.vertical, AppSpacing.md)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(recentItems.prefix(5).enumerated()), id: \.element.id) { index, item in
                        ActivityRow(item: item, isLast: index == min(4, recentItems.count - 1))
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Quick Actions
    
    private var quickActionsSection: some View {
        VStack(spacing: AppSpacing.sm) {
            actionButton(title: "Settings", icon: "gearshape.fill", color: .gray) {
                showSettings = true
            }
            
            actionButton(title: "Export Data", icon: "square.and.arrow.up", color: .blue) {
                showExportSheet = true
            }
        }
    }
    
    private func actionButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(color)
                    .frame(width: 24)
                
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            .padding(AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
            )
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Helpers
    
    private var polymathRank: String {
        switch totalSkillLevels {
        case 0..<5: return "Novice"
        case 5..<15: return "Apprentice"
        case 15..<30: return "Adept"
        case 30..<50: return "Expert"
        case 50..<75: return "Master"
        case 75..<100: return "Grandmaster"
        default: return "Polymath"
        }
    }
    
    private var earnedAchievements: [Achievement] {
        Achievement.all.filter { isAchievementEarned($0) }
    }
    
    private func isAchievementEarned(_ achievement: Achievement) -> Bool {
        switch achievement.requirement {
        case .domains(let count): return domains.count >= count
        case .projects(let count): return completedProjects >= count
        case .habits(let count): return activeHabits >= count
        case .skills(let count): return allSkills.count >= count
        case .totalXP(let xp): return totalXP >= xp
        case .skillLevel(let level): return allSkills.contains { $0.level >= level }
        }
    }
    
    private func getRecentActivity() -> [ActivityItem] {
        var items: [ActivityItem] = []
        
        // Recent projects
        for project in allProjects.prefix(3) {
            items.append(ActivityItem(
                id: project.id.uuidString,
                title: project.title,
                subtitle: project.status == .completed ? "Completed" : "Created",
                icon: "folder.fill",
                color: .purple,
                date: project.completedAt ?? project.createdAt
            ))
        }
        
        // Recent habits completed
        for habit in allHabits.filter({ $0.isCompletedToday }).prefix(3) {
            items.append(ActivityItem(
                id: habit.id.uuidString + "_today",
                title: habit.name,
                subtitle: "Completed today",
                icon: "checkmark.circle.fill",
                color: .green,
                date: Date()
            ))
        }
        
        return items.sorted { $0.date > $1.date }
    }
}

// MARK: - Domain Progress Row

struct DomainProgressRow: View {
    let domain: Domain
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            // Icon
            Image(systemName: domain.icon)
                .font(AppTypography.subheadline)
                .foregroundStyle(domain.type.accentColor)
                .frame(width: 24)
            
            // Name and progress
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(domain.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Spacer()
                    
                    Text("\(Int(domain.progress * 100))%")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(domain.type.accentColor)
                }
                
                ProgressView(value: domain.progress)
                    .tint(domain.type.accentColor)
                    .scaleEffect(y: 0.6)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Achievement Badge

struct AchievementBadge: View {
    let achievement: Achievement
    let isEarned: Bool
    
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(isEarned ? achievement.color.opacity(0.2) : AppColors.surface.opacity(0.2))
                    .frame(width: 44, height: 44)
                
                Image(systemName: achievement.icon)
                    .font(.system(size: 18))
                    .foregroundStyle(isEarned ? achievement.color : AppColors.textTertiary)
            }
            
            Text(achievement.name)
                .font(.system(size: 9))
                .foregroundStyle(isEarned ? AppColors.textSecondary : AppColors.textTertiary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
        .frame(width: 70)
        .opacity(isEarned ? 1.0 : 0.5)
    }
}

// MARK: - Activity Row

struct ActivityRow: View {
    let item: ActivityItem
    let isLast: Bool
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            // Timeline
            VStack(spacing: 0) {
                Circle()
                    .fill(item.color)
                    .frame(width: 8, height: 8)
                
                if !isLast {
                    Rectangle()
                        .fill(AppColors.surface.opacity(0.3))
                        .frame(width: 1)
                        .frame(maxHeight: .infinity)
                }
            }
            
            // Content
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                
                HStack(spacing: 4) {
                    Text(item.subtitle)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Text("•")
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Text(item.date, style: .relative)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            Spacer()
        }
        .frame(minHeight: 44)
    }
}

// MARK: - Supporting Types

struct ActivityItem: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let date: Date
}

struct Achievement: Identifiable {
    let id: String
    let name: String
    let icon: String
    let color: Color
    let requirement: AchievementRequirement
    
    enum AchievementRequirement {
        case domains(Int)
        case projects(Int)
        case habits(Int)
        case skills(Int)
        case totalXP(Int)
        case skillLevel(Int)
    }
    
    static let all: [Achievement] = [
        Achievement(id: "first_domain", name: "First Step", icon: "flag.fill", color: .blue, requirement: .domains(1)),
        Achievement(id: "multi_domain", name: "Multifaceted", icon: "square.grid.2x2.fill", color: .purple, requirement: .domains(3)),
        Achievement(id: "first_project", name: "Creator", icon: "folder.fill", color: .green, requirement: .projects(1)),
        Achievement(id: "prolific", name: "Prolific", icon: "folder.fill.badge.plus", color: .orange, requirement: .projects(10)),
        Achievement(id: "habit_starter", name: "Habit Builder", icon: "repeat.circle.fill", color: .cyan, requirement: .habits(3)),
        Achievement(id: "skill_learner", name: "Learner", icon: "star.fill", color: .yellow, requirement: .skills(5)),
        Achievement(id: "xp_1000", name: "1K XP", icon: "sparkles", color: .pink, requirement: .totalXP(1000)),
        Achievement(id: "xp_10000", name: "10K XP", icon: "crown.fill", color: .orange, requirement: .totalXP(10000)),
        Achievement(id: "level_5", name: "Skilled", icon: "star.circle.fill", color: .blue, requirement: .skillLevel(5)),
        Achievement(id: "level_10", name: "Master", icon: "star.circle.fill", color: .purple, requirement: .skillLevel(10)),
    ]
}

#Preview {
    ProfileView()
        .modelContainer(SampleDataProvider.previewContainer)
}
