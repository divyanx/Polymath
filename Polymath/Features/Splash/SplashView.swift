import SwiftUI

struct SplashView: View {
    @State private var isActive = false
    @State private var size = 0.8
    @State private var opacity = 0.5
    
    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Logo Icon
                Image("AppLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: AppColors.careerAccent.opacity(0.3), radius: 10, x: 0, y: 5)
                
                VStack(spacing: 8) {
                    // App Name
                    Text("Polymath")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(AppColors.textPrimary)
                    
                    // Tagline
                    Text("Master your dimensions")
                        .font(AppTypography.body)
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            .scaleEffect(size)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeIn(duration: 1.2)) {
                    self.size = 1.0
                    self.opacity = 1.0
                }
            }
        }
    }
}

#Preview {
    SplashView()
}
