import SwiftUI

enum DomainType: String, CaseIterable, Codable {
    case career = "Career"
    case academic = "Academic"
    case creative = "Creative"
    case fitness = "Fitness"
    case mastery = "Mastery"
    case custom = "Custom"
    
    var icon: String {
        switch self {
        case .career: return "briefcase.fill"
        case .academic: return "graduationcap.fill"
        case .creative: return "paintbrush.fill"
        case .fitness: return "figure.run"
        case .mastery: return "star.fill"
        case .custom: return "folder.fill"
        }
    }
    
    var gradient: LinearGradient {
        switch self {
        case .career: return AppColors.careerGradient
        case .academic: return AppColors.academicGradient
        case .creative: return AppColors.creativeGradient
        case .fitness: return AppColors.healthGradient
        case .mastery: return AppColors.masteryGradient
        case .custom: return LinearGradient(colors: [.gray, .gray.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    
    var accentColor: Color {
        switch self {
        case .career: return AppColors.careerAccent
        case .academic: return AppColors.academicAccent
        case .creative: return AppColors.creativeAccent
        case .fitness: return AppColors.healthAccent
        case .mastery: return AppColors.masteryAccent
        case .custom: return .gray
        }
    }

    var infoTitle: String {
        "Using \(rawValue) Domains"
    }

    var usageSummary: String {
        switch self {
        case .career:
            return "Keep work goals, projects, and growth in one place."
        case .academic:
            return "Organize classes, study plans, and learning progress."
        case .creative:
            return "Manage creative projects, output, and practice."
        case .fitness:
            return "Plan routines and measure health progress."
        case .mastery:
            return "Build mastery through consistent practice and milestones."
        case .custom:
            return "Define any life area with your own goals and metrics."
        }
    }

    var useCases: [String] {
        switch self {
        case .career:
            return ["Job search or promotions", "Project delivery", "Skill development"]
        case .academic:
            return ["Course planning", "Exam prep", "Research milestones"]
        case .creative:
            return ["Portfolio building", "Practice routines", "Publishing schedule"]
        case .fitness:
            return ["Workout plans", "Nutrition goals", "Recovery habits"]
        case .mastery:
            return ["Language learning", "Music practice", "Technical skill growth"]
        case .custom:
            return ["Personal goals", "Side projects", "Anything you want to track"]
        }
    }

    var metricExamples: [String] {
        switch self {
        case .career:
            return ["Revenue", "Certifications", "Interviews"]
        case .academic:
            return ["GPA", "Credits", "Exam score"]
        case .creative:
            return ["Pieces shipped", "Practice hours", "Drafts"]
        case .fitness:
            return ["Workouts", "Steps", "Weight"]
        case .mastery:
            return ["Hours practiced", "Streak", "Level"]
        case .custom:
            return ["Any number", "Any score", "Any target"]
        }
    }
}
