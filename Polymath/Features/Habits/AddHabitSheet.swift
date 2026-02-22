import SwiftUI
import SwiftData

struct AddHabitSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var domains: [Domain]

    private static let maxNameLength = 80

    @State private var name = ""
    @State private var selectedDomain: Domain?
    @State private var frequency: HabitFrequency = .daily
    @State private var durationMinutes: Int?
    @State private var selectedIcon = "checkmark.circle"
    @State private var targetCount = 1
    
    private let commonIcons = [
        "checkmark.circle", "star.fill", "heart.fill", "bolt.fill",
        "book.fill", "dumbbell", "leaf.fill", "flame.fill",
        "moon.fill", "sun.max.fill", "figure.walk", "figure.run",
        "brain.head.profile", "paintbrush", "camera.fill", "music.note",
        "gamecontroller.fill"
    ]
    
    var body: some View {
        NavigationStack {
            Form {
                basicDetailsSection
                
                domainSection
                
                frequencySection
                
                optionalSection
                
                iconSection
            }
            .navigationTitle("New Habit")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createHabit()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
    
    // MARK: - Form Sections
    
    private var basicDetailsSection: some View {
        Section("Habit Details") {
            TextField("Habit Name", text: $name)
                .textFieldStyle(.plain)
                #if os(iOS)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                #endif
                .onChange(of: name) { _, newValue in
                    if newValue.count > Self.maxNameLength {
                        name = String(newValue.prefix(Self.maxNameLength))
                    }
                }

            if name.count > Self.maxNameLength - 15 {
                Text("\(name.count)/\(Self.maxNameLength)")
                    .font(.caption2)
                    .foregroundStyle(name.count >= Self.maxNameLength ? AppColors.error : AppColors.textTertiary)
            }
        }
    }
    
    private var domainSection: some View {
        Section("Domain") {
            Picker("Choose Domain", selection: $selectedDomain) {
                Text("No Domain").tag(nil as Domain?)
                
                ForEach(domains) { domain in
                    HStack {
                        Image(systemName: domain.displayIcon)
                            .foregroundStyle(domain.type.accentColor)
                        Text(domain.name)
                    }
                    .tag(domain as Domain?)
                }
            }
            .pickerStyle(.menu)
        }
    }
    
    private var frequencySection: some View {
        Section("Frequency") {
            Picker("How often?", selection: $frequency) {
                ForEach(HabitFrequency.allCases, id: \.self) { freq in
                    Text(freq.rawValue).tag(freq)
                }
            }
            .pickerStyle(.segmented)
            
            if frequency == .weekly {
                HStack {
                    Text("Target per week:")
                    Spacer()
                    Stepper("\(targetCount) time\(targetCount == 1 ? "" : "s")", value: $targetCount, in: 1...7)
                }
            }
        }
    }
    
    private var optionalSection: some View {
        Section("Optional Settings") {
            Toggle("Track Duration", isOn: Binding(
                get: { durationMinutes != nil },
                set: { durationMinutes = $0 ? 30 : nil }
            ))
            
            if let duration = durationMinutes {
                HStack {
                    Text("Duration:")
                    Spacer()
                    Stepper("\(duration) minutes", value: Binding($durationMinutes)!, in: 5...240, step: 5)
                }
            }
        }
    }
    
    private var iconSection: some View {
        Section("Icon") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 12) {
                ForEach(commonIcons, id: \.self) { icon in
                    Button {
                        selectedIcon = icon
                    } label: {
                        Image(systemName: icon)
                            .font(.system(size: 20))
                            .foregroundStyle(selectedIcon == icon ? .white : AppColors.textSecondary)
                            .frame(width: 36, height: 36)
                            .background(
                                Circle()
                                    .fill(selectedIcon == icon ? (selectedDomain?.type.accentColor ?? AppColors.healthAccent) : AppColors.surface.opacity(0.3))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, AppSpacing.sm)
        }
    }
    
    // MARK: - Actions
    
    private func createHabit() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        let habit = Habit(
            name: trimmedName,
            icon: selectedIcon,
            frequency: frequency,
            targetCount: frequency == .weekly ? targetCount : 1,
            durationMinutes: durationMinutes
        )
        modelContext.insert(habit)
        habit.domain = selectedDomain
        modelContext.saveOrLog(operation: "save")
        dismiss()
    }
}

// MARK: - Habit Edit Sheet

struct HabitEditSheet: View {
    let habit: Habit
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var domains: [Domain]
    
    @State private var name: String
    @State private var selectedDomain: Domain?
    @State private var frequency: HabitFrequency
    @State private var durationMinutes: Int?
    @State private var selectedIcon: String
    @State private var targetCount: Int
    
    private let commonIcons = [
        "checkmark.circle", "star.fill", "heart.fill", "bolt.fill",
        "book.fill", "dumbbell", "leaf.fill", "flame.fill",
        "moon.fill", "sun.max.fill", "figure.walk", "figure.run",
        "brain.head.profile", "paintbrush", "camera.fill", "music.note",
        "gamecontroller.fill"
    ]
    
    init(habit: Habit) {
        self.habit = habit
        _name = State(initialValue: habit.name)
        _selectedDomain = State(initialValue: habit.domain)
        _frequency = State(initialValue: habit.frequency)
        _durationMinutes = State(initialValue: habit.durationMinutes)
        _selectedIcon = State(initialValue: habit.icon)
        _targetCount = State(initialValue: habit.targetCount)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Habit Details") {
                    TextField("Habit Name", text: $name)
                        .textFieldStyle(.plain)
                        #if os(iOS)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        #endif
                }
                
                Section("Domain") {
                    Picker("Choose Domain", selection: $selectedDomain) {
                        Text("No Domain").tag(nil as Domain?)
                        
                        ForEach(domains) { domain in
                            HStack {
                                Image(systemName: domain.displayIcon)
                                    .foregroundStyle(domain.type.accentColor)
                                Text(domain.name)
                            }
                            .tag(domain as Domain?)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                Section("Frequency") {
                    Picker("How often?", selection: $frequency) {
                        ForEach(HabitFrequency.allCases, id: \.self) { freq in
                            Text(freq.rawValue).tag(freq)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    if frequency == .weekly {
                        HStack {
                            Text("Target per week:")
                            Spacer()
                            Stepper("\(targetCount) time\(targetCount == 1 ? "" : "s")", value: $targetCount, in: 1...7)
                        }
                    }
                }
                
                Section("Optional Settings") {
                    Toggle("Track Duration", isOn: Binding(
                        get: { durationMinutes != nil },
                        set: { durationMinutes = $0 ? (durationMinutes ?? 30) : nil }
                    ))
                    
                    if let duration = durationMinutes {
                        HStack {
                            Text("Duration:")
                            Spacer()
                            Stepper("\(duration) minutes", value: Binding($durationMinutes)!, in: 5...240, step: 5)
                        }
                    }
                }
                
                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 12) {
                        ForEach(commonIcons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.system(size: 20))
                                    .foregroundStyle(selectedIcon == icon ? .white : AppColors.textSecondary)
                                    .frame(width: 36, height: 36)
                                    .background(
                                        Circle()
                                            .fill(selectedIcon == icon ? (selectedDomain?.type.accentColor ?? AppColors.healthAccent) : AppColors.surface.opacity(0.3))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, AppSpacing.sm)
                }
            }
            .navigationTitle("Edit Habit")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
    
    private func saveChanges() {
        habit.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        habit.icon = selectedIcon
        habit.frequency = frequency
        habit.targetCount = frequency == .weekly ? targetCount : 1
        habit.durationMinutes = durationMinutes
        habit.domain = selectedDomain
        
        modelContext.saveOrLog(operation: "save")
        dismiss()
    }
}

// MARK: - Preview

#Preview {
    AddHabitSheet()
        .previewWithSampleData()
}
