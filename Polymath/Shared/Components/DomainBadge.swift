import SwiftUI

struct DomainBadge: View {
    let type: DomainType
    let name: String
    var size: Size = .medium
    
    enum Size {
        case small, medium, large
        
        var iconSize: CGFloat {
            switch self {
            case .small: return 12
            case .medium: return 14
            case .large: return 18
            }
        }
        
        var font: Font {
            switch self {
            case .small: return AppTypography.caption
            case .medium: return AppTypography.footnote
            case .large: return AppTypography.subheadline
            }
        }
        
        var padding: CGFloat {
            switch self {
            case .small: return AppSpacing.xxs
            case .medium: return AppSpacing.xs
            case .large: return AppSpacing.sm
            }
        }
    }
    
    var body: some View {
        HStack(spacing: AppSpacing.xxs) {
            Image(systemName: type.icon)
                .font(.system(size: size.iconSize, weight: .semibold))
            
            Text(name)
                .font(size.font)
                .fontWeight(.bold)
        }
        .foregroundStyle(.white) // ✅ White text for best contrast on glass
        .shadow(color: .black.opacity(0.2), radius: 1, x: 0, y: 1)
        .padding(.horizontal, size.padding + 4)
        .padding(.vertical, size.padding)
        .background(badgeBackground)
    }
    
    @ViewBuilder
    private var badgeBackground: some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            Capsule()
                .glassEffect(
                    // Increased opacity slightly for better contrast
                    .regular.tint(type.accentColor.opacity(0.25)),
                    in: .capsule
                )
                .overlay(
                    Capsule()
                        .strokeBorder(.white.opacity(0.2), lineWidth: 0.5)
                )
        } else {
            Capsule()
                .fill(type.accentColor.opacity(0.15))
                .overlay(
                    Capsule()
                        .strokeBorder(type.accentColor.opacity(0.3), lineWidth: 1)
                )
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        DomainBadge(type: .career, name: "Work", size: .small)
        DomainBadge(type: .academic, name: "OMSCS", size: .medium)
        DomainBadge(type: .fitness, name: "Health", size: .large)
        DomainBadge(type: .creative, name: "Film", size: .medium)
        DomainBadge(type: .mastery, name: "Piano", size: .medium)
    }
    .padding()
    .background(AppColors.background)
}

