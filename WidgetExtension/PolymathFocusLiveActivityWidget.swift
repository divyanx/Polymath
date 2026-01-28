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
        GeometryReader { proxy in
            let isCompact = proxy.size.width < 360 || proxy.size.height < 120
            content(isCompact: isCompact)
                .padding(.vertical, isCompact ? 12 : 20)
                .padding(.horizontal, isCompact ? 16 : 22)
        }
        .activityBackgroundTint(Color(red: 0.06, green: 0.08, blue: 0.14).opacity(0.95))
        .activitySystemActionForegroundColor(.white)
        .widgetContainerBackground()
    }

    @ViewBuilder
    private func content(isCompact: Bool) -> some View {
        if isCompact {
            compactContent
        } else {
            HStack(alignment: .center, spacing: 18) {
                FocusBigTimerView(state: state)
                    .frame(width: 140, alignment: .leading)

                VStack(alignment: .leading, spacing: 10) {
                    titleStack
                    actionButtons
                }
                .frame(minHeight: 96, alignment: .center)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var compactContent: some View {
        HStack(alignment: .center, spacing: 12) {
            FocusBigTimerView(state: state, fontSize: 32, minScale: 0.75)
                .frame(width: 108, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                Text(state.taskTitle ?? "Focus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(state.isPaused ? "Session paused" : (state.isCancellable ? "Deep focus running" : "Locked focus running"))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)
            }

            Spacer(minLength: 6)

            HStack(spacing: 10) {
                compactActionButton(
                    title: state.isPaused ? "Resume" : "Pause",
                    systemImage: state.isPaused ? "play.fill" : "pause.fill",
                    style: .primary
                )
                compactActionButton(
                    title: "End",
                    systemImage: "xmark",
                    style: .secondary
                )
            }
        }
    }

    private var titleStack: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(state.taskTitle ?? "Focus")
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Text(state.isPaused ? "Session paused" : (state.isCancellable ? "Deep focus running" : "Locked focus running"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.9)
            
            if state.isCancellable == false {
                HStack(spacing: 6) {
                    Image(systemName: "lock.fill")
                        .font(.caption2.weight(.semibold))
                    Text("Locked to keep you in flow")
                        .font(.caption2)
                }
                .foregroundStyle(.white.opacity(0.65))
            }
        }
    }

    private var actionButtons: some View {
        ViewThatFits(in: .horizontal) {
            actionRow(size: .regular, spacing: 14)
            actionRow(size: .compact, spacing: 12)
            actionColumn(size: .compact, spacing: 10)
        }
    }

    private func actionRow(size: FocusLiveActivityActionPill.Size, spacing: CGFloat) -> some View {
        HStack(spacing: spacing) {
            actionButton(
                title: state.isPaused ? "Resume" : "Pause",
                systemImage: state.isPaused ? "play.fill" : "pause.fill",
                style: .primary,
                size: size
            )

            actionButton(
                title: "End",
                systemImage: "xmark",
                style: .secondary,
                size: size
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func actionColumn(size: FocusLiveActivityActionPill.Size, spacing: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            actionButton(
                title: state.isPaused ? "Resume" : "Pause",
                systemImage: state.isPaused ? "play.fill" : "pause.fill",
                style: .primary,
                size: size
            )

            actionButton(
                title: "End",
                systemImage: "xmark",
                style: .secondary,
                size: size
            )
        }
    }

    @ViewBuilder
    private func actionButton(title: String, systemImage: String, style: FocusLiveActivityActionPill.Style, size: FocusLiveActivityActionPill.Size) -> some View {
        if #available(iOS 17.0, *) {
            if title == "End" && state.isCancellable {
                Button(intent: FocusEndIntent(activityID: activityID)) {
                    FocusLiveActivityActionPill(title: title, systemImage: systemImage, style: style, size: size)
                }
                .buttonStyle(.plain)
            } else if title == "End" {
                FocusLiveActivityActionPill(title: "Locked", systemImage: "lock.fill", style: style, size: size)
            } else if state.isPaused {
                Button(intent: FocusResumeIntent(activityID: activityID)) {
                    FocusLiveActivityActionPill(title: title, systemImage: systemImage, style: style, size: size)
                }
                .buttonStyle(.plain)
            } else {
                Button(intent: FocusPauseIntent(activityID: activityID)) {
                    FocusLiveActivityActionPill(title: title, systemImage: systemImage, style: style, size: size)
                }
                .buttonStyle(.plain)
            }
        } else {
            FocusLiveActivityActionPill(title: title, systemImage: systemImage, style: style, size: size)
        }
    }

    @ViewBuilder
    private func compactActionButton(title: String, systemImage: String, style: FocusLiveActivityActionPill.Style) -> some View {
        if #available(iOS 17.0, *) {
            if title == "End" && state.isCancellable {
                Button(intent: FocusEndIntent(activityID: activityID)) {
                    FocusLiveActivityIconButton(systemImage: systemImage, style: style)
                }
                .buttonStyle(.plain)
            } else if title == "End" {
                FocusLiveActivityIconButton(systemImage: "lock.fill", style: style)
            } else if state.isPaused {
                Button(intent: FocusResumeIntent(activityID: activityID)) {
                    FocusLiveActivityIconButton(systemImage: systemImage, style: style)
                }
                .buttonStyle(.plain)
            } else {
                Button(intent: FocusPauseIntent(activityID: activityID)) {
                    FocusLiveActivityIconButton(systemImage: systemImage, style: style)
                }
                .buttonStyle(.plain)
            }
        } else {
            FocusLiveActivityIconButton(systemImage: systemImage, style: style)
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
    
    enum Size {
        case regular
        case compact
        case tiny
    }

    let title: String
    let systemImage: String
    let style: Style
    let size: Size

    var body: some View {
        let labelFont = Font.system(size: fontSize, weight: .semibold)
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(labelFont)
            Text(title)
                .font(labelFont)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, verticalPadding)
        .frame(minWidth: minWidth)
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

    private var fontSize: CGFloat {
        switch size {
        case .regular: return 18
        case .compact: return 16
        case .tiny: return 15
        }
    }

    private var horizontalPadding: CGFloat {
        switch size {
        case .regular: return 24
        case .compact: return 16
        case .tiny: return 12
        }
    }

    private var verticalPadding: CGFloat {
        switch size {
        case .regular: return 12
        case .compact: return 10
        case .tiny: return 8
        }
    }

    private var minWidth: CGFloat {
        switch size {
        case .regular: return 140
        case .compact: return 110
        case .tiny: return 96
        }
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
private struct FocusLiveActivityIconButton: View {
    let systemImage: String
    let style: FocusLiveActivityActionPill.Style

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 36, height: 36)
            .background(
                Circle()
                    .fill(backgroundFill)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 1)
                    )
            )
    }

    private var backgroundFill: Color {
        switch style {
        case .primary:
            return Color(red: 0.36, green: 0.37, blue: 0.89).opacity(0.9)
        case .secondary:
            return Color.white.opacity(0.16)
        }
    }
}

@available(iOS 16.2, *)
private struct FocusBigTimerView: View {
    let state: FocusLiveActivityAttributes.ContentState
    var fontSize: CGFloat = 40
    var minScale: CGFloat = 0.85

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
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(minScale)
        } else {
            Text(timerInterval: date...state.endDate, countsDown: true)
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(minScale)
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
