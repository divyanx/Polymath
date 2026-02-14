import SwiftUI

// MARK: - Today Pulse View
// Ring in center, stats in 4 corners

struct TodayPulseView: View {
    @ObservedObject var session: WatchSessionManager
    @Binding var selectedTab: Int
    @Environment(\.isLuminanceReduced) var isLuminanceReduced

    var body: some View {
        ZStack(alignment: .bottom) {
            if isLuminanceReduced {
                alwaysOnView
            } else {
                fullView
            }

            if !isLuminanceReduced {
                PageIndicator(selectedTab: $selectedTab)
                    .padding(.bottom, 4)
            }
        }
    }

    // MARK: - Full View (Non-scrollable, ring centered)

    private var fullView: some View {
        GeometryReader { geo in
            let tileSize = min(56, max(48, geo.size.width * 0.27))

            ZStack {
                // MARK: - Center Ring
                ZStack {
                    ForEach(0..<3) { index in
                        Circle()
                            .stroke(.white.opacity(0.05), lineWidth: 8)
                            .frame(width: ringSize(index), height: ringSize(index))
                    }

                    Circle()
                        .trim(from: 0, to: habitsProgress)
                        .stroke(
                            WatchColors.fitness,
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 88, height: 88)
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.6), value: habitsProgress)

                    Circle()
                        .trim(from: 0, to: tasksProgress)
                        .stroke(
                            WatchColors.academic,
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 64, height: 64)
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.6), value: tasksProgress)

                    Circle()
                        .trim(from: 0, to: focusProgress)
                        .stroke(
                            WatchColors.career,
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 42, height: 42)
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.6), value: focusProgress)

                    VStack(spacing: -2) {
                        Text("\(overallScore)")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        Text("score")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }

                // MARK: - Corner Tiles (4 corners)
                VStack {
                    HStack {
                        cornerTile(
                            icon: "leaf.fill",
                            value: "\(completedHabits)/\(totalHabits)",
                            color: WatchColors.fitness,
                            size: tileSize
                        ) {
                            selectedTab = 1
                            WatchHaptics.tap()
                        }
                        Spacer()
                        cornerTile(
                            icon: "checkmark.circle.fill",
                            value: "\(completedTasks)",
                            color: WatchColors.academic,
                            size: tileSize
                        ) {
                            selectedTab = 2
                            WatchHaptics.tap()
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 4)

                    Spacer()

                    HStack {
                        cornerTile(
                            icon: "brain.head.profile",
                            value: "\(totalFocusMinutes)m",
                            color: WatchColors.career,
                            size: tileSize
                        ) {
                            selectedTab = 3
                            WatchHaptics.tap()
                        }
                        Spacer()
                        cornerTile(
                            icon: "flame.fill",
                            value: "\(currentStreak)d",
                            color: WatchColors.creative,
                            size: tileSize
                        )
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 20)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Corner Tile

    @ViewBuilder
    private func cornerTile(icon: String, value: String, color: Color, size: CGFloat, action: (() -> Void)? = nil) -> some View {
        let tileContent = VStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)

            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.8)
                .lineLimit(1)
        }
        .frame(width: size, height: size)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(color.opacity(0.14))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(color.opacity(0.28), lineWidth: 0.6)
        )

        if let action {
            Button(action: action) {
                tileContent
            }
            .buttonStyle(.plain)
        } else {
            tileContent
                .opacity(0.92)
        }
    }

    // MARK: - Always-On View

    private var alwaysOnView: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                ForEach(0..<3) { index in
                    Circle()
                        .stroke(.white.opacity(0.03), lineWidth: 10)
                        .frame(width: ringSize(index), height: ringSize(index))
                }

                Text("\(overallScore)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.3))
            }

            Spacer()
        }
    }

    // MARK: - Helpers

    private var completedHabits: Int {
        session.habits.filter { $0.isCompletedToday }.count
    }

    private var totalHabits: Int {
        session.habits.count
    }

    private var completedTasks: Int {
        session.tasks.filter { $0.isCompleted }.count
    }

    private var totalFocusMinutes: Int {
        if session.focusState.isActive {
            let elapsed = session.focusState.totalSeconds - session.focusState.remainingSeconds
            return elapsed / 60
        }
        return 0
    }

    private var currentStreak: Int {
        // Placeholder - would need actual streak calculation
        5
    }

    private var habitsProgress: CGFloat {
        totalHabits > 0 ? CGFloat(completedHabits) / CGFloat(totalHabits) : 0
    }

    private var tasksProgress: CGFloat {
        let total = session.tasks.count
        return total > 0 ? CGFloat(completedTasks) / CGFloat(total) : 0
    }

    private var focusProgress: CGFloat {
        session.focusState.isActive ? CGFloat(session.focusState.progress) : 0
    }

    private var overallScore: Int {
        let habitScore = Int(habitsProgress * 40)
        let taskScore = Int(tasksProgress * 40)
        let focusScore = Int(focusProgress * 20)
        return habitScore + taskScore + focusScore
    }

    private func ringSize(_ index: Int) -> CGFloat {
        [88, 64, 42][index]
    }
}
