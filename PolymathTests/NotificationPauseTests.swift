import Foundation
import Testing
@testable import Polymath

struct NotificationPauseOptionsTests {
    @Test func timestampsRespectOffsets() {
        let reference = Date(timeIntervalSince1970: 1_700_000_000)
        let minutes = NotificationPauseOptions.timestamp(minutes: 30, now: reference)
        let hours = NotificationPauseOptions.timestamp(hours: 2, now: reference)
        
        #expect(minutes == reference.addingTimeInterval(30 * 60).timeIntervalSince1970)
        #expect(hours == reference.addingTimeInterval(2 * 3600).timeIntervalSince1970)
    }
    
    @Test func tomorrowMorningUsesNextDayAtHour() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let now = calendar.date(from: DateComponents(year: 2024, month: 1, day: 15, hour: 15, minute: 30))!
        
        let timestamp = NotificationPauseOptions.tomorrowMorningTimestamp(
            hour: 8,
            now: now,
            calendar: calendar
        )
        let date = Date(timeIntervalSince1970: timestamp)
        
        #expect(calendar.component(.year, from: date) == 2024)
        #expect(calendar.component(.month, from: date) == 1)
        #expect(calendar.component(.day, from: date) == 16)
        #expect(calendar.component(.hour, from: date) == 8)
        #expect(calendar.component(.minute, from: date) == 0)
    }
}

struct NotificationPreferencesPauseTests {
    @Test func pauseFlagsReflectStoredValues() throws {
        let keys = [
            NotificationSettingKeys.notificationsAllPausedUntil,
            NotificationSettingKeys.notificationsFocusPausedUntil,
            NotificationSettingKeys.notificationsTasksPausedUntil,
            NotificationSettingKeys.notificationsHabitsPausedUntil,
            NotificationSettingKeys.notificationsSummariesPausedUntil,
            NotificationSettingKeys.notificationsDailyAgendaPausedUntil,
            NotificationSettingKeys.notificationsTaskRiskPausedUntil,
            NotificationSettingKeys.notificationsLiveActivitiesPausedUntil
        ]
        
        try withUserDefaultsValues(keys) {
            let now = Date().timeIntervalSince1970
            let future = now + 3600
            let past = now - 60
            let defaults = UserDefaults.standard
            
            defaults.set(future, forKey: NotificationSettingKeys.notificationsAllPausedUntil)
            defaults.set(future, forKey: NotificationSettingKeys.notificationsFocusPausedUntil)
            defaults.set(past, forKey: NotificationSettingKeys.notificationsTasksPausedUntil)
            defaults.set(future, forKey: NotificationSettingKeys.notificationsHabitsPausedUntil)
            defaults.set(past, forKey: NotificationSettingKeys.notificationsSummariesPausedUntil)
            defaults.set(future, forKey: NotificationSettingKeys.notificationsDailyAgendaPausedUntil)
            defaults.set(past, forKey: NotificationSettingKeys.notificationsTaskRiskPausedUntil)
            defaults.set(future, forKey: NotificationSettingKeys.notificationsLiveActivitiesPausedUntil)
            
            #expect(NotificationPreferences.allPaused)
            #expect(NotificationPreferences.focusPaused)
            #expect(NotificationPreferences.tasksPaused == false)
            #expect(NotificationPreferences.habitsPaused)
            #expect(NotificationPreferences.summariesPaused == false)
            #expect(NotificationPreferences.dailyAgendaPaused)
            #expect(NotificationPreferences.taskRiskPaused == false)
            #expect(NotificationPreferences.liveActivitiesPaused)
        }
    }
}
