import SwiftUI
import SwiftData

struct CreativeDashboardView: View {
    let domain: Domain
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \CreativeWork.updatedAt, order: .reverse) private var allWorks: [CreativeWork]
    
    @State private var showAddWork = false
    @State private var selectedWork: CreativeWork?
    @State private var filterPhase: CreativeWorkPhase?
    
    private var works: [CreativeWork] {
        allWorks.filter { $0.domain?.id == domain.id }
    }
    
    private var activeWorks: [CreativeWork] {
        works.filter { !$0.isCompleted }
    }
    
    private var completedWorks: [CreativeWork] {
        works.filter { $0.isCompleted }
    }
    
    private var worksByPhase: [CreativeWorkPhase: [CreativeWork]] {
        Dictionary(grouping: activeWorks) { $0.phase }
    }
    
    private var cardBackground: Color {
        colorScheme == .dark ? AppColors.surface.opacity(0.22) : Color.white
    }
    
    private var cardBorder: Color {
        colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                // Creative Overview
                overviewCard
                
                // Phase Pipeline
                phasePipelineSection
                
                // Active Works
                activeWorksSection
                
                // Portfolio (Completed)
                if !completedWorks.isEmpty {
                    portfolioSection
                }
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
        }
        .sheet(isPresented: $showAddWork) {
            AddCreativeWorkSheet(domain: domain)
        }
        .sheet(item: $selectedWork) { work in
            CreativeWorkDetailSheet(work: work)
        }
    }
    
    // MARK: - Overview Card
    
    private var overviewCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Creative Studio")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Button {
                    showAddWork = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(AppTypography.headline)
                        .foregroundStyle(AppColors.creativeAccent)
                }
                .buttonStyle(.plain)
            }
            
            // Stats grid - consistent styling
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.sm), count: 4), spacing: AppSpacing.sm) {
                statCard(value: "\(activeWorks.count)", label: "In Progress", icon: "paintbrush.fill")
                statCard(value: "\(completedWorks.count)", label: "Completed", icon: "checkmark.circle.fill")
                statCard(value: "\(works.filter { $0.isPublished }.count)", label: "Published", icon: "globe")
                statCard(value: creativityScore, label: "Creativity", icon: "sparkles")
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(cardBorder, lineWidth: 1)
        )
    }
    
    private func statCard(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.creativeAccent)
            
            Text(value)
                .font(AppTypography.title3).fontWeight(.bold)
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(AppTypography.footnote)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.sm)
                .fill(AppColors.creativeAccent.opacity(colorScheme == .dark ? 0.1 : 0.08))
        )
    }
    
    private var creativityScore: String {
        guard !works.isEmpty else { return "—" }
        let ratedWorks = works.filter { $0.rating > 0 }
        guard !ratedWorks.isEmpty else { return "—" }
        let avg = Double(ratedWorks.reduce(0) { $0 + $1.rating }) / Double(ratedWorks.count)
        return String(format: "%.1f", avg)
    }
    
    // MARK: - Phase Pipeline
    
    private var phasePipelineSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Creative Pipeline")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            // Phase cards in a horizontal scroll
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    ForEach(CreativeWorkPhase.allCases.filter { $0 != .published }, id: \.self) { phase in
                        let count = worksByPhase[phase]?.count ?? 0
                        
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(AppColors.creativeAccent.opacity(count > 0 ? (colorScheme == .dark ? 0.2 : 0.15) : (colorScheme == .dark ? 0.08 : 0.06)))
                                    .frame(width: 44, height: 44)
                                
                                Image(systemName: phase.icon)
                                    .font(AppTypography.headline)
                                    .foregroundStyle(count > 0 ? AppColors.creativeAccent : AppColors.textTertiary)
                            }
                            
                            Text("\(count)")
                                .font(AppTypography.callout).fontWeight(.bold)
                                .foregroundStyle(count > 0 ? AppColors.textPrimary : AppColors.textTertiary)
                            
                            Text(phase.rawValue)
                                .font(AppTypography.footnote)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(1)
                        }
                        .frame(width: 80)
                        .padding(.vertical, AppSpacing.xs)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.sm)
                                .fill(filterPhase == phase ? AppColors.creativeAccent.opacity(colorScheme == .dark ? 0.15 : 0.1) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.sm)
                                .stroke(filterPhase == phase ? AppColors.creativeAccent.opacity(0.3) : Color.clear, lineWidth: 1)
                        )
                        .onTapGesture {
                            withAnimation(.spring()) {
                                if filterPhase == phase {
                                    filterPhase = nil
                                } else {
                                    filterPhase = phase
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(cardBorder, lineWidth: 1)
        )
    }
    
    // MARK: - Active Works
    
    private var activeWorksSection: some View {
        let displayWorks = filterPhase != nil
            ? activeWorks.filter { $0.phase == filterPhase }
            : activeWorks
        
        return VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text(filterPhase != nil ? "\(filterPhase!.rawValue) Works" : "Active Works")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                if filterPhase != nil {
                    Button {
                        withAnimation { filterPhase = nil }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
                
                Spacer()

                Button {
                    showAddWork = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Add Work")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(AppColors.creativeAccent))
                }
                .buttonStyle(.plain)
            }
            
            if displayWorks.isEmpty {
                emptyWorksView
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(displayWorks) { work in
                        CreativeWorkCard(work: work, colorScheme: colorScheme) {
                            selectedWork = work
                        }
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(cardBorder, lineWidth: 1)
        )
    }
    
    private var emptyWorksView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "paintpalette")
                .font(AppTypography.title)
                .foregroundStyle(AppColors.textTertiary)
            
            Text(filterPhase != nil ? "No works in \(filterPhase!.rawValue)" : "No active creative works")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
            
            Button {
                showAddWork = true
            } label: {
                Text("Start Creating")
                    .font(AppTypography.caption).fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppColors.creativeAccent))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
    
    // MARK: - Portfolio Section
    
    private var portfolioSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Portfolio")
                    .font(AppTypography.subheadline).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(completedWorks.count) works")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            // Grid of completed works
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 130, maximum: 160), spacing: AppSpacing.sm)
            ], spacing: AppSpacing.sm) {
                ForEach(completedWorks) { work in
                    PortfolioCard(work: work, colorScheme: colorScheme) {
                        selectedWork = work
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(cardBorder, lineWidth: 1)
        )
    }
}

// MARK: - Creative Work Card

struct CreativeWorkCard: View {
    let work: CreativeWork
    let colorScheme: ColorScheme
    let onTap: () -> Void
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: AppSpacing.sm) {
                // Medium icon
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(AppColors.creativeAccent.opacity(colorScheme == .dark ? 0.15 : 0.1))
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: work.medium.icon)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.creativeAccent)
                }
                
                // Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(work.title)
                        .font(AppTypography.footnote).fontWeight(.medium)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    HStack(spacing: 6) {
                        // Phase badge
                        HStack(spacing: 2) {
                            Image(systemName: work.phase.icon)
                                .font(AppTypography.caption2)
                            Text(work.phase.rawValue)
                                .font(AppTypography.caption2).fontWeight(.medium)
                        }
                        .foregroundStyle(AppColors.creativeAccent)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(AppColors.creativeAccent.opacity(colorScheme == .dark ? 0.15 : 0.1))
                        )
                        
                        Text("\(work.daysInProgress)d")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                Spacer()
                
                // Progress arc
                ZStack {
                    Circle()
                        .stroke(colorScheme == .dark ? AppColors.surface.opacity(0.3) : Color.gray.opacity(0.15), lineWidth: 2)
                        .frame(width: 28, height: 28)
                    
                    Circle()
                        .trim(from: 0, to: work.progress)
                        .stroke(AppColors.creativeAccent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .frame(width: 28, height: 28)
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(Int(work.progress * 100))")
                        .font(AppTypography.caption2).fontWeight(.bold)
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                // Next phase button
                if let nextPhase = work.phase.nextPhase {
                    Button {
                        advancePhase(work, to: nextPhase)
                    } label: {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(AppColors.creativeAccent)
                            .padding(4)
                            .background(
                                Circle()
                                    .fill(AppColors.creativeAccent.opacity(colorScheme == .dark ? 0.2 : 0.12))
                            )
                    }
                    .buttonStyle(.plain)
                    .help("Advance to \(nextPhase.rawValue)")
                }
            }
            .padding(AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.2) : Color.gray.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.04), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
    
    private func advancePhase(_ work: CreativeWork, to phase: CreativeWorkPhase) {
        work.phase = phase
        work.updatedAt = Date()
        if phase == .completed {
            work.completedDate = Date()
        }
        try? modelContext.save()
    }
}

// MARK: - Portfolio Card

struct PortfolioCard: View {
    let work: CreativeWork
    let colorScheme: ColorScheme
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                // Thumbnail or placeholder
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.sm)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.creativeAccent.opacity(colorScheme == .dark ? 0.3 : 0.2), AppColors.creativeAccent.opacity(colorScheme == .dark ? 0.1 : 0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 70)
                    
                    Image(systemName: work.medium.icon)
                        .font(AppTypography.title3)
                        .foregroundStyle(AppColors.creativeAccent.opacity(0.6))
                }
                
                // Title
                Text(work.title)
                    .font(AppTypography.caption2).fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                
                // Meta
                HStack(spacing: 4) {
                    if work.isPublished {
                        Image(systemName: "globe")
                            .font(AppTypography.caption2)
                            .foregroundStyle(.cyan)
                    }
                    
                    Text(work.medium.rawValue)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Spacer()
                    
                    if work.rating > 0 {
                        HStack(spacing: 1) {
                            Image(systemName: "star.fill")
                                .font(AppTypography.caption2)
                            Text("\(work.rating)")
                                .font(AppTypography.caption2).fontWeight(.medium)
                        }
                        .foregroundStyle(.yellow)
                    }
                }
            }
            .padding(AppSpacing.xs)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.2) : Color.white)
                    .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 4, x: 0, y: 2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.06), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Add Creative Work Sheet

struct AddCreativeWorkSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var title = ""
    @State private var medium: CreativeMedium = .visualArt
    @State private var details = ""
    @State private var targetDate: Date?
    @State private var hasTargetDate = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("What are you creating?") {
                    TextField("Title", text: $title)
                    
                    Picker("Medium", selection: $medium) {
                        ForEach(CreativeMedium.allCases, id: \.self) { m in
                            Label(m.rawValue, systemImage: m.icon).tag(m)
                        }
                    }
                }
                
                Section("Description") {
                    TextField("What's this about?", text: $details, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section("Target Completion") {
                    Toggle("Set target date", isOn: $hasTargetDate)
                    
                    if hasTargetDate {
                        DatePicker("Target", selection: Binding(
                            get: { targetDate ?? Date().addingTimeInterval(30 * 24 * 60 * 60) },
                            set: { targetDate = $0 }
                        ), displayedComponents: .date)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Creative Work")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { createWork() }
                        .disabled(title.isEmpty)
                }
            }
        }
        .frame(minWidth: 380, minHeight: 350)
    }
    
    private func createWork() {
        let work = CreativeWork(title: title, medium: medium)
        work.details = details
        work.targetCompletionDate = hasTargetDate ? targetDate : nil
        modelContext.insert(work)
        work.domain = domain
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Creative Work Detail Sheet

struct CreativeWorkDetailSheet: View {
    let work: CreativeWork
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var inspirationNotes: String
    @State private var lessonsLearned: String
    @State private var rating: Int
    
    init(work: CreativeWork) {
        self.work = work
        _inspirationNotes = State(initialValue: work.inspirationNotes)
        _lessonsLearned = State(initialValue: work.lessonsLearned)
        _rating = State(initialValue: work.rating)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Header
                    header
                    
                    // Phase timeline
                    phaseTimeline
                    
                    // Details sections
                    if !work.details.isEmpty {
                        detailSection(title: "Description", content: work.details)
                    }
                    
                    // Inspiration notes (editable)
                    inspirationSection
                    
                    // Lessons learned (editable)
                    lessonsSection
                    
                    // Rating
                    ratingSection
                }
                .padding(AppSpacing.lg)
            }
            .background(AppColors.background)
            .navigationTitle(work.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        saveChanges()
                        dismiss()
                    }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 500)
    }
    
    private var header: some View {
        VStack(spacing: AppSpacing.md) {
            ZStack {
                Circle()
                    .fill(work.medium.color.opacity(0.15))
                    .frame(width: 70, height: 70)
                
                Image(systemName: work.medium.icon)
                    .font(AppTypography.title)
                    .foregroundStyle(work.medium.color)
            }
            
            VStack(spacing: 4) {
                Text(work.medium.rawValue)
                    .font(AppTypography.caption)
                    .foregroundStyle(work.medium.color)
                
                Text("\(work.daysInProgress) days in progress")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }
    
    private var phaseTimeline: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Progress")
                .font(AppTypography.subheadline).fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)
            
            // Timeline
            HStack(spacing: 0) {
                ForEach(CreativeWorkPhase.allCases.filter { $0 != .published }, id: \.self) { phase in
                    let isActive = phase == work.phase
                    let isPast = phase.order < work.phase.order
                    
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(isPast ? phase.color : (isActive ? phase.color : AppColors.surface.opacity(0.3)))
                                .frame(width: isActive ? 32 : 24, height: isActive ? 32 : 24)
                            
                            if isPast {
                                Image(systemName: "checkmark")
                                    .font(AppTypography.caption2).fontWeight(.bold)
                                    .foregroundStyle(.white)
                            } else if isActive {
                                Image(systemName: phase.icon)
                                    .font(AppTypography.caption)
                                    .foregroundStyle(.white)
                            }
                        }
                        
                        Text(phase.rawValue)
                            .font(AppTypography.caption2)
                            .foregroundStyle(isActive ? phase.color : AppColors.textTertiary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    
                    if phase != .completed {
                        Rectangle()
                            .fill(isPast ? phase.color : AppColors.surface.opacity(0.3))
                            .frame(height: 2)
                            .frame(maxWidth: 20)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    private func detailSection(title: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(AppTypography.caption).fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)
            
            Text(content)
                .font(AppTypography.footnote)
                .foregroundStyle(AppColors.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var inspirationSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Inspiration & Notes")
                .font(AppTypography.caption).fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)
            
            TextField("What inspired this? Ideas, references...", text: $inspirationNotes, axis: .vertical)
                .font(AppTypography.footnote)
                .lineLimit(3...6)
                .padding(AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.sm)
                        .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
                )
        }
    }
    
    private var lessonsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Lessons Learned")
                .font(AppTypography.caption).fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)
            
            TextField("What did you learn from this project?", text: $lessonsLearned, axis: .vertical)
                .font(AppTypography.footnote)
                .lineLimit(3...6)
                .padding(AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.sm)
                        .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
                )
        }
    }
    
    private var ratingSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Personal Satisfaction")
                .font(AppTypography.caption).fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)
            
            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { star in
                    Button {
                        rating = star
                    } label: {
                        Image(systemName: star <= rating ? "star.fill" : "star")
                            .font(.title2)
                            .foregroundStyle(star <= rating ? .yellow : AppColors.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private func saveChanges() {
        work.inspirationNotes = inspirationNotes
        work.lessonsLearned = lessonsLearned
        work.rating = rating
        work.updatedAt = Date()
        try? modelContext.save()
    }
}

#Preview {
    CreativeDashboardView(domain: Domain.previews.first(where: { $0.type == .creative }) ?? Domain.previews[0])
        .modelContainer(SampleDataProvider.previewContainer)
}
