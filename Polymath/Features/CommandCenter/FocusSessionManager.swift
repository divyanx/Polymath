import SwiftUI
import Combine
import SwiftData

@MainActor
final class FocusSessionManager: ObservableObject {
    static let shared = FocusSessionManager()

    @Published var isActive = false
    @Published var isPaused = false
    @Published var remainingSeconds: Int = 25 * 60 // 25 minutes default
    @Published var sessionType: SessionType = .focus
    @Published var completedSessions: Int = 0
    @Published var activeTaskID: UUID?
    @Published var activeTaskTitle: String?
    @Published var activeTaskExpectedMinutes: Int?
    @Published var activeTaskFocusedMinutes: Int = 0
    
    private var timer: Timer?
    private var actionTimer: Timer?
    private var startDate: Date?
    private var focusSegmentStart: Date?
    private var accumulatedFocusSeconds: Int = 0
    private var activeTask: ProjectTask?
    private var activeTaskContext: ModelContext?
    
    enum SessionType: String, CaseIterable {
        case focus = "Focus"
        case shortBreak = "Short Break"
        case longBreak = "Long Break"
        
        var duration: Int {
            switch self {
            case .focus: return 25 * 60
            case .shortBreak: return 5 * 60
            case .longBreak: return 15 * 60
            }
        }
        
        var color: Color {
            switch self {
            case .focus: return AppColors.careerAccent
            case .shortBreak: return AppColors.healthAccent
            case .longBreak: return AppColors.academicAccent
            }
        }
        
        var icon: String {
            switch self {
            case .focus: return "brain.head.profile"
            case .shortBreak: return "cup.and.saucer"
            case .longBreak: return "leaf"
            }
        }
    }
    
    var progress: Double {
        let total = Double(sessionType.duration)
        let remaining = Double(remainingSeconds)
        return 1.0 - (remaining / total)
    }
    
    var formattedTime: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    func startSession(type: SessionType = .focus, task: ProjectTask? = nil, modelContext: ModelContext? = nil) {
        timer?.invalidate()
        timer = nil
        actionTimer?.invalidate()
        actionTimer = nil
        if let task {
            setActiveTask(task, modelContext: modelContext)
        }
        sessionType = type
        remainingSeconds = type.duration
        isActive = true
        isPaused = false
        startDate = Date()
        if type == .focus {
            focusSegmentStart = Date()
            accumulatedFocusSeconds = 0
        } else {
            focusSegmentStart = nil
            accumulatedFocusSeconds = 0
        }
        startTimer()
        scheduleSessionNotifications()
    }
    
    func pause() {
        isPaused = true
        recordFocusSegment()
        timer?.invalidate()
        timer = nil
        NotificationService.shared.cancelFocusSessionNotifications()
        updateLiveActivity(isPaused: true)
        startActionTimer()
    }
    
    func resume() {
        isPaused = false
        actionTimer?.invalidate()
        actionTimer = nil
        if sessionType == .focus {
            focusSegmentStart = Date()
        }
        startTimer()
        scheduleSessionNotifications()
    }
    
    func stop() {
        if sessionType == .focus {
            commitFocusTime()
        }
        timer?.invalidate()
        timer = nil
        actionTimer?.invalidate()
        actionTimer = nil
        isActive = false
        isPaused = false
        remainingSeconds = sessionType.duration
        NotificationService.shared.cancelFocusSessionNotifications()
        FocusLiveActivityManager.end()
        WidgetDataStore.saveFocusState(.empty)
#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
        FocusLiveActivityStore.clearState()
#endif
    }
    
    func skip() {
        completeSession()
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.tick()
            }
        }
    }

    private func startActionTimer() {
        actionTimer?.invalidate()
        actionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                _ = self.handlePendingActionIfNeeded()
            }
        }
    }
    
    private func tick() {
        if handlePendingActionIfNeeded() {
            return
        }
        guard remainingSeconds > 0 else {
            completeSession()
            return
        }
        remainingSeconds -= 1
    }
    
    private func completeSession() {
        timer?.invalidate()
        timer = nil
        actionTimer?.invalidate()
        actionTimer = nil
        NotificationService.shared.cancelFocusSessionNotifications()
        
        if sessionType == .focus {
            commitFocusTime()
            completedSessions += 1
        }
        
        // Auto-start break after focus session
        if sessionType == .focus {
            let nextType: SessionType = completedSessions % 4 == 0 ? .longBreak : .shortBreak
            startSession(type: nextType)
        } else {
            // After break, ready for next focus
            isActive = false
            isPaused = false
            sessionType = .focus
            remainingSeconds = SessionType.focus.duration
            FocusLiveActivityManager.end()
#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
            FocusLiveActivityStore.clearState()
#endif
        }
    }

    private func scheduleSessionNotifications() {
        let endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        NotificationService.shared.scheduleFocusSessionEnd(
            sessionName: sessionType.rawValue,
            taskTitle: activeTaskTitle,
            endDate: endDate,
            allowDuringQuietHours: NotificationPreferences.allowTimeSensitiveDuringQuietHours
        )
        updateLiveActivity(isPaused: false)
    }

    private func updateLiveActivity(isPaused: Bool) {
        let endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        let taskTitle = sessionType == .focus ? activeTaskTitle : nil
        let focusedMinutes = sessionType == .focus ? activeTaskFocusedMinutes : 0
        let expectedMinutes = sessionType == .focus ? activeTaskExpectedMinutes : nil
        let state = FocusLiveActivityState(
            sessionName: sessionType.rawValue,
            endDate: endDate,
            remainingSeconds: remainingSeconds,
            totalSeconds: sessionType.duration,
            isPaused: isPaused,
            taskTitle: taskTitle,
            focusedMinutes: focusedMinutes,
            expectedMinutes: expectedMinutes
        )
        FocusLiveActivityManager.startOrUpdate(state: state)
        syncFocusWidgetState(isPaused: isPaused)
#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
        let storedState = FocusLiveActivityAttributes.ContentState(
            sessionName: state.sessionName,
            endDate: state.endDate,
            remainingSeconds: state.remainingSeconds,
            totalSeconds: state.totalSeconds,
            isPaused: state.isPaused,
            taskTitle: state.taskTitle,
            focusedMinutes: state.focusedMinutes,
            expectedMinutes: state.expectedMinutes
        )
        FocusLiveActivityStore.saveState(storedState)
#endif
    }

    func setActiveTask(_ task: ProjectTask, modelContext: ModelContext?) {
        activeTask = task
        activeTaskContext = modelContext
        activeTaskID = task.id
        activeTaskTitle = task.title
        activeTaskExpectedMinutes = task.estimatedMinutes
        activeTaskFocusedMinutes = task.actualMinutes ?? 0
        if let modelContext {
            ensureTaskInActiveStack(task, modelContext: modelContext)
        }
        syncFocusWidgetState(isPaused: isPaused)
    }

    private func ensureTaskInActiveStack(_ task: ProjectTask, modelContext: ModelContext) {
        if task.isInActiveStack { return }
        let maxSlots = ActiveStackManager.maxSlotsDefault
        let activeProjects = (try? modelContext.fetch(FetchDescriptor<Project>(
            predicate: #Predicate { $0.isInActiveStack == true },
            sortBy: [SortDescriptor(\.updatedAt, order: .forward)]
        ))) ?? []
        let activeTasks = (try? modelContext.fetch(FetchDescriptor<ProjectTask>(
            predicate: #Predicate { task in
                task.isInActiveStack == true && task.isCompleted == false
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .forward)]
        ))) ?? []
        
        let activeCount = activeProjects.count + activeTasks.count
        if activeCount >= maxSlots {
            if let oldestTask = activeTasks.first {
                oldestTask.isInActiveStack = false
            } else if let oldestProject = activeProjects.first {
                oldestProject.isInActiveStack = false
            }
        }
        
        task.isInActiveStack = true
        task.updatedAt = Date()
        try? modelContext.save()
    }

    private func recordFocusSegment() {
        guard sessionType == .focus, let start = focusSegmentStart else { return }
        let elapsed = max(0, Int(Date().timeIntervalSince(start)))
        accumulatedFocusSeconds += elapsed
        focusSegmentStart = nil
    }

    private func commitFocusTime() {
        recordFocusSegment()
        guard accumulatedFocusSeconds > 0, let task = activeTask else { return }
        let minutes = Int((Double(accumulatedFocusSeconds) / 60.0).rounded(.down))
        guard minutes > 0 else {
            accumulatedFocusSeconds = 0
            return
        }
        let current = task.actualMinutes ?? 0
        task.actualMinutes = current + minutes
        task.updatedAt = Date()
        try? activeTaskContext?.save()
        activeTaskFocusedMinutes = task.actualMinutes ?? 0
        accumulatedFocusSeconds = 0
        syncFocusWidgetState(isPaused: isPaused)
    }

    private func syncFocusWidgetState(isPaused: Bool) {
        let isFocusSession = isActive && sessionType == .focus
        let state = FocusWidgetState(
            taskTitle: isFocusSession ? activeTaskTitle : nil,
            expectedMinutes: isFocusSession ? activeTaskExpectedMinutes : nil,
            focusedMinutes: isFocusSession ? activeTaskFocusedMinutes : 0,
            isActive: isFocusSession,
            isPaused: isPaused,
            remainingSeconds: remainingSeconds,
            totalSeconds: sessionType.duration,
            lastUpdated: Date()
        )
        WidgetDataStore.saveFocusState(state)
    }

    private func handlePendingActionIfNeeded() -> Bool {
#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
        guard let action = FocusLiveActivityStore.consumeAction() else { return false }
        switch action {
        case .pause:
            guard isActive, !isPaused else { return true }
            pause()
            return true
        case .resume:
            guard isActive, isPaused else { return true }
            resume()
            return true
        case .end:
            if isActive {
                stop()
            } else {
                FocusLiveActivityManager.end()
                FocusLiveActivityStore.clearState()
            }
            return true
        }
#else
        return false
#endif
    }

    func processPendingLiveActivityAction() {
        _ = handlePendingActionIfNeeded()
    }
}
