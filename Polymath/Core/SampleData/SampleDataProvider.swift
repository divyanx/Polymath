import Foundation
import SwiftData

@MainActor
final class SampleDataProvider {
    static let shared = SampleDataProvider()

    /// Check if screenshot mode is enabled via launch argument
    /// Add "-screenshot" to scheme's launch arguments in Xcode
    static var isScreenshotMode: Bool {
        ProcessInfo.processInfo.arguments.contains("-screenshot")
    }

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
                ProjectTask.self,
                Course.self,
                Assignment.self,
                Workout.self,
                Exercise.self,
                ExerciseSet.self,
                WeightEntry.self,
                CreativeWork.self,
                CreativeMilestone.self,
                DomainMetricEntry.self
            ])

            let config = ModelConfiguration(isStoredInMemoryOnly: true)
            let container = try ModelContainer(for: schema, configurations: [config])

            // Populate with sample data
            Task { @MainActor in
                do {
                    try SampleDataProvider.shared.populate(context: container.mainContext)
                } catch {
                    DebugLog.log("❌ SampleDataProvider: preview populate failed: \(error)")
                }
            }

            return container
        } catch {
            fatalError("Failed to create preview container: \(error)")
        }
    }

    func populate(context: ModelContext) throws {
        if Self.isScreenshotMode {
            try populateScreenshotData(context: context)
        } else {
            try populateStandardData(context: context)
        }
    }

    private func populateStandardData(context: ModelContext) throws {
        try populateScreenshotData(context: context)
    }

    // MARK: - Screenshot Mode Data
    // Creates visually appealing data optimized for App Store screenshots

    func populateScreenshotData(context: ModelContext) throws {
        DebugLog.log("📸 Creating beautiful sample data...")

        // Vision
        let vision = Vision(
            title: "Build Impactful Technology While Living a Renaissance Life",
            details: """
            By 2029, I want to:
            • Lead a team building AI products that help millions of people
            • Complete my Master's in Computer Science with distinction
            • Release a short film that plays at major festivals
            • Achieve elite fitness and run a sub-4 hour marathon
            • Perform advanced piano repertoire from memory
            • Maintain deep mindfulness practice and mental clarity
            """,
            timeframeYears: 5
        )
        context.insert(vision)

        // Create domains — insert BEFORE setting relationships
        let domains = createScreenshotDomains()
        for domain in domains {
            context.insert(domain)
            domain.vision = vision
        }

        // Create projects — insert BEFORE setting relationships
        let projects = createScreenshotProjects()
        for project in projects {
            context.insert(project)
        }
        assignProjectsToDomains(projects: projects, domains: domains)

        // Create habits — insert BEFORE setting relationships
        let habits = createScreenshotHabits()
        for habit in habits {
            context.insert(habit)
        }
        assignHabitsToDomains(habits: habits, domains: domains)

        // Create habit completions — insert BEFORE setting relationships
        createAndInsertCompletions(habits: habits, context: context)

        // Create tasks — insert BEFORE setting relationships
        let tasks = createScreenshotTasks()
        for task in tasks {
            context.insert(task)
        }
        assignTasksToProjectsAndDomains(tasks: tasks, projects: projects, domains: domains)

        try context.save()
        DebugLog.log("📸 Screenshot data created successfully!")
    }

    // MARK: - Domains (no relationships set here)

    private func createScreenshotDomains() -> [Domain] {
        let career = Domain(name: "Career", type: .career, successMetric: "Impact Score")
        career.currentValue = 82
        career.targetValue = 100
        career.sortOrder = 0

        let fitness = Domain(name: "Fitness", type: .fitness, successMetric: "Wellness Score")
        fitness.currentValue = 88
        fitness.targetValue = 100
        fitness.sortOrder = 1

        let academic = Domain(name: "OMSCS", type: .academic, successMetric: "Courses Complete")
        academic.currentValue = 7
        academic.targetValue = 10
        academic.sortOrder = 2

        let creative = Domain(name: "Filmmaking", type: .creative, successMetric: "Projects Shipped")
        creative.currentValue = 5
        creative.targetValue = 8
        creative.sortOrder = 3

        let mastery = Domain(name: "Piano", type: .mastery, successMetric: "Pieces Mastered")
        mastery.currentValue = 15
        mastery.targetValue = 25
        mastery.sortOrder = 4

        let mindfulness = Domain(name: "Mindfulness", type: .custom, successMetric: "Practice Days")
        mindfulness.currentValue = 180
        mindfulness.targetValue = 365
        mindfulness.sortOrder = 5
        mindfulness.icon = "brain.head.profile"

        return [career, fitness, academic, creative, mastery, mindfulness]
    }

    // MARK: - Projects (no relationships set here)

    private struct ProjectDef {
        let title: String
        let details: String
        let deadline: Date?
        let status: ProjectStatus
        let priority: Priority
        let domainName: String
        var isInActiveStack: Bool = false
        var phase: CreativePhase? = nil
        var completedAt: Date? = nil
    }

    private func createScreenshotProjects() -> [Project] {
        let defs: [ProjectDef] = [
            // Career
            ProjectDef(title: "Launch AI Assistant Feature", details: "Ship the new AI-powered search and recommendations", deadline: Date().addingDays(14), status: .inProgress, priority: .critical, domainName: "Career", isInActiveStack: true, phase: .production),
            ProjectDef(title: "Q1 Team Planning", details: "Set OKRs and roadmap for Q1", deadline: Date().addingDays(7), status: .inProgress, priority: .high, domainName: "Career", isInActiveStack: true, phase: .ideation),
            ProjectDef(title: "Performance Review System", details: "New 360 feedback system", deadline: Date().addingDays(-5), status: .completed, priority: .medium, domainName: "Career", completedAt: Date().addingDays(-5)),
            ProjectDef(title: "API Documentation Overhaul", details: "Modernize API docs", deadline: Date().addingDays(60), status: .planning, priority: .low, domainName: "Career"),
            // Fitness
            ProjectDef(title: "Half Marathon Training", details: "16-week training program", deadline: Date().addingDays(90), status: .inProgress, priority: .high, domainName: "Fitness", isInActiveStack: true, phase: .production),
            ProjectDef(title: "Strength Program: Intermediate", details: "Progress to 1.5x bodyweight bench", deadline: Date().addingDays(120), status: .inProgress, priority: .medium, domainName: "Fitness"),
            ProjectDef(title: "Body Recomposition Phase 1", details: "Cut to 12% body fat", deadline: Date().addingDays(-10), status: .completed, priority: .medium, domainName: "Fitness", completedAt: Date().addingDays(-10)),
            // Academic
            ProjectDef(title: "CS6400: Database Systems", details: "Full-stack app with PostgreSQL", deadline: Date().addingDays(21), status: .inProgress, priority: .critical, domainName: "OMSCS", isInActiveStack: true, phase: .production),
            ProjectDef(title: "ML4T: Machine Learning for Trading", details: "Algorithmic trading strategies", deadline: Date().addingDays(45), status: .inProgress, priority: .high, domainName: "OMSCS", phase: .ideation),
            ProjectDef(title: "Graduate Algorithms", details: "Advanced algorithms course", deadline: Date().addingDays(-30), status: .completed, priority: .high, domainName: "OMSCS", completedAt: Date().addingDays(-30)),
            // Creative
            ProjectDef(title: "Short Film: 'Echoes'", details: "5-minute psychological thriller", deadline: Date().addingDays(35), status: .inProgress, priority: .high, domainName: "Filmmaking", isInActiveStack: true, phase: .production),
            ProjectDef(title: "Documentary: Local Artists", details: "15-minute documentary series", deadline: Date().addingDays(90), status: .inProgress, priority: .medium, domainName: "Filmmaking", phase: .preProduction),
            ProjectDef(title: "Music Video: 'Neon Dreams'", details: "Cinematic music video", deadline: Date().addingDays(-15), status: .completed, priority: .medium, domainName: "Filmmaking", completedAt: Date().addingDays(-15)),
            // Piano
            ProjectDef(title: "Master Clair de Lune", details: "Debussy's iconic piece", deadline: Date().addingDays(50), status: .inProgress, priority: .high, domainName: "Piano", isInActiveStack: true),
            ProjectDef(title: "Chopin Nocturnes (Op. 9)", details: "All three nocturnes", deadline: Date().addingDays(120), status: .inProgress, priority: .medium, domainName: "Piano"),
            ProjectDef(title: "Bach Prelude in C", details: "Well-Tempered Clavier", deadline: Date().addingDays(-20), status: .completed, priority: .medium, domainName: "Piano", completedAt: Date().addingDays(-20)),
            // Mindfulness
            ProjectDef(title: "Meditation: 100 Days", details: "Daily meditation challenge", deadline: Date().addingDays(60), status: .inProgress, priority: .medium, domainName: "Mindfulness"),
            ProjectDef(title: "Vipassana Retreat", details: "10-day silent retreat", deadline: Date().addingDays(180), status: .planning, priority: .low, domainName: "Mindfulness"),
        ]

        return defs.map { def in
            let p = Project(title: def.title, details: def.details, deadline: def.deadline, status: def.status, priority: def.priority)
            p.isInActiveStack = def.isInActiveStack
            p.phase = def.phase
            p.completedAt = def.completedAt
            // NOTE: domain is NOT set here — assigned after insert
            return p
        }
    }

    private func assignProjectsToDomains(projects: [Project], domains: [Domain]) {
        let domainsByName = Dictionary(uniqueKeysWithValues: domains.map { ($0.name, $0) })
        let defs: [String: String] = [
            "Launch AI Assistant Feature": "Career",
            "Q1 Team Planning": "Career",
            "Performance Review System": "Career",
            "API Documentation Overhaul": "Career",
            "Half Marathon Training": "Fitness",
            "Strength Program: Intermediate": "Fitness",
            "Body Recomposition Phase 1": "Fitness",
            "CS6400: Database Systems": "OMSCS",
            "ML4T: Machine Learning for Trading": "OMSCS",
            "Graduate Algorithms": "OMSCS",
            "Short Film: 'Echoes'": "Filmmaking",
            "Documentary: Local Artists": "Filmmaking",
            "Music Video: 'Neon Dreams'": "Filmmaking",
            "Master Clair de Lune": "Piano",
            "Chopin Nocturnes (Op. 9)": "Piano",
            "Bach Prelude in C": "Piano",
            "Meditation: 100 Days": "Mindfulness",
            "Vipassana Retreat": "Mindfulness",
        ]
        for project in projects {
            if let domainName = defs[project.title], let domain = domainsByName[domainName] {
                project.domain = domain
            }
        }
    }

    // MARK: - Habits (no relationships set here)

    private struct HabitDef {
        let name: String
        let icon: String
        let durationMinutes: Int?
        let currentStreak: Int
        let bestStreak: Int
        let domainName: String
    }

    private func createScreenshotHabits() -> [Habit] {
        let defs: [HabitDef] = [
            // Fitness
            HabitDef(name: "Gym", icon: "figure.strengthtraining.traditional", durationMinutes: 75, currentStreak: 52, bestStreak: 65, domainName: "Fitness"),
            HabitDef(name: "10K Steps", icon: "figure.walk", durationMinutes: nil, currentStreak: 38, bestStreak: 55, domainName: "Fitness"),
            HabitDef(name: "Morning Run", icon: "figure.run", durationMinutes: 30, currentStreak: 25, bestStreak: 40, domainName: "Fitness"),
            HabitDef(name: "Stretching", icon: "figure.flexibility", durationMinutes: 15, currentStreak: 18, bestStreak: 30, domainName: "Fitness"),
            // Academic
            HabitDef(name: "Study Session", icon: "book.fill", durationMinutes: 90, currentStreak: 42, bestStreak: 58, domainName: "OMSCS"),
            HabitDef(name: "Read Papers", icon: "doc.text.fill", durationMinutes: 30, currentStreak: 31, bestStreak: 45, domainName: "OMSCS"),
            // Creative
            HabitDef(name: "Film Work", icon: "video.fill", durationMinutes: 60, currentStreak: 22, bestStreak: 35, domainName: "Filmmaking"),
            HabitDef(name: "Storyboarding", icon: "pencil.and.scribble", durationMinutes: 20, currentStreak: 15, bestStreak: 28, domainName: "Filmmaking"),
            // Piano
            HabitDef(name: "Piano Practice", icon: "pianokeys", durationMinutes: 60, currentStreak: 35, bestStreak: 50, domainName: "Piano"),
            HabitDef(name: "Music Theory", icon: "music.note", durationMinutes: 20, currentStreak: 12, bestStreak: 25, domainName: "Piano"),
            // Career
            HabitDef(name: "Code Review", icon: "chevron.left.forwardslash.chevron.right", durationMinutes: 30, currentStreak: 28, bestStreak: 45, domainName: "Career"),
            HabitDef(name: "Tech Learning", icon: "brain.head.profile", durationMinutes: 30, currentStreak: 19, bestStreak: 32, domainName: "Career"),
            // Mindfulness
            HabitDef(name: "Meditation", icon: "figure.mind.and.body", durationMinutes: 20, currentStreak: 45, bestStreak: 60, domainName: "Mindfulness"),
            HabitDef(name: "Gratitude Journal", icon: "heart.text.square.fill", durationMinutes: 10, currentStreak: 33, bestStreak: 48, domainName: "Mindfulness"),
            HabitDef(name: "Breathwork", icon: "wind", durationMinutes: 5, currentStreak: 20, bestStreak: 35, domainName: "Mindfulness"),
        ]

        return defs.map { def in
            let habit = Habit(name: def.name, icon: def.icon, frequency: .daily, targetCount: 1, durationMinutes: def.durationMinutes)
            habit.currentStreak = def.currentStreak
            habit.bestStreak = def.bestStreak
            // NOTE: domain is NOT set here — assigned after insert
            return habit
        }
    }

    private func assignHabitsToDomains(habits: [Habit], domains: [Domain]) {
        let domainsByName = Dictionary(uniqueKeysWithValues: domains.map { ($0.name, $0) })
        let defs: [String: String] = [
            "Gym": "Fitness", "10K Steps": "Fitness", "Morning Run": "Fitness", "Stretching": "Fitness",
            "Study Session": "OMSCS", "Read Papers": "OMSCS",
            "Film Work": "Filmmaking", "Storyboarding": "Filmmaking",
            "Piano Practice": "Piano", "Music Theory": "Piano",
            "Code Review": "Career", "Tech Learning": "Career",
            "Meditation": "Mindfulness", "Gratitude Journal": "Mindfulness", "Breathwork": "Mindfulness",
        ]
        for habit in habits {
            if let domainName = defs[habit.name], let domain = domainsByName[domainName] {
                habit.domain = domain
            }
        }
    }

    // MARK: - Habit Completions (insert each before setting relationship)

    private func createAndInsertCompletions(habits: [Habit], context: ModelContext) {
        let calendar = Calendar.current

        for habit in habits {
            for dayOffset in 0..<habit.currentStreak {
                let date = calendar.date(byAdding: .day, value: -dayOffset, to: Date())!
                let completion = HabitCompletion(
                    completedAt: date,
                    durationMinutes: habit.durationMinutes
                )
                context.insert(completion)
                completion.habit = habit
            }
        }
    }

    // MARK: - Tasks (no relationships set here)

    private struct TaskDef {
        let title: String
        let priority: Priority
        let contextTag: ContextTag
        let estimatedMinutes: Int
        var scheduledDate: Date? = nil
        var startHour: Int? = nil
        var startMinute: Int? = nil
        var endHour: Int? = nil
        var endMinute: Int? = nil
        var isCompleted: Bool = false
        var projectTitle: String? = nil
        var domainName: String? = nil
    }

    private func createScreenshotTasks() -> [ProjectTask] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        let defs: [TaskDef] = [
            // Scheduled tasks
            TaskDef(title: "Morning Routine & Meditation", priority: .high, contextTag: .deepWork, estimatedMinutes: 45, scheduledDate: today, startHour: 6, startMinute: 0, endHour: 6, endMinute: 45, isCompleted: true, domainName: "Mindfulness"),
            TaskDef(title: "Morning Run - 5K", priority: .high, contextTag: .deepWork, estimatedMinutes: 35, scheduledDate: today, startHour: 6, startMinute: 45, endHour: 7, endMinute: 20, isCompleted: true, projectTitle: "Half Marathon"),
            TaskDef(title: "Breakfast & Prep", priority: .low, contextTag: .errand, estimatedMinutes: 30, scheduledDate: today, startHour: 7, startMinute: 20, endHour: 7, endMinute: 50, isCompleted: true),
            TaskDef(title: "CS6400: SQL Optimization", priority: .critical, contextTag: .deepWork, estimatedMinutes: 90, scheduledDate: today, startHour: 8, startMinute: 0, endHour: 9, endMinute: 30, isCompleted: true, projectTitle: "CS6400"),
            TaskDef(title: "Team Standup", priority: .medium, contextTag: .meeting, estimatedMinutes: 15, scheduledDate: today, startHour: 9, startMinute: 30, endHour: 9, endMinute: 45, isCompleted: true, domainName: "Career"),
            TaskDef(title: "Code Review: AI Model Integration", priority: .critical, contextTag: .deepWork, estimatedMinutes: 120, scheduledDate: today, startHour: 10, startMinute: 0, endHour: 12, endMinute: 0, isCompleted: true, projectTitle: "AI Assistant"),
            TaskDef(title: "Lunch & Walk", priority: .low, contextTag: .errand, estimatedMinutes: 45, scheduledDate: today, startHour: 12, startMinute: 0, endHour: 12, endMinute: 45, isCompleted: true),
            TaskDef(title: "Implement Search Ranking Algorithm", priority: .critical, contextTag: .deepWork, estimatedMinutes: 120, scheduledDate: today, startHour: 13, startMinute: 0, endHour: 15, endMinute: 0, projectTitle: "AI Assistant"),
            TaskDef(title: "1:1 with Manager", priority: .high, contextTag: .meeting, estimatedMinutes: 30, scheduledDate: today, startHour: 15, startMinute: 0, endHour: 15, endMinute: 30, domainName: "Career"),
            TaskDef(title: "Email & Slack Catch-up", priority: .low, contextTag: .shallow, estimatedMinutes: 30, scheduledDate: today, startHour: 15, startMinute: 30, endHour: 16, endMinute: 0),
            TaskDef(title: "ML4T: Trading Strategies", priority: .high, contextTag: .deepWork, estimatedMinutes: 90, scheduledDate: today, startHour: 16, startMinute: 0, endHour: 17, endMinute: 30, projectTitle: "ML4T"),
            TaskDef(title: "Gym: Push Day - Chest & Shoulders", priority: .high, contextTag: .deepWork, estimatedMinutes: 75, scheduledDate: today, startHour: 17, startMinute: 30, endHour: 18, endMinute: 45, projectTitle: "Strength"),
            TaskDef(title: "Dinner & Unwind", priority: .low, contextTag: .errand, estimatedMinutes: 45, scheduledDate: today, startHour: 19, startMinute: 0, endHour: 19, endMinute: 45),
            TaskDef(title: "Piano: Clair de Lune - Practice", priority: .high, contextTag: .deepWork, estimatedMinutes: 60, scheduledDate: today, startHour: 20, startMinute: 0, endHour: 21, endMinute: 0, projectTitle: "Clair de Lune"),
            TaskDef(title: "Edit Scene 3: Dream Sequence", priority: .high, contextTag: .deepWork, estimatedMinutes: 90, scheduledDate: today, startHour: 21, startMinute: 0, endHour: 22, endMinute: 30, projectTitle: "Echoes"),
            TaskDef(title: "Read & Journal", priority: .medium, contextTag: .deepWork, estimatedMinutes: 30, scheduledDate: today, startHour: 22, startMinute: 30, endHour: 23, endMinute: 0, domainName: "Mindfulness"),
            // Unscheduled backlog
            TaskDef(title: "Review team pull requests", priority: .medium, contextTag: .shallow, estimatedMinutes: 45, projectTitle: "AI Assistant"),
            TaskDef(title: "Write unit tests for new API", priority: .high, contextTag: .deepWork, estimatedMinutes: 90, projectTitle: "AI Assistant"),
            TaskDef(title: "Research camera settings for night scenes", priority: .medium, contextTag: .shallow, estimatedMinutes: 30, projectTitle: "Echoes"),
            TaskDef(title: "Practice difficult passage (bars 25-40)", priority: .medium, contextTag: .deepWork, estimatedMinutes: 30, projectTitle: "Clair de Lune"),
            TaskDef(title: "Database schema design review", priority: .critical, contextTag: .deepWork, estimatedMinutes: 60, projectTitle: "CS6400"),
            TaskDef(title: "Plan next week's training runs", priority: .low, contextTag: .shallow, estimatedMinutes: 20, projectTitle: "Half Marathon"),
            TaskDef(title: "Order new running shoes", priority: .low, contextTag: .errand, estimatedMinutes: 15),
            TaskDef(title: "Schedule Q1 planning meeting", priority: .medium, contextTag: .meeting, estimatedMinutes: 10, projectTitle: "Q1 Team"),
            TaskDef(title: "Read ML paper: Attention mechanisms", priority: .medium, contextTag: .deepWork, estimatedMinutes: 60, projectTitle: "ML4T"),
            TaskDef(title: "Color grade Scene 1 & 2", priority: .high, contextTag: .deepWork, estimatedMinutes: 120, projectTitle: "Echoes"),
        ]

        let calendar2 = Calendar.current
        return defs.map { def in
            let task = ProjectTask(title: def.title, priority: def.priority, contextTag: def.contextTag, estimatedMinutes: def.estimatedMinutes, scheduledDate: def.scheduledDate)
            if let sh = def.startHour, let sm = def.startMinute, let date = def.scheduledDate {
                task.scheduledStartTime = calendar2.date(bySettingHour: sh, minute: sm, second: 0, of: date)
            }
            if let eh = def.endHour, let em = def.endMinute, let date = def.scheduledDate {
                task.scheduledEndTime = calendar2.date(bySettingHour: eh, minute: em, second: 0, of: date)
            }
            if def.isCompleted {
                task.isCompleted = true
                task.completedAt = task.scheduledEndTime
            }
            // NOTE: project/domain NOT set here — assigned after insert
            return task
        }
    }

    private func assignTasksToProjectsAndDomains(tasks: [ProjectTask], projects: [Project], domains: [Domain]) {
        let domainsByName = Dictionary(uniqueKeysWithValues: domains.map { ($0.name, $0) })

        for task in tasks {
            // Check task defs for project/domain assignments by title matching
            if let projectTitle = taskProjectMapping[task.title],
               let project = projects.first(where: { $0.title.contains(projectTitle) }) {
                task.project = project
            }
            if let domainName = taskDomainMapping[task.title],
               let domain = domainsByName[domainName] {
                task.domain = domain
            }
        }
    }

    private var taskProjectMapping: [String: String] {
        [
            "Morning Run - 5K": "Half Marathon",
            "CS6400: SQL Optimization": "CS6400",
            "Code Review: AI Model Integration": "AI Assistant",
            "Implement Search Ranking Algorithm": "AI Assistant",
            "ML4T: Trading Strategies": "ML4T",
            "Gym: Push Day - Chest & Shoulders": "Strength",
            "Piano: Clair de Lune - Practice": "Clair de Lune",
            "Edit Scene 3: Dream Sequence": "Echoes",
            "Review team pull requests": "AI Assistant",
            "Write unit tests for new API": "AI Assistant",
            "Research camera settings for night scenes": "Echoes",
            "Practice difficult passage (bars 25-40)": "Clair de Lune",
            "Database schema design review": "CS6400",
            "Plan next week's training runs": "Half Marathon",
            "Schedule Q1 planning meeting": "Q1 Team",
            "Read ML paper: Attention mechanisms": "ML4T",
            "Color grade Scene 1 & 2": "Echoes",
        ]
    }

    private var taskDomainMapping: [String: String] {
        [
            "Morning Routine & Meditation": "Mindfulness",
            "Team Standup": "Career",
            "1:1 with Manager": "Career",
            "Read & Journal": "Mindfulness",
        ]
    }
}

// MARK: - Preview Helper Extension

extension ModelContainer {
    @MainActor
    static var preview: ModelContainer {
        SampleDataProvider.previewContainer
    }
}

// MARK: - Date Helper

private extension Date {
    func addingDays(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }
}
