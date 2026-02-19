import Foundation
import SwiftData
import SwiftUI

@Model
final class Workout {
    var id: UUID = UUID()
    var name: String = WorkoutType.strength.rawValue
    var typeRaw: String? = WorkoutType.strength.rawValue
    var date: Date = Date()
    var durationMinutes: Int = 60
    var caloriesBurned: Int?
    var notes: String = ""
    var rating: Int = 3 // 1-5 stars
    var createdAt: Date = Date()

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
        self.name = name.isEmpty ? type.rawValue : name
        self.typeRaw = type.rawValue
        self.date = date
        self.durationMinutes = durationMinutes
        self.caloriesBurned = caloriesBurned
        self.notes = ""
        self.rating = rating
        self.createdAt = Date()
    }

    @Transient
    var type: WorkoutType {
        get { WorkoutType(rawValue: typeRaw ?? WorkoutType.strength.rawValue) ?? .strength }
        set { typeRaw = newValue.rawValue }
    }
    
    @Transient
    var formattedDuration: String {
        let hours = durationMinutes / 60
        let mins = durationMinutes % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        }
        return "\(mins) min"
    }
    
    @Transient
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
    var name: String = ""
    var muscleGroupRaw: String? = MuscleGroup.other.rawValue
    var notes: String = ""
    var order: Int = 0
    var createdAt: Date = Date()

    // Relationship
    var workout: Workout?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.exercise)
    var sets: [ExerciseSet]?

    init(name: String, muscleGroup: MuscleGroup = .other, order: Int = 0) {
        self.id = UUID()
        self.name = name
        self.muscleGroupRaw = muscleGroup.rawValue
        self.notes = ""
        self.order = order
        self.createdAt = Date()
    }

    @Transient
    var muscleGroup: MuscleGroup {
        get { MuscleGroup(rawValue: muscleGroupRaw ?? MuscleGroup.other.rawValue) ?? .other }
        set { muscleGroupRaw = newValue.rawValue }
    }
    
    @Transient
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
    var setNumber: Int = 1
    var reps: Int = 10
    var weight: Double = 0 // in kg or lbs based on user preference
    var isWarmup: Bool = false
    var isDropset: Bool = false
    var restSeconds: Int?
    var notes: String = ""
    var createdAt: Date = Date()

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
        self.setNumber = setNumber
        self.reps = reps
        self.weight = weight
        self.isWarmup = isWarmup
        self.isDropset = isDropset
        self.notes = ""
        self.createdAt = Date()
    }
    
    @Transient
    var volume: Double {
        weight * Double(reps)
    }

    
}

@Model
final class WeightEntry {
    var id: UUID = UUID()
    var weight: Double = 0 // in kg or lbs
    var date: Date = Date()
    var notes: String = ""
    var createdAt: Date = Date()


    // Relationship
    var domain: Domain?

    init(weight: Double, date: Date = Date()) {
        self.id = UUID()
        self.weight = weight
        self.date = date
        self.notes = ""
        self.createdAt = Date()
    }
}
