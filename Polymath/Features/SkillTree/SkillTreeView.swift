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
    
    var filteredSkills: [Skill] {
        if let domain = selectedDomain {
            return allSkills.filter { $0.domain == domain }
        }
        return allSkills
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    header
                    domainFilter
                    skillsSection
                }
                .padding(AppSpacing.lg)
            }
            .background(AppColors.background)
            .navigationTitle("Skills")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddSkill = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddSkill) {
                AddSkillSheet(preselectedDomain: selectedDomain)
            }
            .sheet(item: $selectedSkill) { skill in
                SkillDetailSheet(skill: skill)
            }
        }
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Grow your skills across domains")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text("Track focus areas without XP or leveling clutter.")
                .font(AppTypography.body)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var domainFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.sm) {
                filterChip(label: "All", isSelected: selectedDomain == nil) {
                    selectedDomain = nil
                }
                
                ForEach(domains) { domain in
                    filterChip(label: domain.name, isSelected: selectedDomain == domain) {
                        selectedDomain = domain
                    }
                }
            }
            .padding(.vertical, AppSpacing.xs)
        }
    }
    
    private func filterChip(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(AppTypography.captionBold)
                .foregroundStyle(isSelected ? .white : AppColors.textSecondary)
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.xs)
                .background(
                    Capsule().fill(isSelected ? AppColors.masteryAccent : AppColors.surface.opacity(0.2))
                )
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private var skillsSection: some View {
        if filteredSkills.isEmpty {
            ContentUnavailableView(
                "No Skills Yet",
                systemImage: "lightbulb",
                description: Text("Add a skill to start tracking your focus areas.")
            )
        } else {
            LazyVStack(spacing: AppSpacing.md) {
                ForEach(filteredSkills) { skill in
                    Button {
                        selectedSkill = skill
                    } label: {
                        SkillListRow(skill: skill)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Skill Row

private struct SkillListRow: View {
    let skill: Skill
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(alignment: .center, spacing: AppSpacing.md) {
            if let domain = skill.domain {
                ZStack {
                    Circle()
                        .fill(domain.type.accentColor.opacity(0.18))
                        .frame(width: 44, height: 44)
                    Image(systemName: domain.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(domain.type.accentColor)
                }
            } else {
                Circle()
                    .fill(AppColors.surface.opacity(0.2))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: "questionmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textTertiary)
                    )
            }
            
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(skill.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                
                if !skill.details.isEmpty {
                    Text(skill.details)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(2)
                }
            }
            
            Spacer()
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : Color.white)
                .shadow(color: colorScheme == .dark ? Color.black.opacity(0.3) : Color.black.opacity(0.06), radius: 8, x: 0, y: 2)
        )
    }
}

// MARK: - Add Skill Sheet

private struct AddSkillSheet: View {
    let preselectedDomain: Domain?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var domains: [Domain]
    
    @State private var name = ""
    @State private var details = ""
    @State private var selectedDomain: Domain?
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Basics") {
                    TextField("Name", text: $name)
                    TextField("Details (optional)", text: $details, axis: .vertical)
                        .lineLimit(2...4)
                }
                
                Section("Domain") {
                    Picker("Domain", selection: $selectedDomain) {
                        Text("None").tag(Optional<Domain>.none)
                        ForEach(domains) { domain in
                            Text(domain.name).tag(Optional(domain))
                        }
                    }
                }
            }
            .navigationTitle("New Skill")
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

// MARK: - Skill Detail Sheet (read-only)

private struct SkillDetailSheet: View {
    let skill: Skill
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xl) {
                    header
                    notesSection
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
        .frame(minWidth: 360, minHeight: 420)
    }
    
    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            if let domain = skill.domain {
                HStack(spacing: AppSpacing.xs) {
                    Circle()
                        .fill(domain.type.accentColor.opacity(0.2))
                        .frame(width: 36, height: 36)
                        .overlay(
                            Image(systemName: domain.icon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(domain.type.accentColor)
                        )
                    
                    Text(domain.name)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.textPrimary)
                }
            }
            
            if !skill.details.isEmpty {
                Text(skill.details)
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Notes")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            if skill.details.isEmpty {
                Text("No additional notes yet.")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textTertiary)
            } else {
                Text(skill.details)
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
}

#Preview {
    SkillTreeView()
        .previewWithSampleData()
}
