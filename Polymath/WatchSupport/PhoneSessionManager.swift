import Foundation
import Combine

#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

#if os(iOS)
import SwiftData

// MARK: - iPhone-side WCSession Manager

@MainActor
final class PhoneSessionManager: NSObject, ObservableObject {
    static let shared = PhoneSessionManager()

    @Published var isWatchReachable: Bool = false

    private var session: WCSession = .default
    private var modelContext: ModelContext?

    private override init() {
        super.init()
        if WCSession.isSupported() {
            session.delegate = self
            session.activate()
        }
    }

    /// Call this once from your App to provide the SwiftData context
    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Send Sync Payload to Watch

    func syncToWatch() {
        guard WCSession.isSupported(), session.activationState == .activated else { return }
        guard let modelContext else {
            print("[Phone] No modelContext configured for Watch sync")
            return
        }

        let payload = buildPayload(context: modelContext)

        guard let data = try? JSONEncoder().encode(payload) else { return }

        if session.isReachable {
            session.sendMessage(
                [WatchMessageKey.syncPayload: data],
                replyHandler: nil,
                errorHandler: { error in
                    print("[Phone] Send error: \(error.localizedDescription)")
                }
            )
        } else {
            // Background transfer
            session.transferUserInfo([WatchMessageKey.syncPayload: data])
        }
    }

    // MARK: - Build Payload from SwiftData

    private func buildPayload(context: ModelContext) -> WatchSyncPayload {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())
        let todayEnd = calendar.date(byAdding: .day, value: 1, to: todayStart)!

        // Fetch today's tasks (scheduled today, overdue, or in active stack)
        let taskDescriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate<ProjectTask> { task in
                task.isCompleted == false
            },
            sortBy: [SortDescriptor(\.scheduledDate)]
        )

        let allTasks = (try? context.fetch(taskDescriptor)) ?? []
        let todayTasks = allTasks.filter { task in
            task.isScheduledToday || task.isOverdue || (task.isInActiveStack ?? false)
        }

        let taskDTOs = todayTasks.prefix(20).map { task in
            WatchTaskDTO(
                id: task.id,
                title: task.title,
                isCompleted: task.isCompleted ?? false,
                priorityRaw: task.priorityRaw ?? Priority.medium.rawValue,
                contextTagRaw: task.contextTagRaw ?? ContextTag.shallow.rawValue,
                scheduledDate: task.scheduledDate,
                scheduledStartTime: task.scheduledStartTime,
                dueDate: task.dueDate,
                estimatedMinutes: task.estimatedMinutes,
                domainIcon: task.domain?.icon,
                domainColorHex: domainColorHex(for: task.domain)
            )
        }

        // Fetch active habits
        let habitDescriptor = FetchDescriptor<Habit>(
            predicate: #Predicate<Habit> { $0._isActive != false }
        )
        let allHabits = (try? context.fetch(habitDescriptor)) ?? []

        let habitDTOs = allHabits.map { habit in
            let todayCompletions = (habit.completions ?? []).filter {
                calendar.isDateInToday($0.completedAt)
            }
            return WatchHabitDTO(
                id: habit.id,
                name: habit.name,
                icon: habit.displayIcon,
                targetCount: habit.targetCount,
                completedCount: todayCompletions.count,
                currentStreak: habit.currentStreak,
                domainColorHex: domainColorHex(for: habit.domain)
            )
        }

        // Focus state
        let focusManager = FocusSessionManager.shared
        let focusDTO = WatchFocusStateDTO(
            isActive: focusManager.isActive,
            isPaused: focusManager.isPaused,
            remainingSeconds: focusManager.remainingSeconds,
            totalSeconds: focusManager.sessionTotalSeconds,
            sessionTypeRaw: focusManager.sessionType.rawValue,
            taskTitle: focusManager.activeTaskTitle,
            completedSessions: focusManager.completedSessions
        )

        return WatchSyncPayload(
            tasks: taskDTOs,
            habits: habitDTOs,
            focusState: focusDTO,
            syncDate: Date()
        )
    }

    private func domainColorHex(for domain: Domain?) -> String? {
        guard let domain else { return nil }
        let type = DomainType(rawValue: domain.typeRaw ?? "") ?? .custom
        switch type {
        case .career: return "5B5FE3"
        case .academic: return "2563EB"
        case .creative: return "DC2626"
        case .fitness: return "059669"
        case .mastery: return "C2410C"
        case .custom: return "8E8E93"
        }
    }

    // MARK: - Handle Actions from Watch

    private func handleAction(_ action: WatchAction) {
        guard let modelContext else { return }

        switch action {
        case .completeTask(let id):
            let descriptor = FetchDescriptor<ProjectTask>(
                predicate: #Predicate<ProjectTask> { $0.id == id }
            )
            if let task = try? modelContext.fetch(descriptor).first {
                task.complete()
                try? modelContext.save()
                syncToWatch()
            }

        case .completeHabit(let id):
            let descriptor = FetchDescriptor<Habit>(
                predicate: #Predicate<Habit> { $0.id == id }
            )
            if let habit = try? modelContext.fetch(descriptor).first {
                let completion = HabitCompletion(completedAt: Date())
                modelContext.insert(completion)
                completion.habit = habit
                try? modelContext.save()
                syncToWatch()
            }

        case .undoHabit(let id):
            let descriptor = FetchDescriptor<Habit>(
                predicate: #Predicate<Habit> { $0.id == id }
            )
            if let habit = try? modelContext.fetch(descriptor).first {
                let calendar = Calendar.current
                if let todayCompletion = (habit.completions ?? []).first(where: {
                    calendar.isDateInToday($0.completedAt)
                }) {
                    modelContext.delete(todayCompletion)
                    try? modelContext.save()
                    syncToWatch()
                }
            }

        case .startFocus(let minutes, let sessionType):
            let type = FocusSessionManager.SessionType(rawValue: sessionType) ?? .focus
            FocusSessionManager.shared.startSession(type: type, durationMinutes: minutes)
            syncToWatch()

        case .pauseFocus:
            FocusSessionManager.shared.pause()
            syncToWatch()

        case .resumeFocus:
            FocusSessionManager.shared.resume()
            syncToWatch()

        case .stopFocus:
            FocusSessionManager.shared.stop()
            syncToWatch()

        case .requestSync:
            syncToWatch()
        }
    }
}

// MARK: - WCSessionDelegate

extension PhoneSessionManager: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            isWatchReachable = session.isReachable
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            isWatchReachable = session.isReachable
            if session.isReachable {
                syncToWatch()
            }
        }
    }

    // Receive messages from Watch
    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any]
    ) {
        if message[WatchMessageKey.requestSync] != nil {
            Task { @MainActor in
                syncToWatch()
            }
            return
        }

        if let data = message[WatchMessageKey.action] as? Data,
           let action = try? JSONDecoder().decode(WatchAction.self, from: data) {
            Task { @MainActor in
                handleAction(action)
            }
        }
    }

    // Receive background user info transfers
    nonisolated func session(
        _ session: WCSession,
        didReceiveUserInfo userInfo: [String: Any] = [:]
    ) {
        if let data = userInfo[WatchMessageKey.action] as? Data,
           let action = try? JSONDecoder().decode(WatchAction.self, from: data) {
            Task { @MainActor in
                handleAction(action)
            }
        }
    }
}

#endif
