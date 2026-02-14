import Foundation
import WatchKit
import WidgetKit

// MARK: - Background Refresh Manager
// Periodically refreshes Watch data and reloads complication timelines

@MainActor
final class BackgroundRefreshManager {
    static let shared = BackgroundRefreshManager()

    private init() {}

    /// Schedule the next background refresh (every 15 minutes)
    func scheduleNextRefresh() {
        let preferredDate = Date(timeIntervalSinceNow: 15 * 60) // 15 minutes
        WKApplication.shared().scheduleBackgroundRefresh(
            withPreferredDate: preferredDate,
            userInfo: nil
        ) { error in
            if let error {
                print("[Watch] Background refresh scheduling error: \(error.localizedDescription)")
            }
        }
    }

    /// Handle a background refresh task
    func handleBackgroundRefresh(_ task: WKApplicationRefreshBackgroundTask) {
        // Request fresh data from iPhone
        WatchSessionManager.shared.requestSync()

        // Reload complication timelines with whatever data we have
        WidgetCenter.shared.reloadAllTimelines()

        // Schedule the next refresh
        scheduleNextRefresh()

        // Mark task complete
        task.setTaskCompletedWithSnapshot(false)
    }

    /// Handle a snapshot refresh task (for the app switcher)
    func handleSnapshotRefresh(_ task: WKSnapshotRefreshBackgroundTask) {
        task.setTaskCompleted(
            restoredDefaultState: true,
            estimatedSnapshotExpiration: Date(timeIntervalSinceNow: 60 * 60),
            userInfo: nil
        )
    }

    /// Handle a URL session background task
    func handleURLSessionTask(_ task: WKURLSessionRefreshBackgroundTask) {
        task.setTaskCompletedWithSnapshot(false)
    }

    /// Handle a WatchConnectivity background task
    func handleWatchConnectivityTask(_ task: WKWatchConnectivityRefreshBackgroundTask) {
        // The WCSession delegate will handle the data
        // Just mark the task as complete after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            task.setTaskCompletedWithSnapshot(false)
        }
    }
}
