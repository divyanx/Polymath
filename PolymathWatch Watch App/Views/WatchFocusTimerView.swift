import SwiftUI

// MARK: - Watch Focus Timer
// Apple Focus app style with wheel picker

struct WatchFocusTimerView: View {
    @ObservedObject var session: WatchSessionManager
    @Binding var selectedTab: Int
    @Environment(\.isLuminanceReduced) var isLuminanceReduced

    @State private var selectedMinutes: Int = 25
    @State private var selectedType: WatchSessionType = .focus
    @State private var crownValue: Double = 25

    private var focusState: WatchFocusStateDTO {
        session.focusState
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if focusState.isActive {
                if isLuminanceReduced {
                    alwaysOnView
                } else {
                    activeSessionView
                }
            } else {
                setupView
            }

            if !isLuminanceReduced && !focusState.isActive {
                PageIndicator(selectedTab: $selectedTab)
                    .padding(.bottom, 4)
            }
        }
    }

    // MARK: - Setup View (Apple Timer style)

    private var setupView: some View {
        VStack(spacing: 0) {
            Spacer()

            // MARK: - Duration Ring
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.06), lineWidth: 8)

                Circle()
                    .trim(from: 0, to: min(Double(selectedMinutes) / 90.0, 1.0))
                    .stroke(
                        setupColor.opacity(0.6),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: selectedMinutes)

                VStack(spacing: -4) {
                    Text("\(selectedMinutes)")
                        .font(.system(size: 56, weight: .ultraLight, design: .rounded))
                        .monospacedDigit()
                        .tracking(-2)
                    Text("min")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 150, height: 150)
            .focusable()
            .digitalCrownRotation(
                $crownValue,
                from: 1, through: 120, by: 1,
                sensitivity: .medium,
                isContinuous: false,
                isHapticFeedbackEnabled: true
            )
            .onChange(of: crownValue) { _, newValue in
                selectedMinutes = Int(newValue)
            }

            Text("Rotate Crown to adjust")
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(.secondary)
                .padding(.top, 8)

            Spacer()

            // MARK: - Inline Focus Type Selector
            HStack(spacing: 6) {
                ForEach(WatchSessionType.allCases, id: \.self) { type in
                    Button {
                        guard selectedType != type else { return }
                        selectedType = type
                        selectedMinutes = defaultMinutes(for: type)
                        crownValue = Double(selectedMinutes)
                        WatchHaptics.tap()
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: iconFor(type))
                                .font(.system(size: 10, weight: .semibold))
                            Text(typeLabel(for: type))
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        .foregroundStyle(selectedType == type ? colorFor(type) : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(selectedType == type ? colorFor(type).opacity(0.18) : .white.opacity(0.03))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(selectedType == type ? colorFor(type).opacity(0.35) : .white.opacity(0.08), lineWidth: 0.6)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)

            // MARK: - Start Button
            Button {
                session.optimisticStartFocus(minutes: selectedMinutes, sessionType: selectedType)
                session.send(action: .startFocus(
                    minutes: selectedMinutes,
                    sessionType: selectedType.rawValue
                ))
                WatchHaptics.focusStart()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Start \(selectedType.rawValue)")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(setupColor)
            .padding(.horizontal, 12)
            .padding(.bottom, 28)
        }
    }

    // MARK: - Active Session (Workout-style fullscreen)

    private var activeSessionView: some View {
        GeometryReader { geo in
            ZStack {
                // Full-screen circular progress
                Circle()
                    .stroke(.white.opacity(0.05), lineWidth: 10)
                    .frame(width: geo.size.width - 20, height: geo.size.width - 20)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)

                Circle()
                    .trim(from: 0, to: focusState.progress)
                    .stroke(
                        sessionColor.opacity(0.8),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .frame(width: geo.size.width - 20, height: geo.size.width - 20)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: focusState.progress)

                VStack(spacing: 0) {
                    Spacer()

                    // Giant countdown numbers
                    Text(formatTime(focusState.remainingSeconds))
                        .font(.system(size: 52, weight: .ultraLight, design: .rounded))
                        .monospacedDigit()
                        .tracking(-1)

                    Spacer()

                    // Control strip at bottom
                    HStack(spacing: 0) {
                        // Pause/Resume
                        Button {
                            if focusState.isPaused {
                                session.optimisticResumeFocus()
                                session.send(action: .resumeFocus)
                                WatchHaptics.focusStart()
                            } else {
                                session.optimisticPauseFocus()
                                session.send(action: .pauseFocus)
                                WatchHaptics.focusPause()
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: focusState.isPaused ? "play.fill" : "pause.fill")
                                    .font(.system(size: 20, weight: .medium))
                                Text(focusState.isPaused ? "Resume" : "Pause")
                                    .font(.system(size: 9, weight: .medium, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(sessionColor)

                        Divider()
                            .frame(height: 32)
                            .opacity(0.2)

                        // Stop
                        Button {
                            session.optimisticStopFocus()
                            session.send(action: .stopFocus)
                            WatchHaptics.focusPause()
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: "stop.fill")
                                    .font(.system(size: 20, weight: .medium))
                                Text("End")
                                    .font(.system(size: 9, weight: .medium, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.red)
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                }
            }
        }
    }

    // MARK: - Always-On View

    private var alwaysOnView: some View {
        GeometryReader { geo in
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.03), lineWidth: 8)
                    .frame(width: geo.size.width - 20, height: geo.size.width - 20)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)

                Circle()
                    .trim(from: 0, to: focusState.progress)
                    .stroke(
                        sessionColor.opacity(0.3),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: geo.size.width - 20, height: geo.size.width - 20)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    .rotationEffect(.degrees(-90))

                Text(formatTime(focusState.remainingSeconds))
                    .font(.system(size: 44, weight: .ultraLight, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.3))
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
    }

    // MARK: - Helpers

    private var sessionColor: Color {
        colorFor(focusState.sessionType)
    }

    private var setupColor: Color {
        colorFor(selectedType)
    }

    private func colorFor(_ type: WatchSessionType) -> Color {
        switch type {
        case .focus: return WatchColors.career
        case .shortBreak: return WatchColors.fitness
        case .longBreak: return WatchColors.academic
        }
    }

    private func iconFor(_ type: WatchSessionType) -> String {
        switch type {
        case .focus: return "brain.head.profile"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak: return "moon.stars.fill"
        }
    }

    private func typeLabel(for type: WatchSessionType) -> String {
        switch type {
        case .focus: return "Focus"
        case .shortBreak: return "Short"
        case .longBreak: return "Long"
        }
    }

    private func defaultMinutes(for type: WatchSessionType) -> Int {
        switch type {
        case .focus: return 25
        case .shortBreak: return 5
        case .longBreak: return 15
        }
    }

    private func formatTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }
}
