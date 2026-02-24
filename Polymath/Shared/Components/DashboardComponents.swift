import SwiftUI

// MARK: - Card Container Modifier

/// Applies the standard dashboard card styling: padded, rounded, adaptive
/// light/dark background, subtle border, and a soft shadow in light mode.
struct DashboardCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .padding(AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.lg)
                            .stroke(
                                colorScheme == .dark
                                    ? Color.white.opacity(0.08)
                                    : Color.black.opacity(0.08),
                                lineWidth: 1
                            )
                    )
                    .shadow(
                        color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.06),
                        radius: 8, x: 0, y: 2
                    )
            )
    }
}

extension View {
    /// Wraps a `VStack` (or any view) in the standard dashboard card appearance.
    func dashboardCard() -> some View {
        modifier(DashboardCardModifier())
    }
}

// MARK: - Stat Card

/// A compact stat tile used in dashboard overview grids.
/// Displays an icon, a bold numeric value, and a descriptor label.
struct DashboardStatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(color)

            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)

            Text(label)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(color.opacity(colorScheme == .dark ? 0.12 : 0.08))
        )
    }
}

// MARK: - Empty State

/// Placeholder shown when a dashboard section has no data yet.
struct DashboardEmptyState: View {
    let icon: String
    let message: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(AppColors.textTertiary.opacity(0.6))

            Text(message)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
}

// MARK: - Status Badge

/// A pill badge showing a `ProjectStatus` with an appropriate color.
struct DashboardStatusBadge: View {
    let status: ProjectStatus

    var body: some View {
        Text(status.rawValue.capitalized)
            .lineLimit(1)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(dashboardStatusColor(status))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(dashboardStatusColor(status).opacity(0.15))
            )
    }
}

func dashboardStatusColor(_ status: ProjectStatus) -> Color {
    switch status {
    case .planning:   return AppColors.textTertiary
    case .inProgress: return AppColors.academicAccent
    case .onHold:     return AppColors.warning
    case .completed:  return AppColors.success
    case .cancelled:  return AppColors.error
    }
}
