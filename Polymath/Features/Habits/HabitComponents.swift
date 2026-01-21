import SwiftUI
import SwiftData

// MARK: - Habit Check Row

struct HabitCheckRow: View {
    @Environment(\.modelContext) private var modelContext
    let habit: Habit
    var onEdit: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil
    
    @State private var isCompleted: Bool
    
    init(habit: Habit, onEdit: (() -> Void)? = nil, onDelete: (() -> Void)? = nil) {
        self.habit = habit
        self.onEdit = onEdit
        self.onDelete = onDelete
        self._isCompleted = State(initialValue: habit.isCompletedToday)
    }
    
    var body: some View {
        HStack(spacing: AppSpacing.md) {
            // Completion button
            Button {
                toggleCompletion()
            } label: {
                ZStack {
                    Circle()
                        .fill(isCompleted ? completionGradient : LinearGradient(colors: [AppColors.surface.opacity(0.3)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 48, height: 48)
                        .overlay(
                            Circle()
                                .stroke(isCompleted ? Color.clear : Color.white.opacity(0.15), lineWidth: 1.5)
                        )
                    
                    if isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        Image(systemName: habit.displayIcon)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }
            .buttonStyle(ElegantButtonStyle())
            
            // Habit info
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(habit.name)
                    .font(AppTypography.callout)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                
                HStack(spacing: AppSpacing.sm) {
                    if let domain = habit.domain {
                        HStack(spacing: AppSpacing.xs) {
                            Circle()
                                .fill(domain.type.accentColor)
                                .frame(width: 8, height: 8)
                            
                            Text(domain.name)
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    }
                    
                    if let duration = habit.durationMinutes {
                        Text("• \(duration)m")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    
                    Text("• \(habit.frequency.rawValue)")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            Spacer()
            
            // Streak indicator
            if habit.currentStreak > 0 {
                HStack(spacing: 4) {
                    Text("\(habit.currentStreak)")
                        .font(AppTypography.callout)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppColors.creativeAccent)
                    
                    Image(systemName: "flame.fill")
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.creativeAccent)
                }
                .padding(.horizontal, AppSpacing.sm)
                .padding(.vertical, AppSpacing.xs)
                .background(
                    Capsule()
                        .fill(AppColors.creativeAccent.opacity(0.1))
                        .overlay(
                            Capsule()
                                .stroke(AppColors.creativeAccent.opacity(0.3), lineWidth: 1)
                        )
                )
            }
        }
        .padding(AppSpacing.md)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(AppColors.surface.opacity(0.2))
                
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            }
        )
        .contextMenu {
            if let onEdit {
                Button {
                    onEdit()
                } label: {
                    Label("Edit Habit", systemImage: "pencil")
                }
            }
            if let onDelete {
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Delete Habit", systemImage: "trash")
                }
            }
        }
    }
    
    private var completionGradient: LinearGradient {
        habit.domain?.type.gradient ?? AppColors.healthGradient
    }
    
    private func toggleCompletion() {
        withAnimation(.spring(response: 0.3)) {
            isCompleted.toggle()
        }
        
        if isCompleted {
            // Log completion
            let repository = HabitRepository(modelContext: modelContext)
            try? repository.logCompletion(for: habit)
            
            // Haptic feedback
            #if os(iOS)
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            #endif
        } else {
            // Remove today's completion
            if let todayCompletion = (habit.completions ?? []).first(where: { Calendar.current.isDateInToday($0.completedAt) }) {
                modelContext.delete(todayCompletion)
                try? modelContext.save()
                WidgetDataStore.scheduleUpdate(modelContext: modelContext, debounce: true)
            }
        }
    }
}

// MARK: - Streak Card

struct StreakCard: View {
    let habit: Habit
    
    var body: some View {
        VStack(spacing: AppSpacing.sm) {
            // Icon
            ZStack {
                Circle()
                    .fill(habit.domain?.type.gradient ?? AppColors.healthGradient)
                    .frame(width: 50, height: 50)
                
                Image(systemName: habit.displayIcon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
            }
            
            // Streak info
            VStack(spacing: AppSpacing.xs) {
                HStack(spacing: 4) {
                    Text("\(habit.currentStreak)")
                        .font(AppTypography.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Image(systemName: "flame.fill")
                        .font(.title3)
                        .foregroundStyle(AppColors.creativeAccent)
                }
                
                Text(habit.name)
                    .font(AppTypography.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)
                
                Text("\(streakText)")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding(AppSpacing.md)
        .frame(width: 120, height: 140)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.3))
                
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(
                        LinearGradient(
                            colors: [
                                habit.domain?.type.accentColor.opacity(0.3) ?? AppColors.healthAccent.opacity(0.3),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
        )
    }
    
    private var streakText: String {
        let days = habit.currentStreak
        return days == 1 ? "1 day" : "\(days) days"
    }
}

// MARK: - Habit Week View

struct HabitWeekView: View {
    let habit: Habit
    
    private var last7Days: [Date] {
        let calendar = Calendar.current
        return (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: Date())
        }.reversed()
    }
    
    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            // Habit info
            HStack(spacing: AppSpacing.xs) {
                Image(systemName: habit.displayIcon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(habit.domain?.type.accentColor ?? AppColors.healthAccent)
                    .frame(width: 20)
                
                Text(habit.name)
                    .font(AppTypography.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: 140, alignment: .leading)
            
            // 7-day completion grid
            HStack(spacing: 4) {
                ForEach(last7Days, id: \.self) { date in
                    let isCompleted = (habit.completions ?? []).contains { completion in
                        Calendar.current.isDate(completion.completedAt, inSameDayAs: date)
                    }
                    
                    let isToday = Calendar.current.isDateInToday(date)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isCompleted ? (habit.domain?.type.gradient ?? AppColors.healthGradient) : LinearGradient(colors: [AppColors.surface.opacity(0.4)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 20, height: 20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(
                                    isToday ? Color.white.opacity(0.4) : Color.clear,
                                    lineWidth: isToday ? 2 : 0
                                )
                        )
                }
            }
        }
        .padding(.horizontal, AppSpacing.sm)
        .padding(.vertical, AppSpacing.xs)
    }
}
