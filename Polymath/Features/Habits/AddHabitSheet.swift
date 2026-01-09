import SwiftUI
import SwiftData

struct AddHabitSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var domains: [Domain]
    
    @State private var name = ""
    @State private var selectedDomain: Domain?
    @State private var frequency: HabitFrequency = .daily
    @State private var durationMinutes: Int?
    @State private var selectedIcon = "checkmark.circle"
    @State private var targetCount = 1
    
    private let commonIcons = [
        "checkmark.circle", "star.circle", "heart.circle", "plus.circle",
        "book.circle", "dumbbell", "leaf.circle", "water.waves.slash",
        "moon.circle", "sun.max.circle", "figure.walk", "brain.head.profile",
        "paintbrush.pointed", "camera.circle", "music.note.circle", "gamecontroller"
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
                    .disabled(name.isEmpty)
                }
            }
        }
    }
    
    // MARK: - Form Sections
    
    private var basicDetailsSection: some View {
        Section("Habit Details") {
            TextField("Habit Name", text: $name)
                .textFieldStyle(.roundedBorder)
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
            
            // Custom icon input
            HStack {
                Text("Custom Icon:")
                TextField("SF Symbol name", text: $selectedIcon)
                    .textFieldStyle(.roundedBorder)
                
                Image(systemName: selectedIcon)
                    .font(.system(size: 18))
                    .foregroundStyle(selectedDomain?.type.accentColor ?? AppColors.healthAccent)
                    .frame(width: 30, height: 30)
            }
        }
    }
    
    // MARK: - Actions
    
    private func createHabit() {
        let habit = Habit(
            name: name,
            icon: selectedIcon,
            frequency: frequency,
            targetCount: frequency == .weekly ? targetCount : 1,
            durationMinutes: durationMinutes
        )
        habit.domain = selectedDomain
        
        modelContext.insert(habit)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Preview

#Preview {
    AddHabitSheet()
        .previewWithSampleData()
}
