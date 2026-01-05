import SwiftUI
import SwiftData

struct CreativeDashboardView: View {
    let domain: Domain
    
    @Environment(\.modelContext) private var modelContext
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
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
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
            .padding(AppSpacing.lg)
        }
        .background(AppColors.background)
        .sheet(isPresented: $showAddWork) {
            AddCreativeWorkSheet(domain: domain)
        }
        .sheet(item: $selectedWork) { work in
            CreativeWorkDetailSheet(work: work)
        }
    }
    
    // MARK: - Overview Card
    
    private var overviewCard: some View {
        VStack(spacing: AppSpacing.lg) {
            HStack {
                Text("Creative Studio")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Button {
                    showAddWork = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppColors.creativeAccent)
                }
                .buttonStyle(.plain)
            }
            
            // Stats grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: AppSpacing.md) {
                statCard(
                    value: "\(activeWorks.count)",
                    label: "In Progress",
                    icon: "paintbrush.fill",
                    color: .blue
                )
                
                statCard(
                    value: "\(completedWorks.count)",
                    label: "Completed",
                    icon: "checkmark.circle.fill",
                    color: .green
                )
                
                statCard(
                    value: "\(works.filter { $0.isPublished }.count)",
                    label: "Published",
                    icon: "globe",
                    color: .cyan
                )
                
                statCard(
                    value: creativityScore,
                    label: "Creativity",
                    icon: "sparkles",
                    color: .purple
                )
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.creativeAccent.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(AppColors.creativeAccent.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
            
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.sm)
                .fill(color.opacity(0.1))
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
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
            
            // Phase cards in a horizontal scroll
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    ForEach(CreativeWorkPhase.allCases.filter { $0 != .published }, id: \.self) { phase in
                        let count = worksByPhase[phase]?.count ?? 0
                        
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(phase.color.opacity(count > 0 ? 0.2 : 0.08))
                                    .frame(width: 44, height: 44)
                                
                                Image(systemName: phase.icon)
                                    .font(.system(size: 16))
                                    .foregroundStyle(count > 0 ? phase.color : AppColors.textTertiary)
                            }
                            
                            Text("\(count)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(count > 0 ? AppColors.textPrimary : AppColors.textTertiary)
                            
                            Text(phase.rawValue)
                                .font(.system(size: 9))
                                .foregroundStyle(AppColors.textTertiary)
                                .lineLimit(1)
                        }
                        .frame(width: 70)
                        .padding(.vertical, AppSpacing.sm)
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.sm)
                                .fill(filterPhase == phase ? phase.color.opacity(0.15) : Color.clear)
                                .overlay(
                                    RoundedRectangle(cornerRadius: AppRadius.sm)
                                        .stroke(filterPhase == phase ? phase.color.opacity(0.3) : Color.clear, lineWidth: 1)
                                )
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
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(AppColors.surface.opacity(0.15))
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
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                if filterPhase != nil {
                    Button {
                        withAnimation { filterPhase = nil }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
                
                Spacer()
            }
            
            if displayWorks.isEmpty {
                emptyWorksView
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(displayWorks) { work in
                        CreativeWorkCard(work: work) {
                            selectedWork = work
                        }
                    }
                }
            }
        }
    }
    
    private var emptyWorksView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "paintpalette")
                .font(.system(size: 36))
                .foregroundStyle(AppColors.textTertiary)
            
            Text(filterPhase != nil ? "No works in \(filterPhase!.rawValue)" : "No active creative works")
                .font(.system(size: 14))
                .foregroundStyle(AppColors.textSecondary)
            
            Button {
                showAddWork = true
            } label: {
                Text("Start Creating")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppColors.creativeAccent))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.xl)
    }
    
    // MARK: - Portfolio Section
    
    private var portfolioSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Portfolio")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(completedWorks.count) works")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            // Grid of completed works
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 140, maximum: 180), spacing: AppSpacing.md)
            ], spacing: AppSpacing.md) {
                ForEach(completedWorks) { work in
                    PortfolioCard(work: work) {
                        selectedWork = work
                    }
                }
            }
        }
    }
}

// MARK: - Creative Work Card

struct CreativeWorkCard: View {
    let work: CreativeWork
    let onTap: () -> Void
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: AppSpacing.md) {
                // Medium icon
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(work.medium.color.opacity(0.15))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: work.medium.icon)
                        .font(.system(size: 18))
                        .foregroundStyle(work.medium.color)
                }
                
                // Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(work.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    HStack(spacing: 8) {
                        // Phase badge
                        HStack(spacing: 3) {
                            Image(systemName: work.phase.icon)
                                .font(.system(size: 9))
                            Text(work.phase.rawValue)
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundStyle(work.phase.color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(work.phase.color.opacity(0.15))
                        )
                        
                        Text("\(work.daysInProgress)d")
                            .font(.system(size: 10))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                Spacer()
                
                // Progress arc
                ZStack {
                    Circle()
                        .stroke(AppColors.surface.opacity(0.3), lineWidth: 3)
                        .frame(width: 32, height: 32)
                    
                    Circle()
                        .trim(from: 0, to: work.progress)
                        .stroke(work.phase.color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 32, height: 32)
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(Int(work.progress * 100))")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                // Next phase button
                if let nextPhase = work.phase.nextPhase {
                    Button {
                        advancePhase(work, to: nextPhase)
                    } label: {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(nextPhase.color)
                    }
                    .buttonStyle(.plain)
                    .help("Advance to \(nextPhase.rawValue)")
                }
            }
            .padding(AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(AppColors.surface.opacity(0.15))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .stroke(work.phase.color.opacity(0.2), lineWidth: 1)
                    )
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
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                // Thumbnail or placeholder
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.sm)
                        .fill(
                            LinearGradient(
                                colors: [work.medium.color.opacity(0.3), work.medium.color.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 80)
                    
                    Image(systemName: work.medium.icon)
                        .font(.system(size: 24))
                        .foregroundStyle(work.medium.color.opacity(0.6))
                }
                
                // Title
                Text(work.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                
                // Meta
                HStack(spacing: 4) {
                    if work.isPublished {
                        Image(systemName: "globe")
                            .font(.system(size: 9))
                            .foregroundStyle(.cyan)
                    }
                    
                    Text(work.medium.rawValue)
                        .font(.system(size: 10))
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Spacer()
                    
                    if work.rating > 0 {
                        HStack(spacing: 1) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                            Text("\(work.rating)")
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundStyle(.yellow)
                    }
                }
            }
            .padding(AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(AppColors.surface.opacity(0.15))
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
        work.domain = domain
        modelContext.insert(work)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Creative Work Detail Sheet

struct CreativeWorkDetailSheet: View {
    let work: CreativeWork
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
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
                    .font(.system(size: 28))
                    .foregroundStyle(work.medium.color)
            }
            
            VStack(spacing: 4) {
                Text(work.medium.rawValue)
                    .font(.system(size: 12))
                    .foregroundStyle(work.medium.color)
                
                Text("\(work.daysInProgress) days in progress")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }
    
    private var phaseTimeline: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Progress")
                .font(.system(size: 14, weight: .medium))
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
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                            } else if isActive {
                                Image(systemName: phase.icon)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white)
                            }
                        }
                        
                        Text(phase.rawValue)
                            .font(.system(size: 8))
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
                .fill(AppColors.surface.opacity(0.15))
        )
    }
    
    private func detailSection(title: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            Text(content)
                .font(.system(size: 13))
                .foregroundStyle(AppColors.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var inspirationSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Inspiration & Notes")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            TextField("What inspired this? Ideas, references...", text: $inspirationNotes, axis: .vertical)
                .font(.system(size: 13))
                .lineLimit(3...6)
                .padding(AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.sm)
                        .fill(AppColors.surface.opacity(0.15))
                )
        }
    }
    
    private var lessonsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Lessons Learned")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            TextField("What did you learn from this project?", text: $lessonsLearned, axis: .vertical)
                .font(.system(size: 13))
                .lineLimit(3...6)
                .padding(AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.sm)
                        .fill(AppColors.surface.opacity(0.15))
                )
        }
    }
    
    private var ratingSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Personal Satisfaction")
                .font(.system(size: 12, weight: .medium))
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

