import Foundation
import SwiftData
import SwiftUI

@Model
final class Workout {
    var id: UUID = UUID()
    @Attribute(originalName: "name") var _name: String? = WorkoutType.strength.rawValue
    var typeRaw: String? = WorkoutType.strength.rawValue
    @Attribute(originalName: "date") var date: Date = Date()
    @Attribute(originalName: "durationMinutes") var _durationMinutes: Int? = 60
    var caloriesBurned: Int?
    @Attribute(originalName: "notes") var _notes: String? = ""
    @Attribute(originalName: "rating") var _rating: Int? = 3 // 1-5 stars
    @Attribute(originalName: "createdAt") var createdAt: Date = Date()

    // Safe non-optional accessors (backing store can be nil via CloudKit)
    var name: String {
        get { _name ?? "" }
        set { _name = newValue }
    }

    var notes: String {
        get { _notes ?? "" }
        set { _notes = newValue }
    }

    var durationMinutes: Int {
        get { _durationMinutes ?? 60 }
        set { _durationMinutes = newValue }
    }

    var rating: Int {
        get { _rating ?? 3 }
        set { _rating = newValue }
    }

    // Relationship
    var domain: Domain?

    @Relationship(deleteRule: .cascade, inverse: \Exercise.workout)
    var exercises: [Exercise]?

    init(
        name: String = "",
        type: WorkoutType = .strength,
        date: Date = Date(),
        durationMinutes: Int = 60,
        caloriesBurned: Int? = nil,
        rating: Int = 3
    ) {
        self.id = UUID()
        self._name = name.isEmpty ? type.rawValue : name
        self.typeRaw = type.rawValue
        self.date = date
        self._durationMinutes = durationMinutes
        self.caloriesBurned = caloriesBurned
        self._notes = ""
        self._rating = rating
        self.createdAt = Date()
    }

    var type: WorkoutType {
        get { WorkoutType(rawValue: typeRaw ?? "") ?? .strength }
        set { typeRaw = newValue.rawValue }
    }
    
    var formattedDuration: String {
        let hours = durationMinutes / 60
        let mins = durationMinutes % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        }
        return "\(mins) min"
    }
    
    var totalVolume: Double {
        let exerciseList = exercises ?? []
        return exerciseList.reduce(0) { total, exercise in
            total + (exercise.sets ?? []).reduce(0) { $0 + ($1.weight * Double($1.reps)) }
        }
    }
}

enum WorkoutType: String, CaseIterable, Codable {
    case strength = "Strength"
    case cardio = "Cardio"
    case hiit = "HIIT"
    case yoga = "Yoga"
    case stretching = "Stretching"
    case sports = "Sports"
    case swimming = "Swimming"
    case cycling = "Cycling"
    case running = "Running"
    case walking = "Walking"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .strength: return "dumbbell.fill"
        case .cardio: return "heart.fill"
        case .hiit: return "flame.fill"
        case .yoga: return "figure.mind.and.body"
        case .stretching: return "figure.flexibility"
        case .sports: return "sportscourt.fill"
        case .swimming: return "figure.pool.swim"
        case .cycling: return "bicycle"
        case .running: return "figure.run"
        case .walking: return "figure.walk"
        case .other: return "figure.mixed.cardio"
        }
    }
    
    var color: Color {
        switch self {
        case .strength: return .blue
        case .cardio: return .red
        case .hiit: return .orange
        case .yoga: return .purple
        case .stretching: return .mint
        case .sports: return .green
        case .swimming: return .cyan
        case .cycling: return .yellow
        case .running: return .pink
        case .walking: return .teal
        case .other: return .gray
        }
    }
}

@Model
final class Exercise {
    var id: UUID = UUID()
    @Attribute(originalName: "name") var _name: String? = ""
    var muscleGroupRaw: String? = MuscleGroup.other.rawValue
    @Attribute(originalName: "notes") var _notes: String? = ""
    @Attribute(originalName: "order") var _order: Int? = 0
    @Attribute(originalName: "createdAt") var _createdAt: Date? = Date()

    // Safe non-optional accessors (backing store can be nil via CloudKit)
    var name: String {
        get { _name ?? "" }
        set { _name = newValue }
    }

    var notes: String {
        get { _notes ?? "" }
        set { _notes = newValue }
    }

    var order: Int {
        get { _order ?? 0 }
        set { _order = newValue }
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
    var workout: Workout?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.exercise)
    var sets: [ExerciseSet]?

    init(name: String, muscleGroup: MuscleGroup = .other, order: Int = 0) {
        self.id = UUID()
        self._name = name
        self.muscleGroupRaw = muscleGroup.rawValue
        self._notes = ""
        self._order = order
        self._createdAt = Date()
    }

    var muscleGroup: MuscleGroup {
        get { MuscleGroup(rawValue: muscleGroupRaw ?? "") ?? .other }
        set { muscleGroupRaw = newValue.rawValue }
    }
    
    var totalVolume: Double {
        (sets ?? []).reduce(0) { $0 + ($1.weight * Double($1.reps)) }
    }
}

enum MuscleGroup: String, CaseIterable, Codable {
    case chest = "Chest"
    case back = "Back"
    case shoulders = "Shoulders"
    case biceps = "Biceps"
    case triceps = "Triceps"
    case legs = "Legs"
    case glutes = "Glutes"
    case core = "Core"
    case fullBody = "Full Body"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .chest: return "figure.strengthtraining.traditional"
        case .back: return "figure.rowing"
        case .shoulders: return "figure.boxing"
        case .biceps, .triceps: return "figure.strengthtraining.functional"
        case .legs: return "figure.run"
        case .glutes: return "figure.step.training"
        case .core: return "figure.core.training"
        case .fullBody: return "figure.mixed.cardio"
        case .other: return "figure.cooldown"
        }
    }
}

@Model
final class ExerciseSet {
    var id: UUID = UUID()
    @Attribute(originalName: "setNumber") var _setNumber: Int? = 1
    @Attribute(originalName: "reps") var _reps: Int? = 10
    @Attribute(originalName: "weight") var _weight: Double? = 0 // in kg or lbs based on user preference
    @Attribute(originalName: "isWarmup") var _isWarmup: Bool? = false
    @Attribute(originalName: "isDropset") var _isDropset: Bool? = false
    var restSeconds: Int?
    @Attribute(originalName: "notes") var _notes: String? = ""
    @Attribute(originalName: "createdAt") var _createdAt: Date? = Date()

    // Safe non-optional accessor (backing store can be nil via CloudKit)
    var notes: String {
        get { _notes ?? "" }
        set { _notes = newValue }
    }

    var setNumber: Int {
        get { _setNumber ?? 1 }
        set { _setNumber = newValue }
    }

    var reps: Int {
        get { _reps ?? 10 }
        set { _reps = newValue }
    }

    var weight: Double {
        get { _weight ?? 0 }
        set { _weight = newValue }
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
    var exercise: Exercise?

    init(
        setNumber: Int = 1,
        reps: Int = 10,
        weight: Double = 0,
        isWarmup: Bool = false,
        isDropset: Bool = false
    ) {
        self.id = UUID()
        self._setNumber = setNumber
        self._reps = reps
        self._weight = weight
        self._isWarmup = isWarmup
        self._isDropset = isDropset
        self._notes = ""
        self._createdAt = Date()
    }
    
    var volume: Double {
        weight * Double(reps)
    }

    var isWarmup: Bool {
        get { _isWarmup ?? false }
        set { _isWarmup = newValue }
    }

    var isDropset: Bool {
        get { _isDropset ?? false }
        set { _isDropset = newValue }
    }
}

@Model
final class WeightEntry {
    var id: UUID = UUID()
    @Attribute(originalName: "weight") var _weight: Double? = 0 // in kg or lbs
    @Attribute(originalName: "date") var date: Date = Date()
    @Attribute(originalName: "notes") var _notes: String? = ""
    @Attribute(originalName: "createdAt") var createdAt: Date = Date()

    // Safe non-optional accessor (backing store can be nil via CloudKit)
    var notes: String {
        get { _notes ?? "" }
        set { _notes = newValue }
    }

    var weight: Double {
        get { _weight ?? 0 }
        set { _weight = newValue }
    }


    // Relationship
    var domain: Domain?

    init(weight: Double, date: Date = Date()) {
        self.id = UUID()
        self._weight = weight
        self.date = date
        self._notes = ""
        self.createdAt = Date()
    }
}
