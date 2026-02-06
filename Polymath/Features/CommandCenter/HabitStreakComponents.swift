import SwiftUI
import SwiftData
import Combine

// MARK: - Habit Streak Section

struct HabitStreakSection: View {
    @ObservedObject var streakManager: HabitStreakManager
    var availableWidth: CGFloat = .infinity
    @Environment(\.colorScheme) private var colorScheme
    
    // Card sizing constants
    private let cardSpacing: CGFloat = 10
    private let minCardWidth: CGFloat = 160
    private let maxCardWidth: CGFloat = 220
    private let sectionPadding: CGFloat = 20 // AppSpacing.lg for better breathing room
    
    private var calculatedCardWidth: CGFloat {
        let itemCount = min(streakManager.todaysHabits.count, 8)
        return AppLayout.calculateCardWidth(
            availableWidth: availableWidth,
            itemCount: itemCount,
            minWidth: minCardWidth,
            maxWidth: maxCardWidth,
            spacing: cardSpacing,
            padding: sectionPadding
        )
    }
    
    private var isWideScreen: Bool {
        availableWidth >= 880
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Header
            HStack {
                Text("Daily Habits")
                    .font(AppTypography.subheadline)
                    .fontWeight(.semibold)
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
                        .font(AppTypography.callout)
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
        .padding(isWideScreen ? AppSpacing.lg : AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.4)
                    : Color.white
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color.clear, lineWidth: 1)
                )
                .shadow(
                    color: colorScheme == .dark 
                        ? Color.black.opacity(0.5)
                        : Color.black.opacity(0.08),
                    radius: 12, x: 0, y: 4
                )
        )
        .frame(maxWidth: .infinity)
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
                .font(AppTypography.title)
                .foregroundStyle(AppColors.textTertiary)
            
            Text("No Habits Tracked")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
    
    private var habitsGrid: some View {
        let cardWidth = calculatedCardWidth
        
        // Horizontal scroll - full width utilization
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: cardSpacing) {
                ForEach(streakManager.todaysHabits.prefix(8)) { habit in
                    HabitStreakCard(habit: habit, streakManager: streakManager, cardWidth: cardWidth)
                        .frame(height: 72)
                }
            }
            .padding(.horizontal, 4) // Minimal space for interaction
            .padding(.vertical, 4)
        }
    }
}

// MARK: - Habit Streak Card (Compact)

struct HabitStreakCard: View {
    let habit: Habit
    let streakManager: HabitStreakManager
    var cardWidth: CGFloat = 160
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var isPressed = false
    @State private var showCompletionAnimation = false
    
    var body: some View {
        Button {
            guard !isCompleted else { return }
            
            // Start animation immediately
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                isPressed = true
                showCompletionAnimation = true
            }
            
            // Log completion asynchronously to avoid blocking UI
            Task { @MainActor in
                streakManager.logHabitCompletion(habit)
            }
            
            // Reset animation state
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeOut(duration: 0.2)) {
                    showCompletionAnimation = false
                    isPressed = false
                }
            }
        } label: {
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(
                        isCompleted 
                            ? AppColors.success.opacity(colorScheme == .dark ? 0.2 : 0.12)
                            : (colorScheme == .dark ? AppColors.surface.opacity(0.45) : AppColors.success.opacity(0.08))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .stroke(
                                colorScheme == .dark 
                                    ? (isCompleted ? AppColors.success.opacity(0.35) : domainAccentColor.opacity(0.3))
                                    : (isCompleted ? AppColors.success.opacity(0.25) : domainAccentColor.opacity(0.2)),
                                lineWidth: 1
                            )
                    )
                
                if showCompletionAnimation {
                    RoundedRectangle(cornerRadius: AppRadius.md)
                        .fill(AppColors.success.opacity(0.2))
                }
                
                // Content
                HStack(spacing: 12) {
                    // Left: Domain icon as radio button
                    ZStack {
                        // Background circle
                        Circle()
                            .fill(isCompleted 
                                ? domainAccentColor 
                                : domainAccentColor.opacity(colorScheme == .dark ? 0.2 : 0.15)
                            )
                            .frame(width: 40, height: 40)
                        
                        // Icon
                        Image(systemName: domainIcon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(isCompleted 
                                ? .white 
                                : domainAccentColor
                            )
                            .scaleEffect(showCompletionAnimation ? 1.2 : 1.0)
                    }
                    
                    // Right: Name and streak (takes all available space)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(habit.name)
                            .font(AppTypography.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(2)
                            .truncationMode(.tail)
                        
                        HStack(spacing: 4) {
                            Text("\(habit.currentStreak)")
                                .font(AppTypography.footnote)
                                .fontWeight(.bold)
                                .fontDesign(.rounded)
                                .foregroundStyle(streakColor)
                            
                            Text(habit.currentStreak == 1 ? "day" : "days")
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 48) // Fixed height to prevent overflow
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .frame(width: cardWidth, height: 72)
            .clipped() // Prevent content from overflowing
        }
        .buttonStyle(.plain)
        .scaleEffect(isPressed ? 0.96 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isPressed)
        .opacity(isCompleted ? 0.8 : 1.0)
        .contextMenu {
            if isCompleted {
                Button {
                    streakManager.undoHabitCompletion(habit)
                } label: {
                    Label("Mark as Undone", systemImage: "arrow.uturn.backward.circle")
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
    
    private var domainAccentColor: Color {
        habit.domain?.type.accentColor ?? AppColors.healthAccent
    }
    
    private var domainIcon: String {
        habit.domain?.displayIcon ?? "heart.fill"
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
                        .font(AppTypography.title3)
                        .foregroundStyle(AppColors.success)
                } else {
                    Button {
                        withAnimation(.spring()) {
                            streakManager.logHabitCompletion(habit)
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(AppTypography.title3)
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
