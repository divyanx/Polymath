import Foundation
import UserNotifications
import SwiftData

enum NotificationSettingKeys {
    static let notificationsEnabled = "notificationsEnabled"
    static let notificationsFocusEnabled = "notificationsFocusEnabled"
    static let notificationsTasksEnabled = "notificationsTasksEnabled"
    static let notificationsHabitsEnabled = "notificationsHabitsEnabled"
    static let notificationsSummariesEnabled = "notificationsSummariesEnabled"
    static let notificationsDailyAgendaEnabled = "notificationsDailyAgendaEnabled"
    static let notificationsTaskRiskEnabled = "notificationsTaskRiskEnabled"
    static let notificationsLiveActivitiesEnabled = "notificationsLiveActivitiesEnabled"
    static let notificationsQuietHoursEnabled = "notificationsQuietHoursEnabled"
    static let notificationsQuietHoursStartMinutes = "notificationsQuietHoursStartMinutes"
    static let notificationsQuietHoursEndMinutes = "notificationsQuietHoursEndMinutes"
    static let notificationsAllowTimeSensitiveDuringQuietHours = "notificationsAllowTimeSensitiveDuringQuietHours"
    static let notificationsDueSoonLeadMinutes = "notificationsDueSoonLeadMinutes"
    static let notificationsDailyAgendaMinutes = "notificationsDailyAgendaMinutes"
    static let notificationsTaskRiskMinutes = "notificationsTaskRiskMinutes"
    static let notificationsDailySummaryMinutes = "notificationsDailySummaryMinutes"
    static let notificationsWeeklySummaryMinutes = "notificationsWeeklySummaryMinutes"
    static let notificationsWeeklySummaryWeekday = "notificationsWeeklySummaryWeekday"
    static let notificationsHabitReminderMinutes = "notificationsHabitReminderMinutes"
    static let notificationsAllPausedUntil = "notificationsAllPausedUntil"
    static let notificationsFocusPausedUntil = "notificationsFocusPausedUntil"
    static let notificationsTasksPausedUntil = "notificationsTasksPausedUntil"
    static let notificationsHabitsPausedUntil = "notificationsHabitsPausedUntil"
    static let notificationsSummariesPausedUntil = "notificationsSummariesPausedUntil"
    static let notificationsDailyAgendaPausedUntil = "notificationsDailyAgendaPausedUntil"
    static let notificationsTaskRiskPausedUntil = "notificationsTaskRiskPausedUntil"
    static let notificationsLiveActivitiesPausedUntil = "notificationsLiveActivitiesPausedUntil"
}

struct NotificationPreferences {
    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            NotificationSettingKeys.notificationsEnabled: true,
            NotificationSettingKeys.notificationsFocusEnabled: true,
            NotificationSettingKeys.notificationsTasksEnabled: true,
            NotificationSettingKeys.notificationsHabitsEnabled: true,
            NotificationSettingKeys.notificationsSummariesEnabled: true,
            NotificationSettingKeys.notificationsDailyAgendaEnabled: true,
            NotificationSettingKeys.notificationsTaskRiskEnabled: true,
            NotificationSettingKeys.notificationsLiveActivitiesEnabled: true,
            NotificationSettingKeys.notificationsQuietHoursEnabled: true,
            NotificationSettingKeys.notificationsQuietHoursStartMinutes: 22 * 60,
            NotificationSettingKeys.notificationsQuietHoursEndMinutes: 7 * 60,
            NotificationSettingKeys.notificationsAllowTimeSensitiveDuringQuietHours: true,
            NotificationSettingKeys.notificationsDueSoonLeadMinutes: 60,
            NotificationSettingKeys.notificationsDailyAgendaMinutes: 8 * 60 + 30,
            NotificationSettingKeys.notificationsTaskRiskMinutes: 15 * 60 + 30,
            NotificationSettingKeys.notificationsDailySummaryMinutes: 9 * 60,
            NotificationSettingKeys.notificationsWeeklySummaryMinutes: 10 * 60,
            NotificationSettingKeys.notificationsWeeklySummaryWeekday: 2, // Monday
            NotificationSettingKeys.notificationsHabitReminderMinutes: 20 * 60,
            NotificationSettingKeys.notificationsAllPausedUntil: 0.0,
            NotificationSettingKeys.notificationsFocusPausedUntil: 0.0,
            NotificationSettingKeys.notificationsTasksPausedUntil: 0.0,
            NotificationSettingKeys.notificationsHabitsPausedUntil: 0.0,
            NotificationSettingKeys.notificationsSummariesPausedUntil: 0.0,
            NotificationSettingKeys.notificationsDailyAgendaPausedUntil: 0.0,
            NotificationSettingKeys.notificationsTaskRiskPausedUntil: 0.0,
            NotificationSettingKeys.notificationsLiveActivitiesPausedUntil: 0.0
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

    static var dailyAgendaEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsDailyAgendaEnabled)
    }

    static var taskRiskEnabled: Bool {
        UserDefaults.standard.bool(forKey: NotificationSettingKeys.notificationsTaskRiskEnabled)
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

    static var dailyAgendaMinutes: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsDailyAgendaMinutes)
    }

    static var taskRiskMinutes: Int {
        UserDefaults.standard.integer(forKey: NotificationSettingKeys.notificationsTaskRiskMinutes)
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

    static var allPausedUntil: TimeInterval {
        UserDefaults.standard.double(forKey: NotificationSettingKeys.notificationsAllPausedUntil)
    }

    static var focusPausedUntil: TimeInterval {
        UserDefaults.standard.double(forKey: NotificationSettingKeys.notificationsFocusPausedUntil)
    }

    static var tasksPausedUntil: TimeInterval {
        UserDefaults.standard.double(forKey: NotificationSettingKeys.notificationsTasksPausedUntil)
    }

    static var habitsPausedUntil: TimeInterval {
        UserDefaults.standard.double(forKey: NotificationSettingKeys.notificationsHabitsPausedUntil)
    }

    static var summariesPausedUntil: TimeInterval {
        UserDefaults.standard.double(forKey: NotificationSettingKeys.notificationsSummariesPausedUntil)
    }

    static var dailyAgendaPausedUntil: TimeInterval {
        UserDefaults.standard.double(forKey: NotificationSettingKeys.notificationsDailyAgendaPausedUntil)
    }

    static var taskRiskPausedUntil: TimeInterval {
        UserDefaults.standard.double(forKey: NotificationSettingKeys.notificationsTaskRiskPausedUntil)
    }

    static var liveActivitiesPausedUntil: TimeInterval {
        UserDefaults.standard.double(forKey: NotificationSettingKeys.notificationsLiveActivitiesPausedUntil)
    }

    static func isPaused(until timestamp: TimeInterval) -> Bool {
        timestamp > Date().timeIntervalSince1970
    }

    static var allPaused: Bool {
        isPaused(until: allPausedUntil)
    }

    static var focusPaused: Bool {
        isPaused(until: focusPausedUntil)
    }

    static var tasksPaused: Bool {
        isPaused(until: tasksPausedUntil)
    }

    static var habitsPaused: Bool {
        isPaused(until: habitsPausedUntil)
    }

    static var summariesPaused: Bool {
        isPaused(until: summariesPausedUntil)
    }

    static var dailyAgendaPaused: Bool {
        isPaused(until: dailyAgendaPausedUntil)
    }

    static var taskRiskPaused: Bool {
        isPaused(until: taskRiskPausedUntil)
    }

    static var liveActivitiesPaused: Bool {
        isPaused(until: liveActivitiesPausedUntil)
    }
}

enum NotificationPauseOptions {
    static func timestamp(minutes: Double, now: Date = Date()) -> TimeInterval {
        now.addingTimeInterval(minutes * 60).timeIntervalSince1970
    }

    static func timestamp(hours: Double, now: Date = Date()) -> TimeInterval {
        now.addingTimeInterval(hours * 3600).timeIntervalSince1970
    }

    static func tomorrowMorningTimestamp(
        hour: Int = 8,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> TimeInterval {
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        let morning = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: tomorrow) ?? tomorrow
        return morning.timeIntervalSince1970
    }
}

enum NotificationIdentifiers {
    static let focusEnd = "focus.session.end"
    static let habitReminder = "habits.daily.reminder"
    static let dailyAgenda = "summary.daily.agenda"
    static let dailySummary = "summary.daily"
    static let tasksAtRisk = "summary.tasks.risk"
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
        cancelFocusSessionNotifications()
        guard NotificationPreferences.notificationsEnabled,
              NotificationPreferences.focusEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.focusPaused == false else { return }
        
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
    
    func rescheduleAll(taskCandidates: [ProjectTask], habitCandidates: [Habit]) {
        guard NotificationPreferences.notificationsEnabled else {
            removePendingRequests(withPrefixes: [
                NotificationIdentifiers.taskPrefix,
                NotificationIdentifiers.habitReminder,
                NotificationIdentifiers.dailyAgenda,
                NotificationIdentifiers.tasksAtRisk,
                NotificationIdentifiers.dailySummary,
                NotificationIdentifiers.weeklySummary
            ])
            return
        }
        
        scheduleTaskNotifications(tasks: taskCandidates)
        scheduleHabitReminder(hasActiveHabits: habitCandidates.isEmpty == false)
        scheduleDailyAgenda(tasks: taskCandidates, habits: habitCandidates)
        scheduleTaskRiskSummary(tasks: taskCandidates)
        scheduleDailySummary(tasks: taskCandidates, habits: habitCandidates)
        scheduleWeeklySummary()
    }
    
    func scheduleTaskNotifications(tasks: [ProjectTask]) {
        removePendingRequests(withPrefixes: [NotificationIdentifiers.taskPrefix])
        guard NotificationPreferences.tasksEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.tasksPaused == false else { return }
        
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
        guard NotificationPreferences.habitsEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.habitsPaused == false,
              hasActiveHabits else { return }
        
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
    
    func scheduleDailyAgenda(tasks: [ProjectTask], habits: [Habit]) {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.dailyAgenda])
        guard NotificationPreferences.dailyAgendaEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.dailyAgendaPaused == false else { return }
        
        let contentData = dailyAgendaContent(tasks: tasks, habits: habits)
        guard contentData.body.isEmpty == false else { return }
        
        let minutes = adjustedTimeMinutes(NotificationPreferences.dailyAgendaMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = contentData.title
        content.body = contentData.body
        content.sound = .default
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponentsForTime(minutes: minutes),
            repeats: true
        )
        
        let request = UNNotificationRequest(identifier: NotificationIdentifiers.dailyAgenda, content: content, trigger: trigger)
        center.add(request)
    }
    
    func scheduleTaskRiskSummary(tasks: [ProjectTask]) {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.tasksAtRisk])
        guard NotificationPreferences.taskRiskEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.taskRiskPaused == false else { return }
        
        let contentData = taskRiskContent(tasks: tasks)
        guard contentData.body.isEmpty == false else { return }
        
        let minutes = adjustedTimeMinutes(NotificationPreferences.taskRiskMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = contentData.title
        content.body = contentData.body
        content.sound = .default
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponentsForTime(minutes: minutes),
            repeats: true
        )
        
        let request = UNNotificationRequest(identifier: NotificationIdentifiers.tasksAtRisk, content: content, trigger: trigger)
        center.add(request)
    }
    
    func scheduleDailySummary(tasks: [ProjectTask], habits: [Habit]) {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.dailySummary])
        guard NotificationPreferences.summariesEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.summariesPaused == false else { return }
        
        let contentData = dailySummaryContent(tasks: tasks, habits: habits)
        let minutes = adjustedTimeMinutes(NotificationPreferences.dailySummaryMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = contentData.title
        content.body = contentData.body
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
        guard NotificationPreferences.summariesEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.summariesPaused == false else { return }
        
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

    private struct NotificationContentData {
        let title: String
        let body: String
    }
    
    private func dailyAgendaContent(tasks: [ProjectTask], habits: [Habit]) -> NotificationContentData {
        let todayTasks = tasksForToday(from: tasks)
        let tasksCompleted = todayTasks.filter { $0.isCompleted }.count
        let tasksTotal = todayTasks.count
        
        let activeHabits = habits.filter { $0.isActive }
        let habitsCompleted = activeHabits.filter { $0.isCompletedToday }.count
        let habitsTotal = activeHabits.count
        
        if tasksTotal == 0 && habitsTotal == 0 {
            return NotificationContentData(
                title: "Daily Agenda",
                body: "No tasks or habits set yet. Add your first priority."
            )
        }
        
        var pieces: [String] = []
        if tasksTotal > 0 {
            pieces.append("\(tasksCompleted)/\(tasksTotal) tasks")
        }
        if habitsTotal > 0 {
            pieces.append("\(habitsCompleted)/\(habitsTotal) habits")
        }
        
        let nextTasks = todayTasks
            .filter { $0.isCompleted == false }
            .sorted { taskSortKey($0) < taskSortKey($1) }
        let nextTitles = taskTitles(from: nextTasks, limit: 2)
        
        let statusLine = pieces.joined(separator: ", ")
        if let nextTitles {
            return NotificationContentData(
                title: "Daily Agenda",
                body: "\(statusLine). Next: \(nextTitles)."
            )
        }
        
        return NotificationContentData(
            title: "Daily Agenda",
            body: "\(statusLine)."
        )
    }
    
    private func taskRiskContent(tasks: [ProjectTask]) -> NotificationContentData {
        let now = Date()
        let calendar = Calendar.current
        let nextDay = calendar.date(byAdding: .hour, value: 24, to: now) ?? now
        
        var overdue: [ProjectTask] = []
        var dueSoon: [ProjectTask] = []
        var lateStart: [ProjectTask] = []
        
        for task in tasks where task.isCompleted == false {
            if task.isOverdue {
                overdue.append(task)
                continue
            }
            
            if let dueDate = task.dueDate, dueDate <= nextDay {
                dueSoon.append(task)
                continue
            }
            
            if let start = task.scheduledStartTime, start < now, calendar.isDateInToday(start) {
                lateStart.append(task)
            }
        }
        
        let totalRisk = overdue.count + dueSoon.count + lateStart.count
        guard totalRisk > 0 else {
            return NotificationContentData(title: "", body: "")
        }
        
        var parts: [String] = []
        if overdue.isEmpty == false { parts.append("\(overdue.count) overdue") }
        if dueSoon.isEmpty == false { parts.append("\(dueSoon.count) due soon") }
        if lateStart.isEmpty == false { parts.append("\(lateStart.count) late start") }
        
        var uniqueTasks: [ProjectTask] = []
        var seen = Set<UUID>()
        for task in overdue + dueSoon + lateStart {
            if seen.insert(task.id).inserted {
                uniqueTasks.append(task)
            }
        }
        let topTitles = taskTitles(from: uniqueTasks, limit: 2)
        let summaryLine = parts.joined(separator: ", ")
        
        if let topTitles {
            return NotificationContentData(
                title: "Tasks at Risk",
                body: "\(summaryLine). Top: \(topTitles)."
            )
        }
        
        return NotificationContentData(
            title: "Tasks at Risk",
            body: "\(summaryLine)."
        )
    }
    
    private func dailySummaryContent(tasks: [ProjectTask], habits: [Habit]) -> NotificationContentData {
        let todayTasks = tasksForToday(from: tasks)
        let tasksCompleted = todayTasks.filter { $0.isCompleted }.count
        let tasksTotal = todayTasks.count
        
        let activeHabits = habits.filter { $0.isActive }
        let habitsCompleted = activeHabits.filter { $0.isCompletedToday }.count
        let habitsTotal = activeHabits.count
        
        if tasksTotal == 0 && habitsTotal == 0 {
            return NotificationContentData(
                title: "Daily Summary",
                body: "Wrap up your day and set one priority for tomorrow."
            )
        }
        
        var lines: [String] = []
        if tasksTotal > 0 {
            lines.append("\(tasksCompleted)/\(tasksTotal) tasks")
        }
        if habitsTotal > 0 {
            lines.append("\(habitsCompleted)/\(habitsTotal) habits")
        }
        
        let statusLine = lines.joined(separator: ", ")
        return NotificationContentData(
            title: "Daily Summary",
            body: "\(statusLine). Plan one thing for tomorrow."
        )
    }
    
    private func tasksForToday(from tasks: [ProjectTask]) -> [ProjectTask] {
        let calendar = Calendar.current
        return tasks.filter { task in
            if let scheduledDate = task.scheduledDate, calendar.isDateInToday(scheduledDate) {
                return true
            }
            if let scheduledStart = task.scheduledStartTime, calendar.isDateInToday(scheduledStart) {
                return true
            }
            if let dueDate = task.dueDate, calendar.isDateInToday(dueDate) {
                return true
            }
            if task.isOverdue {
                return true
            }
            return false
        }
    }
    
    private func taskSortKey(_ task: ProjectTask) -> Date {
        if let start = task.scheduledStartTime {
            return start
        }
        if let scheduledDate = task.scheduledDate {
            return scheduledDate
        }
        if let dueDate = task.dueDate {
            return dueDate
        }
        return Date.distantFuture
    }
    
    private func taskTitles(from tasks: [ProjectTask], limit: Int) -> String? {
        let titles = tasks.prefix(limit).map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }
        guard titles.isEmpty == false else { return nil }
        return titles.joined(separator: ", ")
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
                try? await Task.sleep(nanoseconds: 350_000_000) // cancellation-safe sleep
            }
            guard let context = modelContext else { return }

            let taskDescriptor = FetchDescriptor<ProjectTask>()
            let habitDescriptor = FetchDescriptor<Habit>(
                predicate: #Predicate { habit in
                    habit.isActive == true
                }
            )

            let tasks: [ProjectTask]
            let habits: [Habit]
            do {
                tasks = try context.fetch(taskDescriptor)
                habits = try context.fetch(habitDescriptor)
            } catch {
                DebugLog.log("❌ NotificationService: fetch for reschedule failed: \(error)")
                return
            }
            
            NotificationService.shared.rescheduleAll(taskCandidates: tasks, habitCandidates: habits)
        }
    }
}
