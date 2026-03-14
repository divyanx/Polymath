import SwiftUI
import Combine
import SwiftData

@MainActor
final class FocusSessionManager: ObservableObject {
    static let shared = FocusSessionManager()

    @Published var isActive = false
    @Published var isPaused = false
    @Published var remainingSeconds: Int = FocusDurationDefaults.minutes(for: .focus) * 60
    @Published var sessionTotalSeconds: Int = FocusDurationDefaults.minutes(for: .focus) * 60
    @Published var sessionType: SessionType = .focus
    @Published var isCancellable: Bool = FocusDurationDefaults.cancellableDefault
    @Published var completedSessions: Int = 0
    @Published var lastSaveError: Error?
    @Published var activeTaskID: UUID?
    @Published var activeTaskTitle: String?
    @Published var activeTaskExpectedMinutes: Int?
    @Published var activeTaskFocusedMinutes: Int = 0
    /// Non-nil when a prior session was found in storage and not yet dismissed.
    @Published var pendingRecovery: SessionRecovery?

    private var timer: Timer?
    private var startDate: Date?
    private var sessionEndDate: Date?
    private var focusSegmentStart: Date?
    private var accumulatedFocusSeconds: Int = 0
    private var activeTask: ProjectTask?
    private var activeTaskContext: ModelContext?
    private var lastLiveActivitySync: Date = .distantPast
    private var isReconcilingLiveActivity = false

    // MARK: - Session Recovery

    struct SessionRecovery: Codable {
        let sessionTypeRaw: String
        let remainingSeconds: Int
        let sessionTotalSeconds: Int
        let accumulatedFocusSeconds: Int
        let backgroundedAt: Date
        let activeTaskID: UUID?
        let isCancellable: Bool
    }

    private static let recoveryKey = "focus.session.recovery"

    func persistStateForBackground() {
        guard isActive else {
            clearPersistedState()
            return
        }
        let recovery = SessionRecovery(
            sessionTypeRaw: sessionType.rawValue,
            remainingSeconds: remainingSeconds,
            sessionTotalSeconds: sessionTotalSeconds,
            accumulatedFocusSeconds: accumulatedFocusSeconds,
            backgroundedAt: Date(),
            activeTaskID: activeTaskID,
            isCancellable: isCancellable
        )
        guard let data = try? JSONEncoder().encode(recovery) else { return }
        UserDefaults.standard.set(data, forKey: Self.recoveryKey)
    }

    func clearPersistedState() {
        UserDefaults.standard.removeObject(forKey: Self.recoveryKey)
        pendingRecovery = nil
    }

    func checkForPendingRecovery() {
        guard !isActive else { return }
        guard let data = UserDefaults.standard.data(forKey: Self.recoveryKey),
              let recovery = try? JSONDecoder().decode(SessionRecovery.self, from: data) else { return }
        // Only offer recovery if the session would not have ended by now
        let elapsed = Int(Date().timeIntervalSince(recovery.backgroundedAt))
        let stillRemaining = recovery.remainingSeconds - elapsed
        guard stillRemaining > 0 else {
            clearPersistedState()
            return
        }
        pendingRecovery = recovery
    }

    func resumeFromRecovery(modelContext: ModelContext? = nil) {
        guard let recovery = pendingRecovery else { return }
        clearPersistedState()
        let elapsed = Int(Date().timeIntervalSince(recovery.backgroundedAt))
        let remaining = max(0, recovery.remainingSeconds - elapsed)
        let type = SessionType(rawValue: recovery.sessionTypeRaw) ?? .focus
        startSession(
            type: type,
            modelContext: modelContext,
            durationMinutes: max(1, remaining / 60),
            cancellable: recovery.isCancellable
        )
    }

    func discardRecovery() {
        clearPersistedState()
    }
    
    enum SessionType: String, CaseIterable {
        case focus = "Focus"
        case shortBreak = "Short Break"
        case longBreak = "Long Break"
        
        var defaultMinutes: Int {
            FocusDurationDefaults.minutes(for: self)
        }
        
        var defaultDurationSeconds: Int {
            defaultMinutes * 60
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
        let total = Double(max(sessionTotalSeconds, 1))
        let remaining = Double(remainingSeconds)
        return 1.0 - (remaining / total)
    }
    
    var formattedTime: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    func startSession(
        type: SessionType = .focus,
        task: ProjectTask? = nil,
        modelContext: ModelContext? = nil,
        durationMinutes: Int? = nil,
        cancellable: Bool? = nil
    ) {
        timer?.invalidate()
        timer = nil
        if let task {
            setActiveTask(task, modelContext: modelContext)
        }
        sessionType = type
        let minutes = FocusDurationDefaults.clampedMinutes(for: type, minutes: durationMinutes ?? type.defaultMinutes)
        sessionTotalSeconds = minutes * 60
        remainingSeconds = sessionTotalSeconds
        isCancellable = cancellable ?? FocusDurationDefaults.cancellableDefault
        isActive = true
        isPaused = false
        startDate = Date()
        sessionEndDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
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
        sessionEndDate = nil
        NotificationService.shared.cancelFocusSessionNotifications()
        updateLiveActivity(isPaused: true)
    }
    
    func resume() {
        isPaused = false
        if sessionType == .focus {
            focusSegmentStart = Date()
        }
        sessionEndDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        startTimer()
        scheduleSessionNotifications()
    }
    
    func stop() {
        guard isCancellable else { return }
        if sessionType == .focus {
            commitFocusTime()
        }
        timer?.invalidate()
        timer = nil
        isActive = false
        isPaused = false
        sessionTotalSeconds = sessionType.defaultDurationSeconds
        remainingSeconds = sessionTotalSeconds
        sessionEndDate = nil
        clearPersistedState()
        NotificationService.shared.cancelFocusSessionNotifications()
        FocusLiveActivityManager.end()
        WidgetDataStore.saveFocusState(.empty)
#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
        FocusLiveActivityStore.clearState()
#endif
    }
    
    func skip() {
        guard isCancellable else { return }
        completeSession()
    }
    
    private func startTimer() {
        if timer != nil { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.tick()
            }
        }
        timer?.tolerance = 0.2
    }
    
    private func tick() {
        if reconcileLiveActivityState() {
            return
        }
        guard isPaused == false else { return }
        guard remainingSeconds > 0 else {
            completeSession()
            return
        }
        remainingSeconds -= 1
    }
    
    private func completeSession() {
        timer?.invalidate()
        timer = nil
        NotificationService.shared.cancelFocusSessionNotifications()
        sessionEndDate = nil
        clearPersistedState()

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
            sessionTotalSeconds = SessionType.focus.defaultDurationSeconds
            remainingSeconds = sessionTotalSeconds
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
        let phase: FocusLiveActivityPhase = isPaused ? .paused : .running
        let lastUpdatedAt = Date()
        let state = FocusLiveActivityState(
            phase: phase,
            sessionName: sessionType.rawValue,
            endDate: endDate,
            remainingSeconds: remainingSeconds,
            totalSeconds: sessionTotalSeconds,
            isPaused: isPaused,
            isCancellable: isCancellable,
            taskTitle: taskTitle,
            focusedMinutes: focusedMinutes,
            expectedMinutes: expectedMinutes,
            lastUpdatedAt: lastUpdatedAt
        )
        FocusLiveActivityManager.startOrUpdate(state: state)
        syncFocusWidgetState(isPaused: isPaused)
#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
        let storedState = FocusLiveActivityAttributes.ContentState(
            phase: phase,
            sessionName: state.sessionName,
            endDate: state.endDate,
            remainingSeconds: state.remainingSeconds,
            totalSeconds: state.totalSeconds,
            isPaused: state.isPaused,
            isCancellable: isCancellable,
            taskTitle: state.taskTitle,
            focusedMinutes: state.focusedMinutes,
            expectedMinutes: state.expectedMinutes,
            lastUpdatedAt: lastUpdatedAt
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
        if task.isInActiveStack == true { return }
        let maxSlots = ActiveStackManager.maxSlotsDefault
        let activeProjects: [Project]
        let activeTasks: [ProjectTask]
        do {
            activeProjects = try modelContext.fetch(FetchDescriptor<Project>(
                predicate: #Predicate { $0.isInActiveStack == true },
                sortBy: [SortDescriptor(\.updatedAt, order: .forward)]
            ))
            activeTasks = try modelContext.fetch(FetchDescriptor<ProjectTask>(
                predicate: #Predicate { task in
                    task.isInActiveStack == true && task.isCompleted == false
                },
                sortBy: [SortDescriptor(\.updatedAt, order: .forward)]
            ))
        } catch {
            DebugLog.log("❌ FocusSessionManager: ensureTaskInActiveStack fetch failed: \(error)")
            return
        }
        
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
        do {
            try modelContext.save()
        } catch {
            DebugLog.log("❌ ensureTaskInActiveStack save failed: \(error)")
        }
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
        do {
            try activeTaskContext?.save()
            activeTaskFocusedMinutes = task.actualMinutes ?? 0
            accumulatedFocusSeconds = 0
            lastSaveError = nil
            addDailyFocusMinutes(minutes)
        } catch {
            // Roll back in-memory change so the next commit retries these minutes
            task.actualMinutes = current
            lastSaveError = error
            DebugLog.log("❌ commitFocusTime save failed: \(error)")
        }
        syncFocusWidgetState(isPaused: isPaused)
    }

    private func syncFocusWidgetState(isPaused: Bool) {
        let isFocusSession = isActive && sessionType == .focus
        // Only surface endDate when actively running so Text(.timer) counts down correctly
        let widgetEndDate: Date? = (isActive && !isPaused) ? sessionEndDate : nil
        let state = FocusWidgetState(
            taskTitle: isFocusSession ? activeTaskTitle : nil,
            expectedMinutes: isFocusSession ? activeTaskExpectedMinutes : nil,
            focusedMinutes: isFocusSession ? activeTaskFocusedMinutes : 0,
            isActive: isFocusSession,
            isPaused: isPaused,
            remainingSeconds: remainingSeconds,
            totalSeconds: sessionTotalSeconds,
            endDate: widgetEndDate,
            lastUpdated: Date()
        )
        WidgetDataStore.saveFocusState(state)
    }

    @discardableResult
    private func reconcileLiveActivityState() -> Bool {
#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
        guard isReconcilingLiveActivity == false else { return false }
        guard let stored = FocusLiveActivityStore.loadState() else { return false }
        guard stored.lastUpdatedAt > lastLiveActivitySync else { return false }
        lastLiveActivitySync = stored.lastUpdatedAt
        isReconcilingLiveActivity = true
        defer { isReconcilingLiveActivity = false }
        switch stored.phase {
        case .paused:
            guard isActive, isPaused == false else { return false }
            remainingSeconds = stored.remainingSeconds
            sessionTotalSeconds = stored.totalSeconds
            isCancellable = stored.isCancellable
            pause()
            return true
        case .running:
            guard isActive, isPaused else { return false }
            remainingSeconds = stored.remainingSeconds
            sessionTotalSeconds = stored.totalSeconds
            isCancellable = stored.isCancellable
            resume()
            return true
        case .ended:
            if isActive {
                stop()
                return true
            }
            return false
        }
#else
        return false
#endif
    }

    func processLiveActivityStateIfNeeded() {
        _ = reconcileLiveActivityState()
    }
    
    func refreshTimerFromEndDate() {
        guard isActive, isPaused == false else { return }
        if reconcileLiveActivityState() {
            return
        }
        guard let endDate = sessionEndDate else { return }
        let remaining = max(0, Int(endDate.timeIntervalSinceNow))
        remainingSeconds = remaining
        if remaining == 0 {
            completeSession()
        } else {
            // The system may have pruned the pending notification while the app was
            // backgrounded. Re-schedule it so the "session done" banner still fires.
            scheduleSessionNotifications()
        }
    }
    
    func previewDuration(minutes: Int) {
        guard isActive == false else { return }
        let clamped = FocusDurationDefaults.clampedMinutes(for: sessionType, minutes: minutes)
        sessionTotalSeconds = clamped * 60
        remainingSeconds = sessionTotalSeconds
    }

    var focusMinutesToday: Int {
        loadDailyFocusMinutes()
    }

    var liveSessionMinutes: Int {
        guard isActive, sessionType == .focus else { return 0 }
        let seconds = currentSessionFocusSeconds()
        return Int((Double(seconds) / 60.0).rounded(.down))
    }

    private func currentSessionFocusSeconds() -> Int {
        var total = accumulatedFocusSeconds
        if let start = focusSegmentStart, isPaused == false {
            total += max(0, Int(Date().timeIntervalSince(start)))
        }
        return total
    }

    private func loadDailyFocusMinutes() -> Int {
        let defaults = UserDefaults.standard
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())
        if let storedDate = defaults.object(forKey: FocusDurationDefaults.dailyFocusDateKey) as? Date,
           calendar.isDate(storedDate, inSameDayAs: Date()) {
            return defaults.integer(forKey: FocusDurationDefaults.dailyFocusMinutesKey)
        }
        defaults.set(todayStart, forKey: FocusDurationDefaults.dailyFocusDateKey)
        defaults.set(0, forKey: FocusDurationDefaults.dailyFocusMinutesKey)
        return 0
    }

    private func addDailyFocusMinutes(_ minutes: Int) {
        guard minutes > 0 else { return }
        let current = loadDailyFocusMinutes()
        let updated = current + minutes
        let defaults = UserDefaults.standard
        defaults.set(updated, forKey: FocusDurationDefaults.dailyFocusMinutesKey)
    }
}

enum FocusDurationDefaults {
    static let focusMinutesKey = "focusDurationMinutes"
    static let shortBreakMinutesKey = "shortBreakDurationMinutes"
    static let longBreakMinutesKey = "longBreakDurationMinutes"
    static let cancellableKey = "focusSessionCancellable"
    static let dailyFocusMinutesKey = "focus.daily.minutes"
    static let dailyFocusDateKey = "focus.daily.date"
    
    static let focusDefault = 25
    static let shortBreakDefault = 5
    static let longBreakDefault = 15
    static let cancellableDefaultValue = true
    
    static var cancellableDefault: Bool {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: cancellableKey) == nil {
            return cancellableDefaultValue
        }
        return defaults.bool(forKey: cancellableKey)
    }
    
    static let step = 5
    
    static func range(for type: FocusSessionManager.SessionType) -> ClosedRange<Int> {
        switch type {
        case .focus:
            return 5...240
        case .shortBreak:
            return 5...60
        case .longBreak:
            return 10...120
        }
    }
    
    static func minutes(for type: FocusSessionManager.SessionType) -> Int {
        let stored = UserDefaults.standard.integer(forKey: key(for: type))
        let fallback: Int
        switch type {
        case .focus: fallback = focusDefault
        case .shortBreak: fallback = shortBreakDefault
        case .longBreak: fallback = longBreakDefault
        }
        let value = stored > 0 ? stored : fallback
        return clampedMinutes(for: type, minutes: value)
    }
    
    static func clampedMinutes(for type: FocusSessionManager.SessionType, minutes: Int) -> Int {
        let allowed = range(for: type)
        return min(max(minutes, allowed.lowerBound), allowed.upperBound)
    }
    
    static func key(for type: FocusSessionManager.SessionType) -> String {
        switch type {
        case .focus: return focusMinutesKey
        case .shortBreak: return shortBreakMinutesKey
        case .longBreak: return longBreakMinutesKey
        }
    }
}
