import Foundation
import SwiftData

@Model
final class Habit {
    var id: UUID = UUID()
    @Attribute(originalName: "name") var _name: String? = ""
    var icon: String? = "checkmark.circle"
    var frequencyRaw: String? = HabitFrequency.daily.rawValue
    var targetCount: Int = 1 // e.g., 3 times per week
    var durationMinutes: Int? // For time-based habits
    var currentStreak: Int = 0
    var bestStreak: Int = 0
    var isActive: Bool = true
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    
    // Relationships
    var domain: Domain?
    var project: Project?
    
    @Relationship(deleteRule: .cascade, inverse: \HabitCompletion.habit)
    var completions: [HabitCompletion]?

    @Relationship(deleteRule: .nullify, inverse: \ProjectTask.habit)
    var tasks: [ProjectTask]?
    
    // Safe non-optional accessor for name (backing store can be nil via CloudKit)
    var name: String {
        get { _name ?? "" }
        set { _name = newValue }
    }

    var frequency: HabitFrequency {
        get { HabitFrequency(rawValue: frequencyRaw ?? "") ?? .daily }
        set { frequencyRaw = newValue.rawValue }
    }
    
    init(
        name: String,
        icon: String = "checkmark.circle",
        frequency: HabitFrequency = .daily,
        targetCount: Int = 1,
        durationMinutes: Int? = nil
    ) {
        self.id = UUID()
        self._name = name
        self.icon = icon
        self.frequencyRaw = frequency.rawValue
        self.targetCount = targetCount
        self.durationMinutes = durationMinutes
        self.currentStreak = 0
        self.bestStreak = 0
        self.isActive = true
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // Completion rate for current period (week/month)
    var completionRate: Double {
        let calendar = Calendar.current
        let now = Date()
        let completions = completions ?? []
        
        let recentCompletions: [HabitCompletion]
        let expectedCount: Int
        
        switch frequency {
        case .daily:
            // Last 7 days
            let weekAgo = calendar.date(byAdding: .day, value: -7, to: now)!
            recentCompletions = completions.filter { $0.completedAt >= weekAgo }
            expectedCount = 7 * targetCount
        case .weekly:
            // Last 4 weeks
            let monthAgo = calendar.date(byAdding: .weekOfYear, value: -4, to: now)!
            recentCompletions = completions.filter { $0.completedAt >= monthAgo }
            expectedCount = 4 * targetCount
        case .custom:
            // Last 30 days
            let monthAgo = calendar.date(byAdding: .day, value: -30, to: now)!
            recentCompletions = completions.filter { $0.completedAt >= monthAgo }
            expectedCount = targetCount * 4 // Rough estimate
        }
        
        guard expectedCount > 0 else { return 0 }
        return min(Double(recentCompletions.count) / Double(expectedCount), 1.0)
    }
    
    // Check if completed today
    var isCompletedToday: Bool {
        let calendar = Calendar.current
        return (completions ?? []).contains { calendar.isDateInToday($0.completedAt) }
    }
    
    var displayIcon: String {
        (icon ?? "").isEmpty ? "checkmark.circle" : (icon ?? "")
    }
}

enum HabitFrequency: String, CaseIterable, Codable {
    case daily = "Daily"
    case weekly = "Weekly"
    case custom = "Custom"
}

@Model
final class HabitCompletion {
    var id: UUID = UUID()
    var completedAt: Date = Date()
    var notes: String?
    var durationMinutes: Int?
    
    // Relationship
    var habit: Habit?
    
    init(completedAt: Date = Date(), notes: String? = nil, durationMinutes: Int? = nil) {
        self.id = UUID()
        self.completedAt = completedAt
        self.notes = notes
        self.durationMinutes = durationMinutes
    }
}

extension Habit {
    static var previews: [Habit] {
        [
            Habit(name: "Gym", icon: "figure.strengthtraining.traditional", frequency: .daily, targetCount: 1, durationMinutes: 60),
            Habit(name: "Piano Practice", icon: "pianokeys", frequency: .daily, targetCount: 1, durationMinutes: 30),
            Habit(name: "Read", icon: "book.fill", frequency: .daily, targetCount: 1, durationMinutes: 20),
            Habit(name: "Journal", icon: "pencil.and.scribble", frequency: .daily, targetCount: 1)
        ]
    }
}
