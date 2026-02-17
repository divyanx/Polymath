import SwiftUI

struct FocusSessionView: View {
    @ObservedObject var manager: FocusSessionManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedDurationMinutes = FocusDurationDefaults.minutes(for: .focus)
    @State private var selectedCancellable = FocusDurationDefaults.cancellableDefault
    
    var body: some View {
        Group {
            #if os(macOS)
            macBody
            #else
            iosBody
            #endif
        }
        .frame(minWidth: 320, minHeight: 450)
        .onAppear {
            syncDurationSelection(for: manager.sessionType)
            syncCancellableSelection()
        }
        .onChange(of: manager.sessionType) { _, newValue in
            syncDurationSelection(for: newValue)
        }
        .onChange(of: selectedDurationMinutes) { _, newValue in
            manager.previewDuration(minutes: newValue)
        }
    }

    private var iosBody: some View {
        GeometryReader { geometry in
            let availableHeight = geometry.size.height
            let timerSize = adaptiveTimerSize(for: availableHeight)
            
            ZStack {
                AppColors.background
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    headerRow
                        .padding(.horizontal, AppSpacing.lg)
                        .padding(.top, AppSpacing.md)
                    
                    // Main content - centered with minimal spacers
                    Spacer(minLength: 8)
                    
                    VStack(spacing: AppSpacing.sm) {
                        if manager.activeTaskTitle?.isEmpty == false {
                            taskSummary
                                .padding(.horizontal, AppSpacing.lg)
                        }
                        
                        // Adaptive timer
                        VStack(spacing: 6) {
                            timerRing(size: timerSize, lineWidth: timerSize > 200 ? 8 : 6)
                            sessionIndicator
                        }
                    }
                    
                    Spacer(minLength: 8)
                    
                    // Bottom controls
                    VStack(spacing: AppSpacing.lg) {
                        if manager.isActive {
                            activeControls
                        } else {
                            startControls
                        }
                    }
                    .padding(.horizontal, AppSpacing.lg)
                    .padding(.bottom, AppSpacing.lg)
                }
            }
        }
    }
    
    // Calculate adaptive timer size based on screen height
    private func adaptiveTimerSize(for screenHeight: CGFloat) -> CGFloat {
        // iPhone 16e and similar compact devices: ~667-750pt height
        // Standard iPhones: ~800-900pt height  
        // Plus/Max iPhones: ~900+pt height
        switch screenHeight {
        case ..<700:
            return 180  // Very compact (iPhone SE, 16e)
        case 700..<800:
            return 200  // Compact
        case 800..<900:
            return 240  // Standard
        default:
            return 260  // Large devices
        }
    }

    #if os(macOS)
    private var macBody: some View {
        ScrollView(.vertical) {
            VStack(spacing: AppSpacing.lg) {
                macHeader
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: AppSpacing.xl) {
                        leftColumn
                        rightColumn
                    }
                    VStack(spacing: AppSpacing.xl) {
                        leftColumn
                        rightColumn
                    }
                }
            }
            .padding(AppSpacing.xl)
            .frame(maxWidth: 860, alignment: .center)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.xl)
                    .fill(AppColors.surface.opacity(0.35))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.xl)
                            .stroke(AppColors.borderSubtle.opacity(0.8), lineWidth: 1)
                    )
            )
        }
        .background(AppColors.background)
        .frame(minWidth: 520, minHeight: 520)
    }
    #endif

    #if os(macOS)
    private var leftColumn: some View {
        macCard {
            VStack(spacing: AppSpacing.lg) {
                if manager.activeTaskTitle?.isEmpty == false {
                    taskSummary
                }
                timerRing(size: 180, lineWidth: 10)
                sessionIndicator
            }
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 280, maxWidth: 340)
    }

    private var rightColumn: some View {
        macCard {
            VStack(spacing: AppSpacing.lg) {
                if manager.isActive {
                    activeControls
                } else {
                    startControls
                }
            }
        }
        .frame(maxWidth: 420)
    }

    private var macHeader: some View {
        HStack {
            Text("Focus Session")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(AppColors.textTertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.top, AppSpacing.sm)
    }

    private func macCard<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .fill(AppColors.surface.opacity(0.45))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.lg)
                            .stroke(AppColors.borderSubtle.opacity(0.7), lineWidth: 1)
                    )
            )
    }
    #endif

    private var headerRow: some View {
        HStack {
            Text("Focus Session")
                .font(.system(size: 17, weight: .semibold))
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
    }

    private var taskSummary: some View {
        Group {
            if let taskTitle = manager.activeTaskTitle, taskTitle.isEmpty == false {
                VStack(spacing: 4) {
                    Text(taskTitle)
                        .font(.system(size: 14, weight: .semibold))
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
        }
    }

    private var timerCard: some View {
        VStack(spacing: AppSpacing.md) {
            timerRing(size: 200, lineWidth: 8)
            sessionIndicator
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.surface.opacity(0.4))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(AppColors.borderSubtle.opacity(0.6), lineWidth: 1)
                )
        )
    }

    private func timerRing(size: CGFloat, lineWidth: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(AppColors.borderSubtle, lineWidth: lineWidth)
                .frame(width: size, height: size)
            
            Circle()
                .trim(from: 0, to: manager.progress)
                .stroke(
                    manager.sessionType.color,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.3), value: manager.progress)
            
            VStack(spacing: 8) {
                Image(systemName: manager.sessionType.icon)
                    .font(.system(size: size > 190 ? 28 : 24))
                    .foregroundStyle(manager.sessionType.color)
                
                Text(manager.formattedTime)
                    .font(.system(size: size > 190 ? 48 : 40, weight: .bold, design: .monospaced))
                    .foregroundStyle(AppColors.textPrimary)
                
                Text(manager.sessionType.rawValue)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }

    private var sessionIndicator: some View {
        VStack(spacing: AppSpacing.xs) {
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .fill(index < manager.completedSessions % 4 ? AppColors.careerAccent : AppColors.surface)
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.top, AppSpacing.sm)
            
            Text("\(manager.completedSessions) sessions completed today")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textTertiary)
        }
    }

    private var cardBackground: Color {
        colorScheme == .dark ? AppColors.surface.opacity(0.3) : Color.white
    }

    private var cardBorder: Color {
        colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }
    
    private var activeControls: some View {
        VStack(spacing: AppSpacing.md) {
            HStack(spacing: AppSpacing.lg) {
                if manager.isCancellable {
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
                } else {
                    Image(systemName: "lock.fill")
                        .font(.title2)
                        .foregroundStyle(AppColors.textTertiary)
                        .frame(width: 50, height: 50)
                        .background(
                            Circle()
                                .fill(AppColors.surface.opacity(0.5))
                        )
                        .accessibilityLabel("Cancel disabled")
                }
                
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
                
                if manager.isCancellable {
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
                } else {
                    Image(systemName: "lock.fill")
                        .font(.title2)
                        .foregroundStyle(AppColors.textTertiary)
                        .frame(width: 50, height: 50)
                        .background(
                            Circle()
                                .fill(AppColors.surface.opacity(0.5))
                        )
                        .accessibilityLabel("Skip disabled")
                }
            }
            
            if manager.isCancellable == false {
                Text("Locked session to reduce context switching")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }
    
    private var startControls: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Session type picker
            HStack(spacing: AppSpacing.sm) {
                ForEach(FocusSessionManager.SessionType.allCases, id: \.self) { type in
                    Button {
                        manager.sessionType = type
                    } label: {
                        Text(type.rawValue)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(manager.sessionType == type ? .white : AppColors.textSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity)
                            .background(
                                Capsule()
                                    .fill(manager.sessionType == type ? type.color : AppColors.surface.opacity(0.25))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            
            durationSelector
            cancellableSelector
            
            // Start button
            Button {
                manager.startSession(
                    type: manager.sessionType,
                    durationMinutes: selectedDurationMinutes,
                    cancellable: selectedCancellable
                )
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var durationSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Duration")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppColors.textSecondary)
                Spacer()
                Text("\(selectedDurationMinutes) min")
                    .font(AppTypography.mono)
                    .foregroundStyle(AppColors.textPrimary)
            }
            
            DurationSlider(
                range: FocusDurationDefaults.range(for: manager.sessionType),
                value: $selectedDurationMinutes,
                accentColor: manager.sessionType.color
            )
            .frame(height: 28)
            
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(durationPresets(for: manager.sessionType), id: \.self) { preset in
                            Button {
                                selectedDurationMinutes = preset
                            } label: {
                                Text("\(preset)m")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(selectedDurationMinutes == preset ? .white : AppColors.textSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(
                                        Capsule()
                                            .fill(selectedDurationMinutes == preset ? manager.sessionType.color : AppColors.surface.opacity(0.4))
                                    )
                            }
                            .buttonStyle(.plain)
                            .id(preset)
                        }
                    }
                }
                .onAppear {
                    if let target = closestPreset(to: selectedDurationMinutes, in: durationPresets(for: manager.sessionType)) {
                        proxy.scrollTo(target, anchor: .center)
                    }
                }
                .onChange(of: manager.sessionType) { _, _ in
                    if let target = closestPreset(to: selectedDurationMinutes, in: durationPresets(for: manager.sessionType)) {
                        proxy.scrollTo(target, anchor: .center)
                    }
                }
                .onChange(of: selectedDurationMinutes) { _, newValue in
                    if let target = closestPreset(to: newValue, in: durationPresets(for: manager.sessionType)) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo(target, anchor: .center)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, AppSpacing.sm)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(AppColors.surface.opacity(0.45))
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .stroke(AppColors.borderSubtle.opacity(0.5), lineWidth: 1)
                )
        )
    }
    
    private var cancellableSelector: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Allow stopping and skipping", isOn: $selectedCancellable)
                .font(AppTypography.caption)
                .tint(AppColors.careerAccent)
            
            Text(selectedCancellable ? "You can stop or skip this session." : "Locks stop/skip to keep you in flow.")
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
                .padding(.leading, 2)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func syncDurationSelection(for type: FocusSessionManager.SessionType) {
        let defaultMinutes = FocusDurationDefaults.minutes(for: type)
        selectedDurationMinutes = defaultMinutes
        manager.previewDuration(minutes: defaultMinutes)
    }
    
    private func syncCancellableSelection() {
        selectedCancellable = FocusDurationDefaults.cancellableDefault
    }

    private func durationPresets(for type: FocusSessionManager.SessionType) -> [Int] {
        let base: [Int]
        switch type {
        case .focus:
            base = [15, 25, 35, 45, 60, 90, 120, 150, 180, 240]
        case .shortBreak:
            base = [5, 10, 15, 20, 30, 45, 60]
        case .longBreak:
            base = [15, 20, 30, 45, 60, 90, 120]
        }
        let range = FocusDurationDefaults.range(for: type)
        let filtered = base.filter { range.contains($0) }
        var result = filtered
        if range.contains(range.upperBound), result.contains(range.upperBound) == false {
            result.append(range.upperBound)
        }
        return result.sorted()
    }
    
    private func closestPreset(to value: Int, in presets: [Int]) -> Int? {
        guard let first = presets.first else { return nil }
        var closest = first
        var bestDistance = abs(first - value)
        for preset in presets.dropFirst() {
            let distance = abs(preset - value)
            if distance < bestDistance {
                bestDistance = distance
                closest = preset
            }
        }
        return closest
    }
}

private struct DurationSlider: View {
    let range: ClosedRange<Int>
    @Binding var value: Int
    let accentColor: Color
    
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let step = CGFloat(FocusDurationDefaults.step)
            let minValue = CGFloat(range.lowerBound)
            let maxValue = CGFloat(range.upperBound)
            let fraction = (CGFloat(value) - minValue) / max(1, (maxValue - minValue))
            let knobX = max(0, min(width, width * fraction))
            
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AppColors.surface.opacity(0.6))
                    .frame(height: 8)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [accentColor.opacity(0.9), accentColor.opacity(0.4)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(6, knobX))
                    .frame(height: 8)
                
                HStack(spacing: 0) {
                    ForEach(0..<5, id: \.self) { index in
                        Rectangle()
                            .fill(Color.white.opacity(index == 0 || index == 4 ? 0.3 : 0.12))
                            .frame(width: 2, height: index == 0 || index == 4 ? 12 : 8)
                        Spacer()
                    }
                }
                .padding(.horizontal, 8)
                
                Circle()
                    .fill(Color.white)
                    .frame(width: 18, height: 18)
                    .shadow(color: accentColor.opacity(0.35), radius: 4, x: 0, y: 2)
                    .offset(x: knobX - 9)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let clampedX = max(0, min(width, gesture.location.x))
                        let raw = minValue + (clampedX / max(1, width)) * (maxValue - minValue)
                        let rounded = (raw / step).rounded() * step
                        value = Int(min(max(rounded, minValue), maxValue))
                    }
            )
        }
    }
}

#Preview {
    FocusSessionView(manager: FocusSessionManager())
}
