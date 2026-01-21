#if WIDGET_EXTENSION && canImport(WidgetKit) && (os(iOS) || os(macOS))
import SwiftUI
import WidgetKit

struct PolymathHabitsWidget: Widget {
    private let kind = "PolymathHabitsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PolymathSummaryProvider()) { entry in
            WidgetChrome {
                PolymathHabitsWidgetView(summary: entry.summary)
            }
        }
        .configurationDisplayName("Habits")
        .description("Completion progress and active habits.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct PolymathHabitsWidgetView: View {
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
        default:
            mediumLayout
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Habits")
                .font(.system(size: 14, weight: .semibold, design: .serif))
                .foregroundStyle(palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.9)

            ZStack {
                WidgetRing(progress: summary.habitProgress, tint: palette.accentA, lineWidth: 8)
                VStack(spacing: 2) {
                    Text("\(summary.habitsCompletedToday)")
                        .font(.system(size: 22, weight: .bold, design: .serif))
                        .foregroundStyle(palette.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                    Text("of \(summary.activeHabits)")
                        .font(.caption2)
                        .foregroundStyle(palette.mist)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            .frame(width: 72, height: 72)

            Spacer(minLength: 0)
        }
        .padding(12)
    }

    private var mediumLayout: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Habits")
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)

                Spacer(minLength: 0)

                Text("\(summary.habitsCompletedToday)/\(summary.activeHabits) today")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.mist)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            HStack(spacing: 14) {
                ZStack {
                    WidgetRing(progress: summary.habitProgress, tint: palette.accentA, lineWidth: 8)
                    Text("\(Int((summary.habitProgress * 100).rounded()))%")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundStyle(palette.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .frame(width: 70, height: 70)

                VStack(alignment: .leading, spacing: 10) {
                    metricRow(title: "Completed", value: summary.habitsCompletedToday, icon: "checkmark.circle", tint: palette.accentA)
                    metricRow(title: "Active", value: summary.activeHabits, icon: "flame.fill", tint: palette.accentB)
                }
            }
        }
        .padding(12)
    }

    private func metricRow(title: String, value: Int, icon: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.16))
                Image(systemName: icon)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 20, height: 20)

            Text(title)
                .font(.caption2)
                .foregroundStyle(palette.mist)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Spacer(minLength: 0)

            Text("\(value)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.ink)
                .monospacedDigit()
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(tint.opacity(0.16))
                )
        }
    }
}
#endif
