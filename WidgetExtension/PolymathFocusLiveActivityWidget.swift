#if WIDGET_EXTENSION && canImport(WidgetKit) && os(iOS)
import WidgetKit
import SwiftUI
import ActivityKit

@available(iOS 16.2, *)
struct PolymathFocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusLiveActivityAttributes.self) { context in
            FocusLiveActivityView(state: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "brain.head.profile")
                        .foregroundStyle(.white)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.sessionName)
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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(state.sessionName)
                .font(.headline)
            
            FocusLiveActivityTimerView(state: state)
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.8))
        .activitySystemActionForegroundColor(.white)
        .widgetContainerBackground()
    }
}

@available(iOS 16.2, *)
private struct FocusLiveActivityTimerView: View {
    let state: FocusLiveActivityAttributes.ContentState
    
    var body: some View {
        if state.isPaused {
            Text("Paused")
                .font(.caption)
        } else {
            Text(timerInterval: Date()...state.endDate, countsDown: true)
                .font(.caption.monospacedDigit())
        }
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
