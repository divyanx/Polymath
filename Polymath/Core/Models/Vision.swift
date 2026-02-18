import Foundation
import SwiftData

@Model
final class Vision {
    var id: UUID = UUID()
    @Attribute(originalName: "title") var _title: String? = ""
    @Attribute(originalName: "details") var _details: String? = ""
    var timeframeYears: Int = 5 // 3-5 years typical
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // Safe non-optional accessors (backing store can be nil via CloudKit)
    var title: String {
        get { _title ?? "" }
        set { _title = newValue }
    }

    var details: String {
        get { _details ?? "" }
        set { _details = newValue }
    }

    // Relationships
    @Relationship(deleteRule: .cascade, inverse: \Domain.vision)
    var domains: [Domain]?

    init(
        title: String,
        details: String = "",
        timeframeYears: Int = 5
    ) {
        self.id = UUID()
        self._title = title
        self._details = details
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
