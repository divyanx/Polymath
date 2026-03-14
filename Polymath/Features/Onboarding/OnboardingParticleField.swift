import SwiftUI

// MARK: - Particle Model

private struct Particle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var velocityX: CGFloat
    var velocityY: CGFloat
    var opacity: CGFloat
    var opacityDelta: CGFloat
    var size: CGFloat
    var colorIndex: Int
}

// MARK: - Particle Field Mode

enum ParticleFieldMode {
    case drifting
    case burst
    case celebration
}

// MARK: - Particle Field View

/// Canvas-based particle system for cinematic onboarding backgrounds.
/// Driven by TimelineView for smooth animation.
struct OnboardingParticleField: View {
    var mode: ParticleFieldMode = .drifting
    var intensity: Double = 1.0

    @State private var particles: [Particle] = []
    @State private var size: CGSize = .zero

    // Domain accent colors cycling through the particles
    private let particleColors: [Color] = [
        Color(hex: "5B5FE3"),  // career — indigo
        Color(hex: "7C3AED"),  // career dark — violet
        Color(hex: "2563EB"),  // academic — blue
        Color(hex: "059669"),  // health — emerald
        Color(hex: "DC2626"),  // creative — red
        Color(hex: "C2410C"),  // mastery — amber-orange
        Color(hex: "9333EA"),  // mastery dark — purple
    ]

    var body: some View {
        GeometryReader { geo in
            // Use fully-qualified SwiftUI.TimelineView to avoid naming conflict
            // with the app's local TimelineView struct in TimeBlockComponents.swift
            SwiftUI.TimelineView(.animation) { timeline in
                SwiftUI.Canvas { context, canvasSize in
                    for particle in particles {
                        let color = particleColors[particle.colorIndex % particleColors.count]
                        let rect = CGRect(
                            x: particle.x - particle.size / 2,
                            y: particle.y - particle.size / 2,
                            width: particle.size,
                            height: particle.size
                        )
                        context.fill(
                            Path(ellipseIn: rect),
                            with: .color(color.opacity(particle.opacity))
                        )
                    }
                }
                .onChange(of: timeline.date) { _, _ in
                    updateParticles(in: geo.size)
                }
            }
            .onAppear {
                size = geo.size
                spawnParticles(in: geo.size)
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Particle Lifecycle

    private func spawnParticles(in canvasSize: CGSize) {
        guard canvasSize.width > 0 else { return }
        let count = particleCount
        particles = (0..<count).map { _ in makeParticle(in: canvasSize) }
    }

    private var particleCount: Int {
        switch mode {
        case .drifting: return Int(60 * intensity)
        case .burst: return Int(100 * intensity)
        case .celebration: return Int(150 * intensity)
        }
    }

    private func makeParticle(in canvasSize: CGSize, burst: Bool = false) -> Particle {
        let isBurst = mode == .burst || mode == .celebration
        let startX: CGFloat
        let startY: CGFloat
        let vx: CGFloat
        let vy: CGFloat

        if isBurst {
            // Start near center and fly outward
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let speed = CGFloat.random(in: 0.3...1.5) * (mode == .celebration ? 1.4 : 1.0)
            startX = canvasSize.width / 2 + CGFloat.random(in: -20...20)
            startY = canvasSize.height / 2 + CGFloat.random(in: -20...20)
            vx = cos(angle) * speed
            vy = sin(angle) * speed
        } else {
            // Drift upward from random positions
            startX = CGFloat.random(in: 0...canvasSize.width)
            startY = CGFloat.random(in: 0...canvasSize.height)
            vx = CGFloat.random(in: -0.15...0.15)
            vy = -CGFloat.random(in: 0.1...0.4)
        }

        return Particle(
            x: startX,
            y: startY,
            velocityX: vx,
            velocityY: vy,
            opacity: CGFloat.random(in: 0.1...0.6),
            opacityDelta: CGFloat.random(in: -0.008...0.008),
            size: CGFloat.random(in: 2...5),
            colorIndex: Int.random(in: 0..<particleColors.count)
        )
    }

    private func updateParticles(in canvasSize: CGSize) {
        guard canvasSize.width > 0 else { return }
        for i in particles.indices {
            particles[i].x += particles[i].velocityX
            particles[i].y += particles[i].velocityY
            particles[i].opacity += particles[i].opacityDelta

            // Fade direction reversal
            if particles[i].opacity <= 0.05 || particles[i].opacity >= 0.65 {
                particles[i].opacityDelta *= -1
            }

            // Wrap around edges
            if particles[i].x < -10 { particles[i].x = canvasSize.width + 10 }
            if particles[i].x > canvasSize.width + 10 { particles[i].x = -10 }
            if particles[i].y < -20 {
                // Recycle particle at bottom
                particles[i] = makeParticle(in: canvasSize)
                particles[i].y = canvasSize.height + 10
            }
            if particles[i].y > canvasSize.height + 20 {
                particles[i] = makeParticle(in: canvasSize)
                particles[i].y = -10
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        OnboardingParticleField(mode: .drifting, intensity: 1.0)
    }
}
