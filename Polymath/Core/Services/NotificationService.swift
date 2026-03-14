import Foundation
import UserNotifications
import SwiftData

// MARK: - Setting Keys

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

// MARK: - Category & Action Identifiers

enum NotificationCategories {
    static let taskStart    = "TASK_START"
    static let taskDue      = "TASK_DUE"
    static let habitReminder = "HABIT_REMINDER"
    static let focusEnd     = "FOCUS_END"
    static let taskRisk     = "TASK_RISK"
    static let dailyAgenda  = "DAILY_AGENDA"
    static let dailySummary = "DAILY_SUMMARY"
    static let weeklyReview = "WEEKLY_REVIEW"
}

enum NotificationActionIDs {
    static let openApp    = "OPEN_APP"
    static let startFocus = "START_FOCUS"
    static let openTasks  = "OPEN_TASKS"
}

// MARK: - Preferences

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

    static var allPaused: Bool { isPaused(until: allPausedUntil) }
    static var focusPaused: Bool { isPaused(until: focusPausedUntil) }
    static var tasksPaused: Bool { isPaused(until: tasksPausedUntil) }
    static var habitsPaused: Bool { isPaused(until: habitsPausedUntil) }
    static var summariesPaused: Bool { isPaused(until: summariesPausedUntil) }
    static var dailyAgendaPaused: Bool { isPaused(until: dailyAgendaPausedUntil) }
    static var taskRiskPaused: Bool { isPaused(until: taskRiskPausedUntil) }
    static var liveActivitiesPaused: Bool { isPaused(until: liveActivitiesPausedUntil) }
}

// MARK: - Pause Options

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

// MARK: - Identifiers

enum NotificationIdentifiers {
    static let focusEnd     = "focus.session.end"
    static let habitReminder = "habits.daily.reminder"
    static let dailyAgenda  = "summary.daily.agenda"
    static let dailySummary = "summary.daily"
    static let tasksAtRisk  = "summary.tasks.risk"
    static let weeklySummary = "summary.weekly"
    static let taskPrefix   = "task."

    static func taskStart(_ id: UUID) -> String { "task.start.\(id.uuidString)" }
    static func taskDue(_ id: UUID) -> String { "task.due.\(id.uuidString)" }
}

// MARK: - Service

@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()

    private init() {
        NotificationPreferences.registerDefaults()
        registerNotificationCategories()
    }

    func registerDefaults() {
        NotificationPreferences.registerDefaults()
    }

    // MARK: - Authorization

    func requestAuthorization() async -> Bool {
        var options: UNAuthorizationOptions = [.alert, .sound, .badge]
        #if os(iOS)
        options.insert(.timeSensitive)
        #endif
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

    // MARK: - Category Registration

    private func registerNotificationCategories() {
        let openAppAction = UNNotificationAction(
            identifier: NotificationActionIDs.openApp,
            title: "Open App",
            options: .foreground
        )
        let startFocusAction = UNNotificationAction(
            identifier: NotificationActionIDs.startFocus,
            title: "Start Focus",
            options: .foreground
        )
        let openTasksAction = UNNotificationAction(
            identifier: NotificationActionIDs.openTasks,
            title: "View Tasks",
            options: .foreground
        )

        let categories: Set<UNNotificationCategory> = [
            UNNotificationCategory(
                identifier: NotificationCategories.taskStart,
                actions: [startFocusAction],
                intentIdentifiers: [],
                options: []
            ),
            UNNotificationCategory(
                identifier: NotificationCategories.taskDue,
                actions: [openTasksAction],
                intentIdentifiers: [],
                options: []
            ),
            UNNotificationCategory(
                identifier: NotificationCategories.habitReminder,
                actions: [openAppAction],
                intentIdentifiers: [],
                options: []
            ),
            UNNotificationCategory(
                identifier: NotificationCategories.focusEnd,
                actions: [startFocusAction],
                intentIdentifiers: [],
                options: []
            ),
            UNNotificationCategory(
                identifier: NotificationCategories.taskRisk,
                actions: [openTasksAction],
                intentIdentifiers: [],
                options: []
            ),
            UNNotificationCategory(
                identifier: NotificationCategories.dailyAgenda,
                actions: [],
                intentIdentifiers: [],
                options: []
            ),
            UNNotificationCategory(
                identifier: NotificationCategories.dailySummary,
                actions: [],
                intentIdentifiers: [],
                options: []
            ),
            UNNotificationCategory(
                identifier: NotificationCategories.weeklyReview,
                actions: [],
                intentIdentifiers: [],
                options: []
            ),
        ]
        center.setNotificationCategories(categories)
    }

    // MARK: - Focus Session

    func scheduleFocusSessionEnd(sessionName: String, taskTitle: String?, endDate: Date, allowDuringQuietHours: Bool) {
        cancelFocusSessionNotifications()
        guard NotificationPreferences.notificationsEnabled,
              NotificationPreferences.focusEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.focusPaused == false else { return }

        let fireDate = adjustedDate(endDate, allowDuringQuietHours: allowDuringQuietHours)
        let content = UNMutableNotificationContent()
        content.title = "\(sessionName) — done!"
        if let taskTitle, taskTitle.isEmpty == false {
            content.subtitle = taskTitle
        }
        content.body = focusCompletionBody(sessionName: sessionName)
        content.sound = .default
        content.categoryIdentifier = NotificationCategories.focusEnd
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }

        // UNTimeIntervalNotificationTrigger is second-precise.
        // UNCalendarNotificationTrigger (with minute components) can fire up to 59 s early.
        let secondsUntilFire = max(1, fireDate.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: secondsUntilFire, repeats: false)

        let request = UNNotificationRequest(identifier: NotificationIdentifiers.focusEnd, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelFocusSessionNotifications() {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.focusEnd])
    }

    // MARK: - Reschedule All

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
        scheduleHabitReminder(habits: habitCandidates)
        scheduleDailyAgenda(tasks: taskCandidates, habits: habitCandidates)
        scheduleTaskRiskSummary(tasks: taskCandidates)
        scheduleDailySummary(tasks: taskCandidates, habits: habitCandidates)
        scheduleWeeklySummary()
    }

    // MARK: - Task Notifications

    func scheduleTaskNotifications(tasks: [ProjectTask]) {
        removePendingRequests(withPrefixes: [NotificationIdentifiers.taskPrefix])
        guard NotificationPreferences.tasksEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.tasksPaused == false else { return }

        let now = Date()
        let leadMinutes = max(0, NotificationPreferences.dueSoonLeadMinutes)
        let leadSeconds = TimeInterval(leadMinutes * 60)

        var candidates: [(date: Date, id: String, content: UNMutableNotificationContent)] = []

        for task in tasks where task.isCompleted == false {
            if let start = task.scheduledStartTime, start > now {
                let content = UNMutableNotificationContent()
                content.title = "Time to start"
                content.subtitle = task.title
                content.body = taskStartBody(task: task)
                content.sound = .default
                content.categoryIdentifier = NotificationCategories.taskStart
                candidates.append((start, NotificationIdentifiers.taskStart(task.id), content))
            }

            if let due = task.dueDate, due > now {
                let dueSoonDate = due.addingTimeInterval(-leadSeconds)
                if dueSoonDate > now {
                    let content = UNMutableNotificationContent()
                    content.title = "Due soon"
                    content.subtitle = task.title
                    content.body = taskDueSoonBody(task: task, leadMinutes: leadMinutes)
                    content.sound = .default
                    content.categoryIdentifier = NotificationCategories.taskDue
                    candidates.append((dueSoonDate, NotificationIdentifiers.taskDue(task.id), content))
                }
            }
        }

        candidates.sort { $0.date < $1.date }
        let limited = candidates.prefix(40)

        for candidate in limited {
            let fireDate = adjustedDate(candidate.date, allowDuringQuietHours: false)
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate),
                repeats: false
            )
            let request = UNNotificationRequest(identifier: candidate.id, content: candidate.content, trigger: trigger)
            center.add(request)
        }
    }

    // MARK: - Habit Reminder

    func scheduleHabitReminder(habits: [Habit]) {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.habitReminder])
        let activeHabits = habits.filter { $0.isActive }
        guard NotificationPreferences.habitsEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.habitsPaused == false,
              activeHabits.isEmpty == false else { return }

        let minutes = adjustedTimeMinutes(NotificationPreferences.habitReminderMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = "Habit check-in"
        content.body = habitReminderBody(habits: activeHabits)
        content.sound = .default
        content.categoryIdentifier = NotificationCategories.habitReminder

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponentsForTime(minutes: minutes),
            repeats: true
        )

        let request = UNNotificationRequest(identifier: NotificationIdentifiers.habitReminder, content: content, trigger: trigger)
        center.add(request)
    }

    /// Legacy shim so existing call sites passing `hasActiveHabits: Bool` still compile.
    func scheduleHabitReminder(hasActiveHabits: Bool) {
        guard hasActiveHabits else {
            center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.habitReminder])
            return
        }
        // Fall back to generic body when we don't have habit objects.
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.habitReminder])
        guard NotificationPreferences.habitsEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.habitsPaused == false else { return }

        let minutes = adjustedTimeMinutes(NotificationPreferences.habitReminderMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = "Habit check-in"
        content.body = "Keep your streak alive — check in on today's habits."
        content.sound = .default
        content.categoryIdentifier = NotificationCategories.habitReminder

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponentsForTime(minutes: minutes),
            repeats: true
        )
        let request = UNNotificationRequest(identifier: NotificationIdentifiers.habitReminder, content: content, trigger: trigger)
        center.add(request)
    }

    // MARK: - Daily Agenda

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
        content.subtitle = contentData.subtitle ?? ""
        content.body = contentData.body
        content.sound = .default
        content.categoryIdentifier = NotificationCategories.dailyAgenda

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponentsForTime(minutes: minutes),
            repeats: true
        )

        let request = UNNotificationRequest(identifier: NotificationIdentifiers.dailyAgenda, content: content, trigger: trigger)
        center.add(request)
    }

    // MARK: - Task Risk Summary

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
        content.categoryIdentifier = NotificationCategories.taskRisk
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

    // MARK: - Daily Summary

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
        content.categoryIdentifier = NotificationCategories.dailySummary

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponentsForTime(minutes: minutes),
            repeats: true
        )

        let request = UNNotificationRequest(identifier: NotificationIdentifiers.dailySummary, content: content, trigger: trigger)
        center.add(request)
    }

    // MARK: - Weekly Summary

    func scheduleWeeklySummary() {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationIdentifiers.weeklySummary])
        guard NotificationPreferences.summariesEnabled,
              NotificationPreferences.allPaused == false,
              NotificationPreferences.summariesPaused == false else { return }

        let minutes = adjustedTimeMinutes(NotificationPreferences.weeklySummaryMinutes, allowDuringQuietHours: false)
        let content = UNMutableNotificationContent()
        content.title = "Weekly reflection"
        content.body = "Time to review your week and plan what comes next."
        content.sound = .default
        content.categoryIdentifier = NotificationCategories.weeklyReview

        var components = dateComponentsForTime(minutes: minutes)
        components.weekday = NotificationPreferences.weeklySummaryWeekday

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: NotificationIdentifiers.weeklySummary, content: content, trigger: trigger)
        center.add(request)
    }

    // MARK: - Test Notification

    func scheduleTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Polymath Notifications"
        content.body = "Notifications are working. You're all set."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let request = UNNotificationRequest(identifier: "test.notification", content: content, trigger: trigger)
        center.add(request)
    }

    // MARK: - Pending Request Removal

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

    // MARK: - Time Helpers

    private func dateComponentsForTime(minutes: Int) -> DateComponents {
        let hour = minutes / 60
        let minute = minutes % 60
        return DateComponents(hour: hour, minute: minute)
    }

    private func adjustedTimeMinutes(_ minutes: Int, allowDuringQuietHours: Bool) -> Int {
        guard NotificationPreferences.quietHoursEnabled, !allowDuringQuietHours else { return minutes }

        let start = NotificationPreferences.quietHoursStartMinutes
        let end = NotificationPreferences.quietHoursEndMinutes

        if start == end { return minutes }

        if start < end {
            if minutes >= start && minutes < end { return end }
            return minutes
        }

        if minutes >= start || minutes < end { return end }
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
            nextDate = calendar.date(bySettingHour: targetHour, minute: targetMinute, second: 0, of: date) ?? date
        } else {
            let nextDay = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            nextDate = calendar.date(bySettingHour: targetHour, minute: targetMinute, second: 0, of: nextDay) ?? nextDay
        }

        return nextDate
    }

    // MARK: - Content Builders

    private struct NotificationContentData {
        let title: String
        let subtitle: String?
        let body: String

        init(title: String, body: String, subtitle: String? = nil) {
            self.title = title
            self.subtitle = subtitle
            self.body = body
        }
    }

    private func focusCompletionBody(sessionName: String) -> String {
        let phrases = [
            "Time for a short break — you've earned it.",
            "Great discipline. Rest before your next push.",
            "Deep work done. Recharge and go again.",
        ]
        return phrases[Int.random(in: 0..<phrases.count)]
    }

    private func taskStartBody(task: ProjectTask) -> String {
        var parts: [String] = []
        if let mins = task.estimatedMinutes, mins > 0 {
            parts.append("\(mins) min estimated")
        }
        if let project = task.project {
            parts.append(project.title)
        }
        return parts.isEmpty ? "It's time to start this task." : parts.joined(separator: " · ")
    }

    private func taskDueSoonBody(task: ProjectTask, leadMinutes: Int) -> String {
        if leadMinutes >= 60 {
            let hours = leadMinutes / 60
            return "Due in \(hours)h — wrap up before it's overdue."
        }
        return "Due in \(leadMinutes) min — finish up before it slips."
    }

    private func habitReminderBody(habits: [Habit]) -> String {
        let completed = habits.filter { $0.isCompletedToday }.count
        let total = habits.count
        let longestStreak = habits.map { $0.currentStreak }.max() ?? 0

        if completed == total {
            return "All \(total) habits done today. Excellent consistency!"
        }
        let remaining = total - completed
        var body = "\(remaining) of \(total) habits left today."
        if longestStreak > 1 {
            body += " Best streak: \(longestStreak) days."
        }
        return body
    }

    private func dailyAgendaContent(tasks: [ProjectTask], habits: [Habit]) -> NotificationContentData {
        let todayTasks = tasksForToday(from: tasks)
        let tasksCompleted = todayTasks.filter { $0.isCompleted }.count
        let tasksTotal = todayTasks.count

        let activeHabits = habits.filter { $0.isActive }
        let habitsCompleted = activeHabits.filter { $0.isCompletedToday }.count
        let habitsTotal = activeHabits.count

        let weekday = Calendar.current.weekdaySymbols[Calendar.current.component(.weekday, from: Date()) - 1]
        let subtitle = weekday

        if tasksTotal == 0 && habitsTotal == 0 {
            return NotificationContentData(
                title: "Good morning",
                body: "Nothing scheduled yet. Add a priority to kick off your day.",
                subtitle: subtitle
            )
        }

        var parts: [String] = []
        if tasksTotal > 0 { parts.append("\(tasksTotal - tasksCompleted) tasks") }
        if habitsTotal > 0 { parts.append("\(habitsTotal - habitsCompleted) habits") }
        let overview = parts.joined(separator: " · ")

        let nextTask = todayTasks
            .filter { $0.isCompleted == false }
            .sorted { taskSortKey($0) < taskSortKey($1) }
            .first

        if let next = nextTask {
            return NotificationContentData(
                title: "Good morning",
                body: "\(overview) remaining. First up: \(next.title).",
                subtitle: subtitle
            )
        }

        return NotificationContentData(
            title: "Good morning",
            body: "\(overview) on your plate today.",
            subtitle: subtitle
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

        let taskWord = totalRisk == 1 ? "task needs" : "tasks need"
        var parts: [String] = []
        if overdue.isEmpty == false { parts.append("\(overdue.count) overdue") }
        if dueSoon.isEmpty == false { parts.append("\(dueSoon.count) due soon") }
        if lateStart.isEmpty == false { parts.append("\(lateStart.count) late start") }

        var uniqueTasks: [ProjectTask] = []
        var seen = Set<UUID>()
        for task in overdue + dueSoon + lateStart {
            if seen.insert(task.id).inserted { uniqueTasks.append(task) }
        }

        let topTitles = taskTitles(from: uniqueTasks, limit: 2)
        let summaryLine = parts.joined(separator: ", ")

        if let topTitles {
            return NotificationContentData(
                title: "\(totalRisk) \(taskWord) attention",
                body: "\(summaryLine): \(topTitles)."
            )
        }

        return NotificationContentData(
            title: "\(totalRisk) \(taskWord) attention",
            body: summaryLine + "."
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
                title: "Day complete",
                body: "Wrap up and set one priority for tomorrow."
            )
        }

        var parts: [String] = []
        if tasksTotal > 0 { parts.append("\(tasksCompleted)/\(tasksTotal) tasks") }
        if habitsTotal > 0 { parts.append("\(habitsCompleted)/\(habitsTotal) habits") }

        let allDone = tasksCompleted == tasksTotal && habitsCompleted == habitsTotal
        let closing = allDone ? "Excellent day." : "Plan one thing for tomorrow."

        return NotificationContentData(
            title: "Day complete",
            body: parts.joined(separator: " · ") + ". " + closing
        )
    }

    // MARK: - Task Helpers

    private func tasksForToday(from tasks: [ProjectTask]) -> [ProjectTask] {
        let calendar = Calendar.current
        return tasks.filter { task in
            if let scheduledDate = task.scheduledDate, calendar.isDateInToday(scheduledDate) { return true }
            if let scheduledStart = task.scheduledStartTime, calendar.isDateInToday(scheduledStart) { return true }
            if let dueDate = task.dueDate, calendar.isDateInToday(dueDate) { return true }
            if task.isOverdue { return true }
            return false
        }
    }

    private func taskSortKey(_ task: ProjectTask) -> Date {
        if let start = task.scheduledStartTime { return start }
        if let scheduledDate = task.scheduledDate { return scheduledDate }
        if let dueDate = task.dueDate { return dueDate }
        return Date.distantFuture
    }

    private func taskTitles(from tasks: [ProjectTask], limit: Int) -> String? {
        let titles = tasks.prefix(limit)
            .map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }
        guard titles.isEmpty == false else { return nil }
        return titles.joined(separator: ", ")
    }
}

// MARK: - Coordinator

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
