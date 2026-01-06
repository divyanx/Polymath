import SwiftUI
import SwiftData
import Combine

// MARK: - XP Manager
/// Manages experience points, leveling, and gamification mechanics

@MainActor
class XPManager: ObservableObject {
    static let shared = XPManager()
    
    @Published var showLevelUpAnimation = false
    @Published var levelUpInfo: LevelUpInfo?
    @Published var recentXPGain: XPGainInfo?
    
    private var modelContext: ModelContext?
    
    // MARK: - XP Constants
    
    struct XPRewards {
        static let taskComplete = 10
        static let taskCompleteHigh = 20
        static let taskCompleteCritical = 30
        static let deepWorkBonus = 5 // Per 30 minutes
        static let habitComplete = 15
        static let habitStreak3 = 25
        static let habitStreak7 = 50
        static let habitStreak30 = 100
        static let projectComplete = 100
        static let skillPractice = 5
        static let dailyGoalMet = 50
        static let weeklyGoalMet = 150
    }
    
    // MARK: - Level Thresholds
    
    static let levelThresholds: [Int] = {
        var thresholds = [0]
        for level in 1...100 {
            // XP required increases with level: 100, 250, 450, 700, 1000...
            let xpNeeded = 100 * level + 50 * (level - 1) * level / 2
            thresholds.append(xpNeeded)
        }
        return thresholds
    }()
    
    // MARK: - Initialization
    
    func configure(with context: ModelContext) {
        self.modelContext = context
    }
    
    // MARK: - XP Calculation
    
    /// Calculate level from total XP
    static func levelFromXP(_ xp: Int) -> Int {
        for (level, threshold) in levelThresholds.enumerated().reversed() {
            if xp >= threshold {
                return level
            }
        }
        return 1
    }
    
    /// XP needed for next level
    static func xpForNextLevel(currentXP: Int) -> Int {
        let currentLevel = levelFromXP(currentXP)
        if currentLevel < levelThresholds.count - 1 {
            return levelThresholds[currentLevel + 1] - currentXP
        }
        return 0
    }
    
    /// Progress percentage to next level
    static func levelProgress(currentXP: Int) -> Double {
        let currentLevel = levelFromXP(currentXP)
        if currentLevel >= levelThresholds.count - 1 { return 1.0 }
        
        let currentLevelXP = levelThresholds[currentLevel]
        let nextLevelXP = levelThresholds[currentLevel + 1]
        let xpInLevel = currentXP - currentLevelXP
        let xpNeeded = nextLevelXP - currentLevelXP
        
        return Double(xpInLevel) / Double(xpNeeded)
    }
    
    // MARK: - Award XP
    
    /// Award XP when completing a task
    func awardXPForTask(_ task: ProjectTask) {
        guard let context = modelContext else { return }
        
        var xpAmount = XPRewards.taskComplete
        
        // Priority bonuses
        switch task.priority {
        case .high:
            xpAmount = XPRewards.taskCompleteHigh
        case .critical:
            xpAmount = XPRewards.taskCompleteCritical
        default:
            break
        }
        
        // Deep work bonus
        if task.contextTag == .deepWork, let minutes = task.estimatedMinutes {
            xpAmount += (minutes / 30) * XPRewards.deepWorkBonus
        }
        
        // Award to associated skill or domain
        if let skill = task.project?.domain?.skills.first {
            awardXPToSkill(skill, amount: xpAmount)
        } else if let domain = task.project?.domain {
            awardXPToDomain(domain, amount: xpAmount)
        }
        
        showXPGain(amount: xpAmount, reason: "Task Completed")
    }
    
    /// Award XP when completing a habit
    func awardXPForHabit(_ habit: Habit) {
        guard let context = modelContext else { return }
        
        var xpAmount = XPRewards.habitComplete
        
        // Streak bonuses
        if habit.currentStreak >= 30 {
            xpAmount += XPRewards.habitStreak30
        } else if habit.currentStreak >= 7 {
            xpAmount += XPRewards.habitStreak7
        } else if habit.currentStreak >= 3 {
            xpAmount += XPRewards.habitStreak3
        }
        
        // Award to associated domain
        if let domain = habit.domain {
            awardXPToDomain(domain, amount: xpAmount)
        }
        
        // Award to associated skill
        if let skill = habit.domain?.skills.first {
            awardXPToSkill(skill, amount: xpAmount)
        }
        
        let reason = habit.currentStreak > 1 ? "Habit + \(habit.currentStreak) day streak!" : "Habit Completed"
        showXPGain(amount: xpAmount, reason: reason)
    }
    
    /// Award XP when completing a project
    func awardXPForProject(_ project: Project) {
        let xpAmount = XPRewards.projectComplete
        
        if let domain = project.domain {
            awardXPToDomain(domain, amount: xpAmount)
        }
        
        showXPGain(amount: xpAmount, reason: "Project Completed! 🎉")
    }
    
    // MARK: - Award to Entities
    
    private func awardXPToSkill(_ skill: Skill, amount: Int) {
        let previousLevel = skill.level
        skill.addXP(amount)
        
        if skill.level > previousLevel {
            triggerLevelUp(
                entityName: skill.name,
                newLevel: skill.level,
                type: .skill
            )
        }
        
        try? modelContext?.save()
    }
    
    private func awardXPToDomain(_ domain: Domain, amount: Int) {
        // Award to all skills in the domain proportionally
        let skills = domain.skills
        guard !skills.isEmpty else { return }
        
        let xpPerSkill = max(1, amount / skills.count)
        for skill in skills {
            let previousLevel = skill.level
            skill.addXP(xpPerSkill)
            
            if skill.level > previousLevel {
                triggerLevelUp(
                    entityName: skill.name,
                    newLevel: skill.level,
                    type: .skill
                )
            }
        }
        
        try? modelContext?.save()
    }
    
    // MARK: - Level Up Animation
    
    private func triggerLevelUp(entityName: String, newLevel: Int, type: LevelUpType) {
        levelUpInfo = LevelUpInfo(
            entityName: entityName,
            newLevel: newLevel,
            type: type
        )
        
        // Play level up feedback
        FeedbackManager.shared.levelUp()
        
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
            showLevelUpAnimation = true
        }
        
        // Auto-dismiss after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            withAnimation {
                self.showLevelUpAnimation = false
            }
        }
    }
    
    private func showXPGain(amount: Int, reason: String) {
        recentXPGain = XPGainInfo(amount: amount, reason: reason)
        
        // Play XP gain feedback
        FeedbackManager.shared.xpGained()
        
        // Auto-dismiss after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                self.recentXPGain = nil
            }
        }
    }
}

// MARK: - Supporting Types

struct LevelUpInfo: Identifiable {
    let id = UUID()
    let entityName: String
    let newLevel: Int
    let type: LevelUpType
}

enum LevelUpType {
    case skill
    case domain
    case overall
    
    var icon: String {
        switch self {
        case .skill: return "star.fill"
        case .domain: return "folder.fill"
        case .overall: return "crown.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .skill: return .purple
        case .domain: return .blue
        case .overall: return .orange
        }
    }
}

struct XPGainInfo: Identifiable {
    let id = UUID()
    let amount: Int
    let reason: String
}

// MARK: - XP Toast View

struct XPToastView: View {
    let info: XPGainInfo
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.yellow)
            
            Text("+\(info.amount) XP")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            Text(info.reason)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [.purple, .blue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        )
        .shadow(color: .purple.opacity(0.3), radius: 10, y: 5)
    }
}

// MARK: - Level Up Celebration View

struct LevelUpCelebrationView: View {
    let info: LevelUpInfo
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @State private var rotation: Double = -10
    
    var body: some View {
        VStack(spacing: 16) {
            // Star burst
            ZStack {
                ForEach(0..<8) { i in
                    Image(systemName: "star.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.yellow)
                        .offset(y: -60)
                        .rotationEffect(.degrees(Double(i) * 45))
                        .scaleEffect(scale)
                }
                
                // Level circle
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [info.type.color, info.type.color.opacity(0.6)],
                                center: .center,
                                startRadius: 0,
                                endRadius: 50
                            )
                        )
                        .frame(width: 100, height: 100)
                    
                    VStack(spacing: 2) {
                        Text("LVL")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.8))
                        Text("\(info.newLevel)")
                            .font(.system(size: 36, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }
                .shadow(color: info.type.color.opacity(0.5), radius: 20)
            }
            
            VStack(spacing: 4) {
                Text("LEVEL UP!")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.yellow, .orange],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                
                Text(info.entityName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
        .padding(40)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
        )
        .scaleEffect(scale)
        .opacity(opacity)
        .rotationEffect(.degrees(rotation))
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                scale = 1
                opacity = 1
                rotation = 0
            }
        }
    }
}

// MARK: - XP Progress Bar

struct XPProgressBar: View {
    let currentXP: Int
    let showDetails: Bool
    
    @Environment(\.colorScheme) private var colorScheme
    
    private var level: Int {
        XPManager.levelFromXP(currentXP)
    }
    
    private var progress: Double {
        XPManager.levelProgress(currentXP: currentXP)
    }
    
    private var xpToNext: Int {
        XPManager.xpForNextLevel(currentXP: currentXP)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if showDetails {
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.yellow)
                        Text("Level \(level)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)
                    }
                    
                    Spacer()
                    
                    Text("\(xpToNext) XP to next level")
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    Capsule()
                        .fill(colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.05))
                    
                    // Progress
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.purple, .blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * progress)
                    
                    // Shimmer effect
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.clear, .white.opacity(0.3), .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * 0.3)
                        .offset(x: geometry.size.width * progress - geometry.size.width * 0.15)
                        .mask(
                            Capsule()
                                .frame(width: geometry.size.width * progress)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        )
                }
            }
            .frame(height: 8)
        }
    }
}

