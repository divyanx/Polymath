import Foundation
import SwiftData

@Model
final class DomainMetricEntry {
    var id: UUID = UUID()
    @Attribute(originalName: "value") var _value: Double? = 0
    @Attribute(originalName: "note") var _note: String? = ""
    @Attribute(originalName: "date") var _date: Date? = Date()
    @Attribute(originalName: "createdAt") var _createdAt: Date? = Date()

    // Safe non-optional accessor (backing store can be nil via CloudKit)
    var note: String {
        get { _note ?? "" }
        set { _note = newValue }
    }

    var value: Double {
        get { _value ?? 0 }
        set { _value = newValue }
    }

    var date: Date {
        get {
            if let value = _date { return value }
            let value = Date()
            _date = value
            return value
        }
        set { _date = newValue }
    }

    var createdAt: Date {
        get {
            if let value = _createdAt { return value }
            let value = Date()
            _createdAt = value
            return value
        }
        set { _createdAt = newValue }
    }

    // Relationship
    var domain: Domain?

    init(value: Double, note: String = "", date: Date = Date()) {
        self.id = UUID()
        self._value = value
        self._note = note
        self._date = date
        self._createdAt = Date()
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
