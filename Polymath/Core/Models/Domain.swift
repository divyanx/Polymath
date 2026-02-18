import Foundation
import SwiftData

@Model
final class Domain {
    var id: UUID = UUID()
    @Attribute(originalName: "name") var _name: String? = ""
    var icon: String? = "" // SF Symbol name
    var typeRaw: String? = DomainType.custom.rawValue // Store DomainType as string
    var successMetric: String? = "" // e.g., "GPA", "Body Fat %", "Hours Practiced"
    var targetValue: Double?
    var currentValue: Double?
    var goalDirectionRaw: String?
    @Attribute(originalName: "sortOrder") var sortOrder: Int = 0
    @Attribute(originalName: "isActive") var _isActive: Bool? = true
    @Attribute(originalName: "createdAt") var createdAt: Date = Date()
    @Attribute(originalName: "updatedAt") var updatedAt: Date = Date()
    
    // Relationships
    var vision: Vision?
    
    @Relationship(deleteRule: .cascade, inverse: \Project.domain)
    var projects: [Project]?
    
    @Relationship(deleteRule: .cascade, inverse: \Habit.domain)
    var habits: [Habit]?
    
    @Relationship(deleteRule: .cascade, inverse: \DomainMetricEntry.domain)
    var metricEntries: [DomainMetricEntry]?

    @Relationship(deleteRule: .cascade, inverse: \ProjectTask.domain)
    var tasks: [ProjectTask]?

    @Relationship(deleteRule: .cascade, inverse: \Course.domain)
    var courses: [Course]?

    @Relationship(deleteRule: .cascade, inverse: \CreativeWork.domain)
    var creativeWorks: [CreativeWork]?

    @Relationship(deleteRule: .cascade, inverse: \Workout.domain)
    var workouts: [Workout]?

    @Relationship(deleteRule: .cascade, inverse: \WeightEntry.domain)
    var weightEntries: [WeightEntry]?
    
    // Computed property for type
    var type: DomainType {
        get { DomainType(rawValue: typeRaw ?? "") ?? .custom }
        set { typeRaw = newValue.rawValue }
    }

    var goalDirection: GoalDirection {
        get { GoalDirection(rawValue: goalDirectionRaw ?? GoalDirection.auto.rawValue) ?? .auto }
        set { goalDirectionRaw = newValue.rawValue }
    }

    var isActive: Bool {
        get { _isActive ?? true }
        set { _isActive = newValue }
    }
    
    // Safe non-optional accessor for name (backing store can be nil via CloudKit)
    var name: String {
        get { _name ?? "" }
        set { _name = newValue }
    }

    var displayIcon: String {
        (icon ?? "").isEmpty ? "folder.fill" : (icon ?? "")
    }
    
    var displaySuccessMetric: String {
        (successMetric ?? "").isEmpty ? "Progress" : (successMetric ?? "")
    }
    
    init(
        name: String,
        type: DomainType,
        icon: String? = nil,
        successMetric: String = "",
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self._name = name
        self.typeRaw = type.rawValue
        self.icon = icon ?? type.icon
        self.successMetric = successMetric ?? ""
        self.sortOrder = sortOrder
        self._isActive = true
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // Calculate domain progress based on projects and habits
    var progress: Double {
        let projectList = projects ?? []
        let habitList = habits ?? []
        let projectProgress = projectList.isEmpty ? 0 : projectList.map(\.progress).reduce(0, +) / Double(projectList.count)
        let habitProgress = habitList.isEmpty ? 0 : habitList.map(\.completionRate).reduce(0, +) / Double(habitList.count)
        
        let result: Double
        if projectList.isEmpty && habitList.isEmpty {
            result = 0
        } else if projectList.isEmpty {
            result = habitProgress
        } else if habitList.isEmpty {
            result = projectProgress
        } else {
            result = (projectProgress + habitProgress) / 2
        }
        return max(0, min(result, 1.0)) // Clamp to 0...1
    }

    var isHigherBetter: Bool {
        switch goalDirection {
        case .higher:
            return true
        case .lower:
            return false
        case .auto:
            let metric = (successMetric ?? "").lowercased()
            if metric.contains("weight") || metric.contains("fat") || metric.contains("time") || metric.contains("pace") {
                return false
            }
            return true
        }
    }
}

enum GoalDirection: String, CaseIterable, Codable {
    case auto = "Auto"
    case higher = "Higher"
    case lower = "Lower"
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
        (metricEntries ?? []).sorted { $0.date > $1.date }.first
    }
    
    var latestMetricValue: Double? {
        latestMetricEntry?.value ?? currentValue
    }
    
    var priorMetricEntry: DomainMetricEntry? {
        let sorted = (metricEntries ?? []).sorted { $0.date > $1.date }
        guard sorted.count > 1 else { return nil }
        return sorted[1]
    }
}
