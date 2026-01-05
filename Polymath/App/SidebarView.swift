import SwiftUI
import SwiftData

// Unified selection type for sidebar
enum SidebarSelection: Hashable {
    case tab(AppTab)
    case domain(UUID)
    case analytics
}

struct SidebarView: View {
    @Binding var selectedTab: AppTab
    @Query(sort: \Domain.sortOrder) private var domains: [Domain]
    @State private var selection: SidebarSelection? = .tab(.commandCenter)
    
    var body: some View {
        List(selection: $selection) {
            // Main Navigation
            Section {
                NavigationLink(value: SidebarSelection.tab(.commandCenter)) {
                    Label("Command Center", systemImage: "square.grid.2x2.fill")
                }
                
                NavigationLink(value: SidebarSelection.tab(.today)) {
                    Label("Today", systemImage: "calendar")
                }
            }
            
            // Domains Section
            Section("Domains") {
                ForEach(domains) { domain in
                    NavigationLink(value: SidebarSelection.domain(domain.id)) {
                        Label {
                            Text(domain.name)
                        } icon: {
                            Image(systemName: domain.icon)
                                .foregroundStyle(domain.type.accentColor)
                        }
                    }
                }
                
                NavigationLink(value: SidebarSelection.tab(.domains)) {
                    Label("Manage Domains", systemImage: "gear")
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            
            // Skills & Analytics
            Section {
                NavigationLink(value: SidebarSelection.tab(.skills)) {
                    Label("Skill Trees", systemImage: "chart.bar.fill")
                }
                
                NavigationLink(value: SidebarSelection.analytics) {
                    Label("Analytics", systemImage: "chart.xyaxis.line")
                }
            }
            
            // Settings
            Section {
                NavigationLink(value: SidebarSelection.tab(.profile)) {
                    Label("Settings", systemImage: "gearshape.fill")
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Polymath")
        .navigationDestination(for: SidebarSelection.self) { selection in
            destinationView(for: selection)
        }
        .onChange(of: selection) { oldValue, newValue in
            // Sync with tab selection for main tabs
            if case .tab(let tab) = newValue {
                selectedTab = tab
            }
        }
    }
    
    @ViewBuilder
    private func destinationView(for selection: SidebarSelection) -> some View {
        switch selection {
        case .tab(let tab):
            switch tab {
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
        case .domain(let id):
            if let domain = domains.first(where: { $0.id == id }) {
                DomainDetailView(domain: domain)
            } else {
                Text("Domain not found")
            }
        case .analytics:
            AnalyticsView()
        }
    }
}

#Preview {
    NavigationSplitView {
        SidebarView(selectedTab: .constant(.commandCenter))
    } detail: {
        Text("Detail")
    }
    .modelContainer(for: Domain.self, inMemory: true)
}
