import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#endif

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var xpManager = XPManager.shared
    @State private var selectedTab: AppTab = .commandCenter
    @State private var showOnboarding = false
    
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
            
            // XP Toast overlay
            if let xpGain = xpManager.recentXPGain {
                VStack {
                    XPToastView(info: xpGain)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    Spacer()
                }
                .padding(.top, 60)
                .zIndex(100)
            }
            
            // Level up celebration overlay
            if xpManager.showLevelUpAnimation, let levelUp = xpManager.levelUpInfo {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation {
                            xpManager.showLevelUpAnimation = false
                        }
                    }
                
                LevelUpCelebrationView(info: levelUp)
                    .transition(.scale.combined(with: .opacity))
                    .zIndex(101)
            }
        }
        .onAppear {
            checkFirstLaunch()
            xpManager.configure(with: modelContext)
        }
        .sheet(isPresented: $showOnboarding) {
            OnboardingView(isPresented: $showOnboarding)
        }
        #if os(iOS)
        .background(
            Group {
                if let minimumWindowSize {
                    WindowSceneMinimumSizeView(minimumSize: minimumWindowSize)
                        .frame(width: 0, height: 0)
                }
            }
        )
        #endif
    }
    
    // MARK: - iPhone Layout (Tab Bar)
    private var iPhoneLayout: some View {
        TabView(selection: $selectedTab) {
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
            
            SkillTreeView()
                .tabItem {
                    Label("Skills", systemImage: "chart.bar.fill")
                }
                .tag(AppTab.skills)
            
            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.fill")
                }
                .tag(AppTab.profile)
        }
        .tint(AppColors.careerAccent)
    }
    
    // MARK: - iPad Layout (Sidebar + Tab Bar hybrid)
    private var iPadLayout: some View {
        NavigationSplitView {
            SidebarView(selectedTab: $selectedTab)
                .navigationSplitViewColumnWidth(min: 260, ideal: 280, max: 320)
        } detail: {
            detailView
        }
        .tint(AppColors.careerAccent)
    }
    
    // MARK: - macOS Layout (Native Sidebar)
    private var macOSLayout: some View {
        NavigationSplitView {
            SidebarView(selectedTab: $selectedTab)
                .navigationSplitViewColumnWidth(min: 260, ideal: 280, max: 320)
        } detail: {
            // Detail is handled by navigationDestination in SidebarView
            CommandCenterView()
        }
        .tint(AppColors.careerAccent)
    }
    
    @ViewBuilder
    private var detailView: some View {
        switch selectedTab {
        case .commandCenter:
            CommandCenterView()
        case .domains:
            DomainListView()
        case .today:
            TodayView()
        case .skills:
            SkillTreeView()
        case .profile:
            ProfileView()
        }
    }
    
    private func checkFirstLaunch() {
        let hasLaunched = UserDefaults.standard.bool(forKey: "hasLaunchedBefore")
        if !hasLaunched {
            showOnboarding = true
            UserDefaults.standard.set(true, forKey: "hasLaunchedBefore")
        }
    }

    #if os(iOS)
    private var minimumWindowSize: CGSize? {
        #if targetEnvironment(macCatalyst)
        CGSize(width: 1000, height: 700)
        #else
        UIDevice.current.userInterfaceIdiom == .pad ? CGSize(width: 700, height: 700) : nil
        #endif
    }
    #endif
}

enum AppTab: String, CaseIterable {
    case commandCenter = "Command Center"
    case domains = "Domains"
    case today = "Today"
    case skills = "Skills"
    case profile = "Profile"
    
    var icon: String {
        switch self {
        case .commandCenter: return "square.grid.2x2.fill"
        case .domains: return "folder.fill"
        case .today: return "calendar"
        case .skills: return "chart.bar.fill"
        case .profile: return "person.fill"
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: [Vision.self, Domain.self, Project.self, Habit.self, Skill.self, ProjectTask.self], inMemory: true)
}

#if os(iOS)
private struct WindowSceneMinimumSizeView: UIViewRepresentable {
    let minimumSize: CGSize
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        DispatchQueue.main.async { applyMinimumSize(to: view) }
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async { applyMinimumSize(to: uiView) }
    }
    
    private func applyMinimumSize(to view: UIView) {
        guard let windowScene = view.window?.windowScene,
              let restrictions = windowScene.sizeRestrictions else { return }
        restrictions.minimumSize = minimumSize
    }
}
#endif
