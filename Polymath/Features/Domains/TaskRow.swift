import SwiftUI

struct TaskRow: View {
    let task: ProjectTask
    let accentColor: Color
    var isFocusActive: Bool = false
    var showOriginTag: Bool = true
    var onToggleCompletion: (() -> Void)? = nil
    var onStartFocus: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    @State private var pulse = false
    
    var body: some View {
        HStack(alignment: .center, spacing: AppSpacing.md) {
            Button {
                onToggleCompletion?()
            } label: {
                Circle()
                    .strokeBorder(task.isCompleted ? AppColors.success : accentColor.opacity(0.6), lineWidth: 2)
                    .frame(width: 22, height: 22)
                    .overlay(
                        Image(systemName: task.isCompleted ? "checkmark" : "")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(AppColors.success)
                    )
            }
            .buttonStyle(.plain)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                
                HStack(spacing: 8) {
                    if showOriginTag {
                        if let project = task.project {
                            pill(text: "Project Task", systemImage: "folder")
                            pill(text: project.title, systemImage: "folder.fill")
                        } else if task.domain != nil {
                            pill(text: "Domain Task", systemImage: "target")
                        } else {
                            pill(text: "Standalone", systemImage: "circle.dotted")
                        }
                    }
                    
                    if task.recurrence != .none {
                        pill(text: recurrenceLabel, systemImage: "repeat")
                    }
                }
                
                if task.estimatedMinutes != nil || (task.actualMinutes ?? 0) > 0 {
                    HStack(spacing: 8) {
                        if let expected = task.estimatedMinutes {
                            timePill(text: "Expected \(expected)m", systemImage: "clock")
                        }
                        
                        if let focused = task.actualMinutes, focused > 0 {
                            timePill(text: "Focused \(focused)m", systemImage: "timer")
                        }
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 6) {
                if let date = task.scheduledDate {
                    Text(date, style: .date)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
                
                if let onStartFocus {
                    Button {
                        onStartFocus()
                    } label: {
                        Image(systemName: "timer")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(accentColor)
                            .padding(6)
                            .background(
                                Circle()
                                    .fill(accentColor.opacity(colorScheme == .dark ? 0.25 : 0.15))
                            )
                    }
                    .buttonStyle(.plain)
                    .help("Start focus")
                }
            }
        }
        .padding(AppSpacing.md)
        .background(taskCardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    isFocusActive ? accentColor.opacity(pulse ? 0.85 : 0.45) : (colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.05)),
                    lineWidth: isFocusActive ? 2.5 : 1
                )
        )
        .onAppear {
            if isFocusActive {
                startPulse()
            }
        }
        .onChange(of: isFocusActive) { _, newValue in
            if newValue {
                startPulse()
            } else {
                pulse = false
            }
        }
    }
    
    private func pill(text: String, systemImage: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
            Text(text)
                .lineLimit(1)
                .truncationMode(.tail)
                .minimumScaleFactor(0.9)
        }
        .font(AppTypography.caption2)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(accentColor.opacity(colorScheme == .dark ? 0.18 : 0.12))
        )
        .foregroundStyle(accentColor)
    }
    
    private func timePill(text: String, systemImage: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
            Text(text)
        }
        .font(AppTypography.caption2)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(AppColors.surface.opacity(colorScheme == .dark ? 0.3 : 0.18))
        )
        .foregroundStyle(AppColors.textSecondary)
    }
    
    private var recurrenceLabel: String {
        switch task.recurrence {
        case .none: return ""
        case .daily:
            let count = task.targetCountPerPeriod ?? 1
            return count > 1 ? "\(count)x / day" : "Daily"
        case .weekly:
            let count = task.targetCountPerPeriod ?? 1
            return count > 1 ? "\(count)x / week" : "Weekly"
        }
    }

    private func startPulse() {
        pulse = false
        withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
            pulse = true
        }
    }

    @ViewBuilder
    private var taskCardBackground: some View {
        let radius = AppRadius.md
        RoundedRectangle(cornerRadius: radius)
            .fill(colorScheme == .dark ? AppColors.surface.opacity(0.32) : Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: radius)
                    .fill(
                        LinearGradient(
                            colors: [
                                accentColor.opacity(colorScheme == .dark ? 0.12 : 0.08),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .shadow(
                color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                radius: 6,
                x: 0,
                y: 2
            )
    }
}
