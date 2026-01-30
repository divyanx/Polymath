enum FocusLiveActivityManager {
    static func startOrUpdate(state: FocusLiveActivityState) {
        guard NotificationPreferences.notificationsEnabled,
              NotificationPreferences.focusEnabled,
              NotificationPreferences.liveActivitiesEnabled,
              NotificationPreferences.allPaused == false else { return }
        if NotificationPreferences.liveActivitiesPaused {
            end()
            return
        }
        startOrUpdateActivity(state: state)
    }
    
    static func end() {
        endActivity()
    }
}

#if canImport(ActivityKit) && os(iOS) && !targetEnvironment(macCatalyst)
import ActivityKit

@available(iOS 16.2, *)
private extension FocusLiveActivityManager {
    static func startOrUpdateActivity(state: FocusLiveActivityState) {
        Task {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            
            let contentState = FocusLiveActivityAttributes.ContentState(
                phase: state.phase,
                sessionName: state.sessionName,
                endDate: state.endDate,
                remainingSeconds: state.remainingSeconds,
                totalSeconds: state.totalSeconds,
                isPaused: state.isPaused,
                isCancellable: state.isCancellable,
                taskTitle: state.taskTitle,
                focusedMinutes: state.focusedMinutes,
                expectedMinutes: state.expectedMinutes,
                lastUpdatedAt: state.lastUpdatedAt
            )
            let content = ActivityContent(state: contentState, staleDate: nil)
            
            if let activity = Activity<FocusLiveActivityAttributes>.activities.first {
                await activity.update(content)
                return
            }
            
            let attributes = FocusLiveActivityAttributes(appName: "Polymath")
            do {
                _ = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil
                )
            } catch {
                // Activity could not be started; ignore in production.
            }
        }
    }
    
    static func endActivity() {
        Task {
            for activity in Activity<FocusLiveActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}

#else
private extension FocusLiveActivityManager {
    static func startOrUpdateActivity(state: FocusLiveActivityState) {}
    static func endActivity() {}
}
#endif
