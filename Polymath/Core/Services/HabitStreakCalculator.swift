import Foundation

/// Unified streak calculation for habits.
/// Both `HabitRepository` and `HabitStreakManager` delegate to this calculator
/// to ensure consistent streak logic across the app.
enum HabitStreakCalculator {

    struct StreakResult {
        let current: Int
        let best: Int
    }

    /// Calculate the current streak and best streak from a list of completion dates.
    ///
    /// - Parameters:
    ///   - completions: Raw completion dates (not normalized).
    ///   - frequency: The habit's frequency (daily, weekly, custom).
    ///   - previousBest: The habit's existing best streak, so we never lower it.
    ///   - today: The reference date (defaults to now). Mainly for testability.
    /// - Returns: A `StreakResult` with the current and best streak.
    static func calculateStreak(
        completions: [Date],
        frequency: HabitFrequency,
        previousBest: Int,
        today: Date = Date()
    ) -> StreakResult {
        let calendar = Calendar.current

        switch frequency {
        case .daily, .custom:
            return calculateDailyStreak(
                completions: completions,
                previousBest: previousBest,
                calendar: calendar,
                today: today
            )
        case .weekly:
            return calculateWeeklyStreak(
                completions: completions,
                previousBest: previousBest,
                calendar: calendar,
                today: today
            )
        }
    }

    // MARK: - Daily Streak

    private static func calculateDailyStreak(
        completions: [Date],
        previousBest: Int,
        calendar: Calendar,
        today: Date
    ) -> StreakResult {
        let todayStart = calendar.startOfDay(for: today)

        // Normalize all completions to start-of-day and deduplicate
        let completionDays = Set(completions.map { calendar.startOfDay(for: $0) })

        guard !completionDays.isEmpty else {
            return StreakResult(current: 0, best: previousBest)
        }

        var streak = 0
        var checkDate = todayStart

        // If today is not completed, start checking from yesterday
        // (the streak is still "alive" if yesterday was completed)
        if !completionDays.contains(checkDate) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: checkDate) else {
                return StreakResult(current: 0, best: previousBest)
            }
            checkDate = yesterday
        }

        // Count consecutive days backwards
        while completionDays.contains(checkDate) {
            streak += 1
            guard let previousDay = calendar.date(byAdding: .day, value: -1, to: checkDate) else {
                break
            }
            checkDate = previousDay
        }

        let best = max(previousBest, streak)
        return StreakResult(current: streak, best: best)
    }

    // MARK: - Weekly Streak

    private static func calculateWeeklyStreak(
        completions: [Date],
        previousBest: Int,
        calendar: Calendar,
        today: Date
    ) -> StreakResult {
        guard !completions.isEmpty else {
            return StreakResult(current: 0, best: previousBest)
        }

        // Group completions by week number (year + weekOfYear)
        let completionWeeks = Set(completions.map { date -> DateComponents in
            calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        })

        let currentWeek = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: today)

        var streak = 0
        var checkWeek = currentWeek

        // If current week has no completions, check previous week
        if !completionWeeks.contains(checkWeek) {
            guard let previousWeekDate = calendar.date(byAdding: .weekOfYear, value: -1, to: today) else {
                return StreakResult(current: 0, best: previousBest)
            }
            checkWeek = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: previousWeekDate)
        }

        // Count consecutive weeks backwards
        while completionWeeks.contains(checkWeek) {
            streak += 1
            guard let weekDate = calendar.date(from: checkWeek),
                  let previousWeekDate = calendar.date(byAdding: .weekOfYear, value: -1, to: weekDate) else {
                break
            }
            checkWeek = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: previousWeekDate)
        }

        let best = max(previousBest, streak)
        return StreakResult(current: streak, best: best)
    }
}
