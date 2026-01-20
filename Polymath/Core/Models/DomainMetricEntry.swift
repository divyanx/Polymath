import Foundation
import SwiftData

@Model
final class DomainMetricEntry {
    var id: UUID = UUID()
    var value: Double = 0
    var note: String = ""
    var date: Date = Date()
    var createdAt: Date = Date()
    
    // Relationship
    var domain: Domain?
    
    init(value: Double, note: String = "", date: Date = Date()) {
        self.id = UUID()
        self.value = value
        self.note = note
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
