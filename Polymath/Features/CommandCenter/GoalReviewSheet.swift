import SwiftUI
import SwiftData

struct GoalReviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var domains: [Domain]
    @Query private var vision: [Vision]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Vision Card
                    if let currentVision = vision.first {
                        visionCard(currentVision)
                    }
                    
                    // Domain Progress
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        Text("Domain Progress")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                        
                        ForEach(domains) { domain in
                            domainProgressRow(domain)
                        }
                    }
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .fill(AppColors.surface.opacity(0.2))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppRadius.md)
                                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
                            )
                    )
                    
                    // Weekly Summary
                    weeklySummary
                }
                .padding(AppSpacing.lg)
            }
            .background(AppColors.background)
            .navigationTitle("Goal Review")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 500)
    }
    
    private func visionCard(_ vision: Vision) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Image(systemName: "star.fill")
                    .foregroundStyle(AppColors.masteryAccent)
                
                Text("Your Vision")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
                
                Spacer()
                
                Text("\(vision.timeframeYears) year plan")
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            Text(vision.title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            if !vision.details.isEmpty {
                Text(vision.details)
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(4)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(AppColors.masteryAccent.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(AppColors.masteryAccent.opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    private func domainProgressRow(_ domain: Domain) -> some View {
        HStack(spacing: AppSpacing.md) {
            // Icon
            Circle()
                .fill(domain.type.accentColor.opacity(0.15))
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: domain.displayIcon)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(domain.type.accentColor)
                )
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(domain.name)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(AppColors.surface.opacity(0.5))
                            .frame(height: 4)
                        
                        RoundedRectangle(cornerRadius: 2)
                            .fill(domain.type.accentColor)
                            .frame(width: geometry.size.width * domain.progress, height: 4)
                    }
                }
                .frame(height: 4)
            }
            
            // Percentage
            Text("\(Int(domain.progress * 100))%")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(domain.type.accentColor)
                .frame(width: 40, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
    
    private var weeklySummary: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("This Week")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            HStack(spacing: AppSpacing.lg) {
                statCard(title: "Tasks", value: "12", subtitle: "completed", color: AppColors.careerAccent)
                statCard(title: "Habits", value: "85%", subtitle: "completion", color: AppColors.healthAccent)
                statCard(title: "Focus", value: "8.5h", subtitle: "this week", color: AppColors.academicAccent)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(AppColors.surface.opacity(0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                )
        )
    }
    
    private func statCard(title: String, value: String, subtitle: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(AppColors.textTertiary)
            
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(color)
            
            Text(subtitle)
                .font(.system(size: 9))
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.sm)
                .fill(color.opacity(0.08))
        )
    }
}

#Preview {
    GoalReviewSheet()
        .modelContainer(SampleDataProvider.previewContainer)
}
