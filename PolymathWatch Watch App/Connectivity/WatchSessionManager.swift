import Foundation
import Combine
import WatchConnectivity
import WidgetKit

// MARK: - Watch-side WCSession Manager

@MainActor
final class WatchSessionManager: NSObject, ObservableObject {
    static let shared = WatchSessionManager()

    // MARK: - Published State
    @Published var tasks: [WatchTaskDTO] = []
    @Published var habits: [WatchHabitDTO] = []
    @Published var focusState: WatchFocusStateDTO = .inactive
    @Published var lastSyncDate: Date = .distantPast
    @Published var isReachable: Bool = false

    private var session: WCSession = .default
    private var localFocusTimer: Timer?

    private override init() {
        super.init()
        session.delegate = self
        session.activate()
        loadCachedData()
    }

    // MARK: - Send Action to iPhone

    func send(action: WatchAction) {
        guard session.activationState == .activated else { return }
        guard session.isReachable else {
            // Queue as user info transfer for background delivery
            if let data = try? JSONEncoder().encode(action) {
                session.transferUserInfo([WatchMessageKey.action: data])
            }
            return
        }

        guard let data = try? JSONEncoder().encode(action) else { return }
        session.sendMessage(
            [WatchMessageKey.action: data],
            replyHandler: nil,
            errorHandler: { error in
                print("[Watch] Send error: \(error.localizedDescription)")
            }
        )
    }

    func requestSync() {
        guard session.activationState == .activated else { return }
        if session.isReachable {
            session.sendMessage(
                [WatchMessageKey.requestSync: true],
                replyHandler: nil,
                errorHandler: nil
            )
        }
    }

    // MARK: - Optimistic Updates

    func optimisticCompleteTask(id: UUID) {
        if let index = tasks.firstIndex(where: { $0.id == id }) {
            let old = tasks[index]
            tasks[index] = WatchTaskDTO(
                id: old.id, title: old.title, isCompleted: true,
                priorityRaw: old.priorityRaw, contextTagRaw: old.contextTagRaw,
                scheduledDate: old.scheduledDate, scheduledStartTime: old.scheduledStartTime,
                dueDate: old.dueDate, estimatedMinutes: old.estimatedMinutes,
                domainIcon: old.domainIcon, domainColorHex: old.domainColorHex
            )
        }
        send(action: .completeTask(id: id))
        WatchHaptics.taskComplete()
    }

    func optimisticCompleteHabit(id: UUID) {
        if let index = habits.firstIndex(where: { $0.id == id }) {
            let old = habits[index]
            let newCount = min(old.completedCount + 1, old.targetCount)
            habits[index] = WatchHabitDTO(
                id: old.id, name: old.name, icon: old.icon,
                targetCount: old.targetCount, completedCount: newCount,
                currentStreak: old.currentStreak, domainColorHex: old.domainColorHex
            )
            if newCount >= old.targetCount {
                WatchHaptics.habitComplete()
                // Check if all habits are done
                if habits.allSatisfy({ $0.isCompletedToday }) {
                    WatchHaptics.allHabitsComplete()
                }
            } else {
                WatchHaptics.tap()
            }
        }
        send(action: .completeHabit(id: id))
    }

    func optimisticUndoHabit(id: UUID) {
        if let index = habits.firstIndex(where: { $0.id == id }) {
            let old = habits[index]
            let newCount = max(old.completedCount - 1, 0)
            habits[index] = WatchHabitDTO(
                id: old.id, name: old.name, icon: old.icon,
                targetCount: old.targetCount, completedCount: newCount,
                currentStreak: old.currentStreak, domainColorHex: old.domainColorHex
            )
        }
        send(action: .undoHabit(id: id))
        WatchHaptics.undo()
    }

    // MARK: - Local Cache

    private let cacheKey = "WatchSyncPayloadCache"

    private func cachePayload(_ payload: WatchSyncPayload) {
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: cacheKey)
        }
    }

    private func loadCachedData() {
        guard let data = UserDefaults.standard.data(forKey: cacheKey),
              let payload = try? JSONDecoder().decode(WatchSyncPayload.self, from: data) else {
            return
        }
        applyPayload(payload)
    }

    private func applyPayload(_ payload: WatchSyncPayload) {
        localFocusTimer?.invalidate()
        localFocusTimer = nil
        tasks = payload.tasks
        habits = payload.habits
        focusState = payload.focusState
        lastSyncDate = payload.syncDate
        cachePayload(payload)

        // Update App Group data so complications can read it
        ComplicationData.updateFromSync(payload: payload)
        reloadComplications()
    }

    private func reloadComplications() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Optimistic Focus State

    func optimisticStartFocus(minutes: Int, sessionType: WatchSessionType) {
        let totalSeconds = max(60, minutes * 60)
        focusState = WatchFocusStateDTO(
            isActive: true,
            isPaused: false,
            remainingSeconds: totalSeconds,
            totalSeconds: totalSeconds,
            sessionTypeRaw: sessionType.rawValue,
            taskTitle: focusState.taskTitle,
            completedSessions: focusState.completedSessions,
            focusedMinutesToday: 0
        )
        startLocalFocusTicker()
    }

    func optimisticPauseFocus() {
        guard focusState.isActive else { return }
        focusState = WatchFocusStateDTO(
            isActive: true,
            isPaused: true,
            remainingSeconds: focusState.remainingSeconds,
            totalSeconds: focusState.totalSeconds,
            sessionTypeRaw: focusState.sessionTypeRaw,
            taskTitle: focusState.taskTitle,
            completedSessions: focusState.completedSessions,
            focusedMinutesToday: focusState.focusedMinutesToday
        )
    }

    func optimisticResumeFocus() {
        guard focusState.isActive else { return }
        focusState = WatchFocusStateDTO(
            isActive: true,
            isPaused: false,
            remainingSeconds: focusState.remainingSeconds,
            totalSeconds: focusState.totalSeconds,
            sessionTypeRaw: focusState.sessionTypeRaw,
            taskTitle: focusState.taskTitle,
            completedSessions: focusState.completedSessions,
            focusedMinutesToday: focusState.focusedMinutesToday
        )
        startLocalFocusTicker()
    }

    func optimisticStopFocus() {
        localFocusTimer?.invalidate()
        localFocusTimer = nil
        focusState = .inactive
    }

    private func startLocalFocusTicker() {
        localFocusTimer?.invalidate()
        localFocusTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                guard self.focusState.isActive, !self.focusState.isPaused else { return }

                let nextRemaining = max(0, self.focusState.remainingSeconds - 1)
                if nextRemaining == 0 {
                    self.localFocusTimer?.invalidate()
                    self.localFocusTimer = nil
                    self.focusState = .inactive
                    WatchHaptics.focusComplete()
                    return
                }

                let elapsed = max(0, self.focusState.totalSeconds - nextRemaining) / 60
                self.focusState = WatchFocusStateDTO(
                    isActive: true,
                    isPaused: false,
                    remainingSeconds: nextRemaining,
                    totalSeconds: self.focusState.totalSeconds,
                    sessionTypeRaw: self.focusState.sessionTypeRaw,
                    taskTitle: self.focusState.taskTitle,
                    completedSessions: self.focusState.completedSessions,
                    focusedMinutesToday: elapsed
                )
            }
        }
    }
}

// MARK: - WCSessionDelegate

extension WatchSessionManager: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            isReachable = session.isReachable
            if activationState == .activated {
                requestSync()
            }
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            isReachable = session.isReachable
            if session.isReachable {
                requestSync()
            }
        }
    }

    // Receive messages from iPhone
    nonisolated func session(
        _ session: WCSession,
        didReceiveMessageData messageData: Data
    ) {
        Task { @MainActor in
            guard let payload = try? JSONDecoder().decode(WatchSyncPayload.self, from: messageData) else {
                return
            }
            applyPayload(payload)
        }
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any]
    ) {
        Task { @MainActor in
            if let data = message[WatchMessageKey.syncPayload] as? Data,
               let payload = try? JSONDecoder().decode(WatchSyncPayload.self, from: data) {
                applyPayload(payload)
            }
        }
    }

    // Receive background user info transfers
    nonisolated func session(
        _ session: WCSession,
        didReceiveUserInfo userInfo: [String: Any] = [:]
    ) {
        Task { @MainActor in
            if let data = userInfo[WatchMessageKey.syncPayload] as? Data,
               let payload = try? JSONDecoder().decode(WatchSyncPayload.self, from: data) {
                applyPayload(payload)
            }
        }
    }
}
