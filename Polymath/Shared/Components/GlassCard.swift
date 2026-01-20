import SwiftUI

// MARK: - Transparent Tinted Glass Card (Apple Liquid Glass Pattern)

struct GlassCard<Content: View>: View {
    let content: Content
    var tint: Color = .white
    var padding: CGFloat = AppSpacing.md
    var cornerRadius: CGFloat = AppRadius.lg
    
    // Accessibility: Respects Reduce Transparency setting
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme
    
    init(
        tint: Color = .white,
        padding: CGFloat = AppSpacing.md,
        cornerRadius: CGFloat = AppRadius.lg,
        @ViewBuilder content: () -> Content
    ) {
        self.tint = tint
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(glassBackground)
    }
    
    @ViewBuilder
    private var glassBackground: some View {
        // Accessibility: Solid background when Reduce Transparency is enabled
        if reduceTransparency {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(colorScheme == .dark ? Color(hex: "1C1C1E") : Color.white)
        } else {
            #if os(iOS)
            // ✅ Native Liquid Glass - transparent with tint
            RoundedRectangle(cornerRadius: cornerRadius)
                .glassEffect(
                    .regular.tint(tint.opacity(0.3)),
                    in: .rect(cornerRadius: cornerRadius)
                )
            #elseif os(macOS)
            // ✅ Native Liquid Glass - transparent with tint
            RoundedRectangle(cornerRadius: cornerRadius)
                .glassEffect(
                    .regular.tint(tint.opacity(0.3)),
                    in: .rect(cornerRadius: cornerRadius)
                )
            #else
            if #available(iOS 15.0, macOS 12.0, *) {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(
                        colorScheme == .dark
                            ? LinearGradient(
                                colors: [
                                    Color.white.opacity(0.08),
                                    Color.white.opacity(0.04)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            : LinearGradient(
                                colors: [
                                    Color.white.opacity(0.9),
                                    Color.white.opacity(0.7)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                    )
                    .shadow(
                        color: colorScheme == .dark
                            ? Color.black.opacity(0.3)
                            : Color.black.opacity(0.08),
                        radius: 12,
                        x: 0,
                        y: 4
                    )
            } else {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(colorScheme == .dark
                        ? Color.white.opacity(0.06)
                        : Color.white.opacity(0.8)
                    )
            }
            #endif
        }
    }
}

// MARK: - Elevated Glass Card (Interactive with Glow)

struct GlassCardElevated<Content: View>: View {
    let content: Content
    var tint: Color = AppColors.academicAccent
    var padding: CGFloat = AppSpacing.md
    var cornerRadius: CGFloat = AppRadius.lg
    
    init(
        tint: Color = AppColors.academicAccent,
        padding: CGFloat = AppSpacing.md,
        cornerRadius: CGFloat = AppRadius.lg,
        @ViewBuilder content: () -> Content
    ) {
        self.tint = tint
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(elevatedGlassBackground)
            .shadow(color: tint.opacity(0.25), radius: 25, x: 0, y: 10)
    }
    
    @ViewBuilder
    private var elevatedGlassBackground: some View {
        #if os(iOS)
        // ✅ Native Liquid Glass - transparent, tinted, interactive
        RoundedRectangle(cornerRadius: cornerRadius)
            .glassEffect(
                .regular
                    .tint(tint.opacity(0.4))
                    .interactive(),
                in: .rect(cornerRadius: cornerRadius)
            )
        #elseif os(macOS)
        // ✅ Native Liquid Glass - transparent, tinted, interactive
        RoundedRectangle(cornerRadius: cornerRadius)
            .glassEffect(
                .regular
                    .tint(tint.opacity(0.4))
                    .interactive(),
                in: .rect(cornerRadius: cornerRadius)
            )
        #else
        if #available(iOS 15.0, macOS 12.0, *) {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            tint.opacity(0.15),
                            tint.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        } else {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(tint.opacity(0.12))
        }
        #endif
    }
}

// MARK: - Ultra Thin Glass (Barely There)

struct GlassCardSubtle<Content: View>: View {
    let content: Content
    var tint: Color = .white
    var padding: CGFloat = AppSpacing.md
    var cornerRadius: CGFloat = AppRadius.lg
    
    init(
        tint: Color = .white,
        padding: CGFloat = AppSpacing.md,
        cornerRadius: CGFloat = AppRadius.lg,
        @ViewBuilder content: () -> Content
    ) {
        self.tint = tint
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(subtleGlassBackground)
    }
    
    @ViewBuilder
    private var subtleGlassBackground: some View {
        #if os(iOS)
        // ✅ Ultra thin - nearly invisible, just a hint
        RoundedRectangle(cornerRadius: cornerRadius)
            .glassEffect(
                .regular.tint(tint.opacity(0.15)),
                in: .rect(cornerRadius: cornerRadius)
            )
        #elseif os(macOS)
        // ✅ Ultra thin - nearly invisible, just a hint
        RoundedRectangle(cornerRadius: cornerRadius)
            .glassEffect(
                .regular.tint(tint.opacity(0.15)),
                in: .rect(cornerRadius: cornerRadius)
            )
        #else
        if #available(iOS 15.0, macOS 12.0, *) {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(tint.opacity(0.05))
        } else {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(tint.opacity(0.04))
        }
        #endif
    }
}

// MARK: - Glass Button Style

struct GlassButtonStyle: ButtonStyle {
    var tint: Color
    var cornerRadius: CGFloat
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
            .background(
                Group {
                    #if os(iOS)
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .glassEffect(
                            .regular
                                .tint(tint.opacity(configuration.isPressed ? 0.8 : 0.6))
                                .interactive(),
                            in: .rect(cornerRadius: cornerRadius)
                        )
                    #elseif os(macOS)
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .glassEffect(
                            .regular
                                .tint(tint.opacity(configuration.isPressed ? 0.8 : 0.6))
                                .interactive(),
                            in: .rect(cornerRadius: cornerRadius)
                        )
                    #else
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(tint.opacity(configuration.isPressed ? 0.9 : 0.8))
                    #endif
                }
            )
            .onChange(of: configuration.isPressed) {
                if configuration.isPressed {
                    HapticsManager.shared.play(.selection)
                }
            }
    }
}

// MARK: - Glass Button

struct GlassButton: View {
    let title: String
    var icon: String? = nil
    var tint: Color = .blue
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .font(AppTypography.headline)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, AppSpacing.md)
        }
        .buttonStyle(GlassButtonStyle(tint: tint, cornerRadius: AppRadius.md))
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        // Colorful background to showcase transparency
        LinearGradient(
            colors: [
                Color.purple,
                Color.blue,
                Color.cyan,
                Color.green.opacity(0.8)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        
        // Decorative circles for depth
        Circle()
            .fill(Color.pink.opacity(0.5))
            .frame(width: 200)
            .blur(radius: 60)
            .offset(x: -100, y: -200)
        
        Circle()
            .fill(Color.orange.opacity(0.5))
            .frame(width: 300)
            .blur(radius: 80)
            .offset(x: 150, y: 100)
        
        VStack(spacing: 24) {
            Text("Liquid Glass")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(.white)
            
            // Subtle glass
            GlassCardSubtle(tint: .white) {
                Text("Subtle Glass - Barely There")
                    .foregroundStyle(.white)
            }
            
            // Regular tinted glass
            GlassCard(tint: .purple) {
                VStack(spacing: 8) {
                    Text("Transparent Tinted Glass")
                        .font(AppTypography.headline)
                    Text("See the colors behind")
                        .font(AppTypography.caption)
                }
                .foregroundStyle(.white)
            }
            
            // Elevated with glow
            GlassCardElevated(tint: .cyan) {
                VStack(spacing: 8) {
                    Text("Elevated Glass")
                        .font(AppTypography.headline)
                    Text("Interactive with glow")
                        .font(AppTypography.caption)
                }
                .foregroundStyle(.white)
            }
            
            // Glass buttons
            HStack(spacing: 16) {
                GlassButton(title: "Blue", icon: "star.fill", tint: .blue) { }
                GlassButton(title: "Green", icon: "leaf.fill", tint: .green) { }
                GlassButton(title: "Pink", icon: "heart.fill", tint: .pink) { }
            }
        }
        .padding()
    }
}
