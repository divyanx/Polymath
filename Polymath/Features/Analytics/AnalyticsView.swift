import SwiftUI

// Placeholder analytics view now that skills have been removed.
struct AnalyticsView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("Analytics")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                Text("Analytics are currently simplified. Skills tracking has been removed.")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
        .background(AppColors.background)
    }
}

#Preview {
    AnalyticsView()
}
