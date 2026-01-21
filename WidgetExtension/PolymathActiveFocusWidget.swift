#if WIDGET_EXTENSION && canImport(WidgetKit) && (os(iOS) || os(macOS))
import SwiftUI
import WidgetKit

struct PolymathActiveFocusEntry: TimelineEntry {
    let date: Date
    let state: FocusWidgetState
}

struct PolymathActiveFocusProvider: TimelineProvider {
    func placeholder(in context: Context) -> PolymathActiveFocusEntry {
        PolymathActiveFocusEntry(date: Date(), state: .empty)
    }
    
    func getSnapshot(in context: Context, completion: @escaping (PolymathActiveFocusEntry) -> Void) {
        let state = WidgetDataStore.loadFocusState()
        completion(PolymathActiveFocusEntry(date: Date(), state: state))
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<PolymathActiveFocusEntry>) -> Void) {
        let state = WidgetDataStore.loadFocusState()
        let entry = PolymathActiveFocusEntry(date: Date(), state: state)
        let refreshMinutes = state.isActive ? 1 : 15
        let refreshDate = Calendar.current.date(byAdding: .minute, value: refreshMinutes, to: Date()) ?? Date().addingTimeInterval(TimeInterval(refreshMinutes * 60))
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }
}

struct PolymathActiveFocusWidget: Widget {
    private let kind = "PolymathActiveFocusWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PolymathActiveFocusProvider()) { entry in
            WidgetChrome {
                PolymathActiveFocusWidgetView(state: entry.state)
            }
        }
        .configurationDisplayName("Active Focus")
        .description("See your current focus session and task time.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct PolymathActiveFocusWidgetView: View {
    let state: FocusWidgetState
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    
    private var palette: WidgetPalette {
        WidgetPalette(colorScheme: colorScheme)
    }
    
    var body: some View {
        switch family {
        case .systemSmall:
            smallLayout
        default:
            mediumLayout
        }
    }
    
    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            
            if state.isActive {
                taskTitle
                timerRow
                focusProgressBar
            } else {
                idleState
            }
            
            Spacer(minLength: 0)
        }
        .padding(12)
    }
    
    private var mediumLayout: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                header
                taskTitle
                if state.isActive {
                    timerRow
                } else {
                    idleState
                }
                Spacer(minLength: 0)
            }
            
            VStack(alignment: .leading, spacing: 10) {
                if state.isActive {
                    focusProgressBar
                    focusDetail
                } else {
                    idleState
                }
                Spacer(minLength: 0)
            }
        }
        .padding(12)
    }
    
    private var header: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(state.isActive ? palette.accentA : palette.mist)
                .frame(width: 6, height: 6)
            Text("Focus")
                .font(.system(size: 13, weight: .semibold, design: .serif))
                .foregroundStyle(palette.ink)
        }
    }
    
    private var taskTitle: some View {
        Text(state.taskTitle ?? "No active task")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(palette.ink)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
    }
    
    private var timerRow: some View {
        Group {
            if state.isActive {
                if state.isPaused {
                    Text("Paused")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.mist)
                } else {
                    Text(timerInterval: Date()...endDate, countsDown: true)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.ink)
                        .monospacedDigit()
                }
            }
        }
    }
    
    private var focusProgressBar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(palette.cardFill)
                    .overlay(
                        Capsule()
                            .stroke(palette.cardStroke, lineWidth: 1)
                    )
                
                Capsule()
                    .fill(palette.accentA)
                    .frame(width: proxy.size.width * progress.clamped01)
            }
        }
        .frame(height: 8)
    }
    
    private var focusDetail: some View {
        HStack {
            Text("Focused \(state.focusedMinutes)m")
                .font(.caption2)
                .foregroundStyle(palette.mist)
            Spacer(minLength: 0)
            Text("Expected \(expectedText)")
                .font(.caption2)
                .foregroundStyle(palette.mist)
        }
    }
    
    private var idleState: some View {
        Text("Start a focus session to track time.")
            .font(.caption)
            .foregroundStyle(palette.mist)
            .lineLimit(2)
    }

    private var expectedText: String {
        state.expectedMinutes.map { "\($0)m" } ?? "—"
    }
    
    private var progress: Double {
        guard state.totalSeconds > 0 else { return 0 }
        let remaining = Double(max(0, state.remainingSeconds))
        let total = Double(state.totalSeconds)
        return 1.0 - (remaining / total)
    }
    
    private var endDate: Date {
        Date().addingTimeInterval(TimeInterval(max(0, state.remainingSeconds)))
    }
}
#endif
