import SwiftUI
import WatchKit

// MARK: - Deep Link Destinations

enum WatchDestination: String {
    case pulse = "pulse"
    case habits = "habits"
    case tasks = "tasks"
    case focus = "focus"

    var tabIndex: Int {
        switch self {
        case .pulse: return 0
        case .habits: return 1
        case .tasks: return 2
        case .focus: return 3
        }
    }

    /// URL scheme: polymath-watch://habits
    static func from(url: URL) -> WatchDestination? {
        WatchDestination(rawValue: url.host ?? url.path)
    }
}

@main
struct PolymathWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) var delegate
    @StateObject private var session = WatchSessionManager.shared
    @State private var selectedTab: Int = 0

    var body: some Scene {
        WindowGroup {
            TabView(selection: $selectedTab) {
                TodayPulseView(session: session, selectedTab: $selectedTab)
                    .tag(0)

                WatchHabitListView(session: session, selectedTab: $selectedTab)
                    .tag(1)

                WatchTaskListView(session: session, selectedTab: $selectedTab)
                    .tag(2)

                WatchFocusTimerView(session: session, selectedTab: $selectedTab)
                    .tag(3)
            }
            .tabViewStyle(.verticalPage)
            .onAppear {
                session.requestSync()
            }
            .onOpenURL { url in
                if let destination = WatchDestination.from(url: url) {
                    withAnimation {
                        selectedTab = destination.tabIndex
                    }
                }
            }
        }
    }
}
