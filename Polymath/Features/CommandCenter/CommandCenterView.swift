import SwiftUI

struct CommandCenterView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                Text("Command Center")
                    .font(AppTypography.largeTitle)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Coming in Step 09")
                    .foregroundStyle(AppColors.textSecondary)
            }
            .padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
    }
}

#Preview {
    CommandCenterView()
}

