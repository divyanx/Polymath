import Foundation
import Testing
@testable import Polymath

struct FocusDurationDefaultsTests {
    @Test func minutesFallbacksToDefaults() throws {
        try withUserDefaultsValues([
            FocusDurationDefaults.focusMinutesKey,
            FocusDurationDefaults.shortBreakMinutesKey,
            FocusDurationDefaults.longBreakMinutesKey
        ]) {
            #expect(FocusDurationDefaults.minutes(for: .focus) == FocusDurationDefaults.focusDefault)
            #expect(FocusDurationDefaults.minutes(for: .shortBreak) == FocusDurationDefaults.shortBreakDefault)
            #expect(FocusDurationDefaults.minutes(for: .longBreak) == FocusDurationDefaults.longBreakDefault)
        }
    }
    
    @Test func clampedMinutesRespectRanges() {
        #expect(FocusDurationDefaults.clampedMinutes(for: .focus, minutes: 1) == FocusDurationDefaults.range(for: .focus).lowerBound)
        #expect(FocusDurationDefaults.clampedMinutes(for: .shortBreak, minutes: 999) == FocusDurationDefaults.range(for: .shortBreak).upperBound)
        #expect(FocusDurationDefaults.clampedMinutes(for: .longBreak, minutes: 0) == FocusDurationDefaults.range(for: .longBreak).lowerBound)
    }
    
    @Test func cancellableDefaultHonorsStoredValue() throws {
        try withUserDefaultsValues([FocusDurationDefaults.cancellableKey]) {
            UserDefaults.standard.set(false, forKey: FocusDurationDefaults.cancellableKey)
            #expect(FocusDurationDefaults.cancellableDefault == false)
            UserDefaults.standard.set(true, forKey: FocusDurationDefaults.cancellableKey)
            #expect(FocusDurationDefaults.cancellableDefault == true)
        }
    }
}

struct FocusSessionManagerTests {
    @Test @MainActor func startSessionUsesOverrides() throws {
        try withNotificationsDisabled {
            let manager = FocusSessionManager()
            defer {
                manager.isCancellable = true
                manager.stop()
            }
            
            manager.startSession(type: .focus, durationMinutes: 45, cancellable: false)
            
            #expect(manager.isActive)
            #expect(manager.remainingSeconds == 45 * 60)
            #expect(manager.sessionTotalSeconds == 45 * 60)
            #expect(manager.isCancellable == false)
        }
    }
    
    @Test @MainActor func lockedSessionIgnoresStopAndSkip() throws {
        try withNotificationsDisabled {
            let manager = FocusSessionManager()
            manager.startSession(type: .focus, durationMinutes: 25, cancellable: false)
            let remaining = manager.remainingSeconds
            
            manager.stop()
            #expect(manager.isActive)
            #expect(manager.remainingSeconds == remaining)
            
            manager.skip()
            #expect(manager.remainingSeconds == remaining)
            
            manager.isCancellable = true
            manager.stop()
        }
    }
    
    @Test @MainActor func previewDurationUpdatesCountersWhenIdle() {
        let manager = FocusSessionManager()
        manager.isActive = false
        manager.sessionType = .shortBreak
        manager.previewDuration(minutes: 10)
        
        #expect(manager.remainingSeconds == 10 * 60)
        #expect(manager.sessionTotalSeconds == 10 * 60)
    }
}
