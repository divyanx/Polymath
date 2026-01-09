import SwiftUI

struct ProfileView: View {
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                Text("Profile & Settings")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Skills have been removed. Profile stats are simplified.")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(AppSpacing.lg)
        }
        .background(AppColors.background)
    }
}

#Preview {
    ProfileView()
}
