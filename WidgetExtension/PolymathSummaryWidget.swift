#if WIDGET_EXTENSION && canImport(WidgetKit) && (os(iOS) || os(macOS))
import SwiftUI
import WidgetKit

struct PolymathSummaryEntry: TimelineEntry {
    let date: Date
    let summary: WidgetSummary
}

struct PolymathSummaryProvider: TimelineProvider {
    func placeholder(in context: Context) -> PolymathSummaryEntry {
        PolymathSummaryEntry(date: Date(), summary: .empty)
    }
    
    func getSnapshot(in context: Context, completion: @escaping (PolymathSummaryEntry) -> Void) {
        let summary = WidgetDataStore.loadSummary()
        completion(PolymathSummaryEntry(date: Date(), summary: summary))
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<PolymathSummaryEntry>) -> Void) {
        let summary = WidgetDataStore.loadSummary()
        let entry = PolymathSummaryEntry(date: Date(), summary: summary)
        let refreshDate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }
}

struct PolymathSummaryWidget: Widget {
    private let kind = "PolymathSummaryWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PolymathSummaryProvider()) { entry in
            WidgetChrome {
                PolymathSummaryWidgetView(summary: entry.summary)
            }
        }
        .configurationDisplayName("Today Summary")
        .description("Quick glance at tasks and habits for today.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct PolymathSummaryWidgetView: View {
    let summary: WidgetSummary
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme

    private var palette: WidgetPalette {
        WidgetPalette(colorScheme: colorScheme)
    }
    
    var body: some View {
        switch family {
        case .systemSmall:
            smallLayout
        case .systemMedium:
            mediumLayout
        default:
            largeLayout
        }
    }
    
    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Today")
                    .font(.system(size: 13, weight: .semibold, design: .serif))
                    .foregroundStyle(palette.ink)
                    .minimumScaleFactor(0.9)
            }
            .lineLimit(1)

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Due Today")
                        .font(.caption2)
                        .foregroundStyle(palette.mist)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("\(summary.tasksDueToday)")
                        .font(.system(size: 26, weight: .bold, design: .serif))
                        .foregroundStyle(palette.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                ZStack {
                    WidgetRing(progress: summary.habitProgress, tint: palette.accentA, lineWidth: 6)
                    Text("\(Int((summary.habitProgress * 100).rounded()))%")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .frame(width: 46, height: 46)
            }

            badge(text: "Overdue \(summary.tasksOverdue)", tint: palette.accentC)

            Spacer(minLength: 0)
        }
        .padding(12)
    }
    
    private var mediumLayout: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                sectionHeader(title: "Tasks", tint: palette.accentB)
                metricRow(title: "Due Today", value: summary.tasksDueToday, systemImage: "calendar", tint: palette.accentB)
                metricRow(title: "Overdue", value: summary.tasksOverdue, systemImage: "exclamationmark.triangle", tint: palette.accentC)
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(cardBackground)

            VStack(alignment: .leading, spacing: 10) {
                sectionHeader(title: "Habits", tint: palette.accentA)
                metricRow(title: "Completed", value: summary.habitsCompletedToday, systemImage: "checkmark.circle", tint: palette.accentA, total: summary.activeHabits)
                metricRow(title: "Active", value: summary.activeHabits, systemImage: "flame.fill", tint: palette.accentB)
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(cardBackground)
        }
        .padding(12)
    }
    
    private var largeLayout: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Polymath Today")
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(palette.ink)
                    .minimumScaleFactor(0.9)
            }
            .lineLimit(1)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    sectionHeader(title: "Tasks", tint: palette.accentB)
                    metricRow(title: "Due Today", value: summary.tasksDueToday, systemImage: "calendar", tint: palette.accentB)
                    metricRow(title: "Overdue", value: summary.tasksOverdue, systemImage: "exclamationmark.triangle", tint: palette.accentC)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(cardBackground)

                VStack(alignment: .leading, spacing: 10) {
                    sectionHeader(title: "Habits", tint: palette.accentA)
                    metricRow(title: "Completed", value: summary.habitsCompletedToday, systemImage: "checkmark.circle", tint: palette.accentA, total: summary.activeHabits)
                    metricRow(title: "Active", value: summary.activeHabits, systemImage: "flame.fill", tint: palette.accentB)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(cardBackground)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Habits Progress")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                    Spacer()
                    Text("\(summary.habitsCompletedToday)/\(summary.activeHabits)")
                        .font(.caption2)
                        .foregroundStyle(palette.mist)
                        .monospacedDigit()
                        .lineLimit(1)
                }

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
                            .frame(width: proxy.size.width * summary.habitProgress.clamped01)
                    }
                }
                .frame(height: 10)
            }
            .padding(.horizontal, 6)

            Spacer(minLength: 0)
        }
        .padding(12)
    }
    
    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(palette.cardFill)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(palette.cardStroke, lineWidth: 1)
            )
    }

    private func sectionHeader(title: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Capsule()
                .fill(tint)
                .frame(width: 16, height: 3)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.9)
        }
    }

    private func badge(text: String, tint: Color) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(palette.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(tint.opacity(0.16))
            )
    }

    private func metricRow(title: String, value: Int, systemImage: String, tint: Color, total: Int? = nil) -> some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.16))
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 20, height: 20)

            Text(title)
                .font(.caption2)
                .foregroundStyle(palette.mist)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 0)

            if let total {
                Text("\(value)/\(max(total, 0))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .monospacedDigit()
                    .lineLimit(1)
            } else {
                Text("\(value)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .monospacedDigit()
                    .lineLimit(1)
            }
        }
    }
}
#endif
