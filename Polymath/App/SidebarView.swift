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
    @StateObject private var focusManager = FocusSessionManager.shared

    // Today's incomplete tasks for badge counts
    @Query private var allTasks: [ProjectTask]
    @Query private var allHabits: [Habit]

    init(selectedTab: Binding<AppTab>, selection: Binding<SidebarSelection?>) {
        _selectedTab = selectedTab
        _selection = selection
        // Fetch all incomplete tasks; date filtering done in-memory to avoid
        // SwiftData's lack of support for force-unwrap inside #Predicate.
        _allTasks = Query(filter: #Predicate<ProjectTask> { task in
            task.isCompleted == false
        })
        _allHabits = Query(filter: #Predicate<Habit> { habit in
            habit.isActive == true
        })
    }

    // MARK: - Computed counts

    private var todayTaskCount: Int {
        let today = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        return allTasks.filter { task in
            guard let d = task.scheduledDate else { return false }
            return d >= today && d < tomorrow
        }.count
    }

    private var pendingHabitCount: Int {
        allHabits.filter { !$0.isCompletedToday }.count
    }

    /// Incomplete tasks today for a given domain (via project chain)
    private func taskCount(for domain: Domain) -> Int {
        let today = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        let projects = domain.projects ?? []
        return projects.reduce(0) { count, project in
            let tasks = project.tasks ?? []
            return count + tasks.filter { task in
                guard !task.isCompleted, let date = task.scheduledDate else { return false }
                return date >= today && date < tomorrow
            }.count
        }
    }

    // MARK: - Body

    var body: some View {
        List(selection: $selection) {
            // Focus session status banner (macOS only)
            #if os(macOS)
            if focusManager.isActive {
                focusStatusBanner
            }
            #endif

            // Main Navigation
            Section {
                Label("Command Center", systemImage: "square.grid.2x2.fill")
                    .badge(pendingHabitCount)
                    .tag(SidebarSelection.tab(.commandCenter))

                Label("Today", systemImage: "calendar")
                    .badge(todayTaskCount)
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
                    .badge(taskCount(for: domain))
                    .tag(SidebarSelection.domain(domain.id))
                }

                Label("Manage Domains", systemImage: "gear")
                    .tag(SidebarSelection.tab(.domains))
                    .foregroundStyle(.secondary)
            }

            // Tools & Analytics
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
            if case .tab(let tab) = newValue {
                selectedTab = tab
            }
        }
        .onChange(of: selectedTab) { _, newValue in
            if case .tab = selection ?? .tab(newValue) {
                selection = .tab(newValue)
            }
        }
        .onAppear {
            if selection == nil {
                selection = .tab(selectedTab)
            }
        }
    }

    // MARK: - Focus session banner (macOS only)

    /// Active focus session status shown at the top of the sidebar when a session is running.
    @ViewBuilder
    private var focusStatusBanner: some View {
        let color = focusManager.sessionType.color
        HStack(spacing: 8) {
            Image(systemName: focusManager.isPaused ? "pause.circle.fill" : "timer")
                .foregroundStyle(color)
                .font(.system(size: 15, weight: .semibold))
                .symbolEffect(.pulse, isActive: focusManager.isActive && !focusManager.isPaused)

            VStack(alignment: .leading, spacing: 1) {
                Text(focusManager.sessionType.rawValue)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(color)
                Text(focusManager.formattedTime)
                    .font(.system(size: 13, weight: .bold).monospacedDigit())
                    .foregroundStyle(.primary)
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: 2.5)
                Circle()
                    .trim(from: 0, to: focusManager.progress)
                    .stroke(color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 24, height: 24)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .tag(SidebarSelection.tab(.commandCenter))
    }
}


#Preview {
    NavigationSplitView {
        SidebarView(selectedTab: .constant(.commandCenter), selection: .constant(.tab(.commandCenter)))
    } detail: {
        Text("Detail")
    }
    .modelContainer(for: [Domain.self, ProjectTask.self, Habit.self], inMemory: true)
}
