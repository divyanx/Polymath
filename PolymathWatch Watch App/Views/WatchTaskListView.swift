import SwiftUI

// MARK: - Watch Task List
// Compact, minimal scrolling design

struct WatchTaskListView: View {
    @ObservedObject var session: WatchSessionManager
    @Binding var selectedTab: Int
    @State private var showCompleted = false
    @Environment(\.isLuminanceReduced) var isLuminanceReduced

    private var pendingTasks: [WatchTaskDTO] {
        session.tasks.filter { !$0.isCompleted }
    }

    private var completedTasks: [WatchTaskDTO] {
        session.tasks.filter(\.isCompleted)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if session.tasks.isEmpty {
                emptyState
            } else {
                if isLuminanceReduced {
                    alwaysOnView
                } else {
                    taskContent
                }
            }

            if !isLuminanceReduced {
                PageIndicator(selectedTab: $selectedTab)
                    .padding(.bottom, 4)
            }
        }
    }

    // MARK: - Task Content (Compact)

    private var taskContent: some View {
        VStack(spacing: 0) {
            // MARK: - Compact Header
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .stroke(.blue.opacity(0.15), lineWidth: 4)
                        .frame(width: 42, height: 42)
                    
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(WatchColors.academic)
                }
                
                VStack(alignment: .leading, spacing: -2) {
                    Text("\(completedTasks.count)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    Text("Tasks Done")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                if !completedTasks.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            showCompleted.toggle()
                        }
                    } label: {
                        Image(systemName: showCompleted ? "chevron.up" : "chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .padding(.bottom, 8)
            
            // MARK: - Task List
            List {
                // Pending tasks
                ForEach(pendingTasks) { task in
                    TaskCompactRow(task: task) {
                        withAnimation(.spring(response: 0.3)) {
                            session.optimisticCompleteTask(id: task.id)
                            WatchHaptics.taskComplete()
                        }
                    }
                }
                .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                .listRowBackground(Color.clear)
                
                // Completed tasks (collapsible)
                if showCompleted {
                    ForEach(completedTasks) { task in
                        TaskCompactRow(task: task) {
                            // No action for completed tasks on Watch
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                    .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
        }
    }

    // MARK: - Compact Task Row

    private struct TaskCompactRow: View {
        let task: WatchTaskDTO
        let onTap: () -> Void
        
        var body: some View {
            Button(action: onTap) {
                HStack(alignment: .center, spacing: 8) {
                    // Priority dot
                    Circle()
                        .fill(priorityColor)
                        .frame(width: 6, height: 6)
                    
                    // Task info
                    VStack(alignment: .leading, spacing: 1) {
                        Text(task.title)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(task.isCompleted ? .secondary : .primary)
                            .strikethrough(task.isCompleted)
                            .lineLimit(2)
                        
                        if let time = task.scheduledStartTime {
                            HStack(spacing: 3) {
                                Image(systemName: "clock.fill")
                                    .font(.system(size: 8))
                                Text(formatTime(time))
                                    .font(.system(size: 10))
                            }
                            .foregroundStyle(WatchColors.academic.opacity(0.7))
                        }
                    }
                    
                    Spacer()
                    
                    // Checkbox
                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(task.isCompleted ? WatchColors.academic : Color.gray.opacity(0.5))
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
        
        private var priorityColor: Color {
            switch task.priority {
            case .critical: return .red
            case .high: return .orange
            case .medium: return .yellow
            case .low: return .blue
            }
        }
        
        private func formatTime(_ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return formatter.string(from: date)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            
            Image(systemName: "checkmark.circle")
                .font(.system(size: 48, weight: .thin))
                .foregroundStyle(.blue.opacity(0.6))
            
            Text("All Clear")
                .font(.system(size: 16, weight: .semibold))
            
            Text("No tasks scheduled")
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
                    .stroke(.blue.opacity(0.1), lineWidth: 4)
                    .frame(width: 60, height: 60)
                
                Text("\(pendingTasks.count)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.3))
            }
            
            Spacer()
        }
    }
}
