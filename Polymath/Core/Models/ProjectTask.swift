import Foundation
import SwiftData
import SwiftUI

enum TaskTrajectoryStatus: String, CaseIterable, Codable {
    case critical = "Critical"
    case atRisk = "At Risk"
    case onTrack = "On Track"
    case ahead = "Ahead"
    case unknown = "Unknown"
    
    var color: Color {
        switch self {
        case .critical: return AppColors.error
        case .atRisk: return AppColors.warning
        case .onTrack: return AppColors.healthAccent
        case .ahead: return AppColors.careerAccent
        case .unknown: return AppColors.textTertiary
        }
    }
}

@Model
final class ProjectTask {
    var id: UUID = UUID()
    @Attribute(originalName: "title") var _title: String? = ""
    @Attribute(originalName: "details") var _details: String? = ""
    var isCompleted: Bool = false
    var priorityRaw: String? = Priority.medium.rawValue
    var contextTagRaw: String? = ContextTag.shallow.rawValue
    var isInActiveStack: Bool = false
    var estimatedMinutes: Int?
    var actualMinutes: Int?
    var scheduledDate: Date?
    var scheduledStartTime: Date?
    var scheduledEndTime: Date?
    var dueDate: Date?
    var completedAt: Date?
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var domain: Domain?
    
    // Recurrence
    var recurrenceRaw: String? = TaskRecurrence.none.rawValue
    var targetCountPerPeriod: Int?

    // Relationships
    var project: Project?
    var habit: Habit? // For habit-generated tasks
    
    var priority: Priority {
        get { Priority(rawValue: priorityRaw ?? "") ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }
    
    var contextTag: ContextTag {
        get { ContextTag(rawValue: contextTagRaw ?? "") ?? .shallow }
        set { contextTagRaw = newValue.rawValue }
    }
    
    // Safe non-optional accessors (backing store can be nil via CloudKit)
    var title: String {
        get { _title ?? "" }
        set { _title = newValue }
    }

    var details: String {
        get { _details ?? "" }
        set { _details = newValue }
    }

    var recurrence: TaskRecurrence {
        get { TaskRecurrence(rawValue: recurrenceRaw ?? TaskRecurrence.none.rawValue) ?? .none }
        set { recurrenceRaw = newValue.rawValue }
    }

    init(
        title: String,
        details: String = "",
        priority: Priority = .medium,
        contextTag: ContextTag = .shallow,
        estimatedMinutes: Int? = nil,
        scheduledDate: Date? = nil,
        dueDate: Date? = nil
    ) {
        self.id = UUID()
        self._title = title
        self._details = details
        self.isCompleted = false
        self.priorityRaw = priority.rawValue
        self.contextTagRaw = contextTag.rawValue
        self.isInActiveStack = false
        self.estimatedMinutes = estimatedMinutes
        self.scheduledDate = scheduledDate
        self.dueDate = dueDate
        self.createdAt = Date()
        self.updatedAt = Date()
        self.recurrenceRaw = TaskRecurrence.none.rawValue
        self.targetCountPerPeriod = 1
    }
    
    func complete() {
        isCompleted = true
        isInActiveStack = false
        completedAt = Date()
        updatedAt = Date()
    }
    
    var isOverdue: Bool {
        guard let dueDate = dueDate else { return false }
        return dueDate < Date() && !isCompleted
    }
    
    var isScheduledToday: Bool {
        guard let scheduledDate = scheduledDate else { return false }
        return Calendar.current.isDateInToday(scheduledDate)
    }
    
    // Duration for timeline display
    var scheduledDuration: TimeInterval? {
        guard let start = scheduledStartTime, let end = scheduledEndTime else { return nil }
        return end.timeIntervalSince(start)
    }
    
    var trajectoryStatus: TaskTrajectoryStatus {
        guard let dueDate, let estimatedMinutes, estimatedMinutes > 0 else { return .unknown }
        let totalInterval = dueDate.timeIntervalSince(createdAt)
        guard totalInterval > 0 else { return .unknown }
        
        let elapsed = min(max(Date().timeIntervalSince(createdAt), 0), totalInterval)
        let expectedProgress = elapsed / totalInterval
        let actualProgress = min(max(Double(actualMinutes ?? 0) / Double(estimatedMinutes), 0), 1)
        
        let ratio = (expectedProgress + 0.05) / (actualProgress + 0.05)
        if ratio >= 2.0 { return .critical }
        if ratio >= 1.3 { return .atRisk }
        if ratio >= 0.8 { return .onTrack }
        return .ahead
    }
}

enum TaskRecurrence: String, CaseIterable, Codable {
    case none = "None"
    case daily = "Daily"
    case weekly = "Weekly"
}

enum ContextTag: String, CaseIterable, Codable {
    case deepWork = "Deep Work"
    case shallow = "Shallow"
    case rest = "Rest"
    case meeting = "Meeting"
    case errand = "Errand"
    
    var icon: String {
        switch self {
        case .deepWork: return "brain.head.profile"
        case .shallow: return "tray.fill"
        case .rest: return "leaf.fill"
        case .meeting: return "person.2.fill"
        case .errand: return "cart.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .deepWork: return Color.purple
        case .shallow: return Color.gray
        case .rest: return Color.green
        case .meeting: return Color.blue
        case .errand: return Color.orange
        }
    }
}

extension ProjectTask {
    static var previews: [ProjectTask] {
        [
            ProjectTask(title: "Implement user authentication", priority: .high, contextTag: .deepWork, estimatedMinutes: 120),
            ProjectTask(title: "Review PR from Alex", priority: .medium, contextTag: .shallow, estimatedMinutes: 30),
            ProjectTask(title: "Team standup", priority: .medium, contextTag: .meeting, estimatedMinutes: 15),
            ProjectTask(title: "Buy groceries", priority: .low, contextTag: .errand, estimatedMinutes: 45)
        ]
    }
}
