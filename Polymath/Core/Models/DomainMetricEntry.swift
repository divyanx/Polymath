import Foundation
import SwiftData

@Model
final class DomainMetricEntry {
    var id: UUID = UUID()
    var value: Double = 0
    @Attribute(originalName: "note") var _note: String? = ""
    var date: Date = Date()
    var createdAt: Date = Date()

    // Safe non-optional accessor (backing store can be nil via CloudKit)
    var note: String {
        get { _note ?? "" }
        set { _note = newValue }
    }

    // Relationship
    var domain: Domain?

    init(value: Double, note: String = "", date: Date = Date()) {
        self.id = UUID()
        self.value = value
        self._note = note
        self.date = date
        self.createdAt = Date()
    }
}

extension DomainMetricEntry {
    static var previews: [DomainMetricEntry] {
        [
            DomainMetricEntry(value: 78, note: "Quarterly review"),
            DomainMetricEntry(value: 80, note: "Promotion"),
            DomainMetricEntry(value: 82, note: "Big launch")
        ]
    }
}
