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
    @Binding var selection: SidebarSelection?
    
    init(selectedTab: Binding<AppTab>, selection: Binding<SidebarSelection?>) {
        _selectedTab = selectedTab
        _selection = selection
    }
    
    var body: some View {
        List(selection: $selection) {
            // Main Navigation
            Section {
                Label("Command Center", systemImage: "square.grid.2x2.fill")
                    .tag(SidebarSelection.tab(.commandCenter))
                
                Label("Today", systemImage: "calendar")
                    .tag(SidebarSelection.tab(.today))
            }
            
            // Domains Section
            Section("Domains") {
                ForEach(domains) { domain in
                    Label {
                        Text(domain.name)
                    } icon: {
                        Image(systemName: domain.displayIcon)
                            .foregroundStyle(domain.type.accentColor)
                    }
                    .tag(SidebarSelection.domain(domain.id))
                }
                
                Label("Manage Domains", systemImage: "gear")
                    .tag(SidebarSelection.tab(.domains))
            }
            
            // Skills & Analytics
            Section {
                Label("Tools", systemImage: "hammer")
                    .tag(SidebarSelection.tab(.tools))
                
                Label("Analytics", systemImage: "chart.xyaxis.line")
                    .tag(SidebarSelection.analytics)
            }
            
            // Settings
            Section {
                Label("Settings", systemImage: "gearshape.fill")
                    .tag(SidebarSelection.tab(.settings))
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Polymath")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onChange(of: selection) { oldValue, newValue in
            // Sync with tab selection for main tabs
            if case .tab(let tab) = newValue {
                selectedTab = tab
            }
        }
        .onChange(of: selectedTab) { _, newValue in
            // Keep sidebar selection in sync when tab changes externally
            if case .tab = selection ?? .tab(newValue) {
                selection = .tab(newValue)
            }
        }
        .onAppear {
            // Ensure selection matches current tab (prevents jump to command center)
            if selection == nil {
                selection = .tab(selectedTab)
            }
        }
    }
}


#Preview {
    NavigationSplitView {
        SidebarView(selectedTab: .constant(.commandCenter), selection: .constant(.tab(.commandCenter)))
    } detail: {
        Text("Detail")
    }
    .modelContainer(for: Domain.self, inMemory: true)
}
