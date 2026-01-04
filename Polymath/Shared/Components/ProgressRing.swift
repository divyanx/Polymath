import SwiftUI

struct ProgressRing: View {
    let progress: Double // 0.0 to 1.0
    var lineWidth: CGFloat = 8
    var size: CGFloat = 60
    var gradient: LinearGradient = AppColors.academicGradient
    var showPercentage: Bool = true
    
    private var normalizedProgress: Double {
        min(max(progress, 0), 1)
    }
    
    var body: some View {
        ZStack {
            // Background ring
            Circle()
                .stroke(AppColors.border, lineWidth: lineWidth)
            
            // Progress ring
            Circle()
                .trim(from: 0, to: normalizedProgress)
                .stroke(
                    gradient,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6), value: progress)
            
            // Percentage text
            if showPercentage {
                Text("\(Int(normalizedProgress * 100))%")
                    .font(size > 50 ? AppTypography.caption : AppTypography.monoSmall)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
            }
        }
        .frame(width: size, height: size)
    }
}

// Linear progress bar variant
struct ProgressBar: View {
    let progress: Double
    var height: CGFloat = 8
    var gradient: LinearGradient = AppColors.academicGradient
    var showLabel: Bool = false
    
    private var normalizedProgress: Double {
        min(max(progress, 0), 1)
    }
    
    var body: some View {
        VStack(alignment: .trailing, spacing: AppSpacing.xxs) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: height / 2)
                        .fill(AppColors.border)
                    
                    // Progress
                    RoundedRectangle(cornerRadius: height / 2)
                        .fill(gradient)
                        .frame(width: geometry.size.width * normalizedProgress)
                        .animation(.spring(response: 0.5), value: progress)
                }
            }
            .frame(height: height)
            
            if showLabel {
                Text("\(Int(normalizedProgress * 100))%")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }
}

#Preview {
    VStack(spacing: 30) {
        HStack(spacing: 20) {
            ProgressRing(progress: 0.75, gradient: AppColors.careerGradient)
            ProgressRing(progress: 0.45, gradient: AppColors.healthGradient)
            ProgressRing(progress: 0.90, gradient: AppColors.creativeGradient)
        }
        
        VStack(spacing: 12) {
            ProgressBar(progress: 0.65, gradient: AppColors.academicGradient)
            ProgressBar(progress: 0.30, gradient: AppColors.masteryGradient, showLabel: true)
        }
        .padding(.horizontal)
    }
    .padding()
    .background(AppColors.background)
}

