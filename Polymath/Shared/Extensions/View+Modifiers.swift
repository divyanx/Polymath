import SwiftUI

// MARK: - Custom View Modifiers

struct CardStyle: ViewModifier {
    var padding: CGFloat = AppSpacing.md
    @Environment(\.colorScheme) private var colorScheme
    
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.lg))
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(AppColors.border, lineWidth: 1)
            )
            .shadow(
                color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                radius: 8, x: 0, y: 2
            )
    }
}

struct AdaptiveCardBackground: ViewModifier {
    var cornerRadius: CGFloat = AppRadius.lg
    var opacity: Double = 1.0
    @Environment(\.colorScheme) private var colorScheme
    
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(colorScheme == .dark 
                        ? AppColors.surface.opacity(0.25 * opacity)
                        : Color.white.opacity(0.95 * opacity)
                    )
                    .shadow(
                        color: colorScheme == .light ? Color.black.opacity(0.08) : Color.clear,
                        radius: 12, x: 0, y: 4
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        colorScheme == .dark 
                            ? Color.white.opacity(0.08)
                            : Color.black.opacity(0.06),
                        lineWidth: 1
                    )
            )
    }
}

struct GlowEffect: ViewModifier {
    let color: Color
    var radius: CGFloat = 12
    
    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(0.4), radius: radius, x: 0, y: 0)
    }
}

struct ShimmerEffect: ViewModifier {
    @State private var phase: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [.clear, .white.opacity(0.1), .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .offset(x: -geometry.size.width + phase * geometry.size.width * 2)
                }
                .mask(content)
            )
            .onAppear {
                withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

// MARK: - View Extensions

extension View {
    func cardStyle(padding: CGFloat = AppSpacing.md) -> some View {
        modifier(CardStyle(padding: padding))
    }
    
    func adaptiveCard(cornerRadius: CGFloat = AppRadius.lg, opacity: Double = 1.0) -> some View {
        modifier(AdaptiveCardBackground(cornerRadius: cornerRadius, opacity: opacity))
    }
    
    func glow(_ color: Color, radius: CGFloat = 12) -> some View {
        modifier(GlowEffect(color: color, radius: radius))
    }
    
    func shimmer() -> some View {
        modifier(ShimmerEffect())
    }
    
    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        Text("Card Style")
            .foregroundStyle(AppColors.textPrimary)
            .cardStyle()
        
        Text("Glow Effect")
            .font(AppTypography.headline)
            .foregroundStyle(.white)
            .padding()
            .background(AppColors.careerAccent)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md))
            .glow(AppColors.careerAccent)
        
        Text("Loading...")
            .font(AppTypography.body)
            .foregroundStyle(AppColors.textSecondary)
            .shimmer()
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppColors.background)
}

