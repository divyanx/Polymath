import SwiftUI
import SwiftData

struct FitnessDashboardView: View {
    let domain: Domain
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \Workout.date, order: .reverse) private var allWorkouts: [Workout]
    @Query(sort: \WeightEntry.date, order: .reverse) private var allWeightEntries: [WeightEntry]
    
    @State private var showLogWorkout = false
    @State private var showLogWeight = false
    @State private var selectedWorkout: Workout?
    
    private var workouts: [Workout] {
        allWorkouts.filter { $0.domain?.id == domain.id }
    }
    
    private var weightEntries: [WeightEntry] {
        allWeightEntries.filter { $0.domain?.id == domain.id }
    }
    
    private var thisWeekWorkouts: [Workout] {
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
        return workouts.filter { $0.date >= weekStart }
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
                // Quick Stats
                quickStatsSection
                
                // This Week's Activity
                weeklyActivitySection
                
                // Weight Tracking
                weightTrackingSection
                
                // Recent Workouts
                recentWorkoutsSection
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
        }
        .sheet(isPresented: $showLogWorkout) {
            LogWorkoutSheet(domain: domain)
        }
        .sheet(isPresented: $showLogWeight) {
            LogWeightSheet(domain: domain)
        }
        .sheet(item: $selectedWorkout) { workout in
            WorkoutDetailSheet(workout: workout)
        }
    }
    
    // MARK: - Quick Stats
    
    private var quickStatsSection: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("Fitness Overview")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                HStack(spacing: AppSpacing.sm) {
                    Button {
                        showLogWeight = true
                    } label: {
                        Image(systemName: "scalemass.fill")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.healthAccent)
                    }
                    .buttonStyle(.plain)
                    .help("Log Weight")
                    
                    Button {
                        showLogWorkout = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppColors.healthAccent)
                    }
                    .buttonStyle(.plain)
                    .help("Log Workout")
                }
            }
            
            // Stats grid - consistent styling
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.sm), count: 4), spacing: AppSpacing.sm) {
                statCard(value: "\(thisWeekWorkouts.count)", label: "This Week", icon: "flame.fill")
                statCard(value: "\(totalWorkouts)", label: "Total", icon: "dumbbell.fill")
                statCard(value: formatDuration(totalMinutesThisWeek), label: "Duration", icon: "clock.fill")
                statCard(value: currentStreak > 0 ? "\(currentStreak)d" : "0", label: "Streak", icon: "bolt.fill")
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
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppColors.healthAccent)
            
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
                .fill(AppColors.healthAccent.opacity(colorScheme == .dark ? 0.1 : 0.08))
        )
    }
    
    // MARK: - Weekly Activity
    
    private var weeklyActivitySection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("This Week")
                .font(AppTypography.subheadline).fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            // Week days grid
            HStack(spacing: AppSpacing.xs) {
                ForEach(0..<7, id: \.self) { dayOffset in
                    let date = Calendar.current.date(byAdding: .day, value: dayOffset - Calendar.current.component(.weekday, from: Date()) + 1, to: Date())!
                    let hasWorkout = workouts.contains { Calendar.current.isDate($0.date, inSameDayAs: date) }
                    let isToday = Calendar.current.isDateInToday(date)
                    
                    VStack(spacing: 4) {
                        Text(dayLabel(for: date))
                            .font(AppTypography.caption2).fontWeight(.medium)
                            .foregroundStyle(AppColors.textTertiary)
                        
                        Circle()
                            .fill(hasWorkout ? AppColors.healthAccent : (colorScheme == .dark ? AppColors.surface.opacity(0.3) : Color.gray.opacity(0.15)))
                            .frame(width: 28, height: 28)
                            .overlay(
                                Group {
                                    if hasWorkout {
                                        Image(systemName: "checkmark")
                                            .font(AppTypography.caption2).fontWeight(.bold)
                                            .foregroundStyle(.white)
                                    }
                                }
                            )
                            .overlay(
                                Circle()
                                    .stroke(isToday ? AppColors.healthAccent : Color.clear, lineWidth: 2)
                            )
                        
                        Text("\(Calendar.current.component(.day, from: date))")
                            .font(AppTypography.caption2)
                            .foregroundStyle(isToday ? AppColors.textPrimary : AppColors.textTertiary)
                    }
                    .frame(maxWidth: .infinity)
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
    
    private func dayLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date).prefix(1).uppercased()
    }
    
    // MARK: - Weight Tracking
    
    private var weightTrackingSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Weight Tracking")
                    .font(AppTypography.subheadline).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Button {
                    showLogWeight = true
                } label: {
                    Text("Log")
                        .font(AppTypography.caption).fontWeight(.medium)
                        .foregroundStyle(AppColors.healthAccent)
                }
                .buttonStyle(.plain)
            }
            
            if weightEntries.isEmpty {
                VStack(spacing: AppSpacing.sm) {
                    Image(systemName: "scalemass")
                        .font(AppTypography.title2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Text("No weight entries yet")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.md)
            } else {
                // Weight stats
                HStack(spacing: AppSpacing.xl) {
                    VStack(spacing: 2) {
                        Text(String(format: "%.1f", weightEntries.first?.weight ?? 0))
                            .font(AppTypography.title).fontWeight(.bold)
                            .foregroundStyle(AppColors.textPrimary)
                        
                        Text("Current")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    
                    if weightEntries.count > 1 {
                        let change = (weightEntries.first?.weight ?? 0) - (weightEntries.last?.weight ?? 0)
                        VStack(spacing: 2) {
                            HStack(spacing: 2) {
                                Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                                    .font(AppTypography.caption)
                                Text(String(format: "%.1f", abs(change)))
                                    .font(AppTypography.callout).fontWeight(.semibold)
                            }
                            .foregroundStyle(change >= 0 ? .red : .green)
                            
                            Text("Change")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                    
                    Spacer()
                    
                    VStack(spacing: 2) {
                        Text("\(weightEntries.count)")
                            .font(AppTypography.callout).fontWeight(.semibold)
                            .foregroundStyle(AppColors.textPrimary)
                        
                        Text("Entries")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                // Mini chart (last 7 entries)
                if weightEntries.count >= 2 {
                    weightMiniChart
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
    
    private var weightMiniChart: some View {
        let entries = Array(weightEntries.prefix(7).reversed())
        let weights = entries.map { $0.weight }
        let minWeight = weights.min() ?? 0
        let maxWeight = weights.max() ?? 100
        let range = max(maxWeight - minWeight, 1)
        
        return GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let stepX = width / CGFloat(max(entries.count - 1, 1))
            
            Path { path in
                for (index, entry) in entries.enumerated() {
                    let x = CGFloat(index) * stepX
                    let y = height - ((entry.weight - minWeight) / range) * height
                    
                    if index == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(AppColors.healthAccent, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            
            // Data points
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                let x = CGFloat(index) * stepX
                let y = height - ((entry.weight - minWeight) / range) * height
                
                Circle()
                    .fill(AppColors.healthAccent)
                    .frame(width: 6, height: 6)
                    .position(x: x, y: y)
            }
        }
        .frame(height: 60)
        .padding(.top, AppSpacing.sm)
    }
    
    // MARK: - Recent Workouts
    
    private var recentWorkoutsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Recent Workouts")
                .font(AppTypography.subheadline).fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            if workouts.isEmpty {
                VStack(spacing: AppSpacing.md) {
                    Image(systemName: "figure.run")
                        .font(AppTypography.title)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    Text("No workouts logged yet")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    Button {
                        showLogWorkout = true
                    } label: {
                        Text("Log First Workout")
                            .font(AppTypography.caption).fontWeight(.medium)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(AppColors.healthAccent))
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.lg)
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(workouts.prefix(5)) { workout in
                        WorkoutRow(workout: workout, colorScheme: colorScheme) {
                            selectedWorkout = workout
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
    
    // MARK: - Calculations
    
    private var totalWorkouts: Int {
        workouts.count
    }
    
    private var totalMinutesThisWeek: Int {
        thisWeekWorkouts.reduce(0) { $0 + $1.durationMinutes }
    }
    
    private var currentStreak: Int {
        let calendar = Calendar.current
        var streak = 0
        var currentDate = Date()
        
        while true {
            let hasWorkout = workouts.contains { calendar.isDate($0.date, inSameDayAs: currentDate) }
            if hasWorkout {
                streak += 1
                currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate)!
            } else if calendar.isDateInToday(currentDate) {
                currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate)!
            } else {
                break
            }
        }
        
        return streak
    }
    
    private func formatDuration(_ minutes: Int) -> String {
        let hours = minutes / 60
        if hours > 0 {
            return "\(hours)h"
        }
        return "\(minutes)m"
    }
}

// MARK: - Workout Row

struct WorkoutRow: View {
    let workout: Workout
    let colorScheme: ColorScheme
    let onTap: () -> Void
    
    var body: some View {
        let exercises = workout.exercises ?? []
        Button(action: onTap) {
            HStack(spacing: AppSpacing.sm) {
                // Type icon
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(AppColors.healthAccent.opacity(colorScheme == .dark ? 0.15 : 0.1))
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: workout.type.icon)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.healthAccent)
                }
                
                // Info
                VStack(alignment: .leading, spacing: 2) {
                    Text(workout.name)
                        .font(AppTypography.footnote).fontWeight(.medium)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    HStack(spacing: 6) {
                        Text(workout.formattedDuration)
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                        
                        if exercises.count > 0 {
                            Text("•")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                            Text("\(exercises.count) exercises")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
                
                Spacer()
                
                // Date
                VStack(alignment: .trailing, spacing: 2) {
                    Text(workout.date, style: .date)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textSecondary)
                    
                    // Rating stars
                    HStack(spacing: 1) {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= workout.rating ? "star.fill" : "star")
                                .font(AppTypography.caption2)
                                .foregroundStyle(star <= workout.rating ? .yellow : AppColors.textTertiary)
                        }
                    }
                }
                
                Image(systemName: "chevron.right")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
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
}

// MARK: - Log Workout Sheet

struct LogWorkoutSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var name = ""
    @State private var type: WorkoutType = .strength
    @State private var date = Date()
    @State private var durationMinutes = 60
    @State private var caloriesBurned = ""
    @State private var rating = 3
    @State private var notes = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Workout Info") {
                    TextField("Workout Name (optional)", text: $name)
                    
                    Picker("Type", selection: $type) {
                        ForEach(WorkoutType.allCases, id: \.self) { t in
                            Label(t.rawValue, systemImage: t.icon).tag(t)
                        }
                    }
                    
                    DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }
                
                Section("Details") {
                    Stepper("Duration: \(durationMinutes) min", value: $durationMinutes, in: 5...300, step: 5)
                    
                    TextField("Calories Burned (optional)", text: $caloriesBurned)
                        #if os(iOS)
                        .keyboardType(.numberPad)
                        #endif
                }
                
                Section("Rating") {
                    HStack {
                        Text("How was it?")
                        Spacer()
                        HStack(spacing: 4) {
                            ForEach(1...5, id: \.self) { star in
                                Button {
                                    rating = star
                                } label: {
                                    Image(systemName: star <= rating ? "star.fill" : "star")
                                        .font(.title3)
                                        .foregroundStyle(star <= rating ? .yellow : AppColors.textTertiary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                
                Section("Notes") {
                    TextField("Any notes...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Log Workout")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveWorkout() }
                }
            }
        }
        .frame(minWidth: 380, minHeight: 450)
    }
    
    private func saveWorkout() {
        let workout = Workout(
            name: name.isEmpty ? type.rawValue : name,
            type: type,
            date: date,
            durationMinutes: durationMinutes,
            caloriesBurned: Int(caloriesBurned),
            rating: rating
        )
        workout.notes = notes
        workout.domain = domain
        modelContext.insert(workout)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Log Weight Sheet

struct LogWeightSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var weight = ""
    @State private var date = Date()
    @State private var notes = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Weight") {
                    HStack {
                        TextField("Weight", text: $weight)
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                        
                        Text("kg")
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
                
                Section("Notes") {
                    TextField("Any notes...", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Log Weight")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveWeight() }
                        .disabled(weight.isEmpty)
                }
            }
        }
        .frame(minWidth: 320, minHeight: 250)
    }
    
    private func saveWeight() {
        guard let weightValue = Double(weight) else { return }
        let entry = WeightEntry(weight: weightValue, date: date)
        entry.notes = notes
        entry.domain = domain
        modelContext.insert(entry)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Workout Detail Sheet

struct WorkoutDetailSheet: View {
    let workout: Workout
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        let exercises = workout.exercises ?? []
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Header
                    VStack(spacing: AppSpacing.sm) {
                        ZStack {
                            Circle()
                                .fill(workout.type.color.opacity(0.15))
                                .frame(width: 60, height: 60)
                            
                            Image(systemName: workout.type.icon)
                                .font(AppTypography.title2)
                                .foregroundStyle(workout.type.color)
                        }
                        
                        Text(workout.name)
                            .font(AppTypography.headline).fontWeight(.bold)
                            .foregroundStyle(AppColors.textPrimary)
                        
                        Text(workout.date, style: .date)
                            .font(AppTypography.footnote)
                            .foregroundStyle(AppColors.textSecondary)
                        
                        // Rating
                        HStack(spacing: 2) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: star <= workout.rating ? "star.fill" : "star")
                                    .font(AppTypography.subheadline)
                                    .foregroundStyle(star <= workout.rating ? .yellow : AppColors.textTertiary)
                            }
                        }
                    }
                    
                    // Stats
                    HStack(spacing: AppSpacing.xl) {
                        VStack {
                            Text(workout.formattedDuration)
                                .font(AppTypography.title3).fontWeight(.bold)
                                .foregroundStyle(AppColors.textPrimary)
                            Text("Duration")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                        
                        if let calories = workout.caloriesBurned {
                            VStack {
                                Text("\(calories)")
                                    .font(AppTypography.title3).fontWeight(.bold)
                                    .foregroundStyle(AppColors.textPrimary)
                                Text("Calories")
                                    .font(AppTypography.caption2)
                                    .foregroundStyle(AppColors.textTertiary)
                            }
                        }
                        
                        VStack {
                            Text("\(exercises.count)")
                                .font(AppTypography.title3).fontWeight(.bold)
                                .foregroundStyle(AppColors.textPrimary)
                            Text("Exercises")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
                    )
                    
                    // Notes
                    if !workout.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Notes")
                                .font(AppTypography.caption).fontWeight(.medium)
                                .foregroundStyle(AppColors.textSecondary)
                            
                            Text(workout.notes)
                                .font(AppTypography.footnote)
                                .foregroundStyle(AppColors.textPrimary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    
                    // Exercises
                    if !exercises.isEmpty {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Exercises")
                                .font(AppTypography.subheadline).fontWeight(.medium)
                                .foregroundStyle(AppColors.textSecondary)
                            
                            ForEach(exercises.sorted { $0.order < $1.order }) { exercise in
                                HStack {
                                    Text(exercise.name)
                                        .font(AppTypography.footnote)
                                        .foregroundStyle(AppColors.textPrimary)
                                    
                                    Spacer()
                                    
                                    Text("\((exercise.sets ?? []).count) sets")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textTertiary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
                .padding(AppSpacing.lg)
            }
            .background(AppColors.background)
            .navigationTitle("Workout Details")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(minWidth: 350, minHeight: 400)
    }
}

#Preview {
    FitnessDashboardView(domain: Domain.previews.first(where: { $0.type == .fitness }) ?? Domain.previews[0])
        .modelContainer(SampleDataProvider.previewContainer)
}
