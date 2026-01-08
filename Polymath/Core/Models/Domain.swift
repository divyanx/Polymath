import Foundation
import SwiftData

@Model
final class Domain {
    var id: UUID
    var name: String
    var icon: String // SF Symbol name
    var typeRaw: String // Store DomainType as string
    var successMetric: String // e.g., "GPA", "Body Fat %", "Hours Practiced"
    var targetValue: Double?
    var currentValue: Double?
    var sortOrder: Int
    var isActive: Bool
    var createdAt: Date
    var updatedAt: Date
    
    // Relationships
    var vision: Vision?
    
    @Relationship(deleteRule: .cascade, inverse: \Project.domain)
    var projects: [Project] = []
    
    @Relationship(deleteRule: .cascade, inverse: \Habit.domain)
    var habits: [Habit] = []
    
    @Relationship(deleteRule: .cascade, inverse: \Skill.domain)
    var skills: [Skill] = []
    
    @Relationship(deleteRule: .cascade, inverse: \DomainMetricEntry.domain)
    var metricEntries: [DomainMetricEntry] = []
    
    // Computed property for type
    var type: DomainType {
        get { DomainType(rawValue: typeRaw) ?? .custom }
        set { typeRaw = newValue.rawValue }
    }
    
    init(
        name: String,
        type: DomainType,
        icon: String? = nil,
        successMetric: String = "",
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self.name = name
        self.typeRaw = type.rawValue
        self.icon = icon ?? type.icon
        self.successMetric = successMetric
        self.sortOrder = sortOrder
        self.isActive = true
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // Calculate domain progress based on projects and habits
    var progress: Double {
        let projectProgress = projects.isEmpty ? 0 : projects.map(\.progress).reduce(0, +) / Double(projects.count)
        let habitProgress = habits.isEmpty ? 0 : habits.map(\.completionRate).reduce(0, +) / Double(habits.count)
        
        let result: Double
        if projects.isEmpty && habits.isEmpty {
            result = 0
        } else if projects.isEmpty {
            result = habitProgress
        } else if habits.isEmpty {
            result = projectProgress
        } else {
            result = (projectProgress + habitProgress) / 2
        }
        return max(0, min(result, 1.0)) // Clamp to 0...1
    }
    
    // Calculate total XP in this domain
    var totalXP: Int {
        skills.reduce(0) { $0 + $1.currentXP }
    }
}

extension Domain {
    static var previews: [Domain] {
        [
            Domain(name: "Career", type: .career, successMetric: "OKR Completion %"),
            Domain(name: "OMSCS", type: .academic, successMetric: "GPA"),
            Domain(name: "Filmmaking", type: .creative, successMetric: "Films Completed"),
            Domain(name: "Fitness", type: .fitness, successMetric: "Body Fat %"),
            Domain(name: "Piano", type: .mastery, successMetric: "Hours Practiced")
        ]
    }
}

// MARK: - Metrics helpers

extension Domain {
    var latestMetricEntry: DomainMetricEntry? {
        metricEntries.sorted { $0.date > $1.date }.first
    }
    
    var latestMetricValue: Double? {
        latestMetricEntry?.value ?? currentValue
    }
    
    var priorMetricEntry: DomainMetricEntry? {
        let sorted = metricEntries.sorted { $0.date > $1.date }
        guard sorted.count > 1 else { return nil }
        return sorted[1]
    }
}
