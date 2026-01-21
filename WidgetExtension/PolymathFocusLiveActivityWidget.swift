#if WIDGET_EXTENSION && canImport(WidgetKit) && os(iOS)
import WidgetKit
import SwiftUI
import ActivityKit

@available(iOS 16.2, *)
struct PolymathFocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusLiveActivityAttributes.self) { context in
            FocusLiveActivityView(state: context.state, activityID: context.activityID)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "brain.head.profile")
                        .foregroundStyle(.white)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.taskTitle ?? context.state.sessionName)
                        .font(.caption)
                        .foregroundStyle(.white)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    FocusLiveActivityTimerView(state: context.state)
                }
            } compactLeading: {
                Image(systemName: "brain.head.profile")
            } compactTrailing: {
                Text(timerText(for: context.state))
                    .font(.caption2)
            } minimal: {
                Image(systemName: "brain.head.profile")
            }
        }
    }
    
    private func timerText(for state: FocusLiveActivityAttributes.ContentState) -> String {
        let minutes = max(0, state.remainingSeconds / 60)
        return "\(minutes)m"
    }
}

@available(iOS 16.2, *)
private struct FocusLiveActivityView: View {
    let state: FocusLiveActivityAttributes.ContentState
    let activityID: String
    
    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            FocusBigTimerView(state: state)
                .frame(width: 140, alignment: .leading)

            VStack(alignment: .leading, spacing: 10) {
                Text(state.taskTitle ?? "Focus")
                    .font(.headline)
                    .foregroundStyle(.white)

                Text(state.isPaused ? "Session paused" : "Deep focus running")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))

                HStack(spacing: 14) {
                    actionButton(
                        title: state.isPaused ? "Resume" : "Pause",
                        systemImage: state.isPaused ? "play.fill" : "pause.fill",
                        style: .primary
                    )

                    actionButton(
                        title: "End",
                        systemImage: "xmark",
                        style: .secondary
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 96, alignment: .center)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 22)
        .activityBackgroundTint(Color(red: 0.06, green: 0.08, blue: 0.14).opacity(0.95))
        .activitySystemActionForegroundColor(.white)
        .widgetContainerBackground()
    }

    @ViewBuilder
    private func actionButton(title: String, systemImage: String, style: FocusLiveActivityActionPill.Style) -> some View {
        if #available(iOS 17.0, *) {
            if title == "End" {
                Button(intent: FocusEndIntent(activityID: activityID)) {
                    FocusLiveActivityActionPill(title: title, systemImage: systemImage, style: style)
                }
                .buttonStyle(.plain)
            } else if state.isPaused {
                Button(intent: FocusResumeIntent(activityID: activityID)) {
                    FocusLiveActivityActionPill(title: title, systemImage: systemImage, style: style)
                }
                .buttonStyle(.plain)
            } else {
                Button(intent: FocusPauseIntent(activityID: activityID)) {
                    FocusLiveActivityActionPill(title: title, systemImage: systemImage, style: style)
                }
                .buttonStyle(.plain)
            }
        } else {
            FocusLiveActivityActionPill(title: title, systemImage: systemImage, style: style)
        }
    }
}

@available(iOS 16.2, *)
private struct FocusLiveActivityTimerView: View {
    let state: FocusLiveActivityAttributes.ContentState
    
    var body: some View {
        if state.isPaused {
            Text("Paused")
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        } else {
            Text(timerInterval: Date()...state.endDate, countsDown: true)
                .font(.system(size: 30, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
    }
}

@available(iOS 16.2, *)
private struct FocusLiveActivityActionPill: View {
    enum Style {
        case primary
        case secondary
    }

    let title: String
    let systemImage: String
    let style: Style

    var body: some View {
        let labelFont = Font.system(size: 18, weight: .semibold)
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(labelFont)
            Text(title)
                .font(labelFont)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(minWidth: 140)
        .background(
            Capsule()
                .fill(backgroundFill)
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )
        )
        .shadow(color: shadowColor, radius: 8, x: 0, y: 4)
    }

    private var backgroundFill: Color {
        switch style {
        case .primary:
            return Color(red: 0.36, green: 0.37, blue: 0.89).opacity(0.9)
        case .secondary:
            return Color.white.opacity(0.16)
        }
    }

    private var shadowColor: Color {
        switch style {
        case .primary:
            return Color(red: 0.36, green: 0.37, blue: 0.89).opacity(0.35)
        case .secondary:
            return .clear
        }
    }
}

@available(iOS 16.2, *)
private struct FocusBigTimerView: View {
    let state: FocusLiveActivityAttributes.ContentState

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            timerText(at: context.date)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func timerText(at date: Date) -> some View {
        if state.isPaused {
            Text(timeString(from: state.remainingSeconds))
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        } else {
            Text(timerInterval: date...state.endDate, countsDown: true)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
    }

    private func timeString(from seconds: Int) -> String {
        let minutes = max(0, seconds) / 60
        let remainder = max(0, seconds) % 60
        return String(format: "%02d:%02d", minutes, remainder)
    }
}

private extension View {
    @ViewBuilder
    func widgetContainerBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(.fill.tertiary, for: .widget)
        } else {
            background(Color.clear)
        }
    }
}
#endif
