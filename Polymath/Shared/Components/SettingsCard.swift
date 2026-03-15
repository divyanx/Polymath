import SwiftUI

// MARK: - Settings Section Shell

struct SettingsSectionCard<Content: View>: View {
    let title: String
    var subtitle: String?
    var spacing: CGFloat = 0
    let content: Content
    
    @Environment(\.colorScheme) private var colorScheme
    
    init(
        title: String,
        subtitle: String? = nil,
        spacing: CGFloat = 0,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.spacing = spacing
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppTypography.title3)
                    .foregroundStyle(AppColors.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            
            ZStack(alignment: .topLeading) {
                sectionBackground
                VStack(spacing: spacing) {
                    content
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    
    private var sectionBackground: some View {
        RoundedRectangle(cornerRadius: AppRadius.xl)
            .fill(
                colorScheme == .dark
                ? AppColors.surfaceOverlay.opacity(0.85)
                : AppColors.surfaceElevated.opacity(0.9)
            )
            .shadow(
                color: colorScheme == .dark
                ? Color.black.opacity(0.35)
                : Color.black.opacity(0.08),
                radius: 18, x: 0, y: 10
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.xl)
                    .stroke(AppColors.borderSubtle.opacity(0.8), lineWidth: 1)
            )
            .allowsHitTesting(false) // Background + outline shouldn't block child controls
    }
}

// MARK: - Reusable Row

struct SettingsRow<Trailing: View>: View {
    let title: String
    var detail: String?
    var caption: String?
    var icon: String?
    var iconTint: Color = AppColors.careerAccent
    var showsChevron: Bool = false
    var role: ButtonRole? = nil
    var trailing: Trailing
    var action: (() -> Void)? = nil
    
    init(
        title: String,
        detail: String? = nil,
        caption: String? = nil,
        icon: String? = nil,
        iconTint: Color = AppColors.careerAccent,
        showsChevron: Bool = false,
        role: ButtonRole? = nil,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() },
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.detail = detail
        self.caption = caption
        self.icon = icon
        self.iconTint = iconTint
        self.showsChevron = showsChevron
        self.role = role
        self.trailing = trailing()
        self.action = action
    }
    
    var body: some View {
        Group {
            if let action {
                Button(role: role) {
                    action()
                } label: {
                    rowContent
                }
                .buttonStyle(.plain)
            } else {
                rowContent
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
    }
    
    private var rowContent: some View {
        HStack(spacing: AppSpacing.sm) {
            if let icon {
                iconBadge(systemName: icon, tint: iconTint)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppTypography.body.weight(.semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)
                if let caption {
                    Text(caption)
                        .font(AppTypography.footnote)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(2)
                }
            }
            
            Spacer()
            
            if let detail {
                Text(detail)
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            trailing
            
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(AppColors.textQuaternary)
            }
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm + 2)
        // Make the entire row tappable, not just the text
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
    
    private func iconBadge(systemName: String, tint: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(tint.opacity(0.12))
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: 34, height: 34)
    }
}

// MARK: - Inline Metric

struct SettingsMetricRow: View {
    let title: String
    let value: Int
    var icon: String
    var tint: Color
    
    var body: some View {
        SettingsRow(
            title: title,
            detail: "\(value)",
            icon: icon,
            iconTint: tint
        )
    }
}

#Preview {
    VStack(spacing: AppSpacing.lg) {
        SettingsSectionCard(title: "Preview", subtitle: "Reusable settings shell and rows.") {
            VStack(spacing: 0) {
                SettingsRow(title: "Apple Account", detail: "name@example.com", icon: "applelogo", iconTint: .white, showsChevron: true)
                Divider().overlay(AppColors.divider)
                SettingsRow(
                    title: "Export Data",
                    icon: "square.and.arrow.up",
                    iconTint: AppColors.academicAccent,
                    trailing: {
                        ProgressView().controlSize(.small)
                    }
                )
                Divider().overlay(AppColors.divider)
                SettingsRow(title: "Delete Account", icon: "trash", iconTint: AppColors.error, role: .destructive)
            }
        }
    }
    .padding()
    .background(AppColors.background)
}
