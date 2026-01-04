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
}

