import WidgetKit
import SwiftUI

// MARK: - Focus Timer Complication

struct FocusComplicationEntry: TimelineEntry {
    let date: Date
    let isActive: Bool
    let isPaused: Bool
    let remainingSeconds: Int
    let totalSeconds: Int
    let taskTitle: String?
    let focusedMinutesToday: Int

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    var formattedRemaining: String {
        let m = remainingSeconds / 60
        let s = remainingSeconds % 60
        return String(format: "%d:%02d", m, s)
    }
}

struct FocusComplicationProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusComplicationEntry {
        FocusComplicationEntry(
            date: .now, isActive: true, isPaused: false,
            remainingSeconds: 1200, totalSeconds: 1500,
            taskTitle: "Deep Work", focusedMinutesToday: 45
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusComplicationEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusComplicationEntry>) -> Void) {
        let entry = makeEntry()

        // If focus is active, update more frequently
        let refreshMinutes = entry.isActive ? 1 : 15
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: refreshMinutes, to: .now)!
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func makeEntry() -> FocusComplicationEntry {
        let focus = ComplicationData.loadFocusState()
        return FocusComplicationEntry(
            date: .now,
            isActive: focus.isActive,
            isPaused: focus.isPaused,
            remainingSeconds: focus.remainingSeconds,
            totalSeconds: focus.totalSeconds,
            taskTitle: focus.taskTitle,
            focusedMinutesToday: focus.focusedMinutes
        )
    }
}

// MARK: - Widget Definition

struct FocusComplication: Widget {
    let kind = "FocusComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FocusComplicationProvider()) { entry in
            FocusComplicationView(entry: entry)
                .containerBackground(.black, for: .widget)
                .widgetURL(URL(string: "polymath-watch://focus"))
        }
        .configurationDisplayName("Focus Timer")
        .description("Track your focus sessions.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCorner
        ])
    }
}

// MARK: - Views

struct FocusComplicationView: View {
    let entry: FocusComplicationEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            circularView
        case .accessoryRectangular:
            rectangularView
        case .accessoryInline:
            inlineView
        case .accessoryCorner:
            cornerView
        default:
            circularView
        }
    }

    private var accentColor: Color {
        entry.isActive ? Color(hex: "5B5FE3") : .secondary
    }

    // MARK: - Circular: Countdown ring or total minutes

    private var circularView: some View {
        ZStack {
            if entry.isActive {
                Gauge(value: entry.progress) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 10))
                } currentValueLabel: {
                    Text(shortTime)
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .monospacedDigit()
                }
                .gaugeStyle(.accessoryCircular)
                .tint(accentColor)
            } else {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 12))
                    Text("\(entry.focusedMinutesToday)m")
                        .font(.system(.caption, design: .rounded, weight: .bold))
                }
            }
        }
    }

    // MARK: - Rectangular

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Image(systemName: "brain.head.profile")
                    .font(.caption2)
                Text("Focus")
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                Spacer()
                if entry.isPaused {
                    Text("Paused")
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(.orange)
                }
            }

            if entry.isActive {
                Text(entry.formattedRemaining)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(accentColor)

                Gauge(value: entry.progress) {
                    EmptyView()
                }
                .gaugeStyle(.accessoryLinear)
                .tint(accentColor)
            } else {
                Text("\(entry.focusedMinutesToday)m focused today")
                    .font(.system(.body, design: .rounded))

                Text("Tap to start a session")
                    .font(.system(.caption2, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Inline

    private var inlineView: some View {
        HStack(spacing: 4) {
            Image(systemName: "brain.head.profile")
            if entry.isActive {
                Text("Focus \(entry.formattedRemaining)")
            } else {
                Text("\(entry.focusedMinutesToday)m focused")
            }
        }
    }

    // MARK: - Corner

    private var cornerView: some View {
        Group {
            if entry.isActive {
                Text(shortTime)
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .monospacedDigit()
            } else {
                Image(systemName: "brain.head.profile")
            }
        }
        .widgetLabel {
            if entry.isActive {
                Gauge(value: entry.progress) {
                    Text("Focus")
                }
                .gaugeStyle(.accessoryLinear)
                .tint(accentColor)
            } else {
                Text("\(entry.focusedMinutesToday)m focused")
            }
        }
    }

    private var shortTime: String {
        let m = entry.remainingSeconds / 60
        return "\(m)m"
    }
}

#Preview(as: .accessoryCircular) {
    FocusComplication()
} timeline: {
    FocusComplicationEntry(
        date: .now, isActive: true, isPaused: false,
        remainingSeconds: 1200, totalSeconds: 1500,
        taskTitle: "Deep Work", focusedMinutesToday: 45
    )
    FocusComplicationEntry(
        date: .now, isActive: false, isPaused: false,
        remainingSeconds: 0, totalSeconds: 0,
        taskTitle: nil, focusedMinutesToday: 90
    )
}
