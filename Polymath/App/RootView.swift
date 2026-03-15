import SwiftUI
import SwiftData
import CoreData
#if os(iOS)
import UIKit
#endif

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var tourManager: AppTourManager
    @AppStorage(AppSettingKeys.selectedTab) private var selectedTabRaw: String = AppTab.commandCenter.rawValue
    @AppStorage(AppSettingKeys.hasLaunchedBefore) private var hasLaunchedBefore = false
    @AppStorage(AppSettingKeys.didRequestNotificationPermissions) private var didRequestNotificationPermissions = false
    @State private var selectedTabState: AppTab = .commandCenter
    @State private var showOnboarding = false
    @State private var sidebarSelection: SidebarSelection?
    @Environment(\.scenePhase) private var scenePhase
#if os(iOS)
    @State private var didSetMinWindowSize = false
#endif
    
    var body: some View {
        ZStack {
            Group {
                #if os(iOS)
                if UIDevice.current.userInterfaceIdiom == .pad {
                    iPadLayout
                } else {
                    iPhoneLayout
                }
                #elseif os(macOS)
                macOSLayout
                #endif
            }
            
        }
        .coordinateSpace(name: AppTourSpace.name)
        .onAppear {
            selectedTabState = AppTab(rawValue: selectedTabRaw) ?? .commandCenter
            checkFirstLaunch()
#if os(iOS) || os(macOS)
            NotificationService.shared.registerDefaults()
            NotificationCoordinator.shared.setContext(modelContext)
            NotificationCoordinator.shared.rescheduleAll(debounce: true)
            WidgetDataStore.registerDefaults()
            WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
#endif
#if os(iOS)
            // Only request for returning users; new users get prompted after onboarding
            if !showOnboarding {
                requestNotificationPermissionsIfNeeded()
            }
#endif
#if os(iOS)
            if SyncManager.isCloudKitEnabled {
                RemoteNotificationRegistrar.registerIfNeeded()
            }
#endif
#if os(iOS)
            FocusSessionManager.shared.processLiveActivityStateIfNeeded()
#endif
#if os(iOS)
            applyMinimumWindowSizeIfNeeded()
#endif
            FocusSessionManager.shared.checkForPendingRecovery()
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                FocusSessionManager.shared.persistStateForBackground()
            case .active:
#if os(iOS)
                FocusSessionManager.shared.processLiveActivityStateIfNeeded()
                FocusSessionManager.shared.refreshTimerFromEndDate()
#endif
            default:
                break
            }
        }
        .onChange(of: showOnboarding) { _, isPresented in
            if isPresented == false {
                tourManager.startIfNeeded()
#if os(iOS)
                // For new users: request notifications after onboarding completes
                requestNotificationPermissionsIfNeeded()
#endif
            }
        }
        // When "Clear All Data" resets hasLaunchedBefore → false, immediately show onboarding
        .onChange(of: hasLaunchedBefore) { _, newValue in
            if !newValue {
                showOnboarding = true
                hasLaunchedBefore = true   // prevent re-triggering on next launch
            }
        }
        .onChange(of: tourManager.isActive) { _, isActive in
            guard isActive, let step = tourManager.currentStep else { return }
            selectedTabState = step.tab
            selectedTabRaw = step.tab.rawValue
        }
        .onChange(of: tourManager.currentIndex) { _, _ in
            guard tourManager.isActive, let step = tourManager.currentStep else { return }
            selectedTabState = step.tab
            selectedTabRaw = step.tab.rawValue
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave, object: modelContext)) { _ in
            NotificationCoordinator.shared.rescheduleAll(debounce: true)
            WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
        }
        .onChange(of: selectedTabRaw) { _, newValue in
            if let tab = AppTab(rawValue: newValue), tab != selectedTabState {
                selectedTabState = tab
            }
        }
        .onboardingPresenter(isPresented: $showOnboarding)
        .overlayPreferenceValue(TourAnchorKey.self) { anchors in
            TourOverlay(manager: tourManager, anchors: anchors)
        }
    }

#if os(iOS)
    @MainActor
    private func requestNotificationPermissionsIfNeeded() {
        guard didRequestNotificationPermissions == false else { return }
        Task { @MainActor in
            let status = await NotificationService.shared.authorizationStatus()
            if status == .notDetermined {
                _ = await NotificationService.shared.requestAuthorization()
                NotificationCoordinator.shared.rescheduleAll(debounce: true)
            }
            didRequestNotificationPermissions = true
        }
    }
#endif
    
    // MARK: - iPhone Layout (Tab Bar)
    private var iPhoneLayout: some View {
        TabView(selection: selectedTabBinding) {
            CommandCenterView()
                .tabItem {
                    Label("Command", systemImage: "square.grid.2x2.fill")
                }
                .tag(AppTab.commandCenter)
            
            DomainListView()
                .tabItem {
                    Label("Domains", systemImage: "folder.fill")
                }
                .tag(AppTab.domains)
            
            TodayView()
                .tabItem {
                    Label("Today", systemImage: "calendar")
                }
                .tag(AppTab.today)
            
            ToolsView()
                .tabItem {
                    Label("Tools", systemImage: "hammer")
                }
                .tag(AppTab.tools)
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(AppTab.settings)
        }
        .tint(AppColors.careerAccent)
    }
    
    // MARK: - iPad Layout (Sidebar + Tab Bar hybrid)
    private var iPadLayout: some View {
        NavigationSplitView {
            SidebarView(selectedTab: selectedTabBinding, selection: $sidebarSelection)
                .navigationSplitViewColumnWidth(min: 260, ideal: 280, max: 320)
        } detail: {
            detailView
        }
        .tint(AppColors.careerAccent)
    }
    
    // MARK: - macOS Layout (Native Sidebar)
    private var macOSLayout: some View {
        NavigationSplitView {
            SidebarView(selectedTab: selectedTabBinding, selection: $sidebarSelection)
                .navigationSplitViewColumnWidth(min: 260, ideal: 280, max: 320)
        } detail: {
            // Mirror iPad behavior so selected tab drives the detail view
            detailView
        }
        .tint(AppColors.careerAccent)
        #if os(macOS)
        // Keep toolbar items (edit/plus and Today toggle) but remove the chrome background
        .toolbarBackground(.hidden, for: .windowToolbar)
        #endif
        .background(AppColors.background.ignoresSafeArea())
    }
    
    @ViewBuilder
    private var detailView: some View {
        let selection = sidebarSelection ?? .tab(selectedTab)
        switch selection {
        case .tab(let tab):
            switch tab {
            case .commandCenter:
                CommandCenterView()
            case .domains:
                DomainListView()
            case .today:
                TodayView()
            case .tools:
                ToolsView()
            case .settings:
                SettingsView()
            }
        case .domain(let id):
            if let domain = fetchDomain(id: id) {
                DomainDetailView(domain: domain)
            } else {
                Text("Domain not found")
            }
        case .analytics:
            AnalyticsView()
        }
    }

    private func fetchDomain(id: UUID) -> Domain? {
        var descriptor = FetchDescriptor<Domain>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        do {
            return try modelContext.fetch(descriptor).first
        } catch {
            DebugLog.log("❌ RootView: fetchDomain failed: \(error)")
            return nil
        }
    }
    
    private var selectedTabBinding: Binding<AppTab> {
        Binding(
            get: { selectedTabState },
            set: { newValue in
                selectedTabState = newValue
                selectedTabRaw = newValue.rawValue
            }
        )
    }
    
    private var selectedTab: AppTab {
        selectedTabState
    }
    
    private func checkFirstLaunch() {
        if !hasLaunchedBefore {
            showOnboarding = true
            hasLaunchedBefore = true
        }
    }

    #if os(iOS)
    private func applyMinimumWindowSizeIfNeeded() {
        guard !didSetMinWindowSize else { return }
        
        #if targetEnvironment(macCatalyst)
        let minSize = CGSize(width: 1000, height: 700)
        #else
        guard UIDevice.current.userInterfaceIdiom == .pad else { return }
        let minSize = CGSize(width: 700, height: 700)
        #endif
        
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        
        for scene in scenes {
            if let restrictions = scene.sizeRestrictions {
                restrictions.minimumSize = minSize
                didSetMinWindowSize = true
            }
        }
    }
    #endif
}

enum AppTab: String, CaseIterable {
    case commandCenter = "Command Center"
    case domains = "Domains"
    case today = "Today"
    case tools = "Tools"
    case settings = "Settings"
    
    var icon: String {
        switch self {
        case .commandCenter: return "square.grid.2x2.fill"
        case .domains: return "folder.fill"
        case .today: return "calendar"
        case .tools: return "hammer"
        case .settings: return "gearshape.fill"
        }
    }
}

// MARK: - Platform-adaptive onboarding presenter

private extension View {
    /// Uses fullScreenCover on iOS (truly immersive) and falls back to sheet on macOS
    /// where fullScreenCover is unavailable. Defined as a @ViewBuilder function so the
    /// two branches can return different concrete types without breaking `some View`.
    @ViewBuilder
    func onboardingPresenter(isPresented: Binding<Bool>) -> some View {
        #if os(iOS)
        self.fullScreenCover(isPresented: isPresented) {
            OnboardingView(isPresented: isPresented)
        }
        #else
        self.sheet(isPresented: isPresented) {
            OnboardingView(isPresented: isPresented)
                .frame(minWidth: 680, minHeight: 760)
        }
        #endif
    }
}

#Preview {
    RootView()
        .modelContainer(for: [Vision.self, Domain.self, Project.self, Habit.self, ProjectTask.self], inMemory: true)
        .environmentObject(AppTourManager())
}

// MARK: - Tools View (Productivity utilities)

struct ToolsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var tourManager: AppTourManager
    @StateObject private var focusManager = FocusSessionManager.shared
    @State private var showFocusSession = false
    @State private var showQuickEntry = false
    @State private var showGoalReview = false
    
    var body: some View {
        NavigationStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(spacing: AppSpacing.lg) {
                        toolsHeader
                        toolsGrid
                    }
                    .padding(AppSpacing.lg)
                }
                .background(AppColors.background)
                .navigationTitle("Tools")
                .onAppear {
                    if tourManager.isActive {
                        scrollToTourStep(using: scrollProxy)
                    }
                }
                .onChange(of: tourManager.currentIndex) { _, _ in
                    scrollToTourStep(using: scrollProxy)
                }
                .onChange(of: tourManager.isActive) { _, isActive in
                    if isActive {
                        scrollToTourStep(using: scrollProxy)
                    }
                }
            }
        }
        .sheet(isPresented: $showFocusSession) {
            FocusSessionView(manager: focusManager)
        }
        .sheet(isPresented: $showQuickEntry) {
            QuickEntryView()
        }
        .sheet(isPresented: $showGoalReview) {
            GoalReviewSheet()
        }
    }
    
    private var toolsHeader: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Productivity Suite")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text("Focus, capture quick tasks, and review goals in one place.")
                .font(AppTypography.body)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var toolsGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: AppSpacing.md)], spacing: AppSpacing.md) {
            ToolCard(
                title: "Focus Session",
                subtitle: "Deep work timer with stats",
                icon: "brain.head.profile",
                color: AppColors.careerAccent
            ) { showFocusSession = true }
            .tourAnchor(AppTourAnchors.toolsFocus)
            .id(AppTourAnchors.toolsFocus)
            
            ToolCard(
                title: "Quick Entry",
                subtitle: "Capture projects, tasks, or notes fast",
                icon: "plus.circle",
                color: AppColors.healthAccent
            ) { showQuickEntry = true }
            
            ToolCard(
                title: "Goals Review",
                subtitle: "Revisit goals and plan next steps",
                icon: "target",
                color: AppColors.masteryAccent
            ) { showGoalReview = true }
        }
    }

    private func scrollToTourStep(using proxy: ScrollViewProxy) {
        guard tourManager.isActive, let step = tourManager.currentStep, step.tab == .tools else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                proxy.scrollTo(step.anchorID, anchor: .center)
            }
        }
    }
}

private struct ToolCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                ZStack {
                    Circle()
                        .fill(color.opacity(isHovered ? 0.35 : 0.2))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(color)
                }
                
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)
                
                Text(subtitle)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(2)
                    .frame(minHeight: 34, alignment: .topLeading)
            }
            .padding(AppSpacing.md)
            .frame(maxWidth: .infinity, minHeight: 156, maxHeight: 156, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : Color.white)
                    .shadow(color: colorScheme == .dark ? Color.black.opacity(0.3) : Color.black.opacity(0.06), radius: 8, x: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
        #if os(macOS)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
        #endif
    }
}
