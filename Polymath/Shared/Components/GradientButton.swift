import SwiftUI

struct GradientButton: View {
    let title: String
    let icon: String?
    let gradient: LinearGradient
    let action: () -> Void
    
    @State private var isPressed = false
    
    init(
        _ title: String,
        icon: String? = nil,
        gradient: LinearGradient = AppColors.careerGradient,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.gradient = gradient
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.xs) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(AppTypography.callout).fontWeight(.semibold)
                }
                Text(title)
                    .font(AppTypography.headline)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(gradient)
                    .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
            )
            .scaleEffect(isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.3), value: isPressed)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

// Secondary button style
struct SecondaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    
    @State private var isHovered = false
    
    init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.xs) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(AppTypography.subheadline).fontWeight(.medium)
                }
                Text(title)
                    .font(AppTypography.subheadline)
            }
            .foregroundStyle(AppColors.textSecondary)
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.xs)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.sm)
                    .fill(isHovered ? AppColors.surfaceElevated : AppColors.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.sm)
                            .stroke(AppColors.border, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

#Preview {
    VStack(spacing: 20) {
        GradientButton("Start Project", icon: "plus", gradient: AppColors.careerGradient) {}
        GradientButton("Begin Workout", icon: "figure.run", gradient: AppColors.healthGradient) {}
        SecondaryButton("Cancel", icon: "xmark") {}
    }
    .padding()
    .background(AppColors.background)
}

