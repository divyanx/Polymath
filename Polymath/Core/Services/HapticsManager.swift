import SwiftUI
#if os(iOS)
import UIKit
import CoreHaptics
#elseif os(macOS)
import AppKit
#endif

// MARK: - Haptics Manager
/// Centralized haptic feedback management following Apple HIG
/// Provides consistent tactile feedback across the app
/// Uses Core Haptics for complex patterns and UIFeedbackGenerator for simple feedback

@MainActor
final class HapticsManager {
    static let shared = HapticsManager()
    
    // User preference for haptics (respects accessibility)
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("soundEnabled") private var soundEnabled = true
    
    #if os(iOS)
    // Pre-instantiated generators for better performance
    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let lightImpactGenerator = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpactGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpactGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidImpactGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private let softImpactGenerator = UIImpactFeedbackGenerator(style: .soft)
    private let notificationGenerator = UINotificationFeedbackGenerator()
    
    // Core Haptics engine for complex patterns
    private var hapticEngine: CHHapticEngine?
    private var supportsHaptics: Bool = false
    #endif
    
    private init() {
        #if os(iOS)
        // Check if device supports haptics
        supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        
        // Prepare generators
        prepareGenerators()
        
        // Initialize Core Haptics engine
        setupHapticEngine()
        #endif
    }
    
    #if os(iOS)
    private func prepareGenerators() {
        selectionGenerator.prepare()
        lightImpactGenerator.prepare()
        mediumImpactGenerator.prepare()
        heavyImpactGenerator.prepare()
        rigidImpactGenerator.prepare()
        softImpactGenerator.prepare()
        notificationGenerator.prepare()
    }
    
    private func setupHapticEngine() {
        guard supportsHaptics else { return }
        
        do {
            hapticEngine = try CHHapticEngine()
            hapticEngine?.playsHapticsOnly = true
            hapticEngine?.isAutoShutdownEnabled = true
            
            // Handle engine reset - restart it
            hapticEngine?.resetHandler = { [weak self] in
                DebugLog.log("Haptic engine reset requested")
                do {
                    try self?.hapticEngine?.start()
                    DebugLog.log("Haptic engine restarted successfully")
                } catch {
                    DebugLog.log("Failed to restart haptic engine: \(error)")
                }
            }
            
            // Handle engine stopped - mark for restart on next use
            hapticEngine?.stoppedHandler = { reason in
                DebugLog.log("Haptic engine stopped: \(reason)")
                // Engine will be restarted on next haptic play
            }
            
            try hapticEngine?.start()
        } catch {
            DebugLog.log("Failed to create haptic engine: \(error)")
            supportsHaptics = false
        }
    }
    
    /// Ensure engine is running before playing Core Haptics patterns
    /// Note: This is called from main actor context, engine start is synchronous but fast
    private func ensureEngineRunning() {
        guard supportsHaptics else { return }
        
        do {
            try hapticEngine?.start()
        } catch {
            // Engine will restart on next pattern play
        }
    }
    #endif
    
    // MARK: - Haptic Types for Polymath
    
    enum HapticType {
        // Task interactions
        case taskComplete          // Success - the dopamine hit!
        case taskPick              // Light - picking up a task
        case taskDrop              // Medium - dropping a task
        case taskDelete            // Warning
        
        // Habit interactions
        case habitComplete         // Success with streak bonus feel
        case habitStreak           // Special pattern for streaks
        
        // Navigation & UI
        case selection             // Very light tick for pickers
        case snap                  // When items snap to grid
        case toggle                // Toggle switches
        case buttonTap             // Standard button feedback
        
        // Timer & Focus
        case timerStart            // Starting focus session
        case timerTick             // Each minute passing (subtle)
        case timerComplete         // Focus session complete
        
        // Drag & Drop
        case dragStart             // Light - item lifted
        case dragSnap              // Selection - crossing time slots
        case dragDrop              // Medium - item placed
        
        // Notifications
        case success               // General success
        case warning               // Conflict or caution
        case error                 // Something went wrong
        
        // Level Up & Rewards
        case levelUp               // Special celebration pattern
        case xpGain                // Quick reward feel
    }
    
    // MARK: - Play Haptic
    
    func play(_ type: HapticType) {
        guard hapticsEnabled else { return }
        
        // Respect accessibility settings
        #if os(iOS)
        if UIAccessibility.isReduceMotionEnabled { return }
        #endif
        
        #if os(iOS)
        playiOSHaptic(type)
        #elseif os(macOS)
        playMacOSHaptic(type)
        #endif
    }
    
    // MARK: - iOS Haptics (Taptic Engine + Core Haptics)
    
    #if os(iOS)
    private func playiOSHaptic(_ type: HapticType) {
        switch type {
        // Task interactions
        case .taskComplete:
            notificationGenerator.notificationOccurred(.success)
            notificationGenerator.prepare() // Re-prepare for next use
            
        case .taskPick:
            lightImpactGenerator.impactOccurred()
            lightImpactGenerator.prepare()
            
        case .taskDrop:
            mediumImpactGenerator.impactOccurred()
            mediumImpactGenerator.prepare()
            
        case .taskDelete:
            notificationGenerator.notificationOccurred(.warning)
            notificationGenerator.prepare()
            
        // Habit interactions - use Core Haptics for patterns
        case .habitComplete:
            // Always play basic haptic first for immediate feedback
            notificationGenerator.notificationOccurred(.success)
            notificationGenerator.prepare()
            // Then try Core Haptics for enhanced pattern
            playDoublePulse()
            
        case .habitStreak:
            // Always play basic haptic first for immediate feedback
            mediumImpactGenerator.impactOccurred()
            mediumImpactGenerator.prepare()
            // Then try Core Haptics for enhanced pattern
            playTriplePulse()
            
        // Navigation & UI
        case .selection:
            selectionGenerator.selectionChanged()
            selectionGenerator.prepare()
            
        case .snap:
            selectionGenerator.selectionChanged()
            selectionGenerator.prepare()
            
        case .toggle:
            lightImpactGenerator.impactOccurred(intensity: 0.7)
            lightImpactGenerator.prepare()
            
        case .buttonTap:
            lightImpactGenerator.impactOccurred(intensity: 0.5)
            lightImpactGenerator.prepare()
            
        // Timer & Focus
        case .timerStart:
            mediumImpactGenerator.impactOccurred()
            mediumImpactGenerator.prepare()
            
        case .timerTick:
            selectionGenerator.selectionChanged()
            selectionGenerator.prepare()
            
        case .timerComplete:
            notificationGenerator.notificationOccurred(.success)
            notificationGenerator.prepare()
            playCelebration()
            
        // Drag & Drop
        case .dragStart:
            rigidImpactGenerator.impactOccurred(intensity: 0.6)
            rigidImpactGenerator.prepare()
            
        case .dragSnap:
            selectionGenerator.selectionChanged()
            selectionGenerator.prepare()
            
        case .dragDrop:
            mediumImpactGenerator.impactOccurred()
            mediumImpactGenerator.prepare()
            
        // Notifications
        case .success:
            notificationGenerator.notificationOccurred(.success)
            notificationGenerator.prepare()
            
        case .warning:
            notificationGenerator.notificationOccurred(.warning)
            notificationGenerator.prepare()
            
        case .error:
            notificationGenerator.notificationOccurred(.error)
            notificationGenerator.prepare()
            
        // Level Up & Rewards - Epic patterns via Core Haptics
        case .levelUp:
            heavyImpactGenerator.impactOccurred()
            heavyImpactGenerator.prepare()
            playLevelUpCelebration()
            
        case .xpGain:
            softImpactGenerator.impactOccurred()
            softImpactGenerator.prepare()
        }
    }
    
    // MARK: - Core Haptics Patterns
    // These run asynchronously to avoid blocking the main thread
    
    /// Double pulse for habit completion (async to avoid blocking)
    private func playDoublePulse() {
        guard supportsHaptics, let engine = hapticEngine else { return }
        guard UIApplication.shared.applicationState == .active else { return }
        
        Task { @MainActor in
            do {
                try engine.start()
                let pattern = try CHHapticPattern(events: [
                    CHHapticEvent(eventType: .hapticTransient, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                    ], relativeTime: 0),
                    CHHapticEvent(eventType: .hapticTransient, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                    ], relativeTime: 0.1)
                ], parameters: [])
                
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: CHHapticTimeImmediate)
            } catch {
                // Silently fail - basic haptic already played
            }
        }
    }
    
    /// Triple pulse for streak celebration (async to avoid blocking)
    private func playTriplePulse() {
        guard supportsHaptics, let engine = hapticEngine else { return }
        guard UIApplication.shared.applicationState == .active else { return }
        
        Task { @MainActor in
            do {
                try engine.start()
                let pattern = try CHHapticPattern(events: [
                    CHHapticEvent(eventType: .hapticTransient, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
                    ], relativeTime: 0),
                    CHHapticEvent(eventType: .hapticTransient, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                    ], relativeTime: 0.08),
                    CHHapticEvent(eventType: .hapticTransient, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
                    ], relativeTime: 0.16)
                ], parameters: [])
                
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: CHHapticTimeImmediate)
            } catch {
                // Silently fail - basic haptic already played
            }
        }
    }
    
    /// Celebration pattern for timer complete (async to avoid blocking)
    private func playCelebration() {
        guard supportsHaptics, let engine = hapticEngine else { return }
        guard UIApplication.shared.applicationState == .active else { return }
        
        Task { @MainActor in
            do {
                try engine.start()
                let pattern = try CHHapticPattern(events: [
                    CHHapticEvent(eventType: .hapticTransient, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
                    ], relativeTime: 0),
                    CHHapticEvent(eventType: .hapticContinuous, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                    ], relativeTime: 0.1, duration: 0.2),
                    CHHapticEvent(eventType: .hapticTransient, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                    ], relativeTime: 0.35)
                ], parameters: [])
                
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: CHHapticTimeImmediate)
            } catch {
                // Silently fail - basic haptic already played
            }
        }
    }
    
    /// Epic level up celebration pattern (async to avoid blocking)
    private func playLevelUpCelebration() {
        guard supportsHaptics, let engine = hapticEngine else { return }
        guard UIApplication.shared.applicationState == .active else { return }
        
        Task { @MainActor in
            do {
                try engine.start()
                var events: [CHHapticEvent] = []
                
                // Opening burst
                events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                ], relativeTime: 0))
                
                // Building rumble
                events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                ], relativeTime: 0.05, duration: 0.3))
                
                // Ascending hits
                for i in 0..<4 {
                    let time = 0.15 + Double(i) * 0.08
                    let intensity = Float(0.5 + Double(i) * 0.15)
                    events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(0.4 + Double(i) * 0.15))
                    ], relativeTime: time))
                }
                
                // Final explosion
                events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                ], relativeTime: 0.5))
                
                // Trailing rumble
                events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
                ], relativeTime: 0.55, duration: 0.2))
                
                let pattern = try CHHapticPattern(events: events, parameters: [])
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: CHHapticTimeImmediate)
            } catch {
                // Silently fail - basic haptic already played
            }
        }
    }
    #endif
    
    // MARK: - macOS Haptics (Trackpad)
    
    #if os(macOS)
    private func playMacOSHaptic(_ type: HapticType) {
        let performer = NSHapticFeedbackManager.defaultPerformer
        
        switch type {
        case .taskComplete, .habitComplete, .success, .levelUp:
            performer.perform(.levelChange, performanceTime: .default)
            
        case .taskPick, .dragStart:
            performer.perform(.generic, performanceTime: .default)
            
        case .taskDrop, .dragDrop:
            performer.perform(.alignment, performanceTime: .default)
            
        case .selection, .snap, .dragSnap:
            performer.perform(.alignment, performanceTime: .default)
            
        case .toggle, .buttonTap:
            performer.perform(.generic, performanceTime: .default)
            
        case .warning, .taskDelete:
            performer.perform(.levelChange, performanceTime: .default)
            
        case .error:
            performer.perform(.levelChange, performanceTime: .default)
            
        case .timerStart, .timerComplete:
            performer.perform(.levelChange, performanceTime: .default)
            
        case .timerTick:
            // Skip on macOS - too frequent
            break
            
        case .habitStreak, .xpGain:
            performer.perform(.generic, performanceTime: .default)
        }
    }
    #endif
}

// MARK: - SwiftUI View Modifier

struct HapticFeedback: ViewModifier {
    let type: HapticsManager.HapticType
    
    func body(content: Content) -> some View {
        content
            .simultaneousGesture(
                TapGesture().onEnded { _ in
                    HapticsManager.shared.play(type)
                }
            )
    }
}

extension View {
    /// Add haptic feedback to a view
    func hapticFeedback(_ type: HapticsManager.HapticType) -> some View {
        modifier(HapticFeedback(type: type))
    }
}

// MARK: - Button Style with Haptics

struct HapticButtonStyle: ButtonStyle {
    let hapticType: HapticsManager.HapticType
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.2), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed {
                    HapticsManager.shared.play(hapticType)
                }
            }
    }
}

extension ButtonStyle where Self == HapticButtonStyle {
    static func haptic(_ type: HapticsManager.HapticType) -> HapticButtonStyle {
        HapticButtonStyle(hapticType: type)
    }
}
