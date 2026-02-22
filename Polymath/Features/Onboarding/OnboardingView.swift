import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var currentStep = 0
    @State private var userName = ""
    @State private var selectedDomains: Set<DomainType> = []
    @State private var visionText = ""
    @State private var timeframeYears = 5
    
    private let totalSteps = 4
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    AppColors.background,
                    AppColors.careerAccent.opacity(0.1),
                    AppColors.background
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Progress indicator
                progressIndicator
                    .padding(.top, AppSpacing.lg)
                
                // Content
                Group {
                    switch currentStep {
                    case 0: welcomeStep
                    case 1: domainsStep
                    case 2: visionStep
                    case 3: finishStep
                    default: welcomeStep
                    }
                }
                .animation(.easeInOut, value: currentStep)
                
                // Navigation
                navigationButtons
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.bottom, AppSpacing.xl)
            }
        }
    }
    
    // MARK: - Progress Indicator
    
    private var progressIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<totalSteps, id: \.self) { step in
                Capsule()
                    .fill(step <= currentStep ? AppColors.careerAccent : AppColors.surface.opacity(0.3))
                    .frame(width: step == currentStep ? 24 : 8, height: 8)
                    .animation(.spring(), value: currentStep)
            }
        }
    }
    
    // MARK: - Step 1: Welcome
    
    private var welcomeStep: some View {
        VStack(spacing: AppSpacing.xl) {
            Spacer()
            
            // Logo animation
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [AppColors.careerAccent.opacity(0.3), .clear],
                            center: .center,
                            startRadius: 40,
                            endRadius: 100
                        )
                    )
                    .frame(width: 200, height: 200)
                
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 70))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppColors.careerAccent, AppColors.creativeAccent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            
            VStack(spacing: AppSpacing.md) {
                Text("Welcome to")
                    .font(.system(size: 18))
                    .foregroundStyle(AppColors.textSecondary)
                
                Text("Polymath")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Your personal operating system for a multi-dimensional life")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, AppSpacing.xl)
            }
            
            Spacer()
            
            // Features preview
            VStack(spacing: AppSpacing.md) {
                featureRow(icon: "square.grid.2x2.fill", text: "Manage multiple life domains")
                featureRow(icon: "chart.line.uptrend.xyaxis", text: "Track progress across your domains")
                featureRow(icon: "star.fill", text: "Build skills & unlock achievements")
            }
            .padding(.horizontal, AppSpacing.xl)
            
            Spacer()
        }
    }
    
    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(AppColors.careerAccent)
                .frame(width: 28)
            
            Text(text)
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.textPrimary)
            
            Spacer()
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    // MARK: - Step 2: Domains
    
    private var domainsStep: some View {
        VStack(spacing: AppSpacing.xl) {
            VStack(spacing: AppSpacing.sm) {
                Text("Choose Your Domains")
                    .font(AppTypography.title).fontWeight(.bold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Select the life areas you want to focus on")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            }
            .padding(.top, AppSpacing.xl)
            
            // Domain grid
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: AppSpacing.md) {
                ForEach(DomainType.allCases, id: \.self) { type in
                    DomainSelectionCard(
                        type: type,
                        isSelected: selectedDomains.contains(type)
                    ) {
                        withAnimation(.spring()) {
                            if selectedDomains.contains(type) {
                                selectedDomains.remove(type)
                            } else {
                                selectedDomains.insert(type)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, AppSpacing.lg)
            
            Spacer()
            
            if !selectedDomains.isEmpty {
                Text("\(selectedDomains.count) domain(s) selected")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
    }
    
    // MARK: - Step 3: Vision
    
    private var visionStep: some View {
        VStack(spacing: AppSpacing.xl) {
            VStack(spacing: AppSpacing.sm) {
                Text("Define Your Vision")
                    .font(AppTypography.title).fontWeight(.bold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("What do you want to achieve?")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            }
            .padding(.top, AppSpacing.xl)
            
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Text("Your vision statement")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                
                TextField("e.g., Become a well-rounded professional who excels in tech, stays fit, and creates meaningful art", text: $visionText, axis: .vertical)
                    .font(AppTypography.subheadline)
                    .lineLimit(3...6)
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .fill(AppColors.surface.opacity(0.2))
                    )
                
                Text("Timeframe")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.top, AppSpacing.md)
                
                HStack(spacing: AppSpacing.md) {
                    ForEach([1, 3, 5, 10], id: \.self) { years in
                        Button {
                            timeframeYears = years
                        } label: {
                            Text("\(years) year\(years > 1 ? "s" : "")")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(timeframeYears == years ? .white : AppColors.textSecondary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(
                                    Capsule()
                                        .fill(timeframeYears == years ? AppColors.careerAccent : AppColors.surface.opacity(0.2))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, AppSpacing.xl)
            
            Spacer()
            
            // Inspiration
            VStack(spacing: AppSpacing.sm) {
                Text("💡 Tip")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                
                Text("A good vision is specific, inspiring, and achievable within your timeframe.")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textTertiary)
                    .multilineTextAlignment(.center)
            }
            .padding(AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(AppColors.surface.opacity(0.1))
            )
            .padding(.horizontal, AppSpacing.xl)
        }
    }
    
    // MARK: - Step 4: Finish
    
    private var finishStep: some View {
        VStack(spacing: AppSpacing.lg) {
            Spacer()
            
            // Success animation
            ZStack {
                Circle()
                    .fill(AppColors.success.opacity(0.2))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "checkmark.circle.fill")
                    .font(AppTypography.heroLarge)
                    .foregroundStyle(AppColors.success)
            }
            
            VStack(spacing: AppSpacing.md) {
                Text("You're All Set!")
                    .font(AppTypography.title).fontWeight(.bold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Your personal operating system is ready")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            // Summary
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                summaryRow(icon: "square.grid.2x2", label: "Domains", value: "\(selectedDomains.count) selected")
                
                if !visionText.isEmpty {
                    summaryRow(icon: "eye", label: "Vision", value: String(visionText.prefix(30)) + (visionText.count > 30 ? "..." : ""))
                }
                
                summaryRow(icon: "calendar", label: "Timeframe", value: "\(timeframeYears) year\(timeframeYears > 1 ? "s" : "")")
            }
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
            )
            .padding(.horizontal, AppSpacing.xl)
            
            Spacer()
            Spacer()
        }
    }
    
    private func summaryRow(icon: String, label: String, value: String) -> some View {
        HStack {
            Image(systemName: icon)
                .font(AppTypography.subheadline)
                .foregroundStyle(AppColors.careerAccent)
                .frame(width: 24)
            
            Text(label)
                .font(AppTypography.footnote)
                .foregroundStyle(AppColors.textSecondary)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(AppColors.textPrimary)
        }
    }
    
    // MARK: - Navigation
    
    private var navigationButtons: some View {
        VStack(spacing: AppSpacing.md) {
            // Hint text on finish step
            if currentStep == totalSteps - 1 {
                Text("You can always adjust these later in Settings")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            HStack(spacing: AppSpacing.md) {
                // Back button
                if currentStep > 0 {
                    Button {
                        withAnimation { currentStep -= 1 }
                    } label: {
                        HStack {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppColors.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
                
                Spacer()
                
                // Next/Finish button
                Button {
                    if currentStep < totalSteps - 1 {
                        withAnimation { currentStep += 1 }
                    } else {
                        completeOnboarding()
                    }
                } label: {
                    HStack {
                        Text(currentStep == totalSteps - 1 ? "Get Started" : "Continue")
                        Image(systemName: currentStep == totalSteps - 1 ? "arrow.right" : "chevron.right")
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [AppColors.careerAccent, AppColors.careerAccent.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
                }
                .buttonStyle(.plain)
                .disabled(currentStep == 1 && selectedDomains.isEmpty)
                .opacity(currentStep == 1 && selectedDomains.isEmpty ? 0.5 : 1)
            }
        }
    }
    
    // MARK: - Actions
    
    private func completeOnboarding() {
        // Create vision if provided
        if !visionText.isEmpty {
            let vision = Vision(title: "My Vision", details: visionText, timeframeYears: timeframeYears)
            modelContext.insert(vision)
        }
        
        // Create selected domains
        for (index, domainType) in selectedDomains.enumerated() {
            let domain = Domain(
                name: domainType.rawValue.capitalized,
                type: domainType,
                icon: defaultIcon(for: domainType),
                sortOrder: index
            )
            modelContext.insert(domain)
        }
        
        modelContext.saveOrLog(operation: "save")
        
        // Mark onboarding complete
        UserDefaults.standard.set(true, forKey: AppSettingKeys.hasCompletedOnboarding)
        
        withAnimation {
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

// MARK: - Domain Selection Card

struct DomainSelectionCard: View {
    let type: DomainType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: AppSpacing.md) {
                ZStack {
                    Circle()
                        .fill(isSelected ? type.accentColor : type.accentColor.opacity(0.15))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: iconFor(type))
                        .font(.system(size: 22))
                        .foregroundStyle(isSelected ? .white : type.accentColor)
                }
                
                Text(type.rawValue.capitalized)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? AppColors.textPrimary : AppColors.textSecondary)
                
                Text(descriptionFor(type))
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .padding(AppSpacing.md)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(isSelected ? type.accentColor.opacity(0.15) : AppColors.surface.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.lg)
                            .stroke(isSelected ? type.accentColor : Color.clear, lineWidth: 2)
                    )
            )
        }
        .buttonStyle(.plain)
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

#Preview {
    OnboardingView(isPresented: .constant(true))
}
