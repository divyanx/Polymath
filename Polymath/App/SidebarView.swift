import SwiftUI
import SwiftData

struct SidebarView: View {
    @Binding var selectedTab: AppTab
    @Query(sort: \Domain.sortOrder) private var domains: [Domain]
    @State private var selectedDomain: Domain?
    
    var body: some View {
        List(selection: $selectedTab) {
            // Main Navigation
            Section {
                NavigationLink(value: AppTab.commandCenter) {
                    Label("Command Center", systemImage: "square.grid.2x2.fill")
                }
                
                NavigationLink(value: AppTab.today) {
                    Label("Today", systemImage: "calendar")
                }
            }
            
            // Domains Section
            Section("Domains") {
                ForEach(domains) { domain in
                    NavigationLink {
                        DomainDetailView(domain: domain)
                    } label: {
                        Label {
                            Text(domain.name)
                        } icon: {
                            Image(systemName: domain.icon)
                                .foregroundStyle(domain.type.accentColor)
                        }
                    }
                }
                
                NavigationLink(value: AppTab.domains) {
                    Label("Manage Domains", systemImage: "gear")
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            
            // Skills & Analytics
            Section {
                NavigationLink(value: AppTab.skills) {
                    Label("Skill Trees", systemImage: "chart.bar.fill")
                }
                
                NavigationLink {
                    AnalyticsView()
                } label: {
                    Label("Analytics", systemImage: "chart.xyaxis.line")
                }
            }
            
            // Settings
            Section {
                NavigationLink(value: AppTab.profile) {
                    Label("Settings", systemImage: "gearshape.fill")
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("PolymathOS")
        #if os(macOS)
        .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        #endif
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

