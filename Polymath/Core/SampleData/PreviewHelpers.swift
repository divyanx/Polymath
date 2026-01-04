import SwiftUI
import SwiftData

// Helper view modifier for previews
struct PreviewContainerModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .modelContainer(.preview)
    }
}

extension View {
    func previewWithSampleData() -> some View {
        modifier(PreviewContainerModifier())
    }
}

// Quick access to sample entities for previews
struct PreviewData {
    @MainActor
    static var sampleDomain: Domain {
        Domain(name: "Career", type: .career, successMetric: "OKR Score")
    }
    
    @MainActor
    static var sampleProject: Project {
        let project = Project(
            title: "Sample Project",
            details: "A sample project for previews",
            deadline: Calendar.current.date(byAdding: .day, value: 14, to: Date()),
            status: .inProgress,
            priority: .high
        )
        project.isInActiveStack = true
        return project
    }
    
    @MainActor
    static var sampleHabit: Habit {
        let habit = Habit(
            name: "Gym",
            icon: "figure.strengthtraining.traditional",
            frequency: .daily,
            targetCount: 1,
            durationMinutes: 60
        )
        habit.currentStreak = 45
        habit.bestStreak = 60
        return habit
    }
    
    @MainActor
    static var sampleTask: ProjectTask {
        ProjectTask(
            title: "Implement feature X",
            priority: .high,
            contextTag: .deepWork,
            estimatedMinutes: 120
        )
    }
    
    @MainActor
    static var sampleSkill: Skill {
        let skill = Skill(name: "Swift Development")
        skill.currentXP = 2500
        skill.level = 5
        return skill
    }
}

