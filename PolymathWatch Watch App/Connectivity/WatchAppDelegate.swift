import WatchKit

// MARK: - Watch App Delegate
// Handles background tasks for data refresh and connectivity

final class WatchAppDelegate: NSObject, WKApplicationDelegate {
    func applicationDidFinishLaunching() {
        // Schedule first background refresh
        Task { @MainActor in
            BackgroundRefreshManager.shared.scheduleNextRefresh()
        }
    }

    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        Task { @MainActor in
            for task in backgroundTasks {
                switch task {
                case let refreshTask as WKApplicationRefreshBackgroundTask:
                    BackgroundRefreshManager.shared.handleBackgroundRefresh(refreshTask)

                case let snapshotTask as WKSnapshotRefreshBackgroundTask:
                    BackgroundRefreshManager.shared.handleSnapshotRefresh(snapshotTask)

                case let urlTask as WKURLSessionRefreshBackgroundTask:
                    BackgroundRefreshManager.shared.handleURLSessionTask(urlTask)

                case let connectivityTask as WKWatchConnectivityRefreshBackgroundTask:
                    BackgroundRefreshManager.shared.handleWatchConnectivityTask(connectivityTask)

                default:
                    task.setTaskCompletedWithSnapshot(false)
                }
            }
        }
    }
}
