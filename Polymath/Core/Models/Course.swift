import Foundation
import SwiftData

@Model
final class Course {
    var id: UUID = UUID()
    @Attribute(originalName: "name") var _name: String? = ""
    @Attribute(originalName: "code") var _code: String? = ""
    @Attribute(originalName: "credits") var _credits: Int? = 3
    @Attribute(originalName: "semester") var _semester: String? = ""
    var gradeRaw: String? = LetterGrade.none.rawValue
    var currentScore: Double? // Percentage score if available
    var professorName: String?
    @Attribute(originalName: "notes") var _notes: String? = ""
    @Attribute(originalName: "isCompleted") var _isCompleted: Bool? = false
    @Attribute(originalName: "createdAt") var createdAt: Date = Date()
    @Attribute(originalName: "updatedAt") var updatedAt: Date = Date()

    // Safe non-optional accessors (backing store can be nil via CloudKit)
    var name: String {
        get { _name ?? "" }
        set { _name = newValue }
    }

    var code: String {
        get { _code ?? "" }
        set { _code = newValue }
    }

    var semester: String {
        get { _semester ?? "" }
        set { _semester = newValue }
    }

    var notes: String {
        get { _notes ?? "" }
        set { _notes = newValue }
    }

    var credits: Int {
        get { _credits ?? 3 }
        set { _credits = newValue }
    }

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
        self._name = name
        self._code = code
        self._credits = credits
        self._semester = semester
        self.gradeRaw = grade.rawValue
        self.professorName = professorName
        self._notes = ""
        self.isCompleted = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var grade: LetterGrade {
        get { LetterGrade(rawValue: gradeRaw ?? "") ?? .none }
        set { gradeRaw = newValue.rawValue }
    }

    var isCompleted: Bool {
        get { _isCompleted ?? false }
        set { _isCompleted = newValue }
    }
    
    var gradePoints: Double {
        grade.points
    }
    
    var qualityPoints: Double {
        gradePoints * Double(credits)
    }
    
    var pendingAssignments: Int {
        (assignments ?? []).filter { !$0.isCompleted && !$0.isOverdue }.count
    }
    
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
    @Attribute(originalName: "title") var _title: String? = ""
    @Attribute(originalName: "details") var _details: String? = ""
    var typeRaw: String? = AssignmentType.homework.rawValue
    var dueDate: Date?
    @Attribute(originalName: "weight") var _weight: Double? = 0 // Percentage weight in final grade
    @Attribute(originalName: "maxScore") var _maxScore: Double? = 100
    var earnedScore: Double?
    @Attribute(originalName: "isCompleted") var _isCompleted: Bool? = false
    var completedAt: Date?
    @Attribute(originalName: "createdAt") var createdAt: Date = Date()
    @Attribute(originalName: "updatedAt") var updatedAt: Date = Date()
    
    // Relationship
    var course: Course?
    
    // Safe non-optional accessors (backing store can be nil via CloudKit)
    var title: String {
        get { _title ?? "" }
        set { _title = newValue }
    }

    var details: String {
        get { _details ?? "" }
        set { _details = newValue }
    }

    var weight: Double {
        get { _weight ?? 0 }
        set { _weight = newValue }
    }

    var maxScore: Double {
        get { _maxScore ?? 100 }
        set { _maxScore = newValue }
    }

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
        self._weight = weight
        self._maxScore = maxScore
        self.isCompleted = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    var type: AssignmentType {
        get { AssignmentType(rawValue: typeRaw ?? "") ?? .homework }
        set { typeRaw = newValue.rawValue }
    }

    var isCompleted: Bool {
        get { _isCompleted ?? false }
        set { _isCompleted = newValue }
    }
    
    var scorePercentage: Double? {
        guard let earned = earnedScore else { return nil }
        guard maxScore > 0 else { return nil }
        return (earned / maxScore) * 100
    }
    
    var isOverdue: Bool {
        guard let due = dueDate, !isCompleted else { return false }
        return due < Date()
    }
    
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
