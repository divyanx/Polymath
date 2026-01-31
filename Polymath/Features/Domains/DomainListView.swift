import SwiftUI
import SwiftData

struct DomainListView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var tourManager: AppTourManager
    @Query(sort: \Domain.sortOrder) private var domains: [Domain]
    
    @State private var showCreateSheet = false
    @State private var domainToEdit: Domain?
    @State private var domainToDelete: Domain?
    @State private var showDeleteConfirmation = false
    @State private var searchText = ""
    @State private var selectedDomain: Domain?
    
    var filteredDomains: [Domain] {
        if searchText.isEmpty {
            return domains
        }
        return domains.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }
    
    var body: some View {
        NavigationStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    LazyVStack(spacing: AppSpacing.lg) {
                        // Header
                        header
                        
                        // Domain grid
                        if filteredDomains.isEmpty {
                            emptyState
                        } else {
                            domainGrid
                        }
                    }
                    .padding(AppSpacing.lg)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppColors.background)
                .onAppear {
                    if tourManager.isActive {
                        scrollToTourStep(using: scrollProxy)
                    }
                }
                .searchable(text: $searchText, prompt: "Search domains...")
                .navigationDestination(item: $selectedDomain) { domain in
                    DomainDetailView(domain: domain)
                }
                .onChange(of: tourManager.currentIndex) { _, _ in
                    scrollToTourStep(using: scrollProxy)
                }
                .onChange(of: tourManager.isActive) { _, isActive in
                    if isActive {
                        scrollToTourStep(using: scrollProxy)
                    }
                }
            }
        }
        .sheet(isPresented: $showCreateSheet) {
            DomainFormSheet(mode: .create)
        }
        .sheet(item: $domainToEdit) { domain in
            DomainFormSheet(mode: .edit(domain))
        }
        .alert("Delete Domain?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {
                domainToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let domain = domainToDelete {
                    deleteDomain(domain)
                }
            }
        } message: {
            if let domain = domainToDelete {
                Text("Are you sure you want to delete '\(domain.name)'? This will also delete all associated projects, habits, and skills.")
            }
        }
    }
    
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your Domains")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("\(domains.count) life areas")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Spacer()
            
            Button {
                showCreateSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                    
                    Text("New Domain")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.sm)
                        .fill(AppColors.careerAccent)
                )
            }
            .buttonStyle(.plain)
            .tourAnchor(AppTourAnchors.domainsAdd)
            .id(AppTourAnchors.domainsAdd)
        }
        .tourAnchor(AppTourAnchors.domainsOverview)
        .id(AppTourAnchors.domainsOverview)
    }
    
    private var emptyState: some View {
        VStack(spacing: AppSpacing.lg) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.textTertiary)
            
            VStack(spacing: 4) {
                Text("No Domains Yet")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Create your first domain to start tracking your life areas")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            Button {
                showCreateSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                    Text("Create First Domain")
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .fill(AppColors.careerAccent)
                )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
    }
    
    private var domainGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.adaptive(minimum: 280, maximum: 400), spacing: AppSpacing.md)
            ],
            spacing: AppSpacing.md
        ) {
            ForEach(filteredDomains) { domain in
                DomainCard(
                    domain: domain,
                    onTap: { selectedDomain = domain },
                    onEdit: { domainToEdit = domain },
                    onDelete: {
                        domainToDelete = domain
                        showDeleteConfirmation = true
                    }
                )
            }
        }
    }
    
    private func deleteDomain(_ domain: Domain) {
        withAnimation {
            modelContext.delete(domain)
            try? modelContext.save()
        }
        domainToDelete = nil
    }

    private func scrollToTourStep(using proxy: ScrollViewProxy) {
        guard tourManager.isActive, let step = tourManager.currentStep, step.tab == .domains else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                proxy.scrollTo(step.anchorID, anchor: .center)
            }
        }
    }
}

// MARK: - Domain Card

struct DomainCard: View {
    let domain: Domain
    let onTap: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    @State private var isHovered = false
    @State private var showInfo = false
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        cardContent
            .onTapGesture {
                onTap()
            }
            .accessibilityAddTraits(.isButton)
            .sheet(isPresented: $showInfo) {
                DomainTypeInfoSheet(type: domain.type)
            }
    }
    
    private var cardContent: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            // Header
            HStack {
                // Icon and color
                Circle()
                    .fill(domain.type.accentColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: domain.displayIcon)
                            .font(.system(size: 18))
                            .foregroundStyle(domain.type.accentColor)
                    )
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(domain.name)
                        .font(AppTypography.callout).fontWeight(.semibold)
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Text(domain.type.rawValue.capitalized)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
                
                Spacer()
                
                HStack(spacing: 8) {
                    Button {
                        showInfo = true
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(4)
                    }
                    .buttonStyle(.plain)
                    
                    // Actions menu
                    Menu {
                        Button {
                            onEdit()
                        } label: {
                            Label("Edit Domain", systemImage: "pencil")
                        }
                        
                        Divider()
                        
                        Button(role: .destructive) {
                            onDelete()
                        } label: {
                            Label("Delete Domain", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 18))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Stats row
            HStack(spacing: AppSpacing.lg) {
                statItem(value: "\((domain.projects?.count ?? 0))", label: "Projects")
                statItem(value: "\((domain.habits?.count ?? 0))", label: "Habits")
            }
            
            // Progress section
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(domain.successMetric)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Spacer()
                    
                    Text("\(Int(domain.progress * 100))%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(domain.type.accentColor)
                }
                
                // Progress bar
                ProgressView(value: domain.progress)
                    .tint(domain.type.accentColor)
                    .scaleEffect(y: 0.8)
                
                // Current vs Target
                HStack {
                    Text("Current: \(String(format: "%.1f", domain.latestMetricValue ?? domain.currentValue ?? 0))")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Spacer()
                    
                    Text("Target: \(String(format: "%.1f", domain.targetValue ?? 100))")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark 
                    ? (isHovered ? AppColors.surface.opacity(0.35) : AppColors.surface.opacity(0.2))
                    : (isHovered ? Color.white : Color.white)
                )
                .shadow(
                    color: colorScheme == .light ? Color.black.opacity(0.08) : Color.clear,
                    radius: 8, x: 0, y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(
                    colorScheme == .dark
                        ? LinearGradient(
                            colors: [
                                domain.type.accentColor.opacity(0.4),
                                domain.type.accentColor.opacity(0.15),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        : LinearGradient(
                            colors: [
                                domain.type.accentColor.opacity(0.3),
                                Color.black.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                    lineWidth: 1
                )
        )
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: AppRadius.lg))
    }
    
    private func statItem(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
            
            Text(label)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
        }
    }
}

// MARK: - Domain Form Sheet

struct DomainFormSheet: View {
    enum Mode: Identifiable {
        case create
        case edit(Domain)
        
        var id: String {
            switch self {
            case .create: return "create"
            case .edit(let domain): return domain.id.uuidString
            }
        }
    }
    
    let mode: Mode
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var name = ""
    @State private var selectedType: DomainType = .career
    @State private var selectedIcon = "folder.fill"
    @State private var successMetric = ""
    @State private var currentValue: Double = 0
    @State private var targetValue: Double = 100
    @State private var goalDirection: GoalDirection = .auto
    @State private var showTypeInfo = false
    @State private var infoType: DomainType = .career
    
    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }
    
    private var existingDomain: Domain? {
        if case .edit(let domain) = mode { return domain }
        return nil
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Basic Info
                Section("Basic Info") {
                    TextField("Domain Name", text: $name)
                    iconPicker
                }

                Section("Type") {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        let columns = [GridItem(.flexible()), GridItem(.flexible())]
                        LazyVGrid(columns: columns, spacing: AppSpacing.sm) {
                            ForEach(DomainType.allCases, id: \.self) { type in
                                Button {
                                    selectedType = type
                                } label: {
                                    HStack(spacing: 10) {
                                        Circle()
                                            .fill(type.accentColor)
                                            .frame(width: 10, height: 10)
                                        
                                        Text(type.rawValue.capitalized)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(AppColors.textPrimary)
                                        
                                        Spacer(minLength: 0)
                                        
                                        if selectedType == type {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 16))
                                                .foregroundStyle(type.accentColor)
                                        }
                                    }
                                    .padding(.vertical, 10)
                                    .padding(.horizontal, 12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: AppRadius.md)
                                            .fill(selectedType == type
                                                ? type.accentColor.opacity(0.12)
                                                : AppColors.surface.opacity(0.15)
                                            )
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: AppRadius.md)
                                            .stroke(selectedType == type ? type.accentColor.opacity(0.4) : Color.clear, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        
                        Button {
                            infoType = selectedType
                            showTypeInfo = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "info.circle")
                                Text("How to use \(selectedType.rawValue)")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(AppColors.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 2)
                }
                
                // Success Metric
                Section("Success Metric") {
                    TextField("Metric Name (e.g., 'GPA', 'Weight', 'Revenue')", text: $successMetric)
                    
                    HStack {
                        Text("Current Value")
                        Spacer()
                        TextField("0", value: $currentValue, format: .number)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }
                    
                    HStack {
                        Text("Target Value")
                        Spacer()
                        TextField("100", value: $targetValue, format: .number)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }
                    
                    Picker("Goal Direction", selection: $goalDirection) {
                        Text("Auto (metric-based)").tag(GoalDirection.auto)
                        Text("Higher is better").tag(GoalDirection.higher)
                        Text("Lower is better").tag(GoalDirection.lower)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Edit Domain" : "New Domain")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Create") {
                        saveDomain()
                    }
                    .disabled(name.isEmpty)
                }
            }
            .onAppear {
                if let domain = existingDomain {
                    name = domain.name
                    selectedType = domain.type
                    selectedIcon = domain.icon
                    successMetric = domain.successMetric
                    currentValue = domain.currentValue ?? 0
                    targetValue = domain.targetValue ?? 100
                    goalDirection = domain.goalDirection
                }
            }
            .sheet(isPresented: $showTypeInfo) {
                DomainTypeInfoSheet(type: infoType)
            }
        }
        .frame(minWidth: 400, minHeight: 450)
    }
    
    private var iconPicker: some View {
        let icons = [
            "folder.fill", "briefcase.fill", "book.fill", "graduationcap.fill",
            "figure.run", "heart.fill", "music.note", "paintbrush.fill",
            "camera.fill", "gamecontroller.fill", "leaf.fill", "star.fill",
            "chart.bar.fill", "dollarsign.circle.fill", "person.2.fill", "house.fill"
        ]
        
        return VStack(alignment: .leading, spacing: 8) {
            Text("Icon")
                .font(AppTypography.footnote)
                .foregroundStyle(AppColors.textSecondary)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 8) {
                ForEach(icons, id: \.self) { icon in
                    Button {
                        selectedIcon = icon
                    } label: {
                        Image(systemName: icon)
                            .font(.system(size: 16))
                            .foregroundStyle(selectedIcon == icon ? .white : AppColors.textSecondary)
                            .frame(width: 32, height: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedIcon == icon ? selectedType.accentColor : AppColors.surface.opacity(0.3))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func saveDomain() {
        if let domain = existingDomain {
            // Update existing
            domain.name = name
            domain.typeRaw = selectedType.rawValue
            domain.icon = selectedIcon
            domain.successMetric = successMetric.isEmpty ? "Progress" : successMetric
            domain.currentValue = currentValue
            domain.targetValue = targetValue
            domain.goalDirection = goalDirection
        } else {
            // Create new
            let domain = Domain(
                name: name,
                type: selectedType,
                successMetric: successMetric.isEmpty ? "Progress" : successMetric
            )
            domain.icon = selectedIcon
            domain.currentValue = currentValue
            domain.targetValue = targetValue
            domain.goalDirection = goalDirection
            domain.sortOrder = 999 // Will be sorted to end
            modelContext.insert(domain)
        }
        
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Domain Type Info

struct DomainTypeInfoSheet: View {
    let type: DomainType
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.lg) {
                    header
                    
                    infoCard(title: "Great for", items: type.useCases)
                    
                    metricCard
                }
                .padding(AppSpacing.lg)
            }
            .navigationTitle(type.infoTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
    }
    
    private var header: some View {
        HStack(alignment: .center, spacing: AppSpacing.md) {
            Circle()
                .fill(type.gradient)
                .frame(width: 52, height: 52)
                .overlay(
                    Image(systemName: type.icon)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                )
                .shadow(color: type.accentColor.opacity(0.25), radius: 8, x: 0, y: 6)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(type.rawValue.capitalized)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text(type.usageSummary)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Spacer()
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.3) : Color.white)
                .shadow(
                    color: colorScheme == .dark ? Color.clear : Color.black.opacity(0.08),
                    radius: 10, x: 0, y: 4
                )
        )
    }
    
    private func infoCard(title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColors.textSecondary)
            
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Circle()
                        .fill(type.accentColor)
                        .frame(width: 6, height: 6)
                        .padding(.top, 6)
                    
                    Text(item)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppColors.textPrimary)
                }
            }
        }
        .padding(AppSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.25) : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(type.accentColor.opacity(0.15), lineWidth: 1)
                )
        )
    }
    
    private var metricCard: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Suggested metrics")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColors.textSecondary)
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], spacing: 8) {
                ForEach(type.metricExamples, id: \.self) { metric in
                    Text(metric)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(type.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(type.accentColor.opacity(0.12))
                        )
                }
            }
        }
        .padding(AppSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.25) : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .stroke(type.accentColor.opacity(0.15), lineWidth: 1)
                )
        )
    }
}

#Preview {
    DomainListView()
        .modelContainer(SampleDataProvider.previewContainer)
        .environmentObject(AppTourManager())
}
