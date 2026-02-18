import Foundation
import SwiftData
import SwiftUI

@Model
final class CreativeWork {
    var id: UUID = UUID()
    @Attribute(originalName: "title") var _title: String? = ""
    @Attribute(originalName: "details") var _details: String? = ""
    var mediumRaw: String? = CreativeMedium.other.rawValue
    var phaseRaw: String? = CreativeWorkPhase.ideation.rawValue
    @Attribute(originalName: "startDate") var startDate: Date = Date()
    var targetCompletionDate: Date?
    var completedDate: Date?
    var thumbnailData: Data?
    @Attribute(originalName: "rating") var _rating: Int? = 0 // Personal satisfaction 1-5
    @Attribute(originalName: "isPublished") var _isPublished: Bool? = false
    var publishedURL: String?
    @Attribute(originalName: "inspirationNotes") var _inspirationNotes: String? = ""
    @Attribute(originalName: "lessonsLearned") var _lessonsLearned: String? = ""
    @Attribute(originalName: "createdAt") var createdAt: Date = Date()
    @Attribute(originalName: "updatedAt") var updatedAt: Date = Date()

    // Safe non-optional accessors (backing store can be nil via CloudKit)
    var title: String {
        get { _title ?? "" }
        set { _title = newValue }
    }

    var details: String {
        get { _details ?? "" }
        set { _details = newValue }
    }

    var inspirationNotes: String {
        get { _inspirationNotes ?? "" }
        set { _inspirationNotes = newValue }
    }

    var lessonsLearned: String {
        get { _lessonsLearned ?? "" }
        set { _lessonsLearned = newValue }
    }

    var rating: Int {
        get { _rating ?? 0 }
        set { _rating = newValue }
    }

    // Relationship
    var domain: Domain?

    @Relationship(deleteRule: .cascade, inverse: \CreativeMilestone.work)
    var milestones: [CreativeMilestone]?

    init(
        title: String,
        medium: CreativeMedium = .other,
        phase: CreativeWorkPhase = .ideation
    ) {
        self.id = UUID()
        self.title = title
        self.details = ""
        self.mediumRaw = medium.rawValue
        self.phaseRaw = phase.rawValue
        self.startDate = Date()
        self._rating = 0
        self._isPublished = false
        self._inspirationNotes = ""
        self._lessonsLearned = ""
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var medium: CreativeMedium {
        get { CreativeMedium(rawValue: mediumRaw ?? "") ?? .other }
        set { mediumRaw = newValue.rawValue }
    }
    
    var phase: CreativeWorkPhase {
        get { CreativeWorkPhase(rawValue: phaseRaw ?? "") ?? .ideation }
        set { phaseRaw = newValue.rawValue }
    }

    var isPublished: Bool {
        get { _isPublished ?? false }
        set { _isPublished = newValue }
    }
    
    var progress: Double {
        switch phase {
        case .ideation: return 0.1
        case .planning: return 0.2
        case .creation: return 0.5
        case .refinement: return 0.75
        case .polishing: return 0.9
        case .completed: return 1.0
        case .published: return 1.0
        }
    }
    
    var isCompleted: Bool {
        phase == .completed || phase == .published
    }
    
    var daysInProgress: Int {
        Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0
    }
}

enum CreativeWorkPhase: String, CaseIterable, Codable {
    case ideation = "Ideation"
    case planning = "Planning"
    case creation = "Creation"
    case refinement = "Refinement"
    case polishing = "Polishing"
    case completed = "Completed"
    case published = "Published"
    
    var icon: String {
        switch self {
        case .ideation: return "lightbulb"
        case .planning: return "list.bullet.clipboard"
        case .creation: return "paintbrush"
        case .refinement: return "wand.and.stars"
        case .polishing: return "sparkles"
        case .completed: return "checkmark.circle"
        case .published: return "globe"
        }
    }
    
    var color: Color {
        switch self {
        case .ideation: return .yellow
        case .planning: return .orange
        case .creation: return .blue
        case .refinement: return .purple
        case .polishing: return .pink
        case .completed: return .green
        case .published: return .cyan
        }
    }
    
    var order: Int {
        switch self {
        case .ideation: return 0
        case .planning: return 1
        case .creation: return 2
        case .refinement: return 3
        case .polishing: return 4
        case .completed: return 5
        case .published: return 6
        }
    }
    
    var nextPhase: CreativeWorkPhase? {
        switch self {
        case .ideation: return .planning
        case .planning: return .creation
        case .creation: return .refinement
        case .refinement: return .polishing
        case .polishing: return .completed
        case .completed: return .published
        case .published: return nil
        }
    }
}

enum CreativeMedium: String, CaseIterable, Codable {
    case writing = "Writing"
    case music = "Music"
    case visualArt = "Visual Art"
    case photography = "Photography"
    case video = "Video"
    case film = "Film"
    case design = "Design"
    case crafts = "Crafts"
    case coding = "Coding"
    case game = "Game Dev"
    case podcast = "Podcast"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .writing: return "pencil.line"
        case .music: return "music.note"
        case .visualArt: return "paintpalette"
        case .photography: return "camera"
        case .video: return "video"
        case .film: return "film"
        case .design: return "paintbrush.pointed"
        case .crafts: return "scissors"
        case .coding: return "chevron.left.forwardslash.chevron.right"
        case .game: return "gamecontroller"
        case .podcast: return "mic"
        case .other: return "sparkles"
        }
    }
    
    var color: Color {
        switch self {
        case .writing: return .indigo
        case .music: return .pink
        case .visualArt: return .orange
        case .photography: return .purple
        case .video: return .red
        case .film: return .brown
        case .design: return .teal
        case .crafts: return .mint
        case .coding: return .blue
        case .game: return .green
        case .podcast: return .yellow
        case .other: return .gray
        }
    }
}

@Model
final class CreativeMilestone {
    var id: UUID = UUID()
    @Attribute(originalName: "title") var _title: String? = ""
    @Attribute(originalName: "details") var _details: String? = ""
    var phaseRaw: String? = CreativeWorkPhase.creation.rawValue
    @Attribute(originalName: "isCompleted") var _isCompleted: Bool? = false
    var completedDate: Date?
    @Attribute(originalName: "createdAt") var createdAt: Date = Date()

    // Safe non-optional accessors (backing store can be nil via CloudKit)
    var title: String {
        get { _title ?? "" }
        set { _title = newValue }
    }

    var details: String {
        get { _details ?? "" }
        set { _details = newValue }
    }


    // Relationship
    var work: CreativeWork?

    init(title: String, phase: CreativeWorkPhase = .creation) {
        self.id = UUID()
        self.title = title
        self.details = ""
        self.phaseRaw = phase.rawValue
        self.isCompleted = false
        self.createdAt = Date()
    }
    
    var phase: CreativeWorkPhase {
        get { CreativeWorkPhase(rawValue: phaseRaw ?? "") ?? .creation }
        set { phaseRaw = newValue.rawValue }
    }

    var isCompleted: Bool {
        get { _isCompleted ?? false }
        set { _isCompleted = newValue }
    }
}
