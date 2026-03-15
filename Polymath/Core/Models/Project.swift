import Foundation
import SwiftData
import SwiftUI

@Model
final class Project {
    var id: UUID = UUID()
    var title: String = ""
    var details: String = ""
    var deadline: Date?
    var statusRaw: String? = ProjectStatus.planning.rawValue
    var priorityRaw: String? = Priority.medium.rawValue
    var isInActiveStack: Bool = false // Max 3 can be true
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var completedAt: Date?
    
    // For Creative projects: phase tracking
    var phaseRaw: String?
    
    // Relationships
    var domain: Domain?
    
    // .cascade: tasks belong to this project and should not outlive it
    @Relationship(deleteRule: .cascade, inverse: \ProjectTask.project)
    var tasks: [ProjectTask]?

    // .nullify: habits are domain-level constructs; deleting a project clears
    // the project reference on each habit but keeps the habits alive
    @Relationship(deleteRule: .nullify, inverse: \Habit.project)
    var habits: [Habit]?
    
    // Enums stored as strings for SwiftData compatibility
    @Transient
    var status: ProjectStatus {
        get { ProjectStatus(rawValue: statusRaw ?? ProjectStatus.planning.rawValue) ?? .planning }
        set { statusRaw = newValue.rawValue }
    }
    
    @Transient
    var priority: Priority {
        get { Priority(rawValue: priorityRaw ?? Priority.medium.rawValue) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    @Transient
    var phase: CreativePhase? {
        get { phaseRaw.flatMap { CreativePhase(rawValue: $0) } }
        set { phaseRaw = newValue?.rawValue }
    }

    init(
        title: String,
        details: String = "",
        deadline: Date? = nil,
        status: ProjectStatus = .planning,
        priority: Priority = .medium
    ) {
        self.id = UUID()
        self.title = title
        self.details = details
        self.deadline = deadline
        self.statusRaw = status.rawValue
        self.priorityRaw = priority.rawValue
        self.isInActiveStack = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // Progress based on completed tasks
    @Transient
    var progress: Double {
        let taskList = tasks ?? []
        guard !taskList.isEmpty else { return 0 }
        let completed = taskList.filter { $0.isCompleted }.count
        let progress = Double(completed) / Double(taskList.count)
        return max(0, min(progress, 1.0)) // Clamp to 0...1
    }
    
    @Transient
    var isOverdue: Bool {
        guard let deadline = deadline else { return false }
        return deadline < Date() && status != .completed
    }
    
    @Transient
    var daysUntilDeadline: Int? {
        guard let deadline = deadline else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: deadline).day
    }
}

enum ProjectStatus: String, CaseIterable, Codable {
    case planning = "Planning"
    case inProgress = "In Progress"
    case onHold = "On Hold"
    case completed = "Completed"
    case cancelled = "Cancelled"
    
    var icon: String {
        switch self {
        case .planning: return "doc.text"
        case .inProgress: return "play.fill"
        case .onHold: return "pause.fill"
        case .completed: return "checkmark.circle.fill"
        case .cancelled: return "xmark.circle.fill"
        }
    }
}

enum Priority: String, CaseIterable, Codable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"
    
    var color: Color {
        switch self {
        case .low: return Color.gray
        case .medium: return Color.blue
        case .high: return Color.orange
        case .critical: return Color.red
        }
    }
}

enum CreativePhase: String, CaseIterable, Codable {
    case ideation = "Ideation"
    case preProduction = "Pre-production"
    case execution = "Execution"
    case production = "Production"
    case postProduction = "Post-production"
    case release = "Release"
    
    var icon: String {
        switch self {
        case .ideation: return "lightbulb"
        case .preProduction: return "doc.plaintext"
        case .execution: return "play.circle.fill"
        case .production: return "video.fill"
        case .postProduction: return "slider.horizontal.3"
        case .release: return "paperplane.fill"
        }
    }
}

extension Project {
    static var preview: Project {
        let project = Project(
            title: "CS6400 Database Project",
            details: "Build a full-stack application with PostgreSQL backend",
            deadline: Calendar.current.date(byAdding: .day, value: 14, to: Date()),
            status: .inProgress,
            priority: .high
        )
        project.isInActiveStack = true
        return project
    }
}
