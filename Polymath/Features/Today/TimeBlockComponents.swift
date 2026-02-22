import SwiftUI
import SwiftData
import os.signpost
import UniformTypeIdentifiers

// MARK: - Cached DateFormatters
private enum TimeBlockFormatters {
    static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()
    
    static let compactTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm"
        return f
    }()
}

// MARK: - Time Block View
/// A draggable time block representing a scheduled task

struct TimeBlockView: View {
    let task: ProjectTask
    let hourHeight: CGFloat
    let onTap: () -> Void
    let onDragEnd: (CGFloat) -> Void
    // Pre-computed to avoid relationship faults
    let cachedAccentColor: Color
    
    @Environment(\.colorScheme) private var colorScheme
    @State private var isDragging = false
    @State private var dragOffset: CGFloat = 0
    
    init(task: ProjectTask, hourHeight: CGFloat, onTap: @escaping () -> Void, onDragEnd: @escaping (CGFloat) -> Void) {
        self.task = task
        self.hourHeight = hourHeight
        self.onTap = onTap
        self.onDragEnd = onDragEnd
        self.cachedAccentColor = task.project?.domain?.type.accentColor ?? AppColors.careerAccent
    }
    
    private func pillLabel(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(text)
                .font(.system(size: 14, weight: .semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.surface.opacity(0.35))
        )
        .foregroundStyle(AppColors.textPrimary)
    }
    
    private var blockHeight: CGFloat {
        guard let duration = task.scheduledDuration else { return hourHeight / 2 }
        return CGFloat(duration / 3600) * hourHeight
    }
    
    private var accentColor: Color {
        cachedAccentColor
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Header with time
            HStack(spacing: 4) {
                if let start = task.scheduledStartTime {
                    Text(formatTime(start))
                        .font(AppTypography.caption2)
                        .foregroundStyle(accentColor)
                }
                
                Spacer()
                
                // Context tag indicator
                Image(systemName: task.contextTag.icon)
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            // Task title
            Text(task.title)
                .font(AppTypography.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(blockHeight > 60 ? 2 : 1)
            
            if blockHeight > 80 {
                // Show project name if space allows
                if let project = task.project {
                    Text(project.title)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }
            }
            
            Spacer(minLength: 0)
            
            if blockHeight > 50 {
                // Duration badge
                HStack {
                    Spacer()
                    if let duration = task.scheduledDuration {
                        Text(formatDuration(duration))
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: max(blockHeight, 40))
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark 
                    ? accentColor.opacity(0.15)
                    : accentColor.opacity(0.1)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    isDragging ? accentColor : accentColor.opacity(0.3),
                    lineWidth: isDragging ? 2 : 1
                )
        )
        .overlay(alignment: .leading) {
            // Left accent bar
            RoundedRectangle(cornerRadius: 2)
                .fill(accentColor)
                .frame(width: 4)
                .padding(.vertical, 4)
                .padding(.leading, 4)
        }
        .offset(y: dragOffset)
        .scaleEffect(isDragging ? 1.02 : 1.0)
        .shadow(
            color: isDragging ? accentColor.opacity(0.3) : Color.clear,
            radius: 8, x: 0, y: 4
        )
        .animation(.spring(response: 0.3), value: isDragging)
        .onTapGesture {
            onTap()
        }
        .gesture(
            DragGesture()
                .onChanged { value in
                    isDragging = true
                    dragOffset = value.translation.height
                }
                .onEnded { value in
                    isDragging = false
                    onDragEnd(value.translation.height)
                    dragOffset = 0
                }
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(task.title), scheduled at \(task.scheduledStartTime.map(formatTime) ?? "unknown")")
        .accessibilityHint("Double tap to edit, drag to reschedule")
    }
    
    private func formatTime(_ date: Date) -> String {
        TimeBlockFormatters.timeFormatter.string(from: date)
    }
    
    private func formatDuration(_ interval: TimeInterval) -> String {
        let minutes = Int(interval / 60)
        if minutes < 60 {
            return "\(minutes)m"
        } else {
            let hours = minutes / 60
            let remainingMinutes = minutes % 60
            if remainingMinutes == 0 {
                return "\(hours)h"
            }
            return "\(hours)h \(remainingMinutes)m"
        }
    }
}

// MARK: - Time Slot View
/// A droppable time slot in the timeline

struct TimeSlotView: View {
    let time: Date
    let hourHeight: CGFloat
    let isCurrentHour: Bool
    let onDrop: (ProjectTask) -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    @State private var isTargeted = false
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            // Time label
            Text(formatTime(time))
                .font(AppTypography.caption)
                .fontWeight(isCurrentHour ? .semibold : .regular)
                .foregroundStyle(isCurrentHour ? AppColors.academicAccent : AppColors.textTertiary)
                .frame(width: 50, alignment: .trailing)
            
            // Drop zone
            Rectangle()
                .fill(isTargeted 
                    ? AppColors.academicAccent.opacity(0.2)
                    : Color.clear
                )
                .frame(height: hourHeight / 2)
                .overlay(
                    Rectangle()
                        .stroke(
                            isTargeted 
                                ? AppColors.academicAccent
                                : (colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.05)),
                            style: StrokeStyle(lineWidth: 1, dash: isTargeted ? [] : [4])
                        )
                )
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .opacity(isCurrentHour ? 1 : 0.8)
    }
    
    private func formatTime(_ date: Date) -> String {
        TimeBlockFormatters.compactTimeFormatter.string(from: date)
    }
}

// MARK: - Unscheduled Task Card
/// A compact card for tasks that haven't been scheduled yet

struct UnscheduledTaskCard: View {
    let task: ProjectTask
    let onSchedule: () -> Void
    let onTap: () -> Void
    // Pre-computed to avoid relationship faults
    let cachedAccentColor: Color
    
    @Environment(\.colorScheme) private var colorScheme
    @State private var isDragging = false
    
    init(task: ProjectTask, onSchedule: @escaping () -> Void, onTap: @escaping () -> Void) {
        self.task = task
        self.onSchedule = onSchedule
        self.onTap = onTap
        self.cachedAccentColor = task.project?.domain?.type.accentColor ?? AppColors.careerAccent
    }
    
    private var accentColor: Color {
        cachedAccentColor
    }
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            // Priority indicator
            Circle()
                .fill(priorityColor)
                .frame(width: 8, height: 8)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(AppTypography.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                HStack(spacing: 6) {
                    if let project = task.project {
                        Text(project.title)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                            .lineLimit(1)
                    }
                    
                    if let minutes = task.estimatedMinutes {
                        Text("• \(minutes)m")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }
            
            Spacer()
            
            // Quick schedule button
            Button {
                onSchedule()
            } label: {
                Image(systemName: "calendar.badge.plus")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(accentColor)
            }
            .buttonStyle(.plain)
        }
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark 
                    ? AppColors.surface.opacity(0.2)
                    : Color.white
                )
                .shadow(
                    color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
                    radius: 4, x: 0, y: 2
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06),
                    lineWidth: 1
                )
        )
        .scaleEffect(isDragging ? 1.05 : 1.0)
        .animation(.spring(response: 0.3), value: isDragging)
        .onTapGesture {
            onTap()
        }
        #if os(macOS) || os(iOS)
        .draggable(TaskTransferable(taskID: task.id)) {
            Text(task.title)
                .font(AppTypography.subheadline)
                .padding(8)
                .background(accentColor.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        #endif
    }
    
    private var priorityColor: Color {
        switch task.priority {
        case .critical: return AppColors.error
        case .high: return AppColors.warning
        case .medium: return AppColors.academicAccent
        case .low: return AppColors.textTertiary
        }
    }
}

// MARK: - Simple Timeline View
/// A cleaner timeline that directly uses passed tasks

struct SimpleTimelineView: View {
    let tasks: [ProjectTask]
    let selectedDate: Date
    let onTaskTap: (ProjectTask) -> Void
    var onTaskScheduled: ((UUID, Date) -> Void)? = nil
    
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext
    
    private let dayStartHour = 6
    private let dayEndHour = 22
    private let slotHeight: CGFloat = 50
    
    // Static time slots array - computed once
    private static let timeSlotRange: [Int] = Array(6...22)
    
    private var currentHour: Int {
        Calendar.current.component(.hour, from: Date())
    }
    
    private var isToday: Bool {
        Calendar.current.isDateInToday(selectedDate)
    }
    
    // Use static array instead of computing each time
    private var timeSlots: [Int] { Self.timeSlotRange }
    
    // Pre-compute scheduled vs unscheduled
    private var scheduledTasks: [ProjectTask] {
        tasks.filter { $0.scheduledStartTime != nil }.sorted { 
            ($0.scheduledStartTime ?? .distantFuture) < ($1.scheduledStartTime ?? .distantFuture)
        }
    }
    
    private var unscheduledTasks: [ProjectTask] {
        tasks.filter { $0.scheduledStartTime == nil }
    }
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(spacing: 0, pinnedViews: []) {
                    if !unscheduledTasks.isEmpty {
                        unscheduledSection
                    }
                    
                    ForEach(timeSlots, id: \.self) { hour in
                        TimelineHourRow(
                            hour: hour,
                            isCurrentHour: isToday && hour == currentHour,
                            tasks: tasksForHour(hour),
                            slotHeight: slotHeight,
                            selectedDate: selectedDate,
                            onTaskTap: onTaskTap,
                            onTaskDropped: handleTaskDropped
                        )
                        .id(hour)
                    }
                }
                .padding(.vertical, AppSpacing.sm)
            }
            .onAppear {
                DispatchQueue.main.async {
                    let targetHour = isToday ? max(currentHour - 1, dayStartHour) : dayStartHour
                    proxy.scrollTo(targetHour, anchor: .top)
                }
            }
        }
    }
    
    // Handle task dropped onto a time slot
    private func handleTaskDropped(taskID: UUID, hour: Int) {
        // Find the task in the database
        let descriptor = FetchDescriptor<ProjectTask>(
            predicate: #Predicate<ProjectTask> { $0.id == taskID }
        )
        
        let task: ProjectTask?
        do { task = try modelContext.fetch(descriptor).first }
        catch { DebugLog.log("❌ TimeBlockComponents: fetch task failed: \(error)"); return }
        guard let task else { return }
        
        // Set the scheduled time
        let calendar = Calendar.current
        let scheduledTime = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: selectedDate)
        
        task.scheduledDate = selectedDate
        task.scheduledStartTime = scheduledTime
        
        // Set end time based on estimated duration or default 30 min
        let durationMinutes = task.estimatedMinutes ?? 30
        task.scheduledEndTime = scheduledTime?.addingTimeInterval(TimeInterval(durationMinutes * 60))
        
        // Save
        modelContext.saveOrLog(operation: "save")
        
        // Notify parent if callback provided
        if let scheduledTime = scheduledTime {
            onTaskScheduled?(taskID, scheduledTime)
        }
    }
    
    // Section for tasks without specific times
    private var unscheduledSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("Unscheduled")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
                
                Text("\(unscheduledTasks.count)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.06))
                    )
                
                Spacer()
                
                Text("Drag to schedule →")
                    .font(.system(size: 11))
                    .foregroundStyle(AppColors.textTertiary)
            }
            .padding(.horizontal, AppSpacing.md)
            
            ForEach(unscheduledTasks) { task in
                CompactTaskBlock(task: task, onTap: { onTaskTap(task) })
                    .padding(.horizontal, AppSpacing.md)
            }
            
            Divider()
                .padding(.vertical, AppSpacing.sm)
        }
        .padding(.top, AppSpacing.sm)
    }
    
    // Get tasks that start in this hour
    private func tasksForHour(_ hour: Int) -> [ProjectTask] {
        scheduledTasks.filter { task in
            guard let start = task.scheduledStartTime else { return false }
            return Calendar.current.component(.hour, from: start) == hour
        }
    }
}

// MARK: - Timeline Hour Row

struct TimelineHourRow: View {
    let hour: Int
    let isCurrentHour: Bool
    let tasks: [ProjectTask]
    let slotHeight: CGFloat
    let selectedDate: Date
    let onTaskTap: (ProjectTask) -> Void
    let onTaskDropped: (UUID, Int) -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    @State private var isDropTargeted = false
    
    private var formattedHour: String {
        let hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)
        let ampm = hour < 12 ? "AM" : "PM"
        return "\(hour12) \(ampm)"
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Time label
            Text(formattedHour)
                .font(.system(size: 13, weight: isCurrentHour ? .bold : .medium))
                .foregroundStyle(isCurrentHour ? AppColors.error : AppColors.textSecondary)
                .frame(width: 55, alignment: .trailing)
            
            // Indicator dot / line
            VStack(spacing: 0) {
                Circle()
                    .fill(isCurrentHour ? AppColors.error : (colorScheme == .dark ? Color.white.opacity(0.2) : Color.black.opacity(0.15)))
                    .frame(width: isCurrentHour ? 10 : 6, height: isCurrentHour ? 10 : 6)
                
                if !tasks.isEmpty {
                    Rectangle()
                        .fill(colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.08))
                        .frame(width: 1)
                        .frame(maxHeight: .infinity)
                }
            }
            
            // Tasks or empty slot (drop zone)
            VStack(alignment: .leading, spacing: 6) {
                if tasks.isEmpty {
                    // Empty hour slot - drop zone
                    dropZone
                } else {
                    // Show tasks
                    ForEach(tasks) { task in
                        CompactTaskBlock(task: task, onTap: { onTaskTap(task) })
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: tasks.isEmpty ? slotHeight : nil)
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, 4)
    }
    
    private var dropZone: some View {
        Rectangle()
            .fill(isDropTargeted ? AppColors.careerAccent.opacity(0.15) : Color.clear)
            .frame(height: slotHeight - 16)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(colorScheme == .dark ? Color.white.opacity(0.04) : Color.black.opacity(0.03))
                    .frame(height: 1)
            }
            .contentShape(Rectangle())
        #if os(macOS) || os(iOS)
            .dropDestination(for: TaskTransferable.self) { items, _ in
                guard let item = items.first else { return false }
                HapticsManager.shared.play(.dragDrop)
                onTaskDropped(item.taskID, hour)
                return true
            } isTargeted: { targeted in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isDropTargeted = targeted
                }
                if targeted {
                    HapticsManager.shared.play(.dragSnap)
                }
            }
        #endif
    }
}

// MARK: - Original Timeline View (for TimeBlockManager)
/// Keeping this for compatibility with drag-drop features

struct TimelineView: View {
    @ObservedObject var manager: TimeBlockManager
    let hourHeight: CGFloat
    let onTaskTap: (ProjectTask) -> Void
    
    var body: some View {
        SimpleTimelineView(
            tasks: manager.scheduledTasks,
            selectedDate: manager.selectedDate,
            onTaskTap: onTaskTap
        )
    }
}

// MARK: - Timeline Slot Row
/// A single row in the timeline - either empty or showing a task

struct TimelineSlotRow: View {
    let time: Date
    let showLabel: Bool
    let isCurrentHour: Bool
    let hourHeight: CGFloat
    let scheduledTask: ProjectTask?
    let onTaskTap: (ProjectTask) -> Void
    let onQuickSchedule: (ProjectTask) -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    
    private var hour: Int {
        Calendar.current.component(.hour, from: time)
    }
    
    private var minute: Int {
        Calendar.current.component(.minute, from: time)
    }
    
    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            // Time label - compact format
            Text(formatTimeCompact(time))
                .font(.system(size: 12, weight: showLabel ? .semibold : .regular, design: .monospaced))
                .foregroundStyle(isCurrentHour ? AppColors.error : (showLabel ? AppColors.textSecondary : AppColors.textTertiary))
                .frame(width: 48, alignment: .trailing)
            
            // Dot indicator
            Circle()
                .fill(isCurrentHour ? AppColors.error : (colorScheme == .dark ? Color.white.opacity(0.15) : Color.black.opacity(0.1)))
                .frame(width: isCurrentHour ? 8 : 5, height: isCurrentHour ? 8 : 5)
            
            // Task or empty slot
            if let task = scheduledTask {
                CompactTaskBlock(task: task, onTap: { onTaskTap(task) })
            } else {
                // Empty slot with subtle line
                VStack {
                    Divider()
                        .background(colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.06))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 1)
            }
        }
        .frame(height: hourHeight / 2)
        .padding(.horizontal, AppSpacing.sm)
    }
    
    private func formatTimeCompact(_ date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        let minute = Calendar.current.component(.minute, from: date)
        let hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)
        let ampm = hour < 12 ? "a" : "p"
        
        if minute == 0 {
            return "\(hour12)\(ampm)"
        } else {
            return "\(hour12):\(String(format: "%02d", minute))"
        }
    }
}

// MARK: - Compact Task Block
/// A simpler task block for the timeline with drag support

struct CompactTaskBlock: View {
    let task: ProjectTask
    let onTap: () -> Void
    // Pre-compute accent color to avoid repeated relationship faults
    let cachedAccentColor: Color
    
    @Environment(\.colorScheme) private var colorScheme
    @State private var isDragging = false
    
    init(task: ProjectTask, onTap: @escaping () -> Void) {
        self.task = task
        self.onTap = onTap
        // Cache the color on init to avoid repeated SwiftData faults during render
        self.cachedAccentColor = task.project?.domain?.type.accentColor ?? AppColors.careerAccent
    }
    
    private var accentColor: Color {
        cachedAccentColor
    }
    
    private var durationText: String {
        if let duration = task.scheduledDuration {
            let minutes = Int(duration / 60)
            return minutes < 60 ? "\(minutes)m" : "\(minutes / 60)h \(minutes % 60)m"
        }
        return task.estimatedMinutes.map { "\($0)m" } ?? ""
    }
    
    var body: some View {
        #if os(macOS) || os(iOS)
        taskContent
            .draggable(TaskTransferable(taskID: task.id)) {
                DispatchQueue.main.async {
                    HapticsManager.shared.play(.dragStart)
                }
                return dragPreview
            }
        #else
        taskContent
        #endif
    }
    
    private var taskContent: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                // Drag handle indicator
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(AppColors.textTertiary)
                    .frame(width: 16)
                
                // Left accent bar
                RoundedRectangle(cornerRadius: 2)
                    .fill(accentColor)
                    .frame(width: 4)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    HStack(spacing: 6) {
                        if let project = task.project {
                            Text(project.title)
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(1)
                        }
                        
                        if !durationText.isEmpty {
                            Text("• \(durationText)")
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
                
                Spacer()
                
                // Context icon
                Image(systemName: task.contextTag.icon)
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.textTertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(colorScheme == .dark 
                        ? accentColor.opacity(0.15)
                        : accentColor.opacity(0.1)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(accentColor.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
    
    private var dragPreview: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.white)
                .frame(width: 4)
            Text(task.title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(accentColor)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Task Transferable for Drag & Drop

struct TaskTransferable: Transferable, Codable {
    let taskID: UUID
    
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .data)
    }
}

// MARK: - Current Time Indicator

struct CurrentTimeIndicator: View {
    let hourHeight: CGFloat
    let startHour: Int
    
    private var currentOffset: CGFloat {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: Date())
        let minute = calendar.component(.minute, from: Date())
        
        let hoursFromStart = CGFloat(hour - startHour)
        let minuteFraction = CGFloat(minute) / 60.0
        
        return (hoursFromStart + minuteFraction) * hourHeight
    }
    
    var body: some View {
        HStack(spacing: 0) {
            Circle()
                .fill(AppColors.error)
                .frame(width: 10, height: 10)
            
            Rectangle()
                .fill(AppColors.error)
                .frame(height: 2)
        }
        .offset(y: currentOffset - 5)
    }
}

// MARK: - Simple Task Edit Sheet
/// A standalone task editing sheet that doesn't require TimeBlockManager

struct SimpleTaskEditSheet: View {
    let task: ProjectTask
    let selectedDate: Date
    // Pre-computed to avoid relationship faults
    let cachedAccentColor: Color
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#endif
    @StateObject private var focusManager = FocusSessionManager.shared
    
    @State private var editedTitle: String = ""
    @State private var selectedHour: Int = 9
    @State private var durationMinutes: Int = 30
    @State private var isScheduled: Bool = false
    @State private var showDeleteConfirmation = false
    @State private var selectedContext: ContextTag = .shallow
    @State private var selectedPriority: Priority = .medium
    @State private var showFocusSession = false
    @State private var hasDeadline = false
    @State private var deadline = Date().addingTimeInterval(7 * 24 * 60 * 60)
    @State private var showDeadlinePicker = false
    
    private let taskEditLog = OSLog(subsystem: "com.polymath.app", category: "TaskEdit")
    
    init(task: ProjectTask, selectedDate: Date) {
        self.task = task
        self.selectedDate = selectedDate
        self.cachedAccentColor = task.project?.domain?.type.accentColor ?? AppColors.careerAccent
    }
    
    private var accentColor: Color {
        cachedAccentColor
    }
    
    private var hours: [Int] { Array(6...22) }
    private var durations: [Int] { [15, 30, 45, 60, 90, 120, 180] }
    
    var body: some View {
        VStack(spacing: 0) {
            sheetHeader
            Divider()
            ScrollView {
                VStack(spacing: 0) {
                // Task info header
                taskHeader
                
                Divider()
                
                contextAndPrioritySection
                
                Divider()
                
                expectedTimeSection
                
                Divider()
                
                deadlineSection
                
                Divider()
                
                // Scheduling section
                schedulingSection
                    
                    // Action buttons
                    actionButtons
                        .padding(.bottom, 24)
                }
                .padding(.top, AppSpacing.md)
            }
        }
        .background(AppColors.background)
        .onAppear {
            editedTitle = task.title
            selectedContext = task.contextTag
            selectedPriority = task.priority
            if let startTime = task.scheduledStartTime {
                selectedHour = Calendar.current.component(.hour, from: startTime)
                isScheduled = true
            }
            if let duration = task.scheduledDuration {
                durationMinutes = Int(duration / 60)
            } else {
                durationMinutes = task.estimatedMinutes ?? 30
            }
            if let due = task.dueDate {
                hasDeadline = true
                deadline = due
            }
        }
        .confirmationDialog(
            "Delete Task?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                deleteTask()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will permanently delete the task.")
        }
        #if os(iOS)
        .presentationDetents(horizontalSizeClass == .compact ? [.medium, .large] : [.large])
        #else
        .presentationDetents([.large])
        #endif
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 12)
        }
        .sheet(isPresented: $showFocusSession) {
            FocusSessionView(manager: focusManager)
        }
    }

    private var sheetHeader: some View {
        HStack {
            Button("Cancel") { dismiss() }
                .foregroundStyle(AppColors.textSecondary)
                .buttonStyle(.plain)
            
            Spacer()
            
            Text("Edit Task")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
            
            Spacer()
            
            Button("Save") {
                let signpostID = OSSignpostID(log: taskEditLog)
                os_signpost(.begin, log: taskEditLog, name: "SaveTask", signpostID: signpostID)
                saveChanges()
                dismiss()
                os_signpost(.end, log: taskEditLog, name: "SaveTask", signpostID: signpostID)
            }
            .fontWeight(.semibold)
            .foregroundStyle(accentColor)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.top, AppSpacing.md)
        .padding(.bottom, AppSpacing.sm)
    }
    
    private var taskHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                // Priority indicator
                Circle()
                    .fill(task.priority.color)
                    .frame(width: 12, height: 12)
                
                // Title
                TextField("Task title", text: $editedTitle)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
            }
            
            // Project & context info
            HStack(spacing: 12) {
                if let project = task.project {
                    Label(project.title, systemImage: "folder")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                Label(task.contextTag.rawValue.capitalized, systemImage: task.contextTag.icon)
                    .font(.system(size: 13))
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(accentColor.opacity(0.1))
    }
    
    private var contextAndPrioritySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                pillLabel(icon: selectedContext.icon, text: selectedContext.rawValue)
                Spacer()
                Menu {
                    ForEach(ContextTag.allCases, id: \.self) { tag in
                        Button {
                            selectedContext = tag
                        } label: {
                            Label(tag.rawValue, systemImage: tag.icon)
                        }
                    }
                } label: {
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.surface.opacity(0.35)))
                }
                .buttonStyle(.plain)
            }
            
            HStack(spacing: 12) {
                pillLabel(icon: "exclamationmark.circle", text: selectedPriority.rawValue)
                Spacer()
                Menu {
                    ForEach(Priority.allCases, id: \.self) { p in
                        Button {
                            selectedPriority = p
                        } label: {
                            Text(p.rawValue)
                        }
                    }
                } label: {
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.surface.opacity(0.35)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
    }
    
    private var schedulingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Schedule toggle
            Toggle(isOn: $isScheduled) {
                Label("Schedule for today", systemImage: "calendar")
                    .font(.system(size: 15, weight: .medium))
            }
            .tint(accentColor)
            
            if isScheduled {
                // Time picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("Start Time")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppColors.textSecondary)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(hours, id: \.self) { hour in
                                hourPill(hour)
                            }
                        }
                    }
                }
                
                // Duration picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("Duration")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppColors.textSecondary)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(durations, id: \.self) { mins in
                                durationPill(mins)
                            }
                        }
                    }
                }
            }
        }
        .padding()
    }

    private var expectedTimeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Expected Time")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(AppColors.textSecondary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(durations, id: \.self) { mins in
                        durationPill(mins)
                    }
                }
            }
        }
        .padding()
    }

    private var deadlineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Has Deadline")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                Spacer()
                Toggle("", isOn: $hasDeadline)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tint(accentColor)
            }
            
            if hasDeadline {
                deadlineRow
            }
        }
        .padding()
    }
    
    private var deadlineRow: some View {
        Button {
            showDeadlinePicker = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(deadlineSummary)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppColors.textPrimary)
                    Text(deadlineRelative)
                        .font(.system(size: 11))
                        .foregroundStyle(AppColors.textTertiary)
                }
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.textTertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(AppColors.surface.opacity(colorScheme == .dark ? 0.35 : 0.2))
            )
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showDeadlinePicker) {
            DeadlinePickerSheet(title: "Deadline", selection: $deadline)
        }
    }
    
    private var deadlineSummary: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: deadline)
    }
    
    private var deadlineRelative: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.year, .month, .weekOfMonth, .day, .hour]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        let interval = deadline.timeIntervalSince(Date())
        if interval <= 0 {
            return "Due now"
        }
        return "In \(formatter.string(from: interval) ?? "0d")"
    }
    
    private func pillLabel(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(text)
                .font(.system(size: 14, weight: .semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.surface.opacity(0.35))
        )
        .foregroundStyle(AppColors.textPrimary)
    }
    
    private func hourPill(_ hour: Int) -> some View {
        let hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)
        let ampm = hour < 12 ? "AM" : "PM"
        let isSelected = selectedHour == hour
        
        return Button {
            selectedHour = hour
        } label: {
            Text("\(hour12) \(ampm)")
                .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? .white : AppColors.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? accentColor : (colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.05)))
                )
        }
        .buttonStyle(.plain)
    }
    
    private func durationPill(_ mins: Int) -> some View {
        let isSelected = durationMinutes == mins
        let label = mins < 60 ? "\(mins)m" : "\(mins/60)h\(mins % 60 > 0 ? " \(mins % 60)m" : "")"
        
        return Button {
            durationMinutes = mins
        } label: {
            Text(label)
                .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? .white : AppColors.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isSelected ? accentColor : (colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.05)))
                )
        }
        .buttonStyle(.plain)
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            if task.isCompleted == false {
                Button {
                    focusManager.setActiveTask(task, modelContext: modelContext)
                    focusManager.sessionType = .focus
                    focusManager.previewDuration(minutes: FocusDurationDefaults.minutes(for: .focus))
                    showFocusSession = true
                } label: {
                    Label("Start Focus", systemImage: "timer")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(accentColor)
                        )
                }
                .buttonStyle(.plain)
            }
            
            // Complete task button
            Button {
                task.isCompleted = true
                task.isInActiveStack = false
                task.completedAt = Date()
                modelContext.saveOrLog(operation: "save")
                
                // Play feedback
                FeedbackManager.shared.taskCompleted()
                
                dismiss()
            } label: {
                Label("Mark Complete", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppColors.success)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(AppColors.success.opacity(0.15))
                    )
            }
            .buttonStyle(.plain)
            
            // Remove from schedule (if scheduled)
            if task.scheduledStartTime != nil {
                Button {
                    task.scheduledDate = nil
                    task.scheduledStartTime = nil
                    task.scheduledEndTime = nil
                    modelContext.saveOrLog(operation: "save")
                    dismiss()
                } label: {
                    Label("Remove from Schedule", systemImage: "calendar.badge.minus")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppColors.error)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(AppColors.error.opacity(0.15))
                        )
                }
                .buttonStyle(.plain)
            }
            
            Button(role: .destructive) {
                showDeleteConfirmation = true
            } label: {
                Label("Delete Task", systemImage: "trash")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppColors.error)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(AppColors.error.opacity(0.15))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding()
    }
    
    private func saveChanges() {
        task.title = editedTitle
        task.contextTag = selectedContext
        task.priority = selectedPriority
        task.estimatedMinutes = durationMinutes
        task.dueDate = hasDeadline ? deadline : nil
        task.updatedAt = Date()
        
        if isScheduled {
            let calendar = Calendar.current
            task.scheduledDate = selectedDate
            task.scheduledStartTime = calendar.date(bySettingHour: selectedHour, minute: 0, second: 0, of: selectedDate)
            task.scheduledEndTime = task.scheduledStartTime?.addingTimeInterval(TimeInterval(durationMinutes * 60))
        } else {
            task.scheduledDate = nil
            task.scheduledStartTime = nil
            task.scheduledEndTime = nil
        }
        
        modelContext.saveOrLog(operation: "save")
    }
    
    private func deleteTask() {
        modelContext.delete(task)
        modelContext.saveOrLog(operation: "save")
        dismiss()
    }
}

// MARK: - Task Detail Sheet (Legacy)

struct TaskDetailSheet: View {
    let task: ProjectTask
    @ObservedObject var manager: TimeBlockManager
    // Pre-computed to avoid relationship faults
    let cachedAccentColor: Color
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var editedTitle: String = ""
    @State private var editedDuration: Int = 30
    @State private var selectedStartTime: Date = Date()
    @State private var hasDeadline = false
    @State private var deadline = Date().addingTimeInterval(7 * 24 * 60 * 60)
    @State private var showDeadlinePicker = false
    
    init(task: ProjectTask, manager: TimeBlockManager) {
        self.task = task
        self.manager = manager
        self.cachedAccentColor = task.project?.domain?.type.accentColor ?? AppColors.careerAccent
    }
    
    private var accentColor: Color {
        cachedAccentColor
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Task Details") {
                    TextField("Title", text: $editedTitle)
                    
                    if let project = task.project {
                        HStack {
                            Text("Project")
                            Spacer()
                            Text(project.title)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    }
                    
                    Picker("Priority", selection: .constant(task.priority)) {
                        ForEach(Priority.allCases, id: \.self) { priority in
                            Text(priority.rawValue.capitalized).tag(priority)
                        }
                    }
                    
                    Picker("Context", selection: .constant(task.contextTag)) {
                        ForEach(ContextTag.allCases, id: \.self) { tag in
                            Label(tag.rawValue.capitalized, systemImage: tag.icon).tag(tag)
                        }
                    }
                }
                
                Section("Schedule") {
                    DatePicker("Start Time", selection: $selectedStartTime, displayedComponents: .hourAndMinute)
                    
                    Stepper("Duration: \(editedDuration) min", value: $editedDuration, in: 15...240, step: 15)
                }
                
                Section("Deadline") {
                    HStack {
                        Text("Has Deadline")
                        Spacer()
                        Toggle("", isOn: $hasDeadline)
                            .labelsHidden()
                    }
                    if hasDeadline {
                        Button {
                            showDeadlinePicker = true
                        } label: {
                            HStack {
                                Text(deadlineSummary)
                                    .foregroundStyle(AppColors.textPrimary)
                                Spacer()
                                Text(deadlineRelative)
                                    .foregroundStyle(AppColors.textTertiary)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppColors.textTertiary)
                            }
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showDeadlinePicker, arrowEdge: .bottom) {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Deadline")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(AppColors.textPrimary)
                                DatePicker(
                                    "",
                                    selection: $deadline,
                                    displayedComponents: [.date, .hourAndMinute]
                                )
                                .labelsHidden()
                                .datePickerStyle(.graphical)
                            }
                            .padding()
                            .frame(minWidth: 300)
                            .background(AppColors.background)
                        }
                    }
                }
                
                Section {
                    Button {
                        manager.unscheduleTask(task)
                        dismiss()
                    } label: {
                        Label("Remove from Schedule", systemImage: "calendar.badge.minus")
                            .foregroundStyle(AppColors.error)
                    }
                    
                    Button {
                        task.complete()
                        dismiss()
                    } label: {
                        Label("Mark Complete", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(AppColors.success)
                    }
                }
            }
            .navigationTitle("Edit Task")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                        dismiss()
                    }
                }
            }
            .onAppear {
                editedTitle = task.title
                editedDuration = task.estimatedMinutes ?? 30
                selectedStartTime = task.scheduledStartTime ?? Date()
                if let due = task.dueDate {
                    hasDeadline = true
                    deadline = due
                }
            }
        }
        .frame(minWidth: 400, minHeight: 450)
    }
    
    private func saveChanges() {
        task.title = editedTitle
        task.estimatedMinutes = editedDuration
        manager.scheduleTask(task, at: selectedStartTime, duration: TimeInterval(editedDuration * 60))
        task.dueDate = hasDeadline ? deadline : nil
    }
    
    private var deadlineSummary: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: deadline)
    }
    
    private var deadlineRelative: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.year, .month, .weekOfMonth, .day, .hour]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        let interval = deadline.timeIntervalSince(Date())
        if interval <= 0 {
            return "Due now"
        }
        return "In \(formatter.string(from: interval) ?? "0d")"
    }
}

private struct DeadlinePickerSheet: View {
    let title: String
    @Binding var selection: Date
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Button("Done") { dismiss() }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.careerAccent)
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.top, AppSpacing.md)
            
            Divider()
                .overlay(AppColors.borderSubtle.opacity(0.6))
            
            DatePicker(
                "",
                selection: $selection,
                displayedComponents: [.date, .hourAndMinute]
            )
            .labelsHidden()
            .datePickerStyle(.graphical)
            .padding(AppSpacing.md)
            
            Spacer()
        }
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.8) : Color.white)
        )
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
