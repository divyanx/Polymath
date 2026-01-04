import SwiftUI

struct OnboardingView: View {
    @Binding var isPresented: Bool
    
    var body: some View {
        VStack(spacing: AppSpacing.xl) {
            Spacer()
            
            Image(systemName: "brain.head.profile")
                .font(.system(size: 80))
                .foregroundStyle(AppColors.careerGradient)
            
            Text("Welcome to PolymathOS")
                .font(AppTypography.title)
                .foregroundStyle(AppColors.textPrimary)
            
            Text("Your operating system for a multi-dimensional life.")
                .font(AppTypography.body)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            
            Spacer()
            
            GradientButton("Get Started", icon: "arrow.right") {
                isPresented = false
            }
            .padding(.bottom, AppSpacing.xxl)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
    }
}

#Preview {
    OnboardingView(isPresented: .constant(true))
}

