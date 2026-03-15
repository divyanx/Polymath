import SwiftUI
import SwiftData

// MARK: - Onboarding View (Cinematic)

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Form state
    @State private var currentStep = 0
    @State private var userName = ""
    @State private var selectedDomains: Set<DomainType> = []
    @State private var visionText = ""
    @State private var timeframeYears = 5
    @State private var domainNames: [DomainType: String] = [:]
    @State private var domainGoals: [DomainType: String] = [:]
    @State private var domainMetrics: [DomainType: String] = [:]
    @State private var domainTargetValues: [DomainType: String] = [:]
    @State private var selectedSuggestedHabits: Set<SuggestedHabit> = []

    // Animation state
    @State private var logoScale: CGFloat = 0.4
    @State private var logoOpacity: CGFloat = 0
    @State private var titleOpacity: CGFloat = 0
    @State private var subtitleOpacity: CGFloat = 0
    @State private var contentVisible = false
    @State private var backgroundPulse = false
    @State private var celebrationBurst = false
    @State private var cardOffset: CGFloat = 60
    @State private var logoRotation: Double = -15
    @State private var ringPulse = false
    @State private var beginButtonVisible = false

    // Audio (singleton, no published state needed)
    private let audio = OnboardingAudioManager.shared

    private let totalSteps = 7

    var body: some View {
        ZStack {
            // ── Fullscreen dark background ──
            Color.black.ignoresSafeArea()

            // ── Particle field ──
            if !reduceMotion {
                OnboardingParticleField(
                    mode: celebrationBurst ? .celebration : .drifting,
                    intensity: currentStep == 0 ? 1.2 : 0.7
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.6), value: currentStep)
            }

            // ── Slow-moving gradient aurora ──
            auroraBackground
                .ignoresSafeArea()

            // ── Step content ──
            if currentStep == 0 {
                // Splash: vertically centred
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    splashStep
                    Spacer(minLength: 0)
                }
                .transition(.opacity)
            } else {
                // Steps 1-4: top-aligned, scrollable, with pinned nav buttons
                VStack(spacing: 0) {
                    progressDots
                        .padding(.top, 56)
                        .padding(.bottom, 8)
                        .transition(.opacity.combined(with: .move(edge: .top)))

                    ScrollView(showsIndicators: false) {
                        ZStack {
                            switch currentStep {
                            case 1: nameStep
                            case 2: domainsStep
                            case 3: goalsStep
                            case 4: habitsStep
                            case 5: visionStep
                            case 6: launchStep
                            default: EmptyView()
                            }
                        }
                        .animation(
                            reduceMotion ? .none : .spring(response: 0.4, dampingFraction: 0.75),
                            value: currentStep
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, AppSpacing.xl)
                    }

                    // Pinned nav buttons — never overlap content
                    navigationButtons
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.top, 8)
                        .padding(.bottom, 40)
                        .background(
                            // soft fade so buttons don't feel cut off
                            LinearGradient(
                                colors: [Color.black.opacity(0), Color.black.opacity(0.5)],
                                startPoint: .top, endPoint: .bottom
                            )
                            .ignoresSafeArea()
                        )
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
                .transition(.opacity)
            }
        }
        .onAppear { startSplashAnimation() }
        .preferredColorScheme(.dark)
    }

    // MARK: - Aurora Background

    @State private var auroraOffset: CGFloat = 0

    private var auroraBackground: some View {
        GeometryReader { geo in
            ZStack {
                // Primary orb — career indigo
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: "5B5FE3").opacity(backgroundPulse ? 0.30 : 0.22),
                                Color.clear
                            ],
                            center: .center, startRadius: 0, endRadius: 280
                        )
                    )
                    .frame(width: 560, height: 560)
                    .position(
                        x: geo.size.width * 0.15,
                        y: geo.size.height * 0.25 + (backgroundPulse ? -20 : 20)
                    )
                    .blur(radius: 70)

                // Secondary orb — mastery purple
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: "9333EA").opacity(backgroundPulse ? 0.26 : 0.18),
                                Color.clear
                            ],
                            center: .center, startRadius: 0, endRadius: 240
                        )
                    )
                    .frame(width: 480, height: 480)
                    .position(
                        x: geo.size.width * 0.85,
                        y: geo.size.height * 0.65 + (backgroundPulse ? 20 : -20)
                    )
                    .blur(radius: 60)

                // Celebration orb — emerald (visible on step 6)
                if currentStep == 6 {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(hex: "059669").opacity(0.16), Color.clear],
                                center: .center, startRadius: 0, endRadius: 200
                            )
                        )
                        .frame(width: 400, height: 400)
                        .position(x: geo.size.width * 0.5, y: geo.size.height * 0.45)
                        .blur(radius: 60)
                        .transition(.opacity)
                }
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                backgroundPulse = true
            }
        }
    }

    // MARK: - Progress Dots

    private var progressDots: some View {
        HStack(spacing: 8) {
            ForEach(1..<totalSteps, id: \.self) { step in
                Capsule()
                    .fill(
                        step <= currentStep
                            ? LinearGradient(
                                colors: [Color(hex: "818CF8"), Color(hex: "A78BFA")],
                                startPoint: .leading, endPoint: .trailing
                              )
                            : LinearGradient(
                                colors: [Color.white.opacity(0.2), Color.white.opacity(0.2)],
                                startPoint: .leading, endPoint: .trailing
                              )
                    )
                    .frame(width: step == currentStep ? 32 : 8, height: 8)
                    .shadow(color: step == currentStep ? Color(hex: "818CF8").opacity(0.6) : .clear, radius: 6, x: 0, y: 0)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentStep)
            }
        }
    }

    // MARK: - Step 0: Splash

    private var splashStep: some View {
        VStack(spacing: 32) {
            // Logo
            // Fixed outer frame prevents layout shifts during animations
            ZStack {
                // Sonar-ping halo — scale-based, never changes layout frame
                Circle()
                    .stroke(Color(hex: "5B5FE3").opacity(0.5), lineWidth: 1.5)
                    .frame(width: 148, height: 148)
                    .scaleEffect(ringPulse ? 1.55 : 1.0)
                    .opacity(ringPulse ? 0 : logoOpacity * 0.9)

                // Outer rotating angular ring
                Circle()
                    .stroke(
                        AngularGradient(
                            colors: [
                                Color(hex: "5B5FE3"),
                                Color(hex: "9333EA"),
                                Color(hex: "EC4899"),
                                Color(hex: "5B5FE3")
                            ],
                            center: .center
                        ),
                        lineWidth: 2
                    )
                    .frame(width: 148, height: 148)
                    .rotationEffect(.degrees(logoRotation))
                    .opacity(logoOpacity * 0.9)

                // Inner filled glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: "3730A3").opacity(0.6),
                                Color(hex: "5B5FE3").opacity(0.3),
                                Color.clear
                            ],
                            center: .center, startRadius: 0, endRadius: 72
                        )
                    )
                    .frame(width: 144, height: 144)

                // Icon
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 68, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "C7D2FE"), Color(hex: "E9D5FF")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .frame(width: 200, height: 200) // fixed container — nothing inside can shift the VStack layout
            .scaleEffect(logoScale)
            .opacity(logoOpacity)

            // Title
            VStack(spacing: 14) {
                Text("Polymath")
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.white, Color(hex: "C4B5FD"), Color(hex: "A5B4FC")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .opacity(titleOpacity)

                Text("Your personal operating system\nfor a multi-dimensional life")
                    .font(.system(size: 17, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .tracking(0.2)
                    .opacity(subtitleOpacity)
            }

            // CTA tap to begin
            if beginButtonVisible {
                Button {
                    advanceStep()
                } label: {
                    HStack(spacing: 10) {
                        Text("Begin")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 44)
                    .padding(.vertical, 18)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "5B5FE3"), Color(hex: "7C3AED")],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
                    .shadow(color: Color(hex: "5B5FE3").opacity(0.55), radius: 24, x: 0, y: 8)
                }
                .buttonStyle(ScaleButtonStyle())
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .padding(.horizontal, 40)
    }

    // MARK: - Step 1: Name

    private var nameStep: some View {
        VStack(spacing: AppSpacing.xl) {
            stepHeader(
                icon: "person.fill",
                iconColor: Color(hex: "A5B4FC"),
                title: "What should we call you?",
                subtitle: "Personalise your Polymath experience"
            )

            glassCard {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your name")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.4))

                    TextField("Enter your name", text: $userName)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(Color.white)
                        .tint(Color(hex: "A5B4FC"))
                        .textFieldStyle(.plain)
                        .padding(.bottom, 8)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(Color(hex: "A5B4FC").opacity(0.25))
                                .frame(height: 1)
                        }
                }
                .padding(AppSpacing.lg)
            }
            .padding(.horizontal, AppSpacing.xl)
        }
    }

    // MARK: - Step 2: Domains

    private var domainsStep: some View {
        VStack(spacing: AppSpacing.lg) {
            stepHeader(
                icon: "square.grid.2x2.fill",
                iconColor: Color(hex: "818CF8"),
                title: "Choose Your Domains",
                subtitle: "Select the life areas you want to master"
            )

            VStack(spacing: 10) {
                ForEach(Array(DomainType.allCases.enumerated()), id: \.element) { index, type in
                    CinematicDomainCard(
                        type: type,
                        isSelected: selectedDomains.contains(type),
                        appearDelay: reduceMotion ? 0 : Double(index) * 0.05
                    ) {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) {
                            if selectedDomains.contains(type) {
                                selectedDomains.remove(type)
                            } else {
                                selectedDomains.insert(type)
                                audio.playSelection()
                                HapticsManager.shared.play(.selection)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, AppSpacing.lg)

            if !selectedDomains.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color(hex: "818CF8"))
                    Text("\(selectedDomains.count) domain\(selectedDomains.count == 1 ? "" : "s") selected")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                }
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
    }

    // MARK: - Step 3: Goals

    private var goalsStep: some View {
        VStack(spacing: AppSpacing.lg) {
            stepHeader(
                icon: "target",
                iconColor: Color(hex: "F59E0B"),
                title: "Your First Goals",
                subtitle: "Set one goal per domain — you can add more later"
            )

            VStack(spacing: 10) {
                ForEach(sortedSelectedDomains, id: \.self) { domainType in
                    glassCard {
                        VStack(alignment: .leading, spacing: 16) {
                            // Compact domain header
                            HStack(spacing: 7) {
                                Image(systemName: defaultIcon(for: domainType))
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(domainType.accentColor)
                                Text(domainType.rawValue.capitalized)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(domainType.accentColor)
                                    .textCase(.uppercase)
                                    .tracking(1.0)
                            }

                            // Domain name field
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Domain name")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.4))
                                TextField(
                                    domainType.rawValue.capitalized,
                                    text: Binding(
                                        get: { domainNames[domainType] ?? "" },
                                        set: { domainNames[domainType] = $0 }
                                    )
                                )
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color.white)
                                .tint(domainType.accentColor)
                                .textFieldStyle(.plain)
                                .padding(.bottom, 6)
                                .overlay(alignment: .bottom) {
                                    Rectangle()
                                        .fill(domainType.accentColor.opacity(0.25))
                                        .frame(height: 1)
                                }
                            }

                            // Goal field — underline style, no border
                            VStack(alignment: .leading, spacing: 6) {
                                Text(goalQuestion(for: domainType))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.4))

                                TextField(
                                    goalPrompt(for: domainType),
                                    text: Binding(
                                        get: { domainGoals[domainType] ?? "" },
                                        set: { domainGoals[domainType] = $0 }
                                    )
                                )
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color.white)
                                .tint(domainType.accentColor)
                                .textFieldStyle(.plain)
                                .padding(.bottom, 6)
                                .overlay(alignment: .bottom) {
                                    Rectangle()
                                        .fill(domainType.accentColor.opacity(0.25))
                                        .frame(height: 1)
                                }
                            }

                            // Metric row
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Track with")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.3))

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 5) {
                                        ForEach(suggestedMetrics(for: domainType), id: \.self) { metric in
                                            let isSelected = domainMetrics[domainType] == metric
                                            Button {
                                                withAnimation(.spring(response: 0.22, dampingFraction: 0.72)) {
                                                    domainMetrics[domainType] = isSelected ? nil : metric
                                                }
                                            } label: {
                                                Text(metric)
                                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                                    .foregroundStyle(isSelected ? domainType.accentColor : Color.white.opacity(0.45))
                                                    .padding(.horizontal, 9)
                                                    .padding(.vertical, 4)
                                                    .background(
                                                        Capsule()
                                                            .fill(isSelected ? domainType.accentColor.opacity(0.15) : Color.white.opacity(0.05))
                                                    )
                                                    .overlay(
                                                        Capsule()
                                                            .stroke(isSelected ? domainType.accentColor.opacity(0.45) : Color.white.opacity(0.1), lineWidth: 1)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                        }

                                        // Custom input — only shown when no chip is selected
                                        if domainMetrics[domainType] == nil || !suggestedMetrics(for: domainType).contains(domainMetrics[domainType] ?? "") {
                                            TextField(
                                                "Custom…",
                                                text: Binding(
                                                    get: { suggestedMetrics(for: domainType).contains(domainMetrics[domainType] ?? "") ? "" : (domainMetrics[domainType] ?? "") },
                                                    set: { domainMetrics[domainType] = $0.isEmpty ? nil : $0 }
                                                )
                                            )
                                            .font(.system(size: 11, weight: .medium, design: .rounded))
                                            .foregroundStyle(Color.white.opacity(0.55))
                                            .tint(domainType.accentColor)
                                            .textFieldStyle(.plain)
                                            .frame(minWidth: 70, maxWidth: 110)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background(
                                                Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1)
                                            )
                                        }
                                    }
                                }

                                // Target value — shown when a metric is selected
                                let hasMetric = !(domainMetrics[domainType] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                if hasMetric {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("Target")
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(Color.white.opacity(0.3))

                                        TextField(
                                            "e.g. 100",
                                            text: Binding(
                                                get: { domainTargetValues[domainType] ?? "" },
                                                set: { domainTargetValues[domainType] = $0.isEmpty ? nil : $0 }
                                            )
                                        )
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(Color.white)
                                        .tint(domainType.accentColor)
                                        .textFieldStyle(.plain)
                                        #if os(iOS)
                                        .keyboardType(.decimalPad)
                                        #endif
                                        .padding(.bottom, 6)
                                        .overlay(alignment: .bottom) {
                                            Rectangle()
                                                .fill(domainType.accentColor.opacity(0.25))
                                                .frame(height: 1)
                                        }
                                    }
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                                }
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .padding(.horizontal, AppSpacing.lg)
        }
    }

    // MARK: - Step 4: Habits

    private var habitsStep: some View {
        VStack(spacing: AppSpacing.lg) {
            stepHeader(
                icon: "repeat.circle.fill",
                iconColor: Color(hex: "34D399"),
                title: "Build Your Rhythm",
                subtitle: "Pick habits to start — small and consistent beats big and sporadic"
            )

            VStack(spacing: 10) {
                ForEach(sortedSelectedDomains, id: \.self) { domainType in
                    let domainHabits = suggestedHabits.filter { $0.domain == domainType }
                    if !domainHabits.isEmpty {
                        glassCard {
                            VStack(alignment: .leading, spacing: 12) {
                                // Domain header — matches goals step style
                                HStack(spacing: 7) {
                                    Image(systemName: defaultIcon(for: domainType))
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(domainType.accentColor)
                                    Text(domainType.rawValue.capitalized)
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(domainType.accentColor)
                                        .textCase(.uppercase)
                                        .tracking(1.0)
                                }

                                // Habit chips — 2-column grid
                                LazyVGrid(
                                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                                    spacing: 8
                                ) {
                                    ForEach(domainHabits) { habit in
                                        HabitChipButton(
                                            habit: habit,
                                            isSelected: selectedSuggestedHabits.contains(habit)
                                        ) {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
                                                if selectedSuggestedHabits.contains(habit) {
                                                    selectedSuggestedHabits.remove(habit)
                                                } else {
                                                    selectedSuggestedHabits.insert(habit)
                                                    audio.playSelection()
                                                    HapticsManager.shared.play(.selection)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(16)
                        }
                    }
                }
            }
            .padding(.horizontal, AppSpacing.lg)

            if !selectedSuggestedHabits.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Color(hex: "34D399"))
                    Text("\(selectedSuggestedHabits.count) habit\(selectedSuggestedHabits.count == 1 ? "" : "s") selected")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                }
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
    }

    // MARK: - Step 5: Vision

    private var visionStep: some View {
        VStack(spacing: AppSpacing.xl) {
            stepHeader(
                icon: "eye.fill",
                iconColor: Color(hex: "34D399"),
                title: "Define Your Vision",
                subtitle: "What does your ideal life look like?"
            )

            glassCard {
                VStack(alignment: .leading, spacing: 18) {
                    // Vision text — plain style, no border
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Describe your ideal life")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.4))

                        TextField(
                            "e.g. Become a well-rounded professional who excels in tech, creates meaningful art, and lives a healthy life.",
                            text: $visionText,
                            axis: .vertical
                        )
                        .font(.system(size: 15))
                        .foregroundStyle(Color.white)
                        .tint(Color(hex: "34D399"))
                        .textFieldStyle(.plain)
                        .lineLimit(3...6)
                        .padding(.bottom, 8)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(Color(hex: "34D399").opacity(0.2))
                                .frame(height: 1)
                        }
                    }

                    // Timeframe
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Timeframe")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.4))

                        HStack(spacing: 6) {
                            ForEach([1, 3, 5, 10], id: \.self) { years in
                                Button {
                                    withAnimation(.spring(response: 0.3)) { timeframeYears = years }
                                } label: {
                                    Text("\(years)y")
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundStyle(timeframeYears == years ? .black : Color.white.opacity(0.6))
                                        .frame(width: 44, height: 32)
                                        .background(
                                            Capsule()
                                                .fill(timeframeYears == years ? Color.white : Color.white.opacity(0.08))
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(AppSpacing.lg)
            }
            .padding(.horizontal, AppSpacing.xl)
        }
    }

    // MARK: - Step 6: Launch

    @State private var launchIconScale: CGFloat = 0.5
    @State private var launchIconOpacity: CGFloat = 0
    @State private var domainOrbsVisible = false

    private var launchStep: some View {
        VStack(spacing: AppSpacing.xl) {
            Spacer()

            // Celebration icon cluster
            ZStack {
                // Domain color rings flying outward
                if domainOrbsVisible && !reduceMotion {
                    ForEach(Array(selectedDomains.enumerated()), id: \.element) { index, type in
                        Circle()
                            .fill(type.accentColor.opacity(0.7))
                            .frame(width: 20, height: 20)
                            .offset(
                                x: cos(Double(index) * (2 * .pi / Double(max(selectedDomains.count, 1)))) * 80,
                                y: sin(Double(index) * (2 * .pi / Double(max(selectedDomains.count, 1)))) * 80
                            )
                            .blur(radius: 3)
                            .transition(.scale.combined(with: .opacity))
                    }
                }

                Circle()
                    .fill(Color(hex: "059669").opacity(0.25))
                    .frame(width: 120, height: 120)

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: "34D399"), Color(hex: "059669")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .scaleEffect(launchIconScale)
                    .opacity(launchIconOpacity)
            }

            VStack(spacing: AppSpacing.sm) {
                Text(userName.isEmpty ? "You're All Set!" : "Let's go, \(userName)!")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white)

                Text("Your personal operating system is ready")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.white.opacity(0.5))
            }

            // Summary chips — two centred rows
            let goalCount = domainGoals.values.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    summaryChip(icon: "square.grid.2x2", text: "\(selectedDomains.count) domain\(selectedDomains.count == 1 ? "" : "s")")
                    if goalCount > 0 {
                        summaryChip(icon: "target", text: "\(goalCount) goal\(goalCount == 1 ? "" : "s")")
                    }
                    if !selectedSuggestedHabits.isEmpty {
                        summaryChip(icon: "repeat.circle.fill", text: "\(selectedSuggestedHabits.count) habit\(selectedSuggestedHabits.count == 1 ? "" : "s")")
                    }
                }
                if timeframeYears > 0 || !visionText.isEmpty {
                    HStack(spacing: 8) {
                        if timeframeYears > 0 {
                            summaryChip(icon: "calendar", text: "\(timeframeYears)y plan")
                        }
                        if !visionText.isEmpty {
                            summaryChip(icon: "eye", text: "Vision set")
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)

            Spacer()
        }
        .onAppear { startLaunchAnimation() }
    }

    private func startLaunchAnimation() {
        audio.playCelebration()
        HapticsManager.shared.play(.levelUp)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
            launchIconScale = 1.0
            launchIconOpacity = 1
        }
        withAnimation(.spring(response: 0.7, dampingFraction: 0.6).delay(0.3)) {
            domainOrbsVisible = true
            celebrationBurst = true
        }
    }

    // MARK: - Navigation Buttons

    private var navigationButtons: some View {
        HStack {
            // Back
            if currentStep > 1 {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                        currentStep -= 1
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .bold))
                        Text("Back")
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                    }
                    .foregroundStyle(Color.white.opacity(0.65))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
                }
                .buttonStyle(.plain)
            }

            Spacer()

            // Continue / Get Started
            Button {
                if currentStep < totalSteps - 1 {
                    advanceStep()
                } else {
                    completeOnboarding()
                }
            } label: {
                HStack(spacing: 8) {
                    Text(currentStep == totalSteps - 1 ? "Get Started" : "Continue")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                    Image(systemName: currentStep == totalSteps - 1 ? "arrow.right" : "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 15)
                .background(
                    Capsule()
                        .fill(continueButtonGradient)
                )
                .shadow(color: continueButtonShadow.opacity(continueButtonDisabled ? 0 : 0.45), radius: 16, x: 0, y: 6)
                .opacity(continueButtonDisabled ? 0.4 : 1)
            }
            .buttonStyle(ScaleButtonStyle())
            .disabled(continueButtonDisabled)
        }
    }

    private var continueButtonGradient: LinearGradient {
        switch currentStep {
        case 6:
            return LinearGradient(
                colors: [Color(hex: "10B981"), Color(hex: "059669")],
                startPoint: .leading, endPoint: .trailing
            )
        default:
            return LinearGradient(
                colors: [Color(hex: "5B5FE3"), Color(hex: "7C3AED")],
                startPoint: .leading, endPoint: .trailing
            )
        }
    }

    private var continueButtonShadow: Color {
        currentStep == 6 ? Color(hex: "059669") : Color(hex: "5B5FE3")
    }

    private var continueButtonDisabled: Bool {
        currentStep == 2 && selectedDomains.isEmpty
    }

    // MARK: - Helpers

    private func advanceStep() {
        audio.playStepTransition()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            currentStep += 1
        }
    }

    private func startSplashAnimation() {
        audio.startAmbient(fadeDuration: 2.5)

        // Logo springs in — slightly slower for a more weighty feel
        withAnimation(.spring(response: 0.9, dampingFraction: 0.65).delay(0.3)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }

        if !reduceMotion {
            // Slow, majestic ring rotation — 20s per full revolution
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false).delay(0.3)) {
                logoRotation = 345
            }
            // Sonar-ping halo: 3s expand + fade, then snap-reset and repeat
            // The snap back to initial state is hidden because opacity=0 at ringPulse==true
            withAnimation(.easeOut(duration: 3.0).repeatForever(autoreverses: false).delay(1.2)) {
                ringPulse = true
            }
        }

        // Title and subtitle fade in slowly, giving the logo time to settle
        withAnimation(.easeOut(duration: 0.7).delay(1.0)) {
            titleOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.8).delay(1.5)) {
            subtitleOpacity = 1.0
        }
        // Begin button appears after all text has settled — no mid-animation layout jump
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                beginButtonVisible = true
            }
        }
    }

    // MARK: - Shared Sub-Views

    private func stepHeader(icon: String, iconColor: Color, title: String, subtitle: String) -> some View {
        VStack(spacing: AppSpacing.md) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.18))
                    .frame(width: 76, height: 76)
                Circle()
                    .stroke(iconColor.opacity(0.35), lineWidth: 1.5)
                    .frame(width: 76, height: 76)
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(iconColor)
            }
            .shadow(color: iconColor.opacity(0.4), radius: 16, x: 0, y: 6)

            VStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.center)

                Text(subtitle)
                    .font(.system(size: 15, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, AppSpacing.xl)
    }

    private func glassCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(Color.white.opacity(0.09))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.lg)
                            .stroke(Color.white.opacity(0.18), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.3), radius: 20, x: 0, y: 8)
            )
    }

    private func summaryChip(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11))
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)
        }
        .foregroundStyle(Color.white.opacity(0.75))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .fixedSize(horizontal: true, vertical: false)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.1))
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
        )
    }

    // MARK: - Onboarding Data Helpers

    private var sortedSelectedDomains: [DomainType] {
        DomainType.allCases.filter { selectedDomains.contains($0) }
    }

    private var suggestedHabits: [SuggestedHabit] {
        var habits: [SuggestedHabit] = []
        for domain in sortedSelectedDomains {
            switch domain {
            case .career:
                habits += [
                    SuggestedHabit(id: "career_planning",  name: "Morning planning",  icon: "list.clipboard.fill",    domain: .career),
                    SuggestedHabit(id: "career_deepwork",  name: "Deep work block",   icon: "brain.head.profile",     domain: .career),
                    SuggestedHabit(id: "career_review",    name: "Weekly review",     icon: "calendar",               domain: .career),
                    SuggestedHabit(id: "career_journal",   name: "Evening journal",   icon: "pencil.and.outline",     domain: .career),
                ]
            case .academic:
                habits += [
                    SuggestedHabit(id: "academic_study",   name: "Study session",     icon: "books.vertical.fill",    domain: .academic),
                    SuggestedHabit(id: "academic_notes",   name: "Review notes",      icon: "doc.text.fill",          domain: .academic),
                    SuggestedHabit(id: "academic_read",    name: "Read 20 pages",     icon: "book.fill",              domain: .academic),
                    SuggestedHabit(id: "academic_focus",   name: "Focus session",     icon: "timer",                  domain: .academic),
                ]
            case .fitness:
                habits += [
                    SuggestedHabit(id: "fitness_workout",  name: "Daily workout",     icon: "figure.run",             domain: .fitness),
                    SuggestedHabit(id: "fitness_walk",     name: "Evening walk",      icon: "figure.walk",            domain: .fitness),
                    SuggestedHabit(id: "fitness_hydrate",  name: "Drink water",       icon: "drop.fill",              domain: .fitness),
                    SuggestedHabit(id: "fitness_sleep",    name: "Sleep by 11pm",     icon: "moon.zzz.fill",          domain: .fitness),
                ]
            case .creative:
                habits += [
                    SuggestedHabit(id: "creative_practice",name: "Creative practice", icon: "paintbrush.fill",        domain: .creative),
                    SuggestedHabit(id: "creative_write",   name: "Free writing",      icon: "pencil",                 domain: .creative),
                    SuggestedHabit(id: "creative_ideas",   name: "Idea capture",      icon: "lightbulb.fill",         domain: .creative),
                    SuggestedHabit(id: "creative_sketch",  name: "Sketch / prototype",icon: "scribble",               domain: .creative),
                ]
            case .mastery:
                habits += [
                    SuggestedHabit(id: "mastery_practice", name: "Skill practice",    icon: "star.fill",              domain: .mastery),
                    SuggestedHabit(id: "mastery_read",     name: "Read 20 pages",     icon: "book.fill",              domain: .mastery),
                    SuggestedHabit(id: "mastery_reflect",  name: "Daily reflection",  icon: "moon.stars.fill",        domain: .mastery),
                    SuggestedHabit(id: "mastery_teach",    name: "Teach someone",     icon: "person.wave.2.fill",     domain: .mastery),
                ]
            case .custom:
                habits += [
                    SuggestedHabit(id: "custom_checkin",   name: "Daily check-in",    icon: "checkmark.circle.fill",  domain: .custom),
                    SuggestedHabit(id: "custom_journal",   name: "Journal entry",     icon: "note.text",              domain: .custom),
                    SuggestedHabit(id: "custom_gratitude", name: "Gratitude note",    icon: "heart.fill",             domain: .custom),
                    SuggestedHabit(id: "custom_review",    name: "Weekly review",     icon: "calendar.badge.checkmark", domain: .custom),
                ]
            }
        }
        return habits
    }

    private func goalPrompt(for domain: DomainType) -> String {
        switch domain {
        case .career:   return "e.g. Get promoted to senior engineer"
        case .academic: return "e.g. Complete my machine learning course"
        case .fitness:  return "e.g. Run a 5K in under 30 minutes"
        case .creative: return "e.g. Finish my first short film"
        case .mastery:  return "e.g. Become conversational in Spanish"
        case .custom:   return "e.g. My main goal this year…"
        }
    }

    private func goalQuestion(for domain: DomainType) -> String {
        switch domain {
        case .career:   return "What's your #1 career goal?"
        case .academic: return "What do you want to learn?"
        case .fitness:  return "What's your fitness goal?"
        case .creative: return "What do you want to create?"
        case .mastery:  return "What skill are you mastering?"
        case .custom:   return "What's your main goal?"
        }
    }

    private func suggestedMetrics(for domain: DomainType) -> [String] {
        switch domain {
        case .career:   return ["Revenue", "Projects Shipped", "Promotions", "Skills Learned"]
        case .academic: return ["GPA", "Credits Earned", "Papers Written", "Tests Passed"]
        case .fitness:  return ["Workouts/Week", "Weight (kg)", "Body Fat %", "Personal Records"]
        case .creative: return ["Works Published", "Projects Launched", "Followers", "Hours Created"]
        case .mastery:  return ["Hours Practiced", "Books Read", "Level Reached", "Tests Passed"]
        case .custom:   return ["Tasks Done", "Days Completed", "Score", "Hours Logged"]
        }
    }

    // MARK: - Complete Onboarding

    private func completeOnboarding() {
        audio.stopAmbient(fadeDuration: 0.8)

        if !visionText.isEmpty {
            let vision = Vision(title: "My Vision", details: visionText, timeframeYears: timeframeYears)
            modelContext.insert(vision)
        }

        // Create domains, keeping a map so we can link projects/habits
        var domainMap: [DomainType: Domain] = [:]
        for (index, domainType) in selectedDomains.enumerated() {
            let metric = domainMetrics[domainType]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let enteredName = domainNames[domainType]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let domain = Domain(
                name: enteredName.isEmpty ? domainType.rawValue.capitalized : enteredName,
                type: domainType,
                icon: defaultIcon(for: domainType),
                successMetric: metric,
                sortOrder: index
            )
            modelContext.insert(domain)
            if !metric.isEmpty,
               let targetStr = domainTargetValues[domainType],
               let targetDouble = Double(targetStr.trimmingCharacters(in: .whitespacesAndNewlines)) {
                domain.targetValue = targetDouble
            }
            domainMap[domainType] = domain
        }

        // Create first goal (project) per domain — insert BEFORE setting relationship
        for domainType in selectedDomains {
            let goalText = domainGoals[domainType]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !goalText.isEmpty, let domain = domainMap[domainType] else { continue }
            let project = Project(title: goalText, priority: .high)
            modelContext.insert(project)
            project.domain = domain
        }

        // Create selected habits — insert BEFORE setting relationship
        for suggestedHabit in selectedSuggestedHabits {
            guard let domain = domainMap[suggestedHabit.domain] else { continue }
            let habit = Habit(name: suggestedHabit.name, icon: suggestedHabit.icon)
            modelContext.insert(habit)
            habit.domain = domain
        }

        if !userName.isEmpty {
            UserDefaults.standard.set(userName, forKey: AppSettingKeys.profileNickname)
        }

        modelContext.saveOrLog(operation: "save")
        UserDefaults.standard.set(true, forKey: AppSettingKeys.hasCompletedOnboarding)

        withAnimation(.easeInOut(duration: 0.4)) {
            isPresented = false
        }
    }

    private func defaultIcon(for type: DomainType) -> String {
        switch type {
        case .career: return "briefcase.fill"
        case .academic: return "graduationcap.fill"
        case .fitness: return "figure.run"
        case .creative: return "paintpalette.fill"
        case .mastery: return "star.fill"
        case .custom: return "square.grid.2x2.fill"
        }
    }
}

// MARK: - Suggested Habit Model

struct SuggestedHabit: Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String
    let domain: DomainType
}

// MARK: - Habit Chip Button

private struct HabitChipButton: View {
    let habit: SuggestedHabit
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 7) {
                Image(systemName: habit.icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isSelected ? .white : habit.domain.accentColor)
                Text(habit.name)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(isSelected ? .white : Color.white.opacity(0.82))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 11)
                    .fill(isSelected ? habit.domain.accentColor : Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11)
                            .stroke(
                                isSelected ? habit.domain.accentColor.opacity(0.4) : Color.white.opacity(0.09),
                                lineWidth: 1
                            )
                    )
            )
            .shadow(color: isSelected ? habit.domain.accentColor.opacity(0.3) : .clear, radius: 8, x: 0, y: 3)
        }
        .buttonStyle(DomainCardPressStyle())
    }
}

// MARK: - Cinematic Domain Card

struct CinematicDomainCard: View {
    let type: DomainType
    let isSelected: Bool
    let appearDelay: Double
    let action: () -> Void

    @State private var appeared = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Icon
                ZStack {
                    Circle()
                        .fill(isSelected ? type.accentColor : type.accentColor.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: iconFor(type))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? .white : type.accentColor)
                }

                // Labels
                VStack(alignment: .leading, spacing: 3) {
                    Text(type.rawValue.capitalized)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.85))
                    Text(descriptionFor(type))
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(Color.white.opacity(0.45))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(type.accentColor)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? type.accentColor.opacity(0.15) : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(
                                isSelected ? type.accentColor.opacity(0.7) : Color.white.opacity(0.08),
                                lineWidth: isSelected ? 1.5 : 1
                            )
                    )
            )
            .shadow(
                color: isSelected ? type.accentColor.opacity(0.35) : .clear,
                radius: 10, x: 0, y: 4
            )
        }
        .buttonStyle(DomainCardPressStyle())
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 30)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(appearDelay)) {
                appeared = true
            }
        }
    }

    private func iconFor(_ type: DomainType) -> String {
        switch type {
        case .career: return "briefcase.fill"
        case .academic: return "graduationcap.fill"
        case .fitness: return "figure.run"
        case .creative: return "paintpalette.fill"
        case .mastery: return "star.fill"
        case .custom: return "square.grid.2x2.fill"
        }
    }

    private func descriptionFor(_ type: DomainType) -> String {
        switch type {
        case .career: return "Work & Professional"
        case .academic: return "Learning & Education"
        case .fitness: return "Health & Wellness"
        case .creative: return "Art & Expression"
        case .mastery: return "Skills & Growth"
        case .custom: return "Custom Domain"
        }
    }
}

// MARK: - Domain Card Press Style
// Uses ButtonStyle so SwiftUI's gesture coordinator properly yields to ScrollView pans.

private struct DomainCardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Scale Button Style

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Preview

#Preview {
    OnboardingView(isPresented: .constant(true))
}
