import Foundation
import SwiftData

@MainActor
final class SampleDataProvider {
    static let shared = SampleDataProvider()
    
    private init() {}
    
    // Create a preview container with sample data
    static var previewContainer: ModelContainer {
        do {
            let schema = Schema([
                Vision.self,
                Domain.self,
                Project.self,
                Habit.self,
                HabitCompletion.self,
                Skill.self,
                ProjectTask.self
            ])
            
            let config = ModelConfiguration(isStoredInMemoryOnly: true)
            let container = try ModelContainer(for: schema, configurations: [config])
            
            // Populate with sample data
            Task { @MainActor in
                try? SampleDataProvider.shared.populate(context: container.mainContext)
            }
            
            return container
        } catch {
            fatalError("Failed to create preview container: \(error)")
        }
    }
    
    func populate(context: ModelContext) throws {
        // 1. Create Vision
        let vision = createVision()
        context.insert(vision)
        
        // 2. Create Domains
        let domains = createDomains(vision: vision)
        domains.forEach { context.insert($0) }
        
        // 3. Create Projects
        let projects = createProjects(domains: domains)
        projects.forEach { context.insert($0) }
        
        // 4. Create Habits
        let habits = createHabits(domains: domains)
        habits.forEach { context.insert($0) }
        
        // 5. Create Habit Completions (for streaks)
        let completions = createHabitCompletions(habits: habits)
        completions.forEach { context.insert($0) }
        
        // 6. Create Skills
        let skills = createSkills(domains: domains)
        skills.forEach { context.insert($0) }
        
        // 7. Create Tasks
        let tasks = createTasks(projects: projects)
        tasks.forEach { context.insert($0) }
        
        try context.save()
    }
    
    // MARK: - Vision
    
    private func createVision() -> Vision {
        Vision(
            title: "Build Impactful Technology While Living a Renaissance Life",
            details: """
            By 2029, I want to:
            • Lead a team building AI products that help millions
            • Complete my Master's in Computer Science
            • Release a short film that plays at a festival
            • Achieve elite fitness (10% body fat, 2x bodyweight deadlift)
            • Perform Chopin's Ballade No. 1 from memory
            """,
            timeframeYears: 5
        )
    }
    
    // MARK: - Domains
    
    private func createDomains(vision: Vision) -> [Domain] {
        let career = Domain(name: "Career", type: .career, successMetric: "OKR Score")
        career.vision = vision
        career.currentValue = 85
        career.targetValue = 100
        career.sortOrder = 0
        
        let omscs = Domain(name: "OMSCS", type: .academic, successMetric: "GPA")
        omscs.vision = vision
        omscs.currentValue = 3.8
        omscs.targetValue = 4.0
        omscs.sortOrder = 1
        
        let filmmaking = Domain(name: "Filmmaking", type: .creative, successMetric: "Films Completed")
        filmmaking.vision = vision
        filmmaking.currentValue = 2
        filmmaking.targetValue = 5
        filmmaking.sortOrder = 2
        
        let fitness = Domain(name: "Fitness", type: .fitness, successMetric: "Body Fat %")
        fitness.vision = vision
        fitness.currentValue = 15
        fitness.targetValue = 10
        fitness.sortOrder = 3
        
        let piano = Domain(name: "Piano", type: .mastery, successMetric: "Hours Practiced")
        piano.vision = vision
        piano.currentValue = 120
        piano.targetValue = 500
        piano.sortOrder = 4
        
        return [career, omscs, filmmaking, fitness, piano]
    }
    
    // MARK: - Projects
    
    private func createProjects(domains: [Domain]) -> [Project] {
        var projects: [Project] = []
        
        // Career Projects
        if let career = domains.first(where: { $0.name == "Career" }) {
            let project1 = Project(
                title: "Q4 Feature: AI Recommendations",
                details: "Implement personalized recommendations using transformer models",
                deadline: Calendar.current.date(byAdding: .day, value: 45, to: Date()),
                status: .inProgress,
                priority: .high
            )
            project1.domain = career
            project1.isInActiveStack = true
            projects.append(project1)
            
            let project2 = Project(
                title: "Team Performance Reviews",
                details: "Complete performance reviews for Q3",
                deadline: Calendar.current.date(byAdding: .day, value: 7, to: Date()),
                status: .inProgress,
                priority: .medium
            )
            project2.domain = career
            projects.append(project2)
        }
        
        // OMSCS Projects
        if let omscs = domains.first(where: { $0.name == "OMSCS" }) {
            let project = Project(
                title: "CS6400: Database Systems Project",
                details: "Full-stack application with PostgreSQL, React, and Flask",
                deadline: Calendar.current.date(byAdding: .day, value: 14, to: Date()),
                status: .inProgress,
                priority: .critical
            )
            project.domain = omscs
            project.isInActiveStack = true
            projects.append(project)
        }
        
        // Filmmaking Projects
        if let filmmaking = domains.first(where: { $0.name == "Filmmaking" }) {
            let project = Project(
                title: "Short Film: 'Echoes'",
                details: "5-minute psychological thriller about memory and identity",
                deadline: Calendar.current.date(byAdding: .day, value: 60, to: Date()),
                status: .inProgress,
                priority: .high
            )
            project.domain = filmmaking
            project.phase = .production
            project.isInActiveStack = true
            projects.append(project)
        }
        
        return projects
    }
    
    // MARK: - Habits
    
    private func createHabits(domains: [Domain]) -> [Habit] {
        var habits: [Habit] = []
        
        // Fitness Habits
        if let fitness = domains.first(where: { $0.name == "Fitness" }) {
            let gym = Habit(
                name: "Gym",
                icon: "figure.strengthtraining.traditional",
                frequency: .daily,
                targetCount: 1,
                durationMinutes: 75
            )
            gym.domain = fitness
            gym.currentStreak = 45
            gym.bestStreak = 60
            gym.isActive = true
            habits.append(gym)
            
            let cardio = Habit(
                name: "10k Steps",
                icon: "figure.walk",
                frequency: .daily,
                targetCount: 1
            )
            cardio.domain = fitness
            cardio.currentStreak = 12
            cardio.bestStreak = 30
            cardio.isActive = true
            habits.append(cardio)
        }
        
        // Piano Habits
        if let piano = domains.first(where: { $0.name == "Piano" }) {
            let practice = Habit(
                name: "Piano Practice",
                icon: "pianokeys",
                frequency: .daily,
                targetCount: 1,
                durationMinutes: 45
            )
            practice.domain = piano
            practice.currentStreak = 23
            practice.bestStreak = 45
            practice.isActive = true
            habits.append(practice)
        }
        
        // Career Habits
        if let career = domains.first(where: { $0.name == "Career" }) {
            let learning = Habit(
                name: "Tech Reading",
                icon: "book.fill",
                frequency: .daily,
                targetCount: 1,
                durationMinutes: 30
            )
            learning.domain = career
            learning.currentStreak = 8
            learning.bestStreak = 20
            learning.isActive = true
            habits.append(learning)
        }
        
        // General
        let journal = Habit(
            name: "Journal",
            icon: "pencil.and.scribble",
            frequency: .daily,
            targetCount: 1,
            durationMinutes: 15
        )
        journal.currentStreak = 5
        journal.bestStreak = 30
        journal.isActive = true
        habits.append(journal)
        
        return habits
    }
    
    // MARK: - Habit Completions
    
    private func createHabitCompletions(habits: [Habit]) -> [HabitCompletion] {
        var completions: [HabitCompletion] = []
        let calendar = Calendar.current
        
        for habit in habits {
            // Create completions for the current streak
            for dayOffset in 0..<habit.currentStreak {
                let date = calendar.date(byAdding: .day, value: -dayOffset, to: Date())!
                let completion = HabitCompletion(
                    completedAt: date,
                    durationMinutes: habit.durationMinutes
                )
                completion.habit = habit
                completions.append(completion)
            }
        }
        
        return completions
    }
    
    // MARK: - Skills
    
    private func createSkills(domains: [Domain]) -> [Skill] {
        var skills: [Skill] = []
        
        // Career Skills
        if let career = domains.first(where: { $0.name == "Career" }) {
            let swift = Skill(name: "Swift Development", details: "iOS/macOS app development")
            swift.domain = career
            swift.currentXP = 2500
            swift.level = 5
            skills.append(swift)
            
            let ml = Skill(name: "Machine Learning", details: "Neural networks, transformers, MLOps")
            ml.domain = career
            ml.currentXP = 1200
            ml.level = 4
            skills.append(ml)
            
            let systemDesign = Skill(name: "System Design", details: "Distributed systems, scalability")
            systemDesign.domain = career
            systemDesign.currentXP = 800
            systemDesign.level = 3
            skills.append(systemDesign)
        }
        
        // Piano Skills
        if let piano = domains.first(where: { $0.name == "Piano" }) {
            let sightReading = Skill(name: "Sight Reading", details: "Reading sheet music in real-time")
            sightReading.domain = piano
            sightReading.currentXP = 400
            sightReading.level = 2
            skills.append(sightReading)
            
            let chopin = Skill(name: "Chopin Repertoire", details: "Nocturnes, Ballades, Etudes")
            chopin.domain = piano
            chopin.currentXP = 150
            chopin.level = 2
            skills.append(chopin)
        }
        
        // Filmmaking Skills
        if let filmmaking = domains.first(where: { $0.name == "Filmmaking" }) {
            let lighting = Skill(name: "Cinematography", details: "Camera work, lighting, composition")
            lighting.domain = filmmaking
            lighting.currentXP = 350
            lighting.level = 2
            skills.append(lighting)
            
            let editing = Skill(name: "Video Editing", details: "DaVinci Resolve, color grading")
            editing.domain = filmmaking
            editing.currentXP = 600
            editing.level = 3
            skills.append(editing)
        }
        
        return skills
    }
    
    // MARK: - Tasks
    
    private func createTasks(projects: [Project]) -> [ProjectTask] {
        var tasks: [ProjectTask] = []
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Create tasks for each project
        for project in projects {
            if project.title.contains("Database") {
                // CS6400 Tasks
                let task1 = ProjectTask(
                    title: "Implement user authentication flow",
                    priority: .high,
                    contextTag: .deepWork,
                    estimatedMinutes: 120,
                    scheduledDate: today
                )
                task1.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: today)
                task1.scheduledEndTime = calendar.date(bySettingHour: 11, minute: 0, second: 0, of: today)
                task1.project = project
                tasks.append(task1)
                
                let task2 = ProjectTask(
                    title: "Design ER diagram for reviews feature",
                    priority: .medium,
                    contextTag: .deepWork,
                    estimatedMinutes: 60
                )
                task2.project = project
                tasks.append(task2)
                
                let task3 = ProjectTask(
                    title: "Write SQL queries for search",
                    priority: .medium,
                    contextTag: .deepWork,
                    estimatedMinutes: 90
                )
                task3.project = project
                task3.isCompleted = true
                task3.completedAt = calendar.date(byAdding: .day, value: -1, to: Date())
                tasks.append(task3)
            }
            
            if project.title.contains("AI Recommendations") {
                let task1 = ProjectTask(
                    title: "Team standup",
                    priority: .medium,
                    contextTag: .meeting,
                    estimatedMinutes: 15,
                    scheduledDate: today
                )
                task1.scheduledStartTime = calendar.date(bySettingHour: 11, minute: 0, second: 0, of: today)
                task1.scheduledEndTime = calendar.date(bySettingHour: 11, minute: 15, second: 0, of: today)
                task1.project = project
                tasks.append(task1)
                
                let task2 = ProjectTask(
                    title: "Review transformer paper implementation",
                    priority: .high,
                    contextTag: .deepWork,
                    estimatedMinutes: 180
                )
                task2.project = project
                tasks.append(task2)
            }
            
            if project.title.contains("Echoes") {
                let task1 = ProjectTask(
                    title: "Edit Scene 3 - Dream Sequence",
                    priority: .high,
                    contextTag: .deepWork,
                    estimatedMinutes: 120,
                    scheduledDate: today
                )
                task1.scheduledStartTime = calendar.date(bySettingHour: 19, minute: 0, second: 0, of: today)
                task1.scheduledEndTime = calendar.date(bySettingHour: 21, minute: 0, second: 0, of: today)
                task1.project = project
                tasks.append(task1)
            }
        }
        
        // Standalone tasks
        let gymTask = ProjectTask(
            title: "Push Day: Chest & Shoulders",
            priority: .medium,
            contextTag: .deepWork,
            estimatedMinutes: 75,
            scheduledDate: today
        )
        gymTask.scheduledStartTime = calendar.date(bySettingHour: 15, minute: 0, second: 0, of: today)
        gymTask.scheduledEndTime = calendar.date(bySettingHour: 16, minute: 15, second: 0, of: today)
        tasks.append(gymTask)
        
        let pianoTask = ProjectTask(
            title: "Piano: Chopin Nocturne Op. 9 No. 2",
            priority: .medium,
            contextTag: .deepWork,
            estimatedMinutes: 45,
            scheduledDate: today
        )
        pianoTask.scheduledStartTime = calendar.date(bySettingHour: 17, minute: 0, second: 0, of: today)
        pianoTask.scheduledEndTime = calendar.date(bySettingHour: 17, minute: 45, second: 0, of: today)
        tasks.append(pianoTask)
        
        return tasks
    }
}

// MARK: - Preview Helper Extension

extension ModelContainer {
    @MainActor
    static var preview: ModelContainer {
        SampleDataProvider.previewContainer
    }
}

