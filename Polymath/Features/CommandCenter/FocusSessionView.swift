import SwiftUI

struct FocusSessionView: View {
    @ObservedObject var manager: FocusSessionManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: AppSpacing.xl) {
            // Header
            HStack {
                Text("Focus Session")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(AppColors.textTertiary)
                }
                .buttonStyle(.plain)
            }
            
            if let taskTitle = manager.activeTaskTitle, taskTitle.isEmpty == false {
                VStack(spacing: 6) {
                    Text(taskTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppColors.textPrimary)
                        .multilineTextAlignment(.center)
                    
                    if manager.activeTaskExpectedMinutes != nil || manager.activeTaskFocusedMinutes > 0 {
                        let expectedText = manager.activeTaskExpectedMinutes.map { "\($0)m" } ?? "—"
                        Text("Focused \(manager.activeTaskFocusedMinutes)m / Expected \(expectedText)")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
            }
            
            Spacer()
            
            // Timer display
            ZStack {
                // Progress ring
                Circle()
                    .stroke(AppColors.borderSubtle, lineWidth: 8)
                    .frame(width: 200, height: 200)
                
                Circle()
                    .trim(from: 0, to: manager.progress)
                    .stroke(
                        manager.sessionType.color,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 200, height: 200)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: manager.progress)
                
                // Time and type
                VStack(spacing: 8) {
                    Image(systemName: manager.sessionType.icon)
                        .font(.system(size: 28))
                        .foregroundStyle(manager.sessionType.color)
                    
                    Text(manager.formattedTime)
                        .font(.system(size: 48, weight: .bold, design: .monospaced))
                        .foregroundStyle(AppColors.textPrimary)
                    
                    Text(manager.sessionType.rawValue)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppColors.textSecondary)
                }
            }
            
            // Session counter
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .fill(index < manager.completedSessions % 4 ? AppColors.careerAccent : AppColors.surface)
                        .frame(width: 10, height: 10)
                }
            }
            .padding(.top, AppSpacing.md)
            
            Text("\(manager.completedSessions) sessions completed today")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textTertiary)
            
            Spacer()
            
            // Controls
            if manager.isActive {
                activeControls
            } else {
                startControls
            }
        }
        .padding(AppSpacing.xl)
        .frame(minWidth: 320, minHeight: 450)
        .background(AppColors.background)
    }
    
    private var activeControls: some View {
        HStack(spacing: AppSpacing.lg) {
            // Stop button
            Button {
                manager.stop()
            } label: {
                Image(systemName: "stop.fill")
                    .font(.title2)
                    .foregroundStyle(AppColors.error)
                    .frame(width: 50, height: 50)
                    .background(
                        Circle()
                            .fill(AppColors.error.opacity(0.15))
                    )
            }
            .buttonStyle(.plain)
            .help("Stop session")
            
            // Pause/Resume button
            Button {
                if manager.isPaused {
                    manager.resume()
                } else {
                    manager.pause()
                }
            } label: {
                Image(systemName: manager.isPaused ? "play.fill" : "pause.fill")
                    .font(.title)
                    .foregroundStyle(.white)
                    .frame(width: 70, height: 70)
                    .background(
                        Circle()
                            .fill(manager.sessionType.color)
                    )
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.space, modifiers: [])
            .help(manager.isPaused ? "Resume (Space)" : "Pause (Space)")
            
            // Skip button
            Button {
                manager.skip()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.title2)
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(width: 50, height: 50)
                    .background(
                        Circle()
                            .fill(AppColors.surface.opacity(0.5))
                    )
            }
            .buttonStyle(.plain)
            .help("Skip to next session")
        }
    }
    
    private var startControls: some View {
        VStack(spacing: AppSpacing.md) {
            // Session type picker
            HStack(spacing: AppSpacing.sm) {
                ForEach(FocusSessionManager.SessionType.allCases, id: \.self) { type in
                    Button {
                        manager.sessionType = type
                        manager.remainingSeconds = type.duration
                    } label: {
                        Text(type.rawValue)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(manager.sessionType == type ? .white : AppColors.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(manager.sessionType == type ? type.color : AppColors.surface.opacity(0.3))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Start button
            Button {
                manager.startSession(type: manager.sessionType)
            } label: {
                Text("Start Focus")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .fill(manager.sessionType.color)
                    )
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.return, modifiers: [])
        }
    }
}

#Preview {
    FocusSessionView(manager: FocusSessionManager())
}
