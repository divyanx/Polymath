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
        if Self.isScreenshotMode {
            try populateScreenshotData(context: context)
        } else {
            try populateStandardData(context: context)
        }
    }
    
    private func populateStandardData(context: ModelContext) throws {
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
    
    // MARK: - Screenshot Mode Data
    // Creates visually appealing data optimized for App Store screenshots
    
    private func populateScreenshotData(context: ModelContext) throws {
        print("📸 Creating screenshot-optimized data...")
        
        // Vision
        let vision = Vision(
            title: "Master the Art of Living Well",
            details: """
            A balanced life where I excel in my career, stay physically fit,
            nurture creativity, and continuously grow as a person.
            """,
            timeframeYears: 3
        )
        context.insert(vision)
        
        // Create 6 beautiful domains with nice progress values
        let domains = createScreenshotDomains(vision: vision)
        domains.forEach { context.insert($0) }
        
        // Projects with clear titles
        let projects = createScreenshotProjects(domains: domains)
        projects.forEach { context.insert($0) }
        
        // Habits with impressive streaks
        let habits = createScreenshotHabits(domains: domains)
        habits.forEach { context.insert($0) }
        
        // Habit completions
        let completions = createHabitCompletions(habits: habits)
        completions.forEach { context.insert($0) }
        
        // Skills with nice levels
        let skills = createScreenshotSkills(domains: domains)
        skills.forEach { context.insert($0) }
        
        // Tasks spread nicely throughout the day
        let tasks = createScreenshotTasks(projects: projects, domains: domains)
        tasks.forEach { context.insert($0) }
        
        try context.save()
        print("📸 Screenshot data created successfully!")
    }
    
    private func createScreenshotDomains(vision: Vision) -> [Domain] {
        // Career - Tech Lead journey
        let career = Domain(name: "Career", type: .career, successMetric: "Impact Score")
        career.vision = vision
        career.currentValue = 78
        career.targetValue = 100
        career.sortOrder = 0
        
        // Health & Fitness
        let fitness = Domain(name: "Health", type: .fitness, successMetric: "Wellness Score")
        fitness.vision = vision
        fitness.currentValue = 85
        fitness.targetValue = 100
        fitness.sortOrder = 1
        
        // Learning - Graduate Studies
        let academic = Domain(name: "Learning", type: .academic, successMetric: "Courses Complete")
        academic.vision = vision
        academic.currentValue = 6
        academic.targetValue = 10
        academic.sortOrder = 2
        
        // Creative - Photography & Writing
        let creative = Domain(name: "Creative", type: .creative, successMetric: "Projects Shipped")
        creative.vision = vision
        creative.currentValue = 4
        creative.targetValue = 8
        creative.sortOrder = 3
        
        // Mastery - Piano
        let mastery = Domain(name: "Piano", type: .mastery, successMetric: "Pieces Mastered")
        mastery.vision = vision
        mastery.currentValue = 12
        mastery.targetValue = 20
        mastery.sortOrder = 4
        
        // Personal Finance
        let finance = Domain(name: "Finance", type: .career, successMetric: "Savings Rate %")
        finance.vision = vision
        finance.currentValue = 35
        finance.targetValue = 50
        finance.sortOrder = 5
        
        return [career, fitness, academic, creative, mastery, finance]
    }
    
    private func createScreenshotProjects(domains: [Domain]) -> [Project] {
        var projects: [Project] = []
        
        // Career
        if let career = domains.first(where: { $0.name == "Career" }) {
            let p1 = Project(title: "Launch AI Assistant Feature", details: "Ship the new AI-powered search", deadline: Date().addingDays(14), status: .inProgress, priority: .high)
            p1.domain = career
            p1.isInActiveStack = true
            projects.append(p1)
            
            let p2 = Project(title: "Q1 Planning", details: "Set team OKRs", deadline: Date().addingDays(7), status: .inProgress, priority: .medium)
            p2.domain = career
            projects.append(p2)
        }
        
        // Fitness
        if let fitness = domains.first(where: { $0.name == "Health" }) {
            let p = Project(title: "Marathon Training", details: "16-week half marathon prep", deadline: Date().addingDays(90), status: .inProgress, priority: .medium)
            p.domain = fitness
            p.isInActiveStack = true
            projects.append(p)
        }
        
        // Academic
        if let academic = domains.first(where: { $0.name == "Learning" }) {
            let p = Project(title: "Machine Learning Course", details: "Stanford CS229 equivalent", deadline: Date().addingDays(30), status: .inProgress, priority: .high)
            p.domain = academic
            p.isInActiveStack = true
            projects.append(p)
        }
        
        // Creative
        if let creative = domains.first(where: { $0.name == "Creative" }) {
            let p = Project(title: "Photo Essay: Urban Life", details: "Street photography series", deadline: Date().addingDays(21), status: .inProgress, priority: .medium)
            p.domain = creative
            projects.append(p)
        }
        
        // Piano
        if let piano = domains.first(where: { $0.name == "Piano" }) {
            let p = Project(title: "Learn Clair de Lune", details: "Debussy's masterpiece", deadline: Date().addingDays(60), status: .inProgress, priority: .medium)
            p.domain = piano
            projects.append(p)
        }
        
        return projects
    }
    
    private func createScreenshotHabits(domains: [Domain]) -> [Habit] {
        var habits: [Habit] = []
        
        // Fitness habits with great streaks
        if let fitness = domains.first(where: { $0.name == "Health" }) {
            let workout = Habit(name: "Workout", icon: "figure.run", frequency: .daily, targetCount: 1, durationMinutes: 60)
            workout.domain = fitness
            workout.currentStreak = 47
            workout.bestStreak = 60
            workout.isActive = true
            habits.append(workout)
            
            let steps = Habit(name: "10K Steps", icon: "figure.walk", frequency: .daily, targetCount: 1)
            steps.domain = fitness
            steps.currentStreak = 23
            steps.bestStreak = 45
            steps.isActive = true
            habits.append(steps)
            
            let sleep = Habit(name: "8h Sleep", icon: "bed.double.fill", frequency: .daily, targetCount: 1)
            sleep.domain = fitness
            sleep.currentStreak = 12
            sleep.bestStreak = 30
            sleep.isActive = true
            habits.append(sleep)
        }
        
        // Learning habits
        if let academic = domains.first(where: { $0.name == "Learning" }) {
            let reading = Habit(name: "Read 30min", icon: "book.fill", frequency: .daily, targetCount: 1, durationMinutes: 30)
            reading.domain = academic
            reading.currentStreak = 34
            reading.bestStreak = 50
            reading.isActive = true
            habits.append(reading)
        }
        
        // Piano practice
        if let piano = domains.first(where: { $0.name == "Piano" }) {
            let practice = Habit(name: "Piano", icon: "pianokeys", frequency: .daily, targetCount: 1, durationMinutes: 45)
            practice.domain = piano
            practice.currentStreak = 28
            practice.bestStreak = 42
            practice.isActive = true
            habits.append(practice)
        }
        
        // Mindfulness
        let meditate = Habit(name: "Meditate", icon: "brain.head.profile", frequency: .daily, targetCount: 1, durationMinutes: 10)
        meditate.currentStreak = 15
        meditate.bestStreak = 25
        meditate.isActive = true
        habits.append(meditate)
        
        // Journal
        let journal = Habit(name: "Journal", icon: "pencil.and.scribble", frequency: .daily, targetCount: 1, durationMinutes: 10)
        journal.currentStreak = 21
        journal.bestStreak = 35
        journal.isActive = true
        habits.append(journal)
        
        return habits
    }
    
    private func createScreenshotSkills(domains: [Domain]) -> [Skill] {
        var skills: [Skill] = []
        
        // Career skills
        if let career = domains.first(where: { $0.name == "Career" }) {
            let swift = Skill(name: "Swift", details: "iOS Development")
            swift.domain = career
            swift.currentXP = 3500
            swift.level = 7
            skills.append(swift)
            
            let system = Skill(name: "System Design", details: "Architecture")
            system.domain = career
            system.currentXP = 2100
            system.level = 5
            skills.append(system)
            
            let leadership = Skill(name: "Leadership", details: "Team Management")
            leadership.domain = career
            leadership.currentXP = 1800
            leadership.level = 4
            skills.append(leadership)
        }
        
        // Learning skills
        if let academic = domains.first(where: { $0.name == "Learning" }) {
            let ml = Skill(name: "Machine Learning", details: "AI/ML")
            ml.domain = academic
            ml.currentXP = 1500
            ml.level = 4
            skills.append(ml)
            
            let math = Skill(name: "Statistics", details: "Data Analysis")
            math.domain = academic
            math.currentXP = 900
            math.level = 3
            skills.append(math)
        }
        
        // Piano skills
        if let piano = domains.first(where: { $0.name == "Piano" }) {
            let technique = Skill(name: "Piano Technique", details: "Classical")
            technique.domain = piano
            technique.currentXP = 2200
            technique.level = 5
            skills.append(technique)
            
            let sightRead = Skill(name: "Sight Reading", details: "Sheet Music")
            sightRead.domain = piano
            sightRead.currentXP = 800
            sightRead.level = 3
            skills.append(sightRead)
        }
        
        // Creative skills
        if let creative = domains.first(where: { $0.name == "Creative" }) {
            let photo = Skill(name: "Photography", details: "Composition & Light")
            photo.domain = creative
            photo.currentXP = 1200
            photo.level = 4
            skills.append(photo)
        }
        
        return skills
    }
    
    private func createScreenshotTasks(projects: [Project], domains: [Domain]) -> [ProjectTask] {
        var tasks: [ProjectTask] = []
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Morning routine block
        let morningRoutine = ProjectTask(title: "Morning Routine", priority: .medium, contextTag: .deepWork, estimatedMinutes: 30, scheduledDate: today)
        morningRoutine.scheduledStartTime = calendar.date(bySettingHour: 6, minute: 30, second: 0, of: today)
        morningRoutine.scheduledEndTime = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: today)
        morningRoutine.isCompleted = true
        morningRoutine.completedAt = morningRoutine.scheduledEndTime
        tasks.append(morningRoutine)
        
        // Workout
        let workout = ProjectTask(title: "Morning Run - 5K", priority: .high, contextTag: .deepWork, estimatedMinutes: 45, scheduledDate: today)
        workout.scheduledStartTime = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: today)
        workout.scheduledEndTime = calendar.date(bySettingHour: 7, minute: 45, second: 0, of: today)
        workout.isCompleted = true
        workout.completedAt = workout.scheduledEndTime
        if let p = projects.first(where: { $0.title.contains("Marathon") }) { workout.project = p }
        tasks.append(workout)
        
        // Deep work block 1
        if let p = projects.first(where: { $0.title.contains("AI Assistant") }) {
            let deep1 = ProjectTask(title: "Code Review: AI Model Integration", priority: .high, contextTag: .deepWork, estimatedMinutes: 90, scheduledDate: today)
            deep1.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: today)
            deep1.scheduledEndTime = calendar.date(bySettingHour: 10, minute: 30, second: 0, of: today)
            deep1.project = p
            tasks.append(deep1)
        }
        
        // Standup
        let standup = ProjectTask(title: "Team Standup", priority: .medium, contextTag: .meeting, estimatedMinutes: 15, scheduledDate: today)
        standup.scheduledStartTime = calendar.date(bySettingHour: 10, minute: 30, second: 0, of: today)
        standup.scheduledEndTime = calendar.date(bySettingHour: 10, minute: 45, second: 0, of: today)
        tasks.append(standup)
        
        // Deep work block 2
        if let p = projects.first(where: { $0.title.contains("AI Assistant") }) {
            let deep2 = ProjectTask(title: "Implement Search Ranking Algorithm", priority: .high, contextTag: .deepWork, estimatedMinutes: 120, scheduledDate: today)
            deep2.scheduledStartTime = calendar.date(bySettingHour: 11, minute: 0, second: 0, of: today)
            deep2.scheduledEndTime = calendar.date(bySettingHour: 13, minute: 0, second: 0, of: today)
            deep2.project = p
            tasks.append(deep2)
        }
        
        // Lunch
        let lunch = ProjectTask(title: "Lunch Break", priority: .low, contextTag: .errand, estimatedMinutes: 60, scheduledDate: today)
        lunch.scheduledStartTime = calendar.date(bySettingHour: 13, minute: 0, second: 0, of: today)
        lunch.scheduledEndTime = calendar.date(bySettingHour: 14, minute: 0, second: 0, of: today)
        tasks.append(lunch)
        
        // Learning block
        if let p = projects.first(where: { $0.title.contains("Machine Learning") }) {
            let learn = ProjectTask(title: "ML Course: Neural Networks", priority: .medium, contextTag: .deepWork, estimatedMinutes: 60, scheduledDate: today)
            learn.scheduledStartTime = calendar.date(bySettingHour: 14, minute: 0, second: 0, of: today)
            learn.scheduledEndTime = calendar.date(bySettingHour: 15, minute: 0, second: 0, of: today)
            learn.project = p
            tasks.append(learn)
        }
        
        // 1:1 Meeting
        let oneOnOne = ProjectTask(title: "1:1 with Manager", priority: .medium, contextTag: .meeting, estimatedMinutes: 30, scheduledDate: today)
        oneOnOne.scheduledStartTime = calendar.date(bySettingHour: 15, minute: 0, second: 0, of: today)
        oneOnOne.scheduledEndTime = calendar.date(bySettingHour: 15, minute: 30, second: 0, of: today)
        tasks.append(oneOnOne)
        
        // Admin block
        let admin = ProjectTask(title: "Email & Slack Catch-up", priority: .low, contextTag: .shallow, estimatedMinutes: 30, scheduledDate: today)
        admin.scheduledStartTime = calendar.date(bySettingHour: 15, minute: 30, second: 0, of: today)
        admin.scheduledEndTime = calendar.date(bySettingHour: 16, minute: 0, second: 0, of: today)
        tasks.append(admin)
        
        // Deep work block 3
        if let p = projects.first(where: { $0.title.contains("AI Assistant") }) {
            let deep3 = ProjectTask(title: "Write Unit Tests for Search", priority: .medium, contextTag: .deepWork, estimatedMinutes: 60, scheduledDate: today)
            deep3.scheduledStartTime = calendar.date(bySettingHour: 16, minute: 0, second: 0, of: today)
            deep3.scheduledEndTime = calendar.date(bySettingHour: 17, minute: 0, second: 0, of: today)
            deep3.project = p
            tasks.append(deep3)
        }
        
        // Piano practice
        if let p = projects.first(where: { $0.title.contains("Clair de Lune") }) {
            let piano = ProjectTask(title: "Piano: Clair de Lune", priority: .medium, contextTag: .deepWork, estimatedMinutes: 45, scheduledDate: today)
            piano.scheduledStartTime = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: today)
            piano.scheduledEndTime = calendar.date(bySettingHour: 18, minute: 45, second: 0, of: today)
            piano.project = p
            tasks.append(piano)
        }
        
        // Evening reading
        let reading = ProjectTask(title: "Read: Atomic Habits", priority: .low, contextTag: .deepWork, estimatedMinutes: 30, scheduledDate: today)
        reading.scheduledStartTime = calendar.date(bySettingHour: 21, minute: 0, second: 0, of: today)
        reading.scheduledEndTime = calendar.date(bySettingHour: 21, minute: 30, second: 0, of: today)
        tasks.append(reading)
        
        // Some unscheduled tasks in backlog
        let backlog1 = ProjectTask(title: "Review pull requests", priority: .medium, contextTag: .shallow, estimatedMinutes: 30)
        if let p = projects.first(where: { $0.title.contains("AI Assistant") }) { backlog1.project = p }
        tasks.append(backlog1)
        
        let backlog2 = ProjectTask(title: "Plan weekend photo walk", priority: .low, contextTag: .errand, estimatedMinutes: 15)
        if let p = projects.first(where: { $0.title.contains("Photo Essay") }) { backlog2.project = p }
        tasks.append(backlog2)
        
        let backlog3 = ProjectTask(title: "Schedule dentist appointment", priority: .low, contextTag: .errand, estimatedMinutes: 10)
        tasks.append(backlog3)
        
        return tasks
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

// MARK: - Date Helper

private extension Date {
    func addingDays(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }
}

