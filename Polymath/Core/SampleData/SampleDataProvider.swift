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
        // Use the same beautiful data for both standard and screenshot modes
        try populateScreenshotData(context: context)
    }
    
    // MARK: - Screenshot Mode Data
    // Creates visually appealing data optimized for App Store screenshots
    
    func populateScreenshotData(context: ModelContext) throws {
        DebugLog.log("📸 Creating beautiful sample data...")
        
        // Vision - inspiring and actionable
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
        
        // Tasks spread nicely throughout the day
        let tasks = createScreenshotTasks(projects: projects, domains: domains)
        tasks.forEach { context.insert($0) }
        
        try context.save()
        DebugLog.log("📸 Screenshot data created successfully!")
    }
    
    private func createScreenshotDomains(vision: Vision) -> [Domain] {
        // Career - Tech Leadership
        let career = Domain(name: "Career", type: .career, successMetric: "Impact Score")
        career.vision = vision
        career.currentValue = 82
        career.targetValue = 100
        career.sortOrder = 0
        
        // Fitness - Athletic Performance
        let fitness = Domain(name: "Fitness", type: .fitness, successMetric: "Wellness Score")
        fitness.vision = vision
        fitness.currentValue = 88
        fitness.targetValue = 100
        fitness.sortOrder = 1
        
        // Academic - Computer Science
        let academic = Domain(name: "OMSCS", type: .academic, successMetric: "Courses Complete")
        academic.vision = vision
        academic.currentValue = 7
        academic.targetValue = 10
        academic.sortOrder = 2
        
        // Creative - Filmmaking
        let creative = Domain(name: "Filmmaking", type: .creative, successMetric: "Projects Shipped")
        creative.vision = vision
        creative.currentValue = 5
        creative.targetValue = 8
        creative.sortOrder = 3
        
        // Mastery - Piano Performance
        let mastery = Domain(name: "Piano", type: .mastery, successMetric: "Pieces Mastered")
        mastery.vision = vision
        mastery.currentValue = 15
        mastery.targetValue = 25
        mastery.sortOrder = 4
        
        // Mindfulness - Mental Wellness (using custom type)
        let mindfulness = Domain(name: "Mindfulness", type: .custom, successMetric: "Practice Days")
        mindfulness.vision = vision
        mindfulness.currentValue = 180
        mindfulness.targetValue = 365
        mindfulness.sortOrder = 5
        mindfulness.icon = "brain.head.profile"
        
        return [career, fitness, academic, creative, mastery, mindfulness]
    }
    
    private func createScreenshotProjects(domains: [Domain]) -> [Project] {
        var projects: [Project] = []
        
        // Career Projects
        if let career = domains.first(where: { $0.name == "Career" }) {
            // Active project 1
            let p1 = Project(title: "Launch AI Assistant Feature", details: "Ship the new AI-powered search and recommendations", deadline: Date().addingDays(14), status: .inProgress, priority: .critical)
            p1.domain = career
            p1.isInActiveStack = true
            p1.phase = .production
            projects.append(p1)
            
            // Active project 2
            let p2 = Project(title: "Q1 Team Planning", details: "Set OKRs and roadmap for Q1", deadline: Date().addingDays(7), status: .inProgress, priority: .high)
            p2.domain = career
            p2.isInActiveStack = true
            p2.phase = .ideation
            projects.append(p2)
            
            // Completed project
            let p3 = Project(title: "Performance Review System", details: "New 360 feedback system", deadline: Date().addingDays(-5), status: .completed, priority: .medium)
            p3.domain = career
            p3.completedAt = Date().addingDays(-5)
            projects.append(p3)
            
            // Backlog project
            let p4 = Project(title: "API Documentation Overhaul", details: "Modernize API docs", deadline: Date().addingDays(60), status: .planning, priority: .low)
            p4.domain = career
            projects.append(p4)
        }
        
        // Fitness Projects
        if let fitness = domains.first(where: { $0.name == "Fitness" }) {
            let p1 = Project(title: "Half Marathon Training", details: "16-week training program", deadline: Date().addingDays(90), status: .inProgress, priority: .high)
            p1.domain = fitness
            p1.isInActiveStack = true
            p1.phase = .production
            projects.append(p1)
            
            let p2 = Project(title: "Strength Program: Intermediate", details: "Progress to 1.5x bodyweight bench", deadline: Date().addingDays(120), status: .inProgress, priority: .medium)
            p2.domain = fitness
            projects.append(p2)
            
            let p3 = Project(title: "Body Recomposition Phase 1", details: "Cut to 12% body fat", deadline: Date().addingDays(-10), status: .completed, priority: .medium)
            p3.domain = fitness
            p3.completedAt = Date().addingDays(-10)
            projects.append(p3)
        }
        
        // Academic Projects
        if let academic = domains.first(where: { $0.name == "OMSCS" }) {
            let p1 = Project(title: "CS6400: Database Systems", details: "Full-stack app with PostgreSQL", deadline: Date().addingDays(21), status: .inProgress, priority: .critical)
            p1.domain = academic
            p1.isInActiveStack = true
            p1.phase = .production
            projects.append(p1)
            
            let p2 = Project(title: "ML4T: Machine Learning for Trading", details: "Algorithmic trading strategies", deadline: Date().addingDays(45), status: .inProgress, priority: .high)
            p2.domain = academic
            p2.phase = .ideation
            projects.append(p2)
            
            let p3 = Project(title: "Graduate Algorithms", details: "Advanced algorithms course", deadline: Date().addingDays(-30), status: .completed, priority: .high)
            p3.domain = academic
            p3.completedAt = Date().addingDays(-30)
            projects.append(p3)
        }
        
        // Creative Projects
        if let creative = domains.first(where: { $0.name == "Filmmaking" }) {
            let p1 = Project(title: "Short Film: 'Echoes'", details: "5-minute psychological thriller", deadline: Date().addingDays(35), status: .inProgress, priority: .high)
            p1.domain = creative
            p1.isInActiveStack = true
            p1.phase = .production
            projects.append(p1)
            
            let p2 = Project(title: "Documentary: Local Artists", details: "15-minute documentary series", deadline: Date().addingDays(90), status: .inProgress, priority: .medium)
            p2.domain = creative
            p2.phase = .preProduction
            projects.append(p2)
            
            let p3 = Project(title: "Music Video: 'Neon Dreams'", details: "Cinematic music video", deadline: Date().addingDays(-15), status: .completed, priority: .medium)
            p3.domain = creative
            p3.completedAt = Date().addingDays(-15)
            projects.append(p3)
        }
        
        // Piano Projects
        if let piano = domains.first(where: { $0.name == "Piano" }) {
            let p1 = Project(title: "Master Clair de Lune", details: "Debussy's iconic piece", deadline: Date().addingDays(50), status: .inProgress, priority: .high)
            p1.domain = piano
            p1.isInActiveStack = true
            projects.append(p1)
            
            let p2 = Project(title: "Chopin Nocturnes (Op. 9)", details: "All three nocturnes", deadline: Date().addingDays(120), status: .inProgress, priority: .medium)
            p2.domain = piano
            projects.append(p2)
            
            let p3 = Project(title: "Bach Prelude in C", details: "Well-Tempered Clavier", deadline: Date().addingDays(-20), status: .completed, priority: .medium)
            p3.domain = piano
            p3.completedAt = Date().addingDays(-20)
            projects.append(p3)
        }
        
        // Mindfulness Projects
        if let health = domains.first(where: { $0.name == "Mindfulness" }) {
            let p1 = Project(title: "Meditation: 100 Days", details: "Daily meditation challenge", deadline: Date().addingDays(60), status: .inProgress, priority: .medium)
            p1.domain = health
            projects.append(p1)
            
            let p2 = Project(title: "Vipassana Retreat", details: "10-day silent retreat", deadline: Date().addingDays(180), status: .planning, priority: .low)
            p2.domain = health
            projects.append(p2)
        }
        
        return projects
    }
    
    private func createScreenshotHabits(domains: [Domain]) -> [Habit] {
        var habits: [Habit] = []
        
        // Fitness habits - impressive streaks
        if let fitness = domains.first(where: { $0.name == "Fitness" }) {
            let gym = Habit(name: "Gym", icon: "figure.strengthtraining.traditional", frequency: .daily, targetCount: 1, durationMinutes: 75)
            gym.domain = fitness
            gym.currentStreak = 52
            gym.bestStreak = 65
            gym.isActive = true
            habits.append(gym)
            
            let steps = Habit(name: "10K Steps", icon: "figure.walk", frequency: .daily, targetCount: 1)
            steps.domain = fitness
            steps.currentStreak = 38
            steps.bestStreak = 55
            steps.isActive = true
            habits.append(steps)
            
            let run = Habit(name: "Morning Run", icon: "figure.run", frequency: .daily, targetCount: 1, durationMinutes: 30)
            run.domain = fitness
            run.currentStreak = 25
            run.bestStreak = 40
            run.isActive = true
            habits.append(run)
            
            let stretch = Habit(name: "Stretching", icon: "figure.flexibility", frequency: .daily, targetCount: 1, durationMinutes: 15)
            stretch.domain = fitness
            stretch.currentStreak = 18
            stretch.bestStreak = 30
            stretch.isActive = true
            habits.append(stretch)
        }
        
        // Academic habits
        if let academic = domains.first(where: { $0.name == "OMSCS" }) {
            let study = Habit(name: "Study Session", icon: "book.fill", frequency: .daily, targetCount: 1, durationMinutes: 90)
            study.domain = academic
            study.currentStreak = 42
            study.bestStreak = 58
            study.isActive = true
            habits.append(study)
            
            let reading = Habit(name: "Read Papers", icon: "doc.text.fill", frequency: .daily, targetCount: 1, durationMinutes: 30)
            reading.domain = academic
            reading.currentStreak = 31
            reading.bestStreak = 45
            reading.isActive = true
            habits.append(reading)
        }
        
        // Creative habits
        if let creative = domains.first(where: { $0.name == "Filmmaking" }) {
            let film = Habit(name: "Film Work", icon: "video.fill", frequency: .daily, targetCount: 1, durationMinutes: 60)
            film.domain = creative
            film.currentStreak = 22
            film.bestStreak = 35
            film.isActive = true
            habits.append(film)
            
            let sketch = Habit(name: "Storyboarding", icon: "pencil.and.scribble", frequency: .daily, targetCount: 1, durationMinutes: 20)
            sketch.domain = creative
            sketch.currentStreak = 15
            sketch.bestStreak = 28
            sketch.isActive = true
            habits.append(sketch)
        }
        
        // Piano practice
        if let piano = domains.first(where: { $0.name == "Piano" }) {
            let practice = Habit(name: "Piano Practice", icon: "pianokeys", frequency: .daily, targetCount: 1, durationMinutes: 60)
            practice.domain = piano
            practice.currentStreak = 35
            practice.bestStreak = 50
            practice.isActive = true
            habits.append(practice)
            
            let theory = Habit(name: "Music Theory", icon: "music.note", frequency: .daily, targetCount: 1, durationMinutes: 20)
            theory.domain = piano
            theory.currentStreak = 12
            theory.bestStreak = 25
            theory.isActive = true
            habits.append(theory)
        }
        
        // Career habits
        if let career = domains.first(where: { $0.name == "Career" }) {
            let code = Habit(name: "Code Review", icon: "chevron.left.forwardslash.chevron.right", frequency: .daily, targetCount: 1, durationMinutes: 30)
            code.domain = career
            code.currentStreak = 28
            code.bestStreak = 45
            code.isActive = true
            habits.append(code)
            
            let learning = Habit(name: "Tech Learning", icon: "brain.head.profile", frequency: .daily, targetCount: 1, durationMinutes: 30)
            learning.domain = career
            learning.currentStreak = 19
            learning.bestStreak = 32
            learning.isActive = true
            habits.append(learning)
        }
        
        // Mindfulness habits
        if let health = domains.first(where: { $0.name == "Mindfulness" }) {
            let meditate = Habit(name: "Meditation", icon: "figure.mind.and.body", frequency: .daily, targetCount: 1, durationMinutes: 20)
            meditate.domain = health
            meditate.currentStreak = 45
            meditate.bestStreak = 60
            meditate.isActive = true
            habits.append(meditate)
            
            let journal = Habit(name: "Gratitude Journal", icon: "heart.text.square.fill", frequency: .daily, targetCount: 1, durationMinutes: 10)
            journal.domain = health
            journal.currentStreak = 33
            journal.bestStreak = 48
            journal.isActive = true
            habits.append(journal)
            
            let breathwork = Habit(name: "Breathwork", icon: "wind", frequency: .daily, targetCount: 1, durationMinutes: 5)
            breathwork.domain = health
            breathwork.currentStreak = 20
            breathwork.bestStreak = 35
            breathwork.isActive = true
            habits.append(breathwork)
        }
        
        return habits
    }
    
    
    private func createScreenshotTasks(projects: [Project], domains: [Domain]) -> [ProjectTask] {
        var tasks: [ProjectTask] = []
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        // Morning routine block (completed)
        let morningRoutine = ProjectTask(title: "Morning Routine & Meditation", priority: .high, contextTag: .deepWork, estimatedMinutes: 45, scheduledDate: today)
        morningRoutine.scheduledStartTime = calendar.date(bySettingHour: 6, minute: 0, second: 0, of: today)
        morningRoutine.scheduledEndTime = calendar.date(bySettingHour: 6, minute: 45, second: 0, of: today)
        morningRoutine.isCompleted = true
        morningRoutine.completedAt = morningRoutine.scheduledEndTime
        if let health = domains.first(where: { $0.name == "Mindfulness" }) {
            morningRoutine.domain = health
        }
        tasks.append(morningRoutine)
        
        // Morning workout (completed)
        let workout = ProjectTask(title: "Morning Run - 5K", priority: .high, contextTag: .deepWork, estimatedMinutes: 35, scheduledDate: today)
        workout.scheduledStartTime = calendar.date(bySettingHour: 6, minute: 45, second: 0, of: today)
        workout.scheduledEndTime = calendar.date(bySettingHour: 7, minute: 20, second: 0, of: today)
        workout.isCompleted = true
        workout.completedAt = workout.scheduledEndTime
        if let p = projects.first(where: { $0.title.contains("Half Marathon") }) { workout.project = p }
        tasks.append(workout)
        
        // Breakfast & prep (completed)
        let breakfast = ProjectTask(title: "Breakfast & Prep", priority: .low, contextTag: .errand, estimatedMinutes: 30, scheduledDate: today)
        breakfast.scheduledStartTime = calendar.date(bySettingHour: 7, minute: 20, second: 0, of: today)
        breakfast.scheduledEndTime = calendar.date(bySettingHour: 7, minute: 50, second: 0, of: today)
        breakfast.isCompleted = true
        breakfast.completedAt = breakfast.scheduledEndTime
        tasks.append(breakfast)
        
        // Study session (completed)
        let studyMorning = ProjectTask(title: "CS6400: SQL Optimization", priority: .critical, contextTag: .deepWork, estimatedMinutes: 90, scheduledDate: today)
        studyMorning.scheduledStartTime = calendar.date(bySettingHour: 8, minute: 0, second: 0, of: today)
        studyMorning.scheduledEndTime = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: today)
        studyMorning.isCompleted = true
        studyMorning.completedAt = studyMorning.scheduledEndTime
        if let p = projects.first(where: { $0.title.contains("CS6400") }) { studyMorning.project = p }
        tasks.append(studyMorning)
        
        // Team standup (completed)
        let standup = ProjectTask(title: "Team Standup", priority: .medium, contextTag: .meeting, estimatedMinutes: 15, scheduledDate: today)
        standup.scheduledStartTime = calendar.date(bySettingHour: 9, minute: 30, second: 0, of: today)
        standup.scheduledEndTime = calendar.date(bySettingHour: 9, minute: 45, second: 0, of: today)
        standup.isCompleted = true
        standup.completedAt = standup.scheduledEndTime
        if let career = domains.first(where: { $0.name == "Career" }) {
            standup.domain = career
        }
        tasks.append(standup)
        
        // Deep work block 1 (completed)
        if let p = projects.first(where: { $0.title.contains("AI Assistant") }) {
            let deep1 = ProjectTask(title: "Code Review: AI Model Integration", priority: .critical, contextTag: .deepWork, estimatedMinutes: 120, scheduledDate: today)
            deep1.scheduledStartTime = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: today)
            deep1.scheduledEndTime = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: today)
            deep1.project = p
            deep1.isCompleted = true
            deep1.completedAt = deep1.scheduledEndTime
            tasks.append(deep1)
        }
        
        // Lunch break (completed)
        let lunch = ProjectTask(title: "Lunch & Walk", priority: .low, contextTag: .errand, estimatedMinutes: 45, scheduledDate: today)
        lunch.scheduledStartTime = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: today)
        lunch.scheduledEndTime = calendar.date(bySettingHour: 12, minute: 45, second: 0, of: today)
        lunch.isCompleted = true
        lunch.completedAt = lunch.scheduledEndTime
        tasks.append(lunch)
        
        // Deep work block 2 (in progress - current time)
        if let p = projects.first(where: { $0.title.contains("AI Assistant") }) {
            let deep2 = ProjectTask(title: "Implement Search Ranking Algorithm", priority: .critical, contextTag: .deepWork, estimatedMinutes: 120, scheduledDate: today)
            deep2.scheduledStartTime = calendar.date(bySettingHour: 13, minute: 0, second: 0, of: today)
            deep2.scheduledEndTime = calendar.date(bySettingHour: 15, minute: 0, second: 0, of: today)
            deep2.project = p
            tasks.append(deep2)
        }
        
        // 1:1 meeting (upcoming)
        let oneOnOne = ProjectTask(title: "1:1 with Manager", priority: .high, contextTag: .meeting, estimatedMinutes: 30, scheduledDate: today)
        oneOnOne.scheduledStartTime = calendar.date(bySettingHour: 15, minute: 0, second: 0, of: today)
        oneOnOne.scheduledEndTime = calendar.date(bySettingHour: 15, minute: 30, second: 0, of: today)
        if let career = domains.first(where: { $0.name == "Career" }) {
            oneOnOne.domain = career
        }
        tasks.append(oneOnOne)
        
        // Admin work (upcoming)
        let admin = ProjectTask(title: "Email & Slack Catch-up", priority: .low, contextTag: .shallow, estimatedMinutes: 30, scheduledDate: today)
        admin.scheduledStartTime = calendar.date(bySettingHour: 15, minute: 30, second: 0, of: today)
        admin.scheduledEndTime = calendar.date(bySettingHour: 16, minute: 0, second: 0, of: today)
        tasks.append(admin)
        
        // ML study session (upcoming)
        if let p = projects.first(where: { $0.title.contains("ML4T") }) {
            let mlStudy = ProjectTask(title: "ML4T: Trading Strategies", priority: .high, contextTag: .deepWork, estimatedMinutes: 90, scheduledDate: today)
            mlStudy.scheduledStartTime = calendar.date(bySettingHour: 16, minute: 0, second: 0, of: today)
            mlStudy.scheduledEndTime = calendar.date(bySettingHour: 17, minute: 30, second: 0, of: today)
            mlStudy.project = p
            tasks.append(mlStudy)
        }
        
        // Gym session (upcoming)
        if let p = projects.first(where: { $0.title.contains("Strength") }) {
            let gym = ProjectTask(title: "Gym: Push Day - Chest & Shoulders", priority: .high, contextTag: .deepWork, estimatedMinutes: 75, scheduledDate: today)
            gym.scheduledStartTime = calendar.date(bySettingHour: 17, minute: 30, second: 0, of: today)
            gym.scheduledEndTime = calendar.date(bySettingHour: 18, minute: 45, second: 0, of: today)
            gym.project = p
            tasks.append(gym)
        }
        
        // Dinner prep (upcoming)
        let dinner = ProjectTask(title: "Dinner & Unwind", priority: .low, contextTag: .errand, estimatedMinutes: 45, scheduledDate: today)
        dinner.scheduledStartTime = calendar.date(bySettingHour: 19, minute: 0, second: 0, of: today)
        dinner.scheduledEndTime = calendar.date(bySettingHour: 19, minute: 45, second: 0, of: today)
        tasks.append(dinner)
        
        // Piano practice (upcoming)
        if let p = projects.first(where: { $0.title.contains("Clair de Lune") }) {
            let piano = ProjectTask(title: "Piano: Clair de Lune - Practice", priority: .high, contextTag: .deepWork, estimatedMinutes: 60, scheduledDate: today)
            piano.scheduledStartTime = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: today)
            piano.scheduledEndTime = calendar.date(bySettingHour: 21, minute: 0, second: 0, of: today)
            piano.project = p
            tasks.append(piano)
        }
        
        // Film editing (upcoming)
        if let p = projects.first(where: { $0.title.contains("Echoes") }) {
            let film = ProjectTask(title: "Edit Scene 3: Dream Sequence", priority: .high, contextTag: .deepWork, estimatedMinutes: 90, scheduledDate: today)
            film.scheduledStartTime = calendar.date(bySettingHour: 21, minute: 0, second: 0, of: today)
            film.scheduledEndTime = calendar.date(bySettingHour: 22, minute: 30, second: 0, of: today)
            film.project = p
            tasks.append(film)
        }
        
        // Evening wind down (upcoming)
        let reading = ProjectTask(title: "Read & Journal", priority: .medium, contextTag: .deepWork, estimatedMinutes: 30, scheduledDate: today)
        reading.scheduledStartTime = calendar.date(bySettingHour: 22, minute: 30, second: 0, of: today)
        reading.scheduledEndTime = calendar.date(bySettingHour: 23, minute: 0, second: 0, of: today)
        if let health = domains.first(where: { $0.name == "Mindfulness" }) {
            reading.domain = health
        }
        tasks.append(reading)
        
        // Unscheduled backlog tasks - varied priorities
        let backlog1 = ProjectTask(title: "Review team pull requests", priority: .medium, contextTag: .shallow, estimatedMinutes: 45)
        if let p = projects.first(where: { $0.title.contains("AI Assistant") }) { backlog1.project = p }
        tasks.append(backlog1)
        
        let backlog2 = ProjectTask(title: "Write unit tests for new API", priority: .high, contextTag: .deepWork, estimatedMinutes: 90)
        if let p = projects.first(where: { $0.title.contains("AI Assistant") }) { backlog2.project = p }
        tasks.append(backlog2)
        
        let backlog3 = ProjectTask(title: "Research camera settings for night scenes", priority: .medium, contextTag: .shallow, estimatedMinutes: 30)
        if let p = projects.first(where: { $0.title.contains("Echoes") }) { backlog3.project = p }
        tasks.append(backlog3)
        
        let backlog4 = ProjectTask(title: "Practice difficult passage (bars 25-40)", priority: .medium, contextTag: .deepWork, estimatedMinutes: 30)
        if let p = projects.first(where: { $0.title.contains("Clair de Lune") }) { backlog4.project = p }
        tasks.append(backlog4)
        
        let backlog5 = ProjectTask(title: "Database schema design review", priority: .critical, contextTag: .deepWork, estimatedMinutes: 60)
        if let p = projects.first(where: { $0.title.contains("CS6400") }) { backlog5.project = p }
        tasks.append(backlog5)
        
        let backlog6 = ProjectTask(title: "Plan next week's training runs", priority: .low, contextTag: .shallow, estimatedMinutes: 20)
        if let p = projects.first(where: { $0.title.contains("Half Marathon") }) { backlog6.project = p }
        tasks.append(backlog6)
        
        let backlog7 = ProjectTask(title: "Order new running shoes", priority: .low, contextTag: .errand, estimatedMinutes: 15)
        tasks.append(backlog7)
        
        let backlog8 = ProjectTask(title: "Schedule Q1 planning meeting", priority: .medium, contextTag: .meeting, estimatedMinutes: 10)
        if let p = projects.first(where: { $0.title.contains("Q1 Team") }) { backlog8.project = p }
        tasks.append(backlog8)
        
        let backlog9 = ProjectTask(title: "Read ML paper: Attention mechanisms", priority: .medium, contextTag: .deepWork, estimatedMinutes: 60)
        if let p = projects.first(where: { $0.title.contains("ML4T") }) { backlog9.project = p }
        tasks.append(backlog9)
        
        let backlog10 = ProjectTask(title: "Color grade Scene 1 & 2", priority: .high, contextTag: .deepWork, estimatedMinutes: 120)
        if let p = projects.first(where: { $0.title.contains("Echoes") }) { backlog10.project = p }
        tasks.append(backlog10)
        
        return tasks
    }
    
    
    // MARK: - Habit Completions
    
    private func createHabitCompletions(habits: [Habit]) -> [HabitCompletion] {
        var completions: [HabitCompletion] = []
        let calendar = Calendar.current
        
        for habit in habits {
            // Initialize completions array if nil (required for bidirectional relationship)
            if habit.completions == nil {
                habit.completions = []
            }
            
            // Create completions for the current streak
            for dayOffset in 0..<habit.currentStreak {
                let date = calendar.date(byAdding: .day, value: -dayOffset, to: Date())!
                let completion = HabitCompletion(
                    completedAt: date,
                    durationMinutes: habit.durationMinutes
                )
                // Set both sides of the relationship explicitly
                completion.habit = habit
                habit.completions?.append(completion)
                completions.append(completion)
            }
        }
        
        return completions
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
