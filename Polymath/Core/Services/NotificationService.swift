import Foundation
import UserNotifications
import SwiftData

enum NotificationSettingKeys {
    static let notificationsEnabled = "notificationsEnabled"
    static let notificationsFocusEnabled = "notificationsFocusEnabled"
    static let notificationsTasksEnabled = "notificationsTasksEnabled"
    static let notificationsHabitsEnabled = "notificationsHabitsEnabled"
    static let notificationsSummariesEnabled = "notificationsSummariesEnabled"
    static let notificationsLiveActivitiesEnabled = "notificationsLiveActivitiesEnabled"
    static let notificationsQuietHoursEnabled = "notificationsQuietHoursEnabled"
    static let notificationsQuietHoursStartMinutes = "notificationsQuietHoursStartMinutes"
    static let notificationsQuietHoursEndMinutes = "notificationsQuietHoursEndMinutes"
    static let notificationsAllowTimeSensitiveDuringQuietHours = "notificationsAllowTimeSensitiveDuringQuietHours"
    static let notificationsDueSoonLeadMinutes = "notificationsDueSoonLeadMinutes"
    static let notificationsDailySummaryMinutes = "notificationsDailySummaryMinutes"
    static let notificationsWeeklySummaryMinutes = "notificationsWeeklySummaryMinutes"
    static let notificationsWeeklySummaryWeekday = "notificationsWeeklySummaryWeekday"
    static let notificationsHabitReminderMinutes = "notificationsHabitReminderMinutes"
}

struct NotificationPreferences {
    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            NotificationSettingKeys.notificationsEnabled: true,
            NotificationSettingKeys.notificationsFocusEnabled: true,
            NotificationSettingKeys.notificationsTasksEnabled: true,
            NotificationSettingKeys.notificationsHabitsEnabled: true,
            NotificationSettingKeys.notificationsSummariesEnabled: true,
            NotificationSettingKeys.notificationsLiveActivitiesEnabled: true,
            NotificationSettingKeys.notificationsQuietHoursEnabled: true,
            NotificationSettingKeys.notificationsQuietHoursStartMinutes: 22 * 60,
            NotificationSettingKeys.notificationsQuietHoursEndMinutes: 7 * 60,
            NotificationSettingKeys.notificationsAllowTimeSensitiveDuringQuietHours: true,
            NotificationSettingKeys.notificationsDueSoonLeadMinutes: 60,
            NotificationSettingKeys.notificationsDailySummaryMinutes: 9 * 60,
            NotificationSettingKeys.notificationsWeeklySummaryMinutes: 10 * 60,
            NotificationSettingKeys.notificationsWeeklySummaryWeekday: 2, // Monday
            NotificationSettingKeys.notificationsHabitReminderMinutes: 20 * 60
        ])
    }
    
    static var notificationsEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsEnabled)
    }
    
    static var focusEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsFocusEnabled)
    }
    
    static var tasksEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsTasksEnabled)
    }
    
    static var habitsEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsHabitsEnabled)
    }
    
    static var summariesEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsSummariesEnabled)
    }
    
    static var liveActivitiesEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsLiveActivitiesEnabled)
    }
    
    static var quietHoursEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsQuietHoursEnabled)
    }
    
    static var quietHoursStartMinutes: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsQuietHoursStartMinutes)
    }
    
    static var quietHoursEndMinutes: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsQuietHoursEndMinutes)
    }
    
    static var allowTimeSensitiveDuringQuietHours: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsAllowTimeSensitiveDuringQuietHours)
    }
    
    static var dueSoonLeadMinutes: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsDueSoonLeadMinutes)
    }
    
    static var dailySummaryMinutes: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsDailySummaryMinutes)
    }
    
    static var weeklySummaryMinutes: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsWeeklySummaryMinutes)
    }
    
    static var weeklySummaryWeekday: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsWeeklySummaryWeekday)
    }
    
    static var habitReminderMinutes: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsHabitReminderMinutes)
    }
}

enum NotificationIdentifiers {
    static let focusEnd = "focus.session.end"
    static let habitReminder = "habits.daily.reminder"
    static let dailySummary = "summary.daily"
    static let weeklySummary = "summary.weekly"
    static let taskPrefix = "task."
    
    static func taskStart(_ id: UUID) -> String { "task.start.\(id.uuidString)" }
    static func taskDue(_ id: UUID) -> String { "task.due.\(id.uuidString)" }
}

@MainActor
final class NotificationService {
    static let shared = NotificationService()
    
    private let center = UNUserNotificationCenter.current()
    
    private init() {
        NotificationPreferences.registerDefaults()
    }
    
    func registerDefaults() {
        NotificationPreferences.registerDefaults()
    }
    
    func requestAuthorization() async -> Bool {
        let options: UNAuthorizationOptions = [.alert, .sound, .badge]
        return await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().requestAuthorization(options: options) { granted, _ in
                continuation.resume(returning: granted)
            }
        }
    }
    
    func authorizationStatus() async -> UNAuthorizationStatus {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }
    
    func scheduleFocusSessionEnd(sessionName: String, taskTitle: String?, endDate: Date, allowDuringQuietHours: Bool) {
        guard NotificationPreferences.notificationsEnabled, NotificationPreferences.focusEnabled else { return }
        
        cancelFocusSessionNotifications()
        
        let fireDate = adjustedDate(endDate, allowDuringQuietHours: allowDuringQuietHours)
        let content = UNMutableNotificationContent()
        content.title = "\(sessionName) Complete"
        if let taskTitle, taskTitle.isEmpty == false {
            content.body = "Great work on \(taskTitle). Take a moment before your next session."
        } else {
            content.body = "Great work! Take a moment before your next session."
        }
        content.sound = .default
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate),
            repeats: false
        )
        
        let request = UNNotificationRequest(identifier: NotificationIdentifiers.focusEnd, content: content, trigger: trigger)
        center.add(request)
    }
    
    func cancelFocusSessionNotifications() {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.focusEnd])
    }
    
    func rescheduleAll(taskCandidates: [ProjectTask], hasActiveHabits: Bool) {
        guard NotificationPreferences.notificationsEnabled else {
            removePendingRequests(withPrefixes: [
                NotificationIdentifiers.taskPrefix,
                NotificationIdentifiers.habitReminder,
                NotificationIdentifiers.dailySummary,
                NotificationIdentifiers.weeklySummary
            ])
            return
        }
        
        scheduleTaskNotifications(tasks: taskCandidates)
        scheduleHabitReminder(hasActiveHabits: hasActiveHabits)
        scheduleDailySummary()
        scheduleWeeklySummary()
    }
    
    func scheduleTaskNotifications(tasks: [ProjectTask]) {
        removePendingRequests(withPrefixes: [NotificationIdentifiers.taskPrefix])
        guard NotificationPreferences.tasksEnabled else { return }
        
        let now = Date()
        let leadMinutes = max(0, NotificationPreferences.dueSoonLeadMinutes)
        let leadSeconds = TimeInterval(leadMinutes * 60)
        
        var candidates: [(date: Date, id: String, title: String, body: String)] = []
        
        for task in tasks where task.isCompleted == false {
            if let start = task.scheduledStartTime, start > now {
                candidates.append((start, NotificationIdentifiers.taskStart(task.id), "Upcoming Task", task.title))
            }
            
            if let due = task.dueDate, due > now {
                let dueSoonDate = due.addingTimeInterval(-leadSeconds)
                if dueSoonDate > now {
                    candidates.append((dueSoonDate, NotificationIdentifiers.taskDue(task.id), "Due Soon", task.title))
                }
            }
        }
        
        candidates.sort { $0.date < $1.date }
        let limited = candidates.prefix(40)
        
        for candidate in limited {
            let fireDate = adjustedDate(candidate.date, allowDuringQuietHours: false)
            let content = UNMutableNotificationContent()
            content.title = candidate.title
            content.body = candidate.body
            content.sound = .default
            
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate),
                repeats: false
            )
            
            let request = UNNotificationRequest(identifier: candidate.id, content: content, trigger: trigger)
            center.add(request)
        }
    }
    
    func scheduleHabitReminder(hasActiveHabits: Bool) {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.habitReminder])
        guard NotificationPreferences.habitsEnabled, hasActiveHabits else { return }
        
        let minutes = adjustedTimeMinutes(NotificationPreferences.habitReminderMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = "Habit Check-In"
        content.body = "Keep your streak alive with a quick habit check."
        content.sound = .default
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponentsForTime(minutes: minutes),
            repeats: true
        )
        
        let request = UNNotificationRequest(identifier: NotificationIdentifiers.habitReminder, content: content, trigger: trigger)
        center.add(request)
    }
    
    func scheduleDailySummary() {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.dailySummary])
        guard NotificationPreferences.summariesEnabled else { return }
        
        let minutes = adjustedTimeMinutes(NotificationPreferences.dailySummaryMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = "Daily Summary"
        content.body = "Review today’s priorities and set your focus."
        content.sound = .default
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponentsForTime(minutes: minutes),
            repeats: true
        )
        
        let request = UNNotificationRequest(identifier: NotificationIdentifiers.dailySummary, content: content, trigger: trigger)
        center.add(request)
    }
    
    func scheduleWeeklySummary() {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.weeklySummary])
        guard NotificationPreferences.summariesEnabled else { return }
        
        let minutes = adjustedTimeMinutes(NotificationPreferences.weeklySummaryMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = "Weekly Review"
        content.body = "Reflect on the week and plan what matters next."
        content.sound = .default
        
        var components = dateComponentsForTime(minutes: minutes)
        components.weekday = NotificationPreferences.weeklySummaryWeekday
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: NotificationIdentifiers.weeklySummary, content: content, trigger: trigger)
        center.add(request)
    }
    
    func scheduleTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Polymath Notifications"
        content.body = "This is a test alert to confirm notifications are working."
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let request = UNNotificationRequest(identifier: "test.notification", content: content, trigger: trigger)
        center.add(request)
    }
    
    private func removePendingRequests(withPrefixes prefixes: [String]) {
        guard prefixes.isEmpty == false else { return }
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let ids = requests
                .map(\.identifier)
                .filter { id in prefixes.contains(where: { id.hasPrefix($0) }) }
            guard ids.isEmpty == false else { return }
            Task { @MainActor in
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
            }
        }
    }
    
    private func dateComponentsForTime(minutes: Int) -> DateComponents {
        let hour = minutes / 60
        let minute = minutes % 60
        return DateComponents(hour: hour, minute: minute)
    }
    
    private func adjustedTimeMinutes(_ minutes: Int, allowDuringQuietHours: Bool) -> Int {
        guard NotificationPreferences.quietHoursEnabled, !allowDuringQuietHours else { return minutes }
        
        let start = NotificationPreferences.quietHoursStartMinutes
        let end = NotificationPreferences.quietHoursEndMinutes
        
        if start == end {
            return minutes
        }
        
        if start < end {
            if minutes >= start && minutes < end {
                return end
            }
            return minutes
        }
        
        if minutes >= start || minutes < end {
            return end
        }
        
        return minutes
    }
    
    private func adjustedDate(_ date: Date, allowDuringQuietHours: Bool) -> Date {
        guard NotificationPreferences.quietHoursEnabled, !allowDuringQuietHours else { return date }
        
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let minutes = (components.hour ?? 0) * 60 + (components.minute ?? 0)
        let start = NotificationPreferences.quietHoursStartMinutes
        let end = NotificationPreferences.quietHoursEndMinutes
        
        let isWithinQuietHours: Bool
        if start == end {
            isWithinQuietHours = false
        } else if start < end {
            isWithinQuietHours = minutes >= start && minutes < end
        } else {
            isWithinQuietHours = minutes >= start || minutes < end
        }
        
        guard isWithinQuietHours else { return date }
        
        var nextDate = date
        let targetHour = end / 60
        let targetMinute = end % 60
        
        if start < end || minutes < end {
            nextDate = calendar.date(
                bySettingHour: targetHour,
                minute: targetMinute,
                second: 0,
                of: date
            ) ?? date
        } else {
            let nextDay = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            nextDate = calendar.date(
                bySettingHour: targetHour,
                minute: targetMinute,
                second: 0,
                of: nextDay
            ) ?? nextDay
        }
        
        return nextDate
    }
}

@MainActor
final class NotificationCoordinator {
    static let shared = NotificationCoordinator()
    
    private var modelContext: ModelContext?
    private var rescheduleTask: Task<Void, Never>?
    
    private init() {}
    
    func setContext(_ context: ModelContext) {
        modelContext = context
    }
    
    func rescheduleAll(debounce: Bool = true) {
        rescheduleTask?.cancel()
        rescheduleTask = Task { @MainActor in
            if debounce {
                try? await Task.sleep(nanoseconds: 350_000_000)
            }
            guard let context = modelContext else { return }
            
            let taskDescriptor = FetchDescriptor<ProjectTask>(
                predicate: #Predicate { task in
                    task.isCompleted == false
                }
            )
            let habitDescriptor = FetchDescriptor<Habit>(
                predicate: #Predicate { habit in
                    habit.isActive == true
                }
            )
            
            let tasks = (try? context.fetch(taskDescriptor)) ?? []
            let habits = (try? context.fetch(habitDescriptor)) ?? []
            
            NotificationService.shared.rescheduleAll(taskCandidates: tasks, hasActiveHabits: habits.isEmpty == false)
        }
    }
}
