// WatchDTO.swift - Shared between iPhone and Watch
// This is an identical copy of PolymathWatch Watch App/Models/WatchDTO.swift
// Both targets need these types for WatchConnectivity communication.

import Foundation

// MARK: - Data Transfer Objects for Watch ↔ iPhone Communication

struct WatchTaskDTO: Codable, Identifiable, Hashable {
    let id: UUID
    let title: String
    let isCompleted: Bool
    let priorityRaw: String
    let contextTagRaw: String
    let scheduledDate: Date?
    let scheduledStartTime: Date?
    let dueDate: Date?
    let estimatedMinutes: Int?
    let domainIcon: String?
    let domainColorHex: String?

    var priority: WatchPriority {
        WatchPriority(rawValue: priorityRaw) ?? .medium
    }

    var contextTag: WatchContextTag {
        WatchContextTag(rawValue: contextTagRaw) ?? .shallow
    }

    var isOverdue: Bool {
        guard let due = dueDate else { return false }
        return !isCompleted && due < Date()
    }
}

struct WatchHabitDTO: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let icon: String
    let targetCount: Int
    let completedCount: Int
    let currentStreak: Int
    let domainColorHex: String?

    var isCompletedToday: Bool {
        completedCount >= targetCount
    }

    var progress: Double {
        guard targetCount > 0 else { return 0 }
        return min(1.0, Double(completedCount) / Double(targetCount))
    }
}

struct WatchFocusStateDTO: Codable {
    let isActive: Bool
    let isPaused: Bool
    let remainingSeconds: Int
    let totalSeconds: Int
    let sessionTypeRaw: String
    let taskTitle: String?
    let completedSessions: Int
    /// Minutes focused so far in the current session (elapsed = total - remaining).
    let focusedMinutesToday: Int

    var sessionType: WatchSessionType {
        WatchSessionType(rawValue: sessionTypeRaw) ?? .focus
    }

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    static let inactive = WatchFocusStateDTO(
        isActive: false, isPaused: false,
        remainingSeconds: 0, totalSeconds: 0,
        sessionTypeRaw: "Focus", taskTitle: nil,
        completedSessions: 0,
        focusedMinutesToday: 0
    )
}

struct WatchSyncPayload: Codable {
    let tasks: [WatchTaskDTO]
    let habits: [WatchHabitDTO]
    let focusState: WatchFocusStateDTO
    let syncDate: Date

    static let empty = WatchSyncPayload(
        tasks: [], habits: [],
        focusState: .inactive, syncDate: .distantPast
    )
}

// MARK: - Watch → iPhone Actions

enum WatchAction: Codable {
    case completeTask(id: UUID)
    case completeHabit(id: UUID)
    case undoHabit(id: UUID)
    case startFocus(minutes: Int, sessionType: String)
    case pauseFocus
    case resumeFocus
    case stopFocus
    case requestSync
}

// MARK: - Mirror Enums (Watch-safe, no SwiftUI dependency)

enum WatchPriority: String, Codable, CaseIterable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"
}

enum WatchContextTag: String, Codable, CaseIterable {
    case deepWork = "Deep Work"
    case shallow = "Shallow"
    case rest = "Rest"
    case meeting = "Meeting"
    case errand = "Errand"
}

enum WatchSessionType: String, Codable, CaseIterable {
    case focus = "Focus"
    case shortBreak = "Short Break"
    case longBreak = "Long Break"
}

enum WatchDomainType: String, Codable, CaseIterable {
    case career = "Career"
    case academic = "Academic"
    case creative = "Creative"
    case fitness = "Fitness"
    case mastery = "Mastery"
    case custom = "Custom"
}

// MARK: - Message Keys

enum WatchMessageKey {
    nonisolated static let action = "action"
    nonisolated static let syncPayload = "syncPayload"
    nonisolated static let requestSync = "requestSync"
}
