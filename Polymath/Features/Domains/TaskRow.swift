import SwiftUI

struct TaskRow: View {
    let task: ProjectTask
    let accentColor: Color
    var onToggleCompletion: (() -> Void)? = nil
    @Environment(\.colorScheme) private var colorScheme
    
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
                    if let project = task.project {
                        pill(text: project.title, systemImage: "folder")
                    } else if let domain = task.domain {
                        pill(text: domain.name, systemImage: "target")
                    } else {
                        pill(text: "Standalone", systemImage: "circle.dotted")
                    }
                    
                    if task.recurrence != .none {
                        pill(text: recurrenceLabel, systemImage: "repeat")
                    }
                }
            }
            
            Spacer()
            
            if let date = task.scheduledDate {
                Text(date, style: .date)
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.2) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.05), lineWidth: 1)
        )
    }
    
    private func pill(text: String, systemImage: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
            Text(text)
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
}
