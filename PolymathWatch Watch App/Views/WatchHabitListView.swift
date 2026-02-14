import SwiftUI

// MARK: - Watch Habit List
// Compact, minimal scrolling design

struct WatchHabitListView: View {
    @ObservedObject var session: WatchSessionManager
    @Binding var selectedTab: Int
    @State private var showCelebration = false
    @Environment(\.isLuminanceReduced) var isLuminanceReduced

    private var completedCount: Int {
        session.habits.filter(\.isCompletedToday).count
    }

    private var habitProgress: Double {
        guard !session.habits.isEmpty else { return 0 }
        return Double(completedCount) / Double(session.habits.count)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if session.habits.isEmpty {
                emptyState
            } else {
                if isLuminanceReduced {
                    alwaysOnView
                } else {
                    habitContent
                }
            }

            if showCelebration {
                celebrationOverlay
            }

            if !isLuminanceReduced {
                PageIndicator(selectedTab: $selectedTab)
                    .padding(.bottom, 4)
            }
        }
    }

    // MARK: - Habit Content (Compact)

    private var habitContent: some View {
        VStack(spacing: 0) {
            // MARK: - Compact Progress Header
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .stroke(.green.opacity(0.15), lineWidth: 4)
                        .frame(width: 42, height: 42)
                    
                    Circle()
                        .trim(from: 0, to: habitProgress)
                        .stroke(
                            WatchColors.fitness,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: 42, height: 42)
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.5), value: habitProgress)
                    
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(WatchColors.fitness)
                }
                
                VStack(alignment: .leading, spacing: -2) {
                    Text("\(completedCount)/\(session.habits.count)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    Text("Habits")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .padding(.bottom, 8)
            
            // MARK: - Habit List (Compact rows)
            List {
                ForEach(session.habits) { habit in
                    HabitCompactRow(habit: habit) {
                        if habit.isCompletedToday {
                            session.send(action: .undoHabit(id: habit.id))
                            WatchHaptics.undo()
                        } else {
                            session.optimisticCompleteHabit(id: habit.id)
                            WatchHaptics.habitComplete()
                            
                            if completedCount == session.habits.count {
                                showCelebration = true
                                WatchHaptics.allHabitsComplete()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                    showCelebration = false
                                }
                            }
                        }
                    }
                }
                .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
        }
    }

    // MARK: - Compact Habit Row

    private struct HabitCompactRow: View {
        let habit: WatchHabitDTO
        let onTap: () -> Void
        
        var body: some View {
            Button(action: onTap) {
                HStack(spacing: 8) {
                    // Checkbox
                    Image(systemName: habit.isCompletedToday ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(habit.isCompletedToday ? WatchColors.fitness : .secondary)
                    
                    // Habit info
                    VStack(alignment: .leading, spacing: 0) {
                        Text(habit.name)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(habit.isCompletedToday ? .secondary : .primary)
                            .strikethrough(habit.isCompletedToday)
                        
                        if habit.currentStreak > 0 {
                            Text("\(habit.currentStreak) day streak")
                                .font(.system(size: 10, weight: .regular))
                                .foregroundStyle(.orange.opacity(0.8))
                        }
                    }
                    
                    Spacer()
                    
                    // Progress indicator (if target > 1)
                    if habit.targetCount > 1 {
                        Text("\(habit.completedCount)/\(habit.targetCount)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            
            Image(systemName: "leaf.circle")
                .font(.system(size: 48, weight: .thin))
                .foregroundStyle(.green.opacity(0.6))
            
            Text("No Habits")
                .font(.system(size: 16, weight: .semibold))
            
            Text("Add habits on iPhone")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Spacer()
        }
    }

    // MARK: - Always-On View

    private var alwaysOnView: some View {
        VStack {
            Spacer()
            
            ZStack {
                Circle()
                    .stroke(.green.opacity(0.1), lineWidth: 4)
                    .frame(width: 60, height: 60)
                
                Text("\(completedCount)/\(session.habits.count)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.3))
            }
            
            Spacer()
        }
    }

    // MARK: - Celebration Overlay

    private var celebrationOverlay: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: 8) {
                Image(systemName: "star.circle.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.yellow)
                
                Text("All Done!")
                    .font(.system(size: 18, weight: .bold))
            }
        }
        .transition(.opacity)
    }
}
