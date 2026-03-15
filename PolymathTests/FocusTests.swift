import Foundation
import Testing
@testable import Polymath

// FocusSessionManagerTests (@MainActor) have been moved to SerializedSwiftDataTests.swift.
// FocusDurationDefaultsTests (no @MainActor, no SwiftData) remain here.
@Suite(.serialized)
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
