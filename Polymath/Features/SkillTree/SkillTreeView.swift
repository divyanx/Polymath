import SwiftUI
import SwiftData

struct SkillTreeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var domains: [Domain]
    @Query private var allSkills: [Skill]
    
    @State private var selectedDomain: Domain?
    @State private var showAddSkill = false
    @State private var selectedSkill: Skill?
    @State private var showLevelUpAnimation = false
    @State private var levelUpSkill: Skill?
    
    private var totalXP: Int {
        allSkills.reduce(0) { $0 + $1.currentXP }
    }
    
    private var totalLevel: Int {
        allSkills.reduce(0) { $0 + $1.level }
    }
    
    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Overall stats
                    overallStatsCard
                    
                    // Domain filter
                    domainFilter
                    
                    // Skills by domain
                    skillsSection
                }
                .padding(AppSpacing.lg)
            }
            .background(AppColors.background)
            
            // Level up animation overlay
            if showLevelUpAnimation, let skill = levelUpSkill {
                levelUpOverlay(skill: skill)
            }
        }
        .sheet(isPresented: $showAddSkill) {
            AddSkillSheet(preselectedDomain: selectedDomain)
        }
        .sheet(item: $selectedSkill) { skill in
            SkillDetailSheet(skill: skill) { earnedXP in
                addXP(to: skill, amount: earnedXP)
            }
        }
    }
    
    // MARK: - Overall Stats
    
    private var overallStatsCard: some View {
        VStack(spacing: AppSpacing.lg) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Skill Mastery")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Text("Level up by completing tasks and earning XP")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                Spacer()
                
                Button {
                    showAddSkill = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(AppColors.masteryAccent)
                }
                .buttonStyle(.plain)
            }
            
            // Stats row
            HStack(spacing: AppSpacing.xl) {
                statItem(
                    value: "\(allSkills.count)",
                    label: "Skills",
                    icon: "star.fill",
                    color: .yellow
                )
                
                statItem(
                    value: "\(totalLevel)",
                    label: "Total Levels",
                    icon: "arrow.up.circle.fill",
                    color: .green
                )
                
                statItem(
                    value: formatXP(totalXP),
                    label: "Total XP",
                    icon: "sparkles",
                    color: .purple
                )
                
                statItem(
                    value: polymathRank,
                    label: "Rank",
                    icon: "crown.fill",
                    color: .orange
                )
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(
                    LinearGradient(
                        colors: [AppColors.masteryAccent.opacity(0.15), AppColors.masteryAccent.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(AppColors.masteryAccent.opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    private func statItem(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(color)
            
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Domain Filter
    
    private var domainFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.sm) {
                // All domains
                filterChip(label: "All", isSelected: selectedDomain == nil) {
                    withAnimation { selectedDomain = nil }
                }
                
                ForEach(domains) { domain in
                    filterChip(
                        label: domain.name,
                        icon: domain.icon,
                        color: domain.type.accentColor,
                        isSelected: selectedDomain?.id == domain.id
                    ) {
                        withAnimation { selectedDomain = domain }
                    }
                }
            }
            .padding(.horizontal, 2)
        }
    }
    
    private func filterChip(label: String, icon: String? = nil, color: Color = AppColors.textSecondary, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(AppTypography.caption2)
                }
                Text(label)
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(isSelected ? .white : color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isSelected ? color : color.opacity(0.15))
            )
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Skills Section
    
    private var skillsSection: some View {
        let filteredSkills = selectedDomain == nil 
            ? allSkills 
            : allSkills.filter { $0.domain?.id == selectedDomain?.id }
        
        let groupedSkills = Dictionary(grouping: filteredSkills) { $0.domain?.name ?? "Uncategorized" }
        
        return VStack(alignment: .leading, spacing: AppSpacing.lg) {
            if filteredSkills.isEmpty {
                emptySkillsView
            } else {
                ForEach(Array(groupedSkills.keys.sorted()), id: \.self) { domainName in
                    if let skills = groupedSkills[domainName] {
                        skillGroup(title: domainName, skills: skills)
                    }
                }
            }
        }
    }
    
    private func skillGroup(title: String, skills: [Skill]) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text(title)
                .font(AppTypography.subheadline).fontWeight(.semibold)
                .foregroundStyle(AppColors.textSecondary)
            
            // Skill tree visualization
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 140, maximum: 180), spacing: AppSpacing.md)
            ], spacing: AppSpacing.md) {
                ForEach(skills.sorted { $0.level > $1.level }) { skill in
                    SkillTreeNode(skill: skill) {
                        selectedSkill = skill
                    }
                }
            }
        }
    }
    
    private var emptySkillsView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "star.circle")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.textTertiary)
            
            Text("No skills yet")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            Text("Add skills to track your growth and earn XP")
                .font(AppTypography.footnote)
                .foregroundStyle(AppColors.textTertiary)
                .multilineTextAlignment(.center)
            
            Button {
                showAddSkill = true
            } label: {
                Text("Add First Skill")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(AppColors.masteryAccent))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.xxl)
    }
    
    // MARK: - Level Up Overlay
    
    private func levelUpOverlay(skill: Skill) -> some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: AppSpacing.lg) {
                // Animated stars
                Image(systemName: "star.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.yellow)
                    .shadow(color: .yellow.opacity(0.5), radius: 20)
                
                Text("LEVEL UP!")
                    .font(.system(size: 32, weight: .black))
                    .foregroundStyle(.white)
                
                Text(skill.name)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                
                Text("Level \(skill.level)")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.yellow, .orange],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                
                Button {
                    withAnimation(.spring()) {
                        showLevelUpAnimation = false
                        levelUpSkill = nil
                    }
                } label: {
                    Text("Continue")
                        .font(AppTypography.callout).fontWeight(.semibold)
                        .foregroundStyle(.black)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(.yellow))
                }
                .buttonStyle(.plain)
            }
            .scaleEffect(showLevelUpAnimation ? 1.0 : 0.5)
            .opacity(showLevelUpAnimation ? 1.0 : 0)
        }
        .transition(.opacity)
    }
    
    // MARK: - Helpers
    
    private func formatXP(_ xp: Int) -> String {
        if xp >= 1000 {
            return String(format: "%.1fK", Double(xp) / 1000)
        }
        return "\(xp)"
    }
    
    private var polymathRank: String {
        switch totalLevel {
        case 0..<5: return "Novice"
        case 5..<15: return "Apprentice"
        case 15..<30: return "Adept"
        case 30..<50: return "Expert"
        case 50..<75: return "Master"
        case 75..<100: return "Grandmaster"
        default: return "Polymath"
        }
    }
    
    private func addXP(to skill: Skill, amount: Int) {
        let previousLevel = skill.level
        skill.addXP(amount)
        
        if skill.level > previousLevel {
            levelUpSkill = skill
            withAnimation(.spring()) {
                showLevelUpAnimation = true
            }
        }
        
        try? modelContext.save()
    }
}

// MARK: - Skill Tree Node

struct SkillTreeNode: View {
    let skill: Skill
    let onTap: () -> Void
    
    @State private var isHovered = false
    
    private var levelColor: Color {
        switch skill.level {
        case 0: return .gray
        case 1...3: return .green
        case 4...6: return .blue
        case 7...9: return .purple
        default: return .orange
        }
    }
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: AppSpacing.sm) {
                // Level ring
                ZStack {
                    // Background ring
                    Circle()
                        .stroke(levelColor.opacity(0.2), lineWidth: 4)
                        .frame(width: 60, height: 60)
                    
                    // Progress ring
                    Circle()
                        .trim(from: 0, to: skill.levelProgress)
                        .stroke(levelColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 60, height: 60)
                        .rotationEffect(.degrees(-90))
                    
                    // Level badge
                    ZStack {
                        Circle()
                            .fill(levelColor)
                            .frame(width: 44, height: 44)
                        
                        Text("\(skill.level)")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                
                // Skill name
                Text(skill.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                
                // XP info
                Text("\(skill.currentXP) XP")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            .padding(AppSpacing.md)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(levelColor.opacity(isHovered ? 0.15 : 0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .stroke(levelColor.opacity(0.2), lineWidth: 1)
                    )
            )
            .scaleEffect(isHovered ? 1.02 : 1.0)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Add Skill Sheet

struct AddSkillSheet: View {
    var preselectedDomain: Domain?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var domains: [Domain]
    
    @State private var name = ""
    @State private var details = ""
    @State private var selectedDomain: Domain?
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Skill Info") {
                    TextField("Skill Name", text: $name)
                    
                    TextField("Description (optional)", text: $details, axis: .vertical)
                        .lineLimit(3...5)
                }
                
                Section("Domain") {
                    Picker("Domain", selection: $selectedDomain) {
                        Text("None").tag(nil as Domain?)
                        ForEach(domains) { domain in
                            Label(domain.name, systemImage: domain.icon)
                                .tag(domain as Domain?)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Skill")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addSkill() }
                        .disabled(name.isEmpty)
                }
            }
            .onAppear {
                selectedDomain = preselectedDomain
            }
        }
        .frame(minWidth: 350, minHeight: 300)
    }
    
    private func addSkill() {
        let skill = Skill(name: name, details: details)
        skill.domain = selectedDomain
        modelContext.insert(skill)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Skill Detail Sheet

struct SkillDetailSheet: View {
    let skill: Skill
    let onAddXP: (Int) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var xpToAdd = 25
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.xl) {
                    // Header
                    header
                    
                    // Level progress
                    levelProgressSection
                    
                    // Quick XP buttons
                    quickXPSection
                    
                    // Custom XP
                    customXPSection
                    
                    // Stats
                    statsSection
                }
                .padding(AppSpacing.lg)
            }
            .background(AppColors.background)
            .navigationTitle(skill.name)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(minWidth: 380, minHeight: 500)
    }
    
    private var header: some View {
        VStack(spacing: AppSpacing.md) {
            // Big level display
            ZStack {
                Circle()
                    .stroke(levelColor.opacity(0.2), lineWidth: 8)
                    .frame(width: 100, height: 100)
                
                Circle()
                    .trim(from: 0, to: skill.levelProgress)
                    .stroke(levelColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 100, height: 100)
                    .rotationEffect(.degrees(-90))
                
                VStack(spacing: 0) {
                    Text("LVL")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(AppColors.textTertiary)
                    Text("\(skill.level)")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(levelColor)
                }
            }
            
            if !skill.details.isEmpty {
                Text(skill.details)
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
    
    private var levelProgressSection: some View {
        VStack(spacing: AppSpacing.sm) {
            HStack {
                Text("Progress to Level \(skill.level + 1)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                
                Spacer()
                
                Text("\(skill.currentXP) / \(skill.currentXP + skill.xpForNextLevel) XP")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            ProgressView(value: skill.levelProgress)
                .tint(levelColor)
            
            Text("\(skill.xpForNextLevel) XP to next level")
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    private var quickXPSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Quick XP")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            HStack(spacing: AppSpacing.md) {
                quickXPButton(amount: 10, label: "Small", color: .green)
                quickXPButton(amount: 25, label: "Medium", color: .blue)
                quickXPButton(amount: 50, label: "Large", color: .purple)
                quickXPButton(amount: 100, label: "Huge", color: .orange)
            }
        }
    }
    
    private func quickXPButton(amount: Int, label: String, color: Color) -> some View {
        Button {
            onAddXP(amount)
        } label: {
            VStack(spacing: 4) {
                Text("+\(amount)")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(color)
                
                Text(label)
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.sm)
                    .fill(color.opacity(0.1))
            )
        }
        .buttonStyle(.plain)
    }
    
    private var customXPSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Custom XP")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            HStack {
                Slider(value: Binding(
                    get: { Double(xpToAdd) },
                    set: { xpToAdd = Int($0) }
                ), in: 1...500, step: 5)
                .tint(levelColor)
                
                Text("\(xpToAdd) XP")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                    .frame(width: 60)
                
                Button {
                    onAddXP(xpToAdd)
                } label: {
                    Text("Add")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(levelColor))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    private var statsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Statistics")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            HStack(spacing: AppSpacing.lg) {
                statItem(label: "Total XP", value: "\(skill.currentXP)")
                statItem(label: "Level", value: "\(skill.level)")
                statItem(label: "Mastery", value: masteryPercentage)
            }
        }
    }
    
    private func statItem(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var levelColor: Color {
        switch skill.level {
        case 0: return .gray
        case 1...3: return .green
        case 4...6: return .blue
        case 7...9: return .purple
        default: return .orange
        }
    }
    
    private var masteryPercentage: String {
        // Assuming max level is 10
        let mastery = min(100, skill.level * 10)
        return "\(mastery)%"
    }
}

#Preview {
    SkillTreeView()
        .modelContainer(SampleDataProvider.previewContainer)
}
