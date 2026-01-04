import SwiftUI

// MARK: - Liquid Background

struct LiquidBackground: View {
    @State private var animate = false
    
    var body: some View {
        ZStack {
            // Base color
            AppColors.background
            
            // Flowing gradient orbs
            ForEach(0..<5) { index in
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                gradientColor(for: index).opacity(0.15),
                                gradientColor(for: index).opacity(0.05),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 300
                        )
                    )
                    .frame(width: 400, height: 400)
                    .offset(
                        x: animate ? randomOffset() : randomOffset(),
                        y: animate ? randomOffset() : randomOffset()
                    )
                    .blur(radius: 80)
                    .animation(
                        Animation.easeInOut(duration: Double.random(in: 15...25))
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 3),
                        value: animate
                    )
            }
        }
        .ignoresSafeArea()
        .onAppear {
            animate = true
        }
    }
    
    private func gradientColor(for index: Int) -> Color {
        let colors = [
            AppColors.careerAccent,
            AppColors.academicAccent,
            AppColors.healthAccent,
            AppColors.creativeAccent,
            AppColors.masteryAccent
        ]
        return colors[index % colors.count]
    }
    
    private func randomOffset() -> CGFloat {
        CGFloat.random(in: -200...200)
    }
}

// MARK: - Liquid Shimmer Modifier

struct LiquidShimmer: ViewModifier {
    @State private var phase: CGFloat = 0
    let color: Color
    
    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    LinearGradient(
                        colors: [
                            .clear,
                            color.opacity(0.3),
                            color.opacity(0.5),
                            color.opacity(0.3),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geometry.size.width * 0.3)
                    .offset(x: -geometry.size.width * 0.3 + phase * geometry.size.width * 1.6)
                    .blur(radius: 20)
                }
                .mask(content)
            )
            .onAppear {
                withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

extension View {
    func liquidShimmer(color: Color = .white) -> some View {
        modifier(LiquidShimmer(color: color))
    }
}

#Preview {
    ZStack {
        LiquidBackground()
        
        VStack(spacing: 20) {
            Text("Liquid Glass Theme")
                .font(AppTypography.largeTitle)
                .foregroundStyle(AppColors.textPrimary)
                .liquidShimmer(color: AppColors.careerAccent)
            
            GlassCard {
                Text("Beautiful glassmorphism")
                    .foregroundStyle(AppColors.textPrimary)
            }
        }
        .padding()
    }
}

