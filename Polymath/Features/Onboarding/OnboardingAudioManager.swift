@preconcurrency import AVFoundation
import SwiftUI

// MARK: - Onboarding Audio Manager
/// Manages ambient looping background music and one-shot SFX for the cinematic onboarding.
/// Falls back gracefully to SoundManager synthesized tones when .mp3 files are absent.

@MainActor
final class OnboardingAudioManager {

    static let shared = OnboardingAudioManager()

    private var ambientPlayer: AVAudioPlayer?
    private var sfxPlayer: AVAudioPlayer?

    // Target volume for ambient; actual fade is done via a timer
    private var ambientTargetVolume: Float = 0.35
    private var fadeTimer: Timer?

    private init() {
        configureSession()
        preloadAmbient()
    }

    // MARK: - Session Setup

    private func configureSession() {
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // Non-fatal; synthesized fallback will still work
        }
        #endif
    }

    // MARK: - Ambient

    private func preloadAmbient() {
        guard let url = Bundle.main.url(forResource: "Digital_Bloom", withExtension: "mp3") else { return }
        ambientPlayer = try? AVAudioPlayer(contentsOf: url)
        ambientPlayer?.numberOfLoops = -1  // infinite loop
        ambientPlayer?.volume = 0
        ambientPlayer?.prepareToPlay()
    }

    /// Fade ambient music in over `duration` seconds.
    func startAmbient(fadeDuration: TimeInterval = 1.5) {
        guard let player = ambientPlayer else {
            // Fallback: nothing to do (no file), rely on haptics
            return
        }
        player.volume = 0
        if !player.isPlaying { player.play() }
        fadeVolume(of: player, to: ambientTargetVolume, duration: fadeDuration)
    }

    /// Fade ambient music out over `duration` seconds, then pause.
    func stopAmbient(fadeDuration: TimeInterval = 1.0) {
        guard let player = ambientPlayer, player.isPlaying else { return }
        fadeVolume(of: player, to: 0, duration: fadeDuration) {
            player.pause()
        }
    }

    // MARK: - One-Shot SFX

    /// Played on each step transition (whoosh/chime).
    func playStepTransition() {
        playSFX(named: "onboarding_step") {
            SoundManager.shared.play(.whoosh)
        }
    }

    /// Played when user taps a domain selection card.
    func playSelection() {
        playSFX(named: "onboarding_select") {
            SoundManager.shared.play(.pop)
        }
    }

    /// Played on the final launch step.
    func playCelebration() {
        playSFX(named: "onboarding_complete") {
            SoundManager.shared.play(.levelUp)
        }
    }

    // MARK: - Helpers

    private func playSFX(named name: String, fallback: @escaping () -> Void) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else {
            fallback()
            return
        }
        sfxPlayer = try? AVAudioPlayer(contentsOf: url)
        sfxPlayer?.volume = 0.7
        sfxPlayer?.play()
    }

    private func fadeVolume(of player: AVAudioPlayer,
                            to targetVolume: Float,
                            duration: TimeInterval,
                            completion: (() -> Void)? = nil) {
        fadeTimer?.invalidate()
        let steps = 20
        let stepDuration = duration / Double(steps)
        let startVolume = player.volume
        let delta = (targetVolume - startVolume) / Float(steps)
        var currentStep = 0

        fadeTimer = Timer.scheduledTimer(withTimeInterval: stepDuration, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            MainActor.assumeIsolated {
                currentStep += 1
                player.volume = startVolume + delta * Float(currentStep)
                if currentStep >= steps {
                    timer.invalidate()
                    self.fadeTimer = nil
                    player.volume = targetVolume
                    completion?()
                }
            }
        }
    }
}
