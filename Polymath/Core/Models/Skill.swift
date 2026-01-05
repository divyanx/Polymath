import Foundation
import SwiftData

@Model
final class Skill {
    var id: UUID
    var name: String
    var details: String
    var currentXP: Int
    var level: Int
    var parentSkillId: UUID? // For skill tree hierarchy
    var createdAt: Date
    var updatedAt: Date
    
    // Relationship
    var domain: Domain?
    
    // XP thresholds for each level (exponential growth)
    static let levelThresholds = [0, 100, 250, 500, 1000, 2000, 4000, 8000, 16000, 32000]
    
    init(
        name: String,
        details: String = "",
        parentSkillId: UUID? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.details = details
        self.currentXP = 0
        self.level = 1
        self.parentSkillId = parentSkillId
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // XP needed for next level
    var xpForNextLevel: Int {
        guard level < Skill.levelThresholds.count else { return 0 }
        return Skill.levelThresholds[level]
    }
    
    // Progress to next level (0.0 - 1.0)
    var levelProgress: Double {
        guard level < Skill.levelThresholds.count else { return 1.0 }
        let currentLevelXP = level > 0 ? Skill.levelThresholds[level] : 0
        let nextLevelXP = level + 1 < Skill.levelThresholds.count ? Skill.levelThresholds[level + 1] : Skill.levelThresholds[level]
        let progressXP = currentXP - currentLevelXP
        let neededXP = max(nextLevelXP - currentLevelXP, 1) // Avoid division by zero
        let progress = Double(progressXP) / Double(neededXP)
        return max(0, min(progress, 1.0)) // Clamp to 0...1
    }
    
    // Add XP and handle level up
    func addXP(_ amount: Int) -> Bool {
        currentXP += amount
        updatedAt = Date()
        
        // Check for level up
        while level < Skill.levelThresholds.count && currentXP >= Skill.levelThresholds[level] {
            level += 1
            return true // Leveled up!
        }
        return false
    }
}

extension Skill {
    static var previews: [Skill] {
        [
            Skill(name: "Swift Development", details: "iOS and macOS app development"),
            Skill(name: "Machine Learning", details: "Neural networks, transformers, MLOps"),
            Skill(name: "3-Point Lighting", details: "Cinematography lighting technique"),
            Skill(name: "Chopin Nocturnes", details: "Romantic piano repertoire")
        ]
    }
}

