import SwiftUI
import AVFoundation

// MARK: - Sound Manager
/// Centralized audio feedback management
/// Pairs with HapticsManager for multi-sensory experience

@MainActor
final class SoundManager {
    static let shared = SoundManager()
    
    @AppStorage("soundEnabled") private var soundEnabled = true
    @AppStorage("soundVolume") private var soundVolume: Double = 0.5
    
    private var audioPlayers: [SoundType: AVAudioPlayer] = [:]
    
    private init() {
        configureAudioSession()
    }
    
    // MARK: - Sound Types
    
    enum SoundType: String, CaseIterable {
        // Task sounds
        case taskComplete = "task_complete"
        case taskDelete = "task_delete"
        
        // Habit sounds
        case habitComplete = "habit_complete"
        case habitStreak = "habit_streak"
        
        // Timer sounds
        case timerStart = "timer_start"
        case timerTick = "timer_tick"
        case timerComplete = "timer_complete"
        
        // UI sounds
        case buttonTap = "button_tap"
        case toggle = "toggle"
        case whoosh = "whoosh"
        case pop = "pop"
        
        // Notifications
        case success = "success"
        case warning = "warning"
        case error = "error"
        
        // Level up
        case levelUp = "level_up"
        case xpGain = "xp_gain"

        // Onboarding (cinematic)
        case onboardingStep = "onboarding_step"
        case onboardingSelect = "onboarding_select"
        case onboardingComplete = "onboarding_complete"

        // Get system sound ID for fallback
        var systemSoundID: SystemSoundID {
            switch self {
            case .taskComplete, .habitComplete, .success:
                return 1057 // Tweet sent
            case .taskDelete:
                return 1155 // Key press delete
            case .habitStreak, .levelUp, .onboardingComplete:
                return 1025 // New mail
            case .timerStart:
                return 1113 // Begin recording
            case .timerTick:
                return 1104 // Tock
            case .timerComplete:
                return 1007 // SMS received
            case .buttonTap, .pop, .onboardingSelect:
                return 1104 // Tock
            case .toggle:
                return 1105 // Tick
            case .whoosh, .onboardingStep:
                return 1001 // Mail sent
            case .warning:
                return 1006 // SMS alert
            case .error:
                return 1053 // Anticipate
            case .xpGain:
                return 1054 // Bloom
            }
        }
    }
    
    // MARK: - Audio Session Configuration
    
    private func configureAudioSession() {
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .ambient,
                mode: .default,
                options: [.mixWithOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            DebugLog.log("Failed to configure audio session: \(error)")
        }
        #endif
    }
    
    // MARK: - Play Sound
    
    func play(_ sound: SoundType) {
        guard soundEnabled else { return }
        
        // Try to play custom sound, fall back to system sound
        if let player = loadSound(sound) {
            player.volume = Float(soundVolume)
            player.play()
        } else {
            playSystemSound(sound)
        }
    }
    
    /// Play sound with haptic feedback combined
    func playWithHaptic(_ sound: SoundType, haptic: HapticsManager.HapticType) {
        play(sound)
        HapticsManager.shared.play(haptic)
    }
    
    // MARK: - Load Custom Sound
    
    private func loadSound(_ sound: SoundType) -> AVAudioPlayer? {
        // Check cache
        if let cached = audioPlayers[sound] {
            cached.currentTime = 0
            return cached
        }
        
        // Try to load from bundle
        guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav") ??
                        Bundle.main.url(forResource: sound.rawValue, withExtension: "mp3") ??
                        Bundle.main.url(forResource: sound.rawValue, withExtension: "aiff") else {
            return nil
        }
        
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            audioPlayers[sound] = player
            return player
        } catch {
            DebugLog.log("Failed to load sound \(sound.rawValue): \(error)")
            return nil
        }
    }
    
    // MARK: - System Sound Fallback (with volume support)
    
    private func playSystemSound(_ sound: SoundType) {
        // Generate a simple tone that respects volume setting
        playSynthesizedSound(for: sound)
    }
    
    // MARK: - Synthesized Sound Generation
    
    private var tonePlayer: AVAudioPlayer?
    
    private func playSynthesizedSound(for sound: SoundType) {
        // Get sound parameters based on type
        let (frequency, duration, waveform): (Double, Double, WaveformType) = {
            switch sound {
            case .taskComplete, .habitComplete, .success:
                return (880, 0.15, .sine) // A5 - bright success
            case .taskDelete:
                return (330, 0.1, .sine) // E4 - low delete
            case .habitStreak, .levelUp:
                return (1047, 0.2, .sine) // C6 - celebration
            case .timerStart:
                return (523, 0.1, .sine) // C5 - start
            case .timerTick:
                return (440, 0.05, .sine) // A4 - tick
            case .timerComplete:
                return (784, 0.3, .sine) // G5 - complete
            case .buttonTap, .pop:
                return (600, 0.05, .sine) // Quick pop
            case .toggle:
                return (500, 0.08, .sine) // Toggle
            case .whoosh, .onboardingStep:
                return (200, 0.15, .noise) // Whoosh / step transition
            case .warning:
                return (392, 0.2, .sine) // G4 - warning
            case .error:
                return (262, 0.25, .sine) // C4 - error
            case .xpGain:
                return (698, 0.1, .sine) // F5 - XP
            case .onboardingSelect:
                return (880, 0.08, .sine) // A5 - soft chime
            case .onboardingComplete:
                return (1047, 0.3, .sine) // C6 - celebration fanfare
            }
        }()
        
        generateAndPlayTone(frequency: frequency, duration: duration, waveform: waveform)
    }
    
    private enum WaveformType {
        case sine
        case noise
    }
    
    private func generateAndPlayTone(frequency: Double, duration: Double, waveform: WaveformType) {
        let sampleRate: Double = 44100
        let samples = Int(sampleRate * duration)
        
        var audioData = [Float](repeating: 0, count: samples)
        
        switch waveform {
        case .sine:
            for i in 0..<samples {
                let t = Double(i) / sampleRate
                // Sine wave with envelope (fade out)
                let envelope = 1.0 - (Double(i) / Double(samples))
                audioData[i] = Float(sin(2.0 * .pi * frequency * t) * envelope)
            }
        case .noise:
            for i in 0..<samples {
                let envelope = 1.0 - (Double(i) / Double(samples))
                audioData[i] = Float.random(in: -1...1) * Float(envelope) * 0.3
            }
        }
        
        // Create audio buffer
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples)) else { return }
        buffer.frameLength = AVAudioFrameCount(samples)
        
        if let channelData = buffer.floatChannelData?[0] {
            for i in 0..<samples {
                channelData[i] = audioData[i]
            }
        }
        
        // Convert to Data and play
        do {
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("tone_\(UUID().uuidString).wav")
            
            // Write WAV file
            let audioFile = try AVAudioFile(forWriting: tempURL, settings: format.settings)
            try audioFile.write(from: buffer)
            
            // Play with volume control
            tonePlayer = try AVAudioPlayer(contentsOf: tempURL)
            tonePlayer?.volume = Float(soundVolume)
            tonePlayer?.play()
            
            // Clean up temp file after a delay
            DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.5) {
                try? FileManager.default.removeItem(at: tempURL)
            }
        } catch {
            // Fallback to system sound if synthesis fails
            #if os(iOS)
            AudioServicesPlaySystemSound(1104) // Simple tick
            #elseif os(macOS)
            NSSound.beep()
            #endif
        }
    }
    
    // MARK: - Preload Sounds
    
    func preloadSounds() {
        // Preload common sounds for reduced latency
        let commonSounds: [SoundType] = [
            .taskComplete, .habitComplete, .buttonTap, .success, .xpGain
        ]
        
        for sound in commonSounds {
            _ = loadSound(sound)
        }
    }
}

// MARK: - Combined Feedback Manager

/// Convenience class that combines haptics and sound
@MainActor
final class FeedbackManager {
    static let shared = FeedbackManager()
    
    private init() {}
    
    // MARK: - Feedback Presets
    
    /// Task completed - the satisfying reward
    func taskCompleted() {
        HapticsManager.shared.play(.taskComplete)
        SoundManager.shared.play(.taskComplete)
    }
    
    /// Habit completed with optional streak bonus
    func habitCompleted(streak: Int = 0) {
        if streak >= 7 {
            HapticsManager.shared.play(.habitStreak)
            SoundManager.shared.play(.habitStreak)
        } else {
            HapticsManager.shared.play(.habitComplete)
            SoundManager.shared.play(.habitComplete)
        }
    }
    
    /// Level up celebration
    func levelUp() {
        HapticsManager.shared.play(.levelUp)
        SoundManager.shared.play(.levelUp)
    }
    
    /// XP gained
    func xpGained() {
        HapticsManager.shared.play(.xpGain)
        SoundManager.shared.play(.xpGain)
    }
    
    /// Focus timer started
    func timerStarted() {
        HapticsManager.shared.play(.timerStart)
        SoundManager.shared.play(.timerStart)
    }
    
    /// Focus timer completed
    func timerCompleted() {
        HapticsManager.shared.play(.timerComplete)
        SoundManager.shared.play(.timerComplete)
    }
    
    /// Button tap
    func buttonTapped() {
        HapticsManager.shared.play(.buttonTap)
    }
    
    /// Toggle switched
    func toggled() {
        HapticsManager.shared.play(.toggle)
        SoundManager.shared.play(.toggle)
    }
    
    /// Selection changed (pickers, scrolling)
    func selectionChanged() {
        HapticsManager.shared.play(.selection)
    }
    
    /// Drag started
    func dragStarted() {
        HapticsManager.shared.play(.dragStart)
    }
    
    /// Item snapped to position
    func snapped() {
        HapticsManager.shared.play(.snap)
    }
    
    /// Drag dropped
    func dropped() {
        HapticsManager.shared.play(.dragDrop)
        SoundManager.shared.play(.pop)
    }
    
    /// Success notification
    func success() {
        HapticsManager.shared.play(.success)
        SoundManager.shared.play(.success)
    }
    
    /// Warning notification
    func warning() {
        HapticsManager.shared.play(.warning)
        SoundManager.shared.play(.warning)
    }
    
    /// Error notification
    func error() {
        HapticsManager.shared.play(.error)
        SoundManager.shared.play(.error)
    }
    
    /// Delete action
    func deleted() {
        HapticsManager.shared.play(.taskDelete)
        SoundManager.shared.play(.taskDelete)
    }
    
    /// Whoosh - items moving off screen
    func whoosh() {
        SoundManager.shared.play(.whoosh)
    }
}

// MARK: - SwiftUI View Extension

extension View {
    /// Add combined feedback on tap
    func feedback(onTap: @escaping () -> Void = {}) -> some View {
        self.simultaneousGesture(
            TapGesture().onEnded { _ in
                FeedbackManager.shared.buttonTapped()
                onTap()
            }
        )
    }
}

