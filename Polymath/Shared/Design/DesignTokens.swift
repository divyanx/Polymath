import SwiftUI

// MARK: - Color Tokens (Refined for elegance)
struct AppColors {
    // Backgrounds - More sophisticated dark theme
    static let background = Color(hex: "0B0B11")
    static let surface = Color(hex: "13131B")
    static let surfaceElevated = Color(hex: "1A1A24")
    static let surfaceOverlay = Color(hex: "21212D")
    
    // Text - Better contrast and hierarchy
    static let textPrimary = Color.white.opacity(0.98)
    static let textSecondary = Color.white.opacity(0.7)
    static let textTertiary = Color.white.opacity(0.5)
    static let textQuaternary = Color.white.opacity(0.3)
    static let textInverse = Color(hex: "0B0B11")
    
    // Refined Domain Colors - More professional palette
    static let careerGradient = LinearGradient(
        colors: [Color(hex: "5B5FE3"), Color(hex: "7C3AED")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let healthGradient = LinearGradient(
        colors: [Color(hex: "059669"), Color(hex: "10B981")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let academicGradient = LinearGradient(
        colors: [Color(hex: "2563EB"), Color(hex: "0891B2")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let creativeGradient = LinearGradient(
        colors: [Color(hex: "DC2626"), Color(hex: "EA580C")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let masteryGradient = LinearGradient(
        colors: [Color(hex: "C2410C"), Color(hex: "9333EA")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    // Refined accent colors
    static let careerAccent = Color(hex: "5B5FE3")
    static let healthAccent = Color(hex: "059669")
    static let academicAccent = Color(hex: "2563EB")
    static let creativeAccent = Color(hex: "DC2626")
    static let masteryAccent = Color(hex: "C2410C")
    
    // Semantic colors
    static let success = Color(hex: "059669")
    static let warning = Color(hex: "D97706")
    static let error = Color(hex: "DC2626")
    static let info = Color(hex: "2563EB")
    
    // Borders & Dividers - More refined
    static let border = Color.white.opacity(0.12)
    static let borderSubtle = Color.white.opacity(0.08)
    static let divider = Color.white.opacity(0.05)
    
    // Glass effect colors
    static let glassWhite = Color.white.opacity(0.1)
    static let glassBlue = Color(hex: "3B82F6").opacity(0.15)
    static let glassPurple = Color(hex: "8B5CF6").opacity(0.15)
}

// MARK: - Typography
struct AppTypography {
    // Hero (for big numbers, dashboard)
    static let heroLarge = Font.system(size: 56, weight: .bold, design: .rounded)
    static let heroMedium = Font.system(size: 44, weight: .bold, design: .rounded)
    
    // Standard Scale
    static let largeTitle = Font.system(size: 34, weight: .bold)
    static let title = Font.system(size: 28, weight: .semibold)
    static let title2 = Font.system(size: 22, weight: .semibold)
    static let title3 = Font.system(size: 20, weight: .semibold)
    static let headline = Font.system(size: 17, weight: .semibold)
    static let body = Font.system(size: 17, weight: .regular)
    static let callout = Font.system(size: 16, weight: .regular)
    static let subheadline = Font.system(size: 15, weight: .regular)
    static let footnote = Font.system(size: 13, weight: .regular)
    static let caption = Font.system(size: 12, weight: .regular)
    static let captionBold = Font.system(size: 12, weight: .semibold)
    
    // Monospace (for metrics, codes)
    static let mono = Font.system(size: 15, weight: .medium, design: .monospaced)
    static let monoSmall = Font.system(size: 13, weight: .medium, design: .monospaced)
}

// MARK: - Spacing (Refined scale for better hierarchy)
struct AppSpacing {
    static let xxxs: CGFloat = 2
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 28
    static let xxl: CGFloat = 40
    static let xxxl: CGFloat = 56
    static let huge: CGFloat = 80
    static let massive: CGFloat = 120
}

// MARK: - Corner Radius
struct AppRadius {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let full: CGFloat = 9999
}

// MARK: - Shadows
struct AppShadows {
    static let subtle = Shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    static let medium = Shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    static let strong = Shadow(color: .black.opacity(0.25), radius: 16, x: 0, y: 8)
    static let glow: (Color) -> Shadow = { color in
        Shadow(color: color.opacity(0.4), radius: 12, x: 0, y: 0)
    }
}

struct Shadow {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

// MARK: - Animation
struct AppAnimation {
    static let quick = Animation.easeOut(duration: 0.15)
    static let standard = Animation.easeInOut(duration: 0.25)
    static let gentle = Animation.easeInOut(duration: 0.4)
    static let spring = Animation.spring(response: 0.4, dampingFraction: 0.7)
    static let bouncy = Animation.spring(response: 0.35, dampingFraction: 0.6)
}

// MARK: - Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

