import SwiftUI

struct TaskRow: View {
    let task: ProjectTask
    let accentColor: Color
    var isFocusActive: Bool = false
    var showOriginTag: Bool = true
    var onToggleCompletion: (() -> Void)? = nil
    var onTap: (() -> Void)? = nil
    var onStartFocus: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var pulse = false
    
    var body: some View {
        HStack(alignment: .center, spacing: AppSpacing.md) {
            Button {
                onToggleCompletion?()
            } label: {
                ZStack {
                    Circle()
                        .fill((task.isCompleted)
                              ? AppColors.success.opacity(colorScheme == .dark ? 0.25 : 0.18)
                              : Color.white.opacity(0.001))
                    Circle()
                        .strokeBorder((task.isCompleted) ? AppColors.success : accentColor.opacity(0.6), lineWidth: 2)
                    if task.isCompleted == true {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(colorScheme == .dark ? .white : AppColors.success)
                    }
                }
                .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .contentShape(Circle())
            .padding(.vertical, 2)
            
            HStack(alignment: .center, spacing: AppSpacing.md) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(2)
                    
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) {
                            originPills
                            if task.recurrence != .none {
                                pill(text: recurrenceLabel, systemImage: "repeat")
                            }
                            if task.isCompleted == false, task.trajectoryStatus != .unknown {
                                statusPill(status: task.trajectoryStatus)
                            }
                        }
                        HStack(spacing: 8) {
                            originPills
                        }
                        compactTagLine
                    }
                    
                    if shouldShowTimeDetails, (task.estimatedMinutes != nil || (task.actualMinutes ?? 0) > 0) {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) {
                                if let expected = task.estimatedMinutes {
                                    timePill(text: "Expected \(expected)m", systemImage: "clock")
                                }
                                
                                if let focused = task.actualMinutes, focused > 0 {
                                    timePill(text: "Focused \(focused)m", systemImage: "timer")
                                }
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                if let expected = task.estimatedMinutes {
                                    timePill(text: "Expected \(expected)m", systemImage: "clock")
                                }
                                
                                if let focused = task.actualMinutes, focused > 0 {
                                    timePill(text: "Focused \(focused)m", systemImage: "timer")
                                }
                            }
                            compactTimeLine
                        }
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 6) {
                    if let date = task.scheduledDate {
                        Text(date, style: .date)
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    
                    if let onStartFocus {
                        Button {
                            onStartFocus()
                        } label: {
                            Image(systemName: "timer")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(accentColor)
                                .frame(width: 36, height: 36)
                                .background(
                                    Circle()
                                        .fill(accentColor.opacity(colorScheme == .dark ? 0.25 : 0.15))
                                )
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .help("Start focus")
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onTap?()
            }
        }
        .padding(AppSpacing.md)
        .elevatedCard(cornerRadius: AppRadius.md, accent: accentColor)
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
                .lineLimit(1)
                .truncationMode(.tail)
                .minimumScaleFactor(0.85)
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
    
    private func statusPill(status: TaskTrajectoryStatus) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(status.color)
                .frame(width: 6, height: 6)
            Text(status.rawValue)
        }
        .font(AppTypography.caption2)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(status.color.opacity(colorScheme == .dark ? 0.18 : 0.12))
        )
        .foregroundStyle(status.color)
    }

    private var shouldShowTimeDetails: Bool {
        horizontalSizeClass != .compact
    }

    private var originPills: some View {
        Group {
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
        }
    }

    private var compactTagLine: some View {
        HStack(spacing: 6) {
            if showOriginTag {
                Image(systemName: task.project != nil ? "folder" : (task.domain != nil ? "target" : "circle.dotted"))
                    .font(AppTypography.caption2)
                    .foregroundStyle(accentColor)
                Text(task.project?.title ?? (task.domain != nil ? "Domain Task" : "Standalone"))
                    .font(AppTypography.caption2)
                    .foregroundStyle(accentColor)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            if task.recurrence != .none {
                Text(recurrenceLabel)
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)
            }
        }
    }

    private var compactTimeLine: some View {
        HStack(spacing: 6) {
            if let expected = task.estimatedMinutes {
                Image(systemName: "clock")
                Text("Expected \(expected)m")
            }
            if let focused = task.actualMinutes, focused > 0 {
                Image(systemName: "timer")
                Text("Focused \(focused)m")
            }
        }
        .font(AppTypography.caption2)
        .foregroundStyle(AppColors.textSecondary)
        .lineLimit(1)
        .minimumScaleFactor(0.85)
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

}
