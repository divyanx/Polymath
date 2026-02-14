import Foundation
import SwiftData

@Model
final class Vision {
    var id: UUID = UUID()
    var title: String = ""
    var details: String = ""
    var timeframeYears: Int = 5 // 3-5 years typical
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    
    // Relationships
    @Relationship(deleteRule: .cascade, inverse: \Domain.vision)
    var domains: [Domain]?
    
    init(
        title: String,
        details: String = "",
        timeframeYears: Int = 5
    ) {
        self.id = UUID()
        self.title = title
        self.details = details
        self.timeframeYears = timeframeYears
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

extension Vision {
    static var preview: Vision {
        Vision(
            title: "Build a Tech Unicorn & Live a Balanced Life",
            details: "Create meaningful technology while maintaining health, relationships, and creative pursuits.",
            timeframeYears: 5
        )
    }
}
