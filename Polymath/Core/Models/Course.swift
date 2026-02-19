import Foundation
import SwiftData

@Model
final class Course {
    var id: UUID = UUID()
    var name: String = ""
    var code: String = ""
    var credits: Int = 3
    var semester: String = ""
    var gradeRaw: String? = LetterGrade.none.rawValue
    var currentScore: Double? // Percentage score if available
    var professorName: String?
    var notes: String = ""
    var isCompleted: Bool = false
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // Relationship
    var domain: Domain?

    @Relationship(deleteRule: .cascade, inverse: \Assignment.course)
    var assignments: [Assignment]?

    init(
        name: String,
        code: String = "",
        credits: Int = 3,
        semester: String = "",
        grade: LetterGrade = .none,
        professorName: String? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.code = code
        self.credits = credits
        self.semester = semester
        self.gradeRaw = grade.rawValue
        self.professorName = professorName
        self.notes = ""
        self.isCompleted = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    @Transient
    var grade: LetterGrade {
        get { LetterGrade(rawValue: gradeRaw ?? LetterGrade.none.rawValue) ?? .none }
        set { gradeRaw = newValue.rawValue }
    }

    @Transient
    var gradePoints: Double {
        grade.points
    }
    
    @Transient
    var qualityPoints: Double {
        gradePoints * Double(credits)
    }
    
    @Transient
    var pendingAssignments: Int {
        (assignments ?? []).filter { !$0.isCompleted && !$0.isOverdue }.count
    }
    
    @Transient
    var overdueAssignments: Int {
        (assignments ?? []).filter { $0.isOverdue }.count
    }
}

enum LetterGrade: String, CaseIterable, Codable {
    case aPlus = "A+"
    case a = "A"
    case aMinus = "A-"
    case bPlus = "B+"
    case b = "B"
    case bMinus = "B-"
    case cPlus = "C+"
    case c = "C"
    case cMinus = "C-"
    case dPlus = "D+"
    case d = "D"
    case f = "F"
    case none = "—"
    
    var points: Double {
        switch self {
        case .aPlus: return 4.0
        case .a: return 4.0
        case .aMinus: return 3.7
        case .bPlus: return 3.3
        case .b: return 3.0
        case .bMinus: return 2.7
        case .cPlus: return 2.3
        case .c: return 2.0
        case .cMinus: return 1.7
        case .dPlus: return 1.3
        case .d: return 1.0
        case .f: return 0.0
        case .none: return 0.0
        }
    }
    
    var color: Color {
        switch self {
        case .aPlus, .a, .aMinus: return .green
        case .bPlus, .b, .bMinus: return .blue
        case .cPlus, .c, .cMinus: return .yellow
        case .dPlus, .d: return .orange
        case .f: return .red
        case .none: return .gray
        }
    }
}

import SwiftUI

@Model
final class Assignment {
    var id: UUID = UUID()
    var title: String = ""
    var details: String = ""
    var typeRaw: String? = AssignmentType.homework.rawValue
    var dueDate: Date?
    var weight: Double = 0 // Percentage weight in final grade
    var maxScore: Double = 100
    var earnedScore: Double?
    var isCompleted: Bool = false
    var completedAt: Date?
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    
    // Relationship
    var course: Course?
    
    init(
        title: String,
        type: AssignmentType = .homework,
        dueDate: Date? = nil,
        weight: Double = 0,
        maxScore: Double = 100
    ) {
        self.id = UUID()
        self.title = title
        self.details = ""
        self.typeRaw = type.rawValue
        self.dueDate = dueDate
        self.weight = weight
        self.maxScore = maxScore
        self.isCompleted = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    @Transient
    var type: AssignmentType {
        get { AssignmentType(rawValue: typeRaw ?? AssignmentType.homework.rawValue) ?? .homework }
        set { typeRaw = newValue.rawValue }
    }

    @Transient
    var scorePercentage: Double? {
        guard let earned = earnedScore else { return nil }
        guard maxScore > 0 else { return nil }
        return (earned / maxScore) * 100
    }
    
    @Transient
    var isOverdue: Bool {
        guard let due = dueDate, !isCompleted else { return false }
        return due < Date()
    }
    
    @Transient
    var daysUntilDue: Int? {
        guard let due = dueDate else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: due).day
    }
}

enum AssignmentType: String, CaseIterable, Codable {
    case homework = "Homework"
    case quiz = "Quiz"
    case exam = "Exam"
    case midterm = "Midterm"
    case final = "Final"
    case project = "Project"
    case paper = "Paper"
    case lab = "Lab"
    case participation = "Participation"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .homework: return "doc.text"
        case .quiz: return "questionmark.circle"
        case .exam: return "doc.text.magnifyingglass"
        case .midterm: return "calendar.badge.clock"
        case .final: return "calendar.badge.exclamationmark"
        case .project: return "folder"
        case .paper: return "doc.richtext"
        case .lab: return "flask"
        case .participation: return "hand.raised"
        case .other: return "ellipsis.circle"
        }
    }
}
