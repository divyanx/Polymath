import SwiftUI
import Combine

enum AppTourAnchors {
    static let commandOverview = "tour.command.overview"
    static let domainsOverview = "tour.domains.overview"
    static let domainsAdd = "tour.domains.add"
    static let todaySchedule = "tour.today.schedule"
    static let toolsFocus = "tour.tools.focus"
    static let settingsNotifications = "tour.settings.notifications"
}

enum AppTourSpace {
    static let name = "app.tour.space"
}

struct AppTourStep: Identifiable, Equatable {
    let id: String
    let title: String
    let message: String
    let tab: AppTab
    let anchorID: String
}

final class AppTourManager: ObservableObject {
    static let completedKey = "hasCompletedAppTour"
    
    @Published var isActive = false
    @Published var currentIndex = 0
    
    let steps: [AppTourStep] = [
        AppTourStep(
            id: "overview",
            title: "Daily Overview",
            message: "Track your tasks, habits, and focus progress in one glance.",
            tab: .commandCenter,
            anchorID: AppTourAnchors.commandOverview
        ),
        AppTourStep(
            id: "domains.overview",
            title: "Domains Hub",
            message: "Your domains are the life areas you track and grow.",
            tab: .domains,
            anchorID: AppTourAnchors.domainsOverview
        ),
        AppTourStep(
            id: "domains",
            title: "Create Domains",
            message: "Organize life areas like Career, Fitness, or Creative work. Long-press or right-click any habit or task to edit or delete it.",
            tab: .domains,
            anchorID: AppTourAnchors.domainsAdd
        ),
        AppTourStep(
            id: "schedule",
            title: "Plan Your Day",
            message: "Schedule tasks and visualize your day in the timeline.",
            tab: .today,
            anchorID: AppTourAnchors.todaySchedule
        ),
        AppTourStep(
            id: "focus",
            title: "Focus Sessions",
            message: "Run deep work sessions and track focused time.",
            tab: .tools,
            anchorID: AppTourAnchors.toolsFocus
        ),
        AppTourStep(
            id: "notifications",
            title: "Tune Notifications",
            message: "Customize alerts and quiet hours for your workflow.",
            tab: .settings,
            anchorID: AppTourAnchors.settingsNotifications
        )
    ]
    
    var currentStep: AppTourStep? {
        guard steps.indices.contains(currentIndex) else { return nil }
        return steps[currentIndex]
    }
    
    func start() {
        isActive = true
        currentIndex = 0
    }
    
    func startIfNeeded() {
        guard UserDefaults.standard.bool(forKey: Self.completedKey) == false else { return }
        start()
    }
    
    func next() {
        if currentIndex + 1 < steps.count {
            currentIndex += 1
        } else {
            finish()
        }
    }
    
    func back() {
        currentIndex = max(0, currentIndex - 1)
    }
    
    func skip() {
        finish()
    }
    
    private func finish() {
        UserDefaults.standard.set(true, forKey: Self.completedKey)
        isActive = false
    }
}

struct TourAnchorKey: PreferenceKey {
    static var defaultValue: [String: CGRect] = [:]
    
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

extension View {
    func tourAnchor(_ id: String) -> some View {
        background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: TourAnchorKey.self,
                    value: [id: proxy.frame(in: .named(AppTourSpace.name))]
                )
            }
        )
    }
}

struct TourOverlay: View {
    @ObservedObject var manager: AppTourManager
    let anchors: [String: CGRect]
    @State private var calloutSize: CGSize = .zero
    @State private var showTabBanner = false
    @State private var tabBannerText = ""
    @State private var tabBannerIcon = ""
    @State private var lastTab: AppTab?
    @State private var tabBannerTask: Task<Void, Never>?
    
    var body: some View {
        GeometryReader { proxy in
            if manager.isActive, let step = manager.currentStep {
                let safeArea = safeAreaInsets(from: proxy)
                let rawRect = anchors[step.anchorID]
                let isValidRect = rawRect?.width ?? 0 > 2 && rawRect?.height ?? 0 > 2
                let resolvedRect = isValidRect ? (rawRect ?? fallbackRect(in: proxy.size)) : fallbackRect(in: proxy.size)
                let paddedRect = resolvedRect.insetBy(dx: -10, dy: -10)
                let isOffscreen = resolvedRect.maxY < 0
                    || resolvedRect.minY > proxy.size.height
                    || resolvedRect.maxX < 0
                    || resolvedRect.minX > proxy.size.width
                let showHighlight = isValidRect && !isOffscreen
                let highlightRect = showHighlight ? paddedRect : nil
                let anchorRect = showHighlight ? paddedRect : fallbackRect(in: proxy.size)
                
                let calloutWidth = min(320, proxy.size.width - 32)
                let calloutHeight = calloutSize.height == 0 ? 180 : calloutSize.height
                let calloutPosition = calloutPosition(
                    highlightRect: anchorRect,
                    calloutSize: CGSize(width: calloutWidth, height: calloutHeight),
                    in: proxy.size,
                    safeArea: safeAreaInsets(from: proxy)
                )
                let calloutFrame = CGRect(
                    x: calloutPosition.x - (calloutWidth / 2),
                    y: calloutPosition.y - (calloutHeight / 2),
                    width: calloutWidth,
                    height: calloutHeight
                )
                let showScrollHint = !showHighlight
                
                ZStack {
                    overlayMask(rect: highlightRect, in: proxy.size)
                    
                    if showTabBanner {
                        VStack {
                            TourTabBanner(
                                icon: tabBannerIcon,
                                title: tabBannerText
                            )
                            .padding(.top, safeArea.top + 12)
                            
                            Spacer()
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    
                    if let highlightRect {
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(AppColors.careerAccent, lineWidth: 2)
                            .frame(width: highlightRect.width, height: highlightRect.height)
                            .position(x: highlightRect.midX, y: highlightRect.midY)
                            .animation(.none, value: highlightRect)
                            .shadow(color: AppColors.careerAccent.opacity(0.35), radius: 10, x: 0, y: 4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(
                                        LinearGradient(
                                            colors: [
                                                AppColors.careerAccent.opacity(0.85),
                                                AppColors.careerAccent.opacity(0.2)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )

                        TourArrow(
                            highlightRect: highlightRect,
                            calloutFrame: calloutFrame
                        )
                        .animation(.none, value: calloutFrame)
                    }
                    
                    TourCallout(
                        step: step,
                        stepIndex: manager.currentIndex,
                        totalSteps: manager.steps.count,
                        showScrollHint: showScrollHint,
                        onBack: { manager.back() },
                        onNext: { manager.next() },
                        onSkip: { manager.skip() }
                    )
                    .frame(width: calloutWidth)
                    .background(
                        GeometryReader { geometry in
                            Color.clear.preference(key: CalloutSizeKey.self, value: geometry.size)
                        }
                    )
                    .position(calloutPosition)
                    // Never animate position changes — prevents inheriting the CommandCenter
                    // background's 7-second repeatForever animation which causes the callout
                    // to slowly drift/pulsate on macOS.
                    .animation(.none, value: calloutPosition)
                    .onPreferenceChange(CalloutSizeKey.self) { newSize in
                        // Disable animations when updating size to break the feedback loop
                        // where the ambient easeInOut(duration:7) transaction is applied
                        // to this state change, causing 7-second pulsating.
                        var t = Transaction()
                        t.disablesAnimations = true
                        withTransaction(t) { calloutSize = newSize }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .transition(.opacity)
                .onAppear {
                    lastTab = step.tab
                }
                .onChange(of: manager.currentIndex) { _, _ in
                    handleTabBanner(for: step)
                }
                .onChange(of: manager.isActive) { _, isActive in
                    if !isActive {
                        tabBannerTask?.cancel()
                        showTabBanner = false
                        lastTab = nil
                    } else if let current = manager.currentStep {
                        lastTab = current.tab
                    }
                }
            }
        }
    }
    
    private func overlayMask(rect: CGRect?, in size: CGSize) -> some View {
        let fullRect = CGRect(origin: .zero, size: size)
        let path = Path { path in
            path.addRect(fullRect)
            if let rect {
                let cutout = RoundedRectangle(cornerRadius: 16).path(in: rect)
                path.addPath(cutout)
            }
        }
        
        return path.fill(style: FillStyle(eoFill: rect != nil))
            .foregroundStyle(Color.black.opacity(0.55))
    }
    
    private func fallbackRect(in size: CGSize) -> CGRect {
        CGRect(x: size.width * 0.25, y: size.height * 0.35, width: size.width * 0.5, height: 90)
    }
    
    private func calloutPosition(
        highlightRect: CGRect,
        calloutSize: CGSize,
        in size: CGSize,
        safeArea: EdgeInsets
    ) -> CGPoint {
        let horizontalPadding: CGFloat = 16
        let verticalPadding: CGFloat = 14
        
        let preferredBelow = highlightRect.midY < size.height * 0.55
        let desiredY = preferredBelow
            ? highlightRect.maxY + verticalPadding + (calloutSize.height / 2)
            : highlightRect.minY - verticalPadding - (calloutSize.height / 2)
        
        let minY = calloutSize.height / 2 + verticalPadding + safeArea.top
        let maxY = size.height - calloutSize.height / 2 - verticalPadding - safeArea.bottom
        let clampedY = min(max(desiredY, minY), maxY)
        
        let minX = calloutSize.width / 2 + horizontalPadding + safeArea.leading
        let maxX = size.width - calloutSize.width / 2 - horizontalPadding - safeArea.trailing
        let clampedX = min(max(highlightRect.midX, minX), maxX)
        
        return CGPoint(x: clampedX, y: clampedY)
    }

    private func safeAreaInsets(from proxy: GeometryProxy) -> EdgeInsets {
        #if os(iOS)
        return proxy.safeAreaInsets
        #else
        return EdgeInsets()
        #endif
    }
    
    private func handleTabBanner(for step: AppTourStep) {
        let currentTab = step.tab
        defer { lastTab = currentTab }
        guard let lastTab, lastTab != currentTab else { return }
        
        tabBannerTask?.cancel()
        tabBannerText = "Now in \(currentTab.rawValue)"
        tabBannerIcon = currentTab.icon
        showTabBanner = true
        
        tabBannerTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            showTabBanner = false
        }
    }
}

private struct TourTabBanner: View {
    let icon: String
    let title: String
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(AppTypography.subheadline.weight(.semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(AppColors.careerAccent)
                .shadow(color: AppColors.careerAccent.opacity(0.35), radius: 10, x: 0, y: 4)
        )
    }
}

private struct TourArrow: View {
    let highlightRect: CGRect
    let calloutFrame: CGRect
    
    var body: some View {
        let calloutAbove = calloutFrame.maxY < highlightRect.minY
        let calloutBelow = calloutFrame.minY > highlightRect.maxY
        let showArrow = calloutAbove || calloutBelow
        let arrowX = min(max(highlightRect.midX, calloutFrame.minX + 24), calloutFrame.maxX - 24)
        let arrowY = calloutBelow ? calloutFrame.minY - 8 : calloutFrame.maxY + 8
        let rotation: Angle = calloutBelow ? .degrees(180) : .degrees(0)
        
        return Group {
            if showArrow {
                Triangle()
                    .fill(AppColors.careerAccent)
                    .frame(width: 16, height: 10)
                    .rotationEffect(rotation)
                    .position(x: arrowX, y: arrowY)
                    .shadow(color: AppColors.careerAccent.opacity(0.25), radius: 6, x: 0, y: 2)
            }
        }
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct TourCallout: View {
    let step: AppTourStep
    let stepIndex: Int
    let totalSteps: Int
    let showScrollHint: Bool
    let onBack: () -> Void
    let onNext: () -> Void
    let onSkip: () -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Step \(stepIndex + 1) of \(totalSteps)")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textTertiary)
            
            Text(step.title)
                .font(AppTypography.title3)
                .fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            Text(step.message)
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.textSecondary)
            
            if showScrollHint {
                Text("Scroll to find the highlighted area.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            HStack(spacing: AppSpacing.md) {
                Button("Skip") { onSkip() }
                    .buttonStyle(.plain)
                    .font(AppTypography.subheadline.weight(.semibold))
                    .foregroundStyle(AppColors.textSecondary)

                Spacer()

                if stepIndex > 0 {
                    Button("Back") { onBack() }
                        .buttonStyle(.plain)
                        .font(AppTypography.subheadline.weight(.semibold))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Button(stepIndex + 1 == totalSteps ? "Done" : "Next") { onNext() }
                    .buttonStyle(.plain)
                    .font(AppTypography.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(AppColors.careerAccent)
                    )
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surfaceOverlay : AppColors.surface)
                .shadow(
                    color: colorScheme == .dark ? Color.black.opacity(0.4) : Color.black.opacity(0.12),
                    radius: 16, x: 0, y: 8
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(AppColors.borderSubtle.opacity(0.8), lineWidth: 1)
        )
    }
}

private struct CalloutSizeKey: PreferenceKey {
    static var defaultValue: CGSize = .zero
    
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        value = nextValue()
    }
}
