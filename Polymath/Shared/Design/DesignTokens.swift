import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// MARK: - Color Tokens (Adaptive for Light & Dark modes)
struct AppColors {
    // Backgrounds - Adaptive colors
    static let background = Color("Background", bundle: nil)
    static let surface = Color("Surface", bundle: nil)
    static let surfaceElevated = Color("SurfaceElevated", bundle: nil)
    static let surfaceOverlay = Color("SurfaceOverlay", bundle: nil)
    
    // Fallback backgrounds for when asset catalog colors aren't available
    static let backgroundDark = Color(hex: "0B0B11")
    static let backgroundLight = Color(hex: "F8F9FA")
    static let surfaceDark = Color(hex: "13131B")
    static let surfaceLight = Color(hex: "FFFFFF")
    
    // Text - Adaptive colors
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
    static let textTertiary = Color("TextTertiary", bundle: nil)
    static let textQuaternary = Color("TextQuaternary", bundle: nil)
    static let textInverse = Color("TextInverse", bundle: nil)
    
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
    
    // Borders & Dividers - Adaptive
    static let border = Color("Border", bundle: nil)
    static let borderSubtle = Color("BorderSubtle", bundle: nil)
    static let divider = Color("Divider", bundle: nil)
    
    // Glass effect colors
    static let glassWhite = Color.white.opacity(0.1)
    static let glassBlue = Color(hex: "3B82F6").opacity(0.15)
    static let glassPurple = Color(hex: "8B5CF6").opacity(0.15)
    
    // MARK: - Card backgrounds (adaptive)
    // For light mode: white with shadow, for dark mode: dark surface with border
    static let cardBackground = Color("CardBackground", bundle: nil)
    static let cardBackgroundElevated = Color("CardBackgroundElevated", bundle: nil)
    
    // MARK: - Adaptive helpers
    #if os(iOS)
    static func adaptive(light: Color, dark: Color) -> Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
    #else
    static func adaptive(light: Color, dark: Color) -> Color {
        Color(NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(dark) : NSColor(light)
        })
    }
    #endif
}

// MARK: - Typography (Dynamic Type Support)
// All fonts now use Apple's semantic text styles that automatically
// scale with the user's preferred text size settings.
struct AppTypography {
    // Hero (for big numbers, dashboard) - uses relative sizing
    static let heroLarge = Font.system(.largeTitle, design: .rounded, weight: .bold)
    static let heroMedium = Font.system(.title, design: .rounded, weight: .bold)
    
    // Standard Scale - Uses semantic styles that respect Dynamic Type
    static let largeTitle = Font.largeTitle.weight(.bold)
    static let title = Font.title.weight(.semibold)
    static let title2 = Font.title2.weight(.semibold)
    static let title3 = Font.title3.weight(.semibold)
    static let headline = Font.headline
    static let body = Font.body
    static let callout = Font.callout
    static let subheadline = Font.subheadline
    static let footnote = Font.footnote
    static let caption = Font.caption
    static let captionBold = Font.caption.weight(.semibold)
    static let caption2 = Font.caption2
    
    // Monospace (for metrics, codes) - still scales with Dynamic Type
    static let mono = Font.system(.subheadline, design: .monospaced, weight: .medium)
    static let monoSmall = Font.system(.caption, design: .monospaced, weight: .medium)
}

// MARK: - Scaled Metrics
// Use these for custom values that should scale with Dynamic Type
struct ScaledValues {
    @ScaledMetric(relativeTo: .body) static var iconSize: CGFloat = 24
    @ScaledMetric(relativeTo: .caption) static var smallIconSize: CGFloat = 16
    @ScaledMetric(relativeTo: .title) static var largeIconSize: CGFloat = 32
    @ScaledMetric(relativeTo: .body) static var buttonHeight: CGFloat = 44
    @ScaledMetric(relativeTo: .caption) static var badgeSize: CGFloat = 20
}

// MARK: - Accessibility Helpers
struct AccessibilitySettings {
    /// Check if Reduce Motion is enabled
    static var reduceMotion: Bool {
        #if os(iOS)
        return UIAccessibility.isReduceMotionEnabled
        #else
        return NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        #endif
    }
    
    /// Check if Reduce Transparency is enabled
    static var reduceTransparency: Bool {
        #if os(iOS)
        return UIAccessibility.isReduceTransparencyEnabled
        #else
        return NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
        #endif
    }
    
    /// Check if Bold Text is enabled
    static var boldTextEnabled: Bool {
        #if os(iOS)
        return UIAccessibility.isBoldTextEnabled
        #else
        return false // macOS doesn't have system-wide bold text setting
        #endif
    }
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

// MARK: - Layout Utilities
struct AppLayout {
    /// Calculates the optimal card width for a horizontal scroll layout
    /// - Parameters:
    ///   - availableWidth: The total available width for the container
    ///   - itemCount: Number of items to display
    ///   - minWidth: Minimum card width
    ///   - maxWidth: Maximum card width
    ///   - spacing: Spacing between cards
    ///   - padding: Horizontal padding on the container
    /// - Returns: The calculated card width, clamped between minWidth and maxWidth
    static func calculateCardWidth(
        availableWidth: CGFloat,
        itemCount: Int,
        minWidth: CGFloat,
        maxWidth: CGFloat,
        spacing: CGFloat,
        padding: CGFloat = 0
    ) -> CGFloat {
        guard itemCount > 0, availableWidth > 0, availableWidth != .infinity else {
            return minWidth
        }
        
        let effectiveWidth = availableWidth - (padding * 2)
        let totalSpacing = spacing * CGFloat(max(0, itemCount - 1))
        let availableForCards = effectiveWidth - totalSpacing
        let idealWidth = availableForCards / CGFloat(itemCount)
        
        return min(maxWidth, max(minWidth, idealWidth))
    }
    
    /// Returns whether the current layout should use compact (mobile) styling
    static func isCompactWidth(_ width: CGFloat) -> Bool {
        width < 500
    }
    
    /// Returns the appropriate horizontal padding for a given width
    static func horizontalPadding(for width: CGFloat) -> CGFloat {
        if width < 500 {
            return AppSpacing.sm // 12
        } else if width < 880 {
            return AppSpacing.md // 16
        } else {
            return 32
        }
    }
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

