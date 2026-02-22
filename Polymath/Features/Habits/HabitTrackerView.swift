import SwiftUI
import SwiftData

struct HabitTrackerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Habit> { $0.isActive == true }) private var habits: [Habit]
    
    @State private var selectedDate = Date()
    @State private var showAddHabit = false
    @State private var habitToEdit: Habit?
    @State private var habitToDelete: Habit?
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: AppSpacing.xl) {
                // Today's Habits
                todaySection
                
                // Streaks (only show if there are active streaks)
                if habits.contains(where: { $0.currentStreak > 0 }) {
                    streaksSection
                }
                
                // Weekly History
                if !habits.isEmpty {
                    habitHistorySection
                }
                
                // Bottom spacing
                Color.clear.frame(height: AppSpacing.huge)
            }
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: 1200) // Consistent with Command Center
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
        .navigationTitle("Habit Tracker")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddHabit = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(AppColors.careerAccent)
                }
            }
        }
        .sheet(isPresented: $showAddHabit) {
            AddHabitSheet()
        }
        .sheet(item: $habitToEdit) { habit in
            HabitEditSheet(habit: habit)
        }
        .confirmationDialog(
            "Delete Habit?",
            isPresented: Binding(
                get: { habitToDelete != nil },
                set: { if !$0 { habitToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let habit = habitToDelete {
                    modelContext.delete(habit)
                    modelContext.saveOrLog(operation: "save")
                }
                habitToDelete = nil
            }
            Button("Cancel", role: .cancel) { habitToDelete = nil }
        } message: {
            Text("This will permanently delete the habit and its history.")
        }
    }
    
    // MARK: - Today Section
    
    private var todaySection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Today's Habits")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            if habits.isEmpty {
                emptyHabitsView
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(habits) { habit in
                        HabitCheckRow(
                            habit: habit,
                            onEdit: { habitToEdit = habit },
                            onDelete: { habitToDelete = habit }
                        )
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.lg)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.1))
                
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
        )
    }
    
    private var emptyHabitsView: some View {
        VStack(spacing: AppSpacing.lg) {
            Image(systemName: "repeat.circle")
                .font(.system(size: 60))
                .foregroundStyle(AppColors.textTertiary)
            
            VStack(spacing: AppSpacing.xs) {
                Text("No Habits Yet")
                    .font(AppTypography.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("Build better systems for your domains")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            Button {
                showAddHabit = true
            } label: {
                Text("Create First Habit")
                    .font(AppTypography.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, AppSpacing.lg)
                    .padding(.vertical, AppSpacing.sm)
                    .background(
                        Capsule()
                            .fill(AppColors.healthAccent)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.xl)
    }
    
    // MARK: - Streaks Section
    
    private var streaksSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Active Streaks 🔥")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.md) {
                    ForEach(habits.filter { $0.currentStreak > 0 }) { habit in
                        StreakCard(habit: habit)
                    }
                }
                .padding(.horizontal, AppSpacing.xs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.lg)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.08))
                
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
        )
    }
    
    // MARK: - History Section
    
    private var habitHistorySection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("7-Day History")
                .font(AppTypography.headline)
                .foregroundStyle(AppColors.textPrimary)
            
            VStack(spacing: AppSpacing.sm) {
                // Days header
                HStack(spacing: 4) {
                    Spacer().frame(width: 140) // Space for habit name
                    
                    ForEach(last7Days, id: \.self) { date in
                        Text(dayFormatter.string(from: date))
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textTertiary)
                            .frame(width: 20)
                    }
                }
                
                // Habit rows
                ForEach(habits.prefix(6)) { habit in
                    HabitWeekView(habit: habit)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.lg)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.08))
                
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
        )
    }
    
    // MARK: - Helper Properties
    
    private var last7Days: [Date] {
        let calendar = Calendar.current
        return (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: Date())
        }.reversed()
    }
    
    private var dayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "E"
        return formatter
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        HabitTrackerView()
    }
    .previewWithSampleData()
}
