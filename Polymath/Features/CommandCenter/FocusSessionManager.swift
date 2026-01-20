import SwiftUI
import Combine

@MainActor
final class FocusSessionManager: ObservableObject {
    @Published var isActive = false
    @Published var isPaused = false
    @Published var remainingSeconds: Int = 25 * 60 // 25 minutes default
    @Published var sessionType: SessionType = .focus
    @Published var completedSessions: Int = 0
    
    private var timer: Timer?
    private var startDate: Date?
    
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
    
    func startSession(type: SessionType = .focus) {
        sessionType = type
        remainingSeconds = type.duration
        isActive = true
        isPaused = false
        startDate = Date()
        startTimer()
        scheduleSessionNotifications()
    }
    
    func pause() {
        isPaused = true
        timer?.invalidate()
        timer = nil
        NotificationService.shared.cancelFocusSessionNotifications()
        updateLiveActivity(isPaused: true)
    }
    
    func resume() {
        isPaused = false
        startTimer()
        scheduleSessionNotifications()
    }
    
    func stop() {
        timer?.invalidate()
        timer = nil
        isActive = false
        isPaused = false
        remainingSeconds = sessionType.duration
        NotificationService.shared.cancelFocusSessionNotifications()
        FocusLiveActivityManager.end()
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
    
    private func tick() {
        guard remainingSeconds > 0 else {
            completeSession()
            return
        }
        remainingSeconds -= 1
        if remainingSeconds % 60 == 0 {
            updateLiveActivity(isPaused: false)
        }
    }
    
    private func completeSession() {
        timer?.invalidate()
        timer = nil
        NotificationService.shared.cancelFocusSessionNotifications()
        
        if sessionType == .focus {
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
        }
    }

    private func scheduleSessionNotifications() {
        let endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        NotificationService.shared.scheduleFocusSessionEnd(
            sessionName: sessionType.rawValue,
            endDate: endDate,
            allowDuringQuietHours: NotificationPreferences.allowTimeSensitiveDuringQuietHours
        )
        updateLiveActivity(isPaused: false)
    }

    private func updateLiveActivity(isPaused: Bool) {
        let endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        let state = FocusLiveActivityState(
            sessionName: sessionType.rawValue,
            endDate: endDate,
            remainingSeconds: remainingSeconds,
            isPaused: isPaused
        )
        FocusLiveActivityManager.startOrUpdate(state: state)
    }
}
