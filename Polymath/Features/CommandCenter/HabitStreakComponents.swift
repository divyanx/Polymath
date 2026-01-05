import SwiftUI
import SwiftData
import Combine

// MARK: - Habit Streak Section

struct HabitStreakSection: View {
    @ObservedObject var streakManager: HabitStreakManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            // Header
            HStack {
                Text("Daily Habits")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.textPrimary)
                
                if !streakManager.todaysHabits.isEmpty {
                    Text("\(completedCount)/\(streakManager.todaysHabits.count)")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                }
                
                Spacer()
                
                Button {
                    streakManager.showingHabitLogger = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.body)
                        .foregroundStyle(AppColors.healthAccent)
                }
                .buttonStyle(.plain)
            }
            
            // Content
            if streakManager.todaysHabits.isEmpty {
                emptyHabitsView
            } else {
                habitsGrid
            }
        }
        .padding(AppSpacing.lg)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.12))
                
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            }
        )
        .sheet(isPresented: $streakManager.showingHabitLogger) {
            HabitQuickLogger(streakManager: streakManager)
        }
    }
    
    private var completedCount: Int {
        streakManager.todaysHabits.filter { habit in
            streakManager.isHabitCompleted(habit)
        }.count
    }
    
    private var emptyHabitsView: some View {
        VStack(spacing: AppSpacing.sm) {
            Image(systemName: "checkmark.circle.dotted")
                .font(.system(size: 32))
                .foregroundStyle(AppColors.textTertiary)
            
            Text("No Habits Tracked")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
    
    private var habitsGrid: some View {
        // Responsive grid that adapts to available space
        LazyVGrid(
            columns: [
                GridItem(.adaptive(minimum: 140, maximum: 200), spacing: AppSpacing.sm)
            ],
            spacing: AppSpacing.sm
        ) {
            ForEach(streakManager.todaysHabits.prefix(6)) { habit in
                HabitStreakCard(habit: habit, streakManager: streakManager)
            }
        }
    }
}

// MARK: - Habit Streak Card (Compact)

struct HabitStreakCard: View {
    let habit: Habit
    let streakManager: HabitStreakManager
    
    @State private var isPressed = false
    @State private var showCompletionAnimation = false
    
    var body: some View {
        Button {
            guard !isCompleted else { return }
            
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isPressed = true
                showCompletionAnimation = true
            }
            
            streakManager.logHabitCompletion(habit)
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation {
                    showCompletionAnimation = false
                    isPressed = false
                }
            }
        } label: {
            HStack(spacing: AppSpacing.sm) {
                // Left: Streak info
                VStack(alignment: .leading, spacing: 2) {
                    Text(habit.name)
                        .font(AppTypography.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    HStack(spacing: 4) {
                        Text("\(habit.currentStreak)")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(streakColor)
                        
                        Text("days")
                            .font(.system(size: 10))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                Spacer(minLength: 4)
                
                // Right: Emoji + status
                VStack(spacing: 2) {
                    Text(streakManager.getStreakEmoji(for: habit.currentStreak))
                        .font(.system(size: 20))
                        .scaleEffect(showCompletionAnimation ? 1.2 : 1.0)
                    
                    if isCompleted {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(AppColors.success)
                    } else {
                        Text("\(completionCount)/\(habit.targetCount)")
                            .font(.system(size: 9))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }
            .padding(.horizontal, AppSpacing.sm)
            .padding(.vertical, AppSpacing.sm)
            .frame(minHeight: 52)
        }
        .buttonStyle(.plain)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(isCompleted ? AppColors.success.opacity(0.15) : AppColors.surface.opacity(0.3))
                
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(
                        isCompleted ? AppColors.success.opacity(0.3) : Color.white.opacity(0.08),
                        lineWidth: 1
                    )
                
                if showCompletionAnimation {
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .fill(AppColors.success.opacity(0.2))
                }
            }
        )
        .scaleEffect(isPressed ? 0.96 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isPressed)
        .opacity(isCompleted ? 0.8 : 1.0)
    }
    
    private var isCompleted: Bool {
        streakManager.isHabitCompleted(habit)
    }
    
    private var completionCount: Int {
        streakManager.getCompletionCount(for: habit)
    }
    
    private var streakColor: Color {
        switch habit.currentStreak {
        case 0: return AppColors.textTertiary
        case 1...3: return AppColors.academicAccent
        case 4...7: return AppColors.healthAccent
        case 8...14: return AppColors.careerAccent
        default: return AppColors.masteryAccent
        }
    }
}

// MARK: - Habit Quick Logger Sheet

struct HabitQuickLogger: View {
    @ObservedObject var streakManager: HabitStreakManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                if streakManager.todaysHabits.isEmpty {
                    ContentUnavailableView(
                        "No Active Habits",
                        systemImage: "checkmark.circle.dotted",
                        description: Text("Create habits in your domains first")
                    )
                } else {
                    ForEach(streakManager.todaysHabits) { habit in
                        HabitLogRow(habit: habit, streakManager: streakManager)
                    }
                }
            }
            .navigationTitle("Log Habits")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(minWidth: 300, minHeight: 300)
    }
}

// MARK: - Habit Log Row

struct HabitLogRow: View {
    let habit: Habit
    let streakManager: HabitStreakManager
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textPrimary)
                
                Text("\(habit.currentStreak) day streak")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
            
            Spacer()
            
            HStack(spacing: AppSpacing.sm) {
                Text("\(completionCount)/\(habit.targetCount)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                
                if isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppColors.success)
                } else {
                    Button {
                        withAnimation(.spring()) {
                            streakManager.logHabitCompletion(habit)
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppColors.healthAccent)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private var isCompleted: Bool {
        streakManager.isHabitCompleted(habit)
    }
    
    private var completionCount: Int {
        streakManager.getCompletionCount(for: habit)
    }
}

// MARK: - Preview

#Preview {
    HabitStreakSection(
        streakManager: HabitStreakManager(
            modelContext: SampleDataProvider.previewContainer.mainContext
        )
    )
    .padding()
    .background(Color.black)
    .previewWithSampleData()
}
