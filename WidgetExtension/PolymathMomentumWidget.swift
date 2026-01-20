#if WIDGET_EXTENSION && canImport(WidgetKit) && (os(iOS) || os(macOS))
import SwiftUI
import WidgetKit

struct PolymathMomentumWidget: Widget {
    private let kind = "PolymathMomentumWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PolymathSummaryProvider()) { entry in
            WidgetChrome {
                PolymathMomentumWidgetView(summary: entry.summary)
            }
        }
        .configurationDisplayName("Momentum")
        .description("A quick read on progress and overdue load.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct PolymathMomentumWidgetView: View {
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
            Text("Momentum")
                .font(.system(size: 14, weight: .semibold, design: .serif))
                .foregroundStyle(palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.9)

            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    WidgetRing(progress: Double(summary.momentumScore) / 100, tint: palette.accentA, lineWidth: 7)
                    Text("\(summary.momentumScore)")
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundStyle(palette.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(width: 54, height: 54)

                VStack(alignment: .leading, spacing: 6) {
                    metricChip(title: "Due Today", value: summary.tasksDueToday, tint: palette.accentB)
                    metricChip(title: "Overdue", value: summary.tasksOverdue, tint: palette.accentC)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
    }

    private var mediumLayout: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Momentum")
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)

                ZStack {
                    WidgetRing(progress: Double(summary.momentumScore) / 100, tint: palette.accentA, lineWidth: 8)
                    VStack(spacing: 2) {
                        Text("\(summary.momentumScore)")
                            .font(.system(size: 26, weight: .bold, design: .serif))
                            .foregroundStyle(palette.ink)
                            .monospacedDigit()
                            .lineLimit(1)
                        Text("Score")
                            .font(.caption2)
                            .foregroundStyle(palette.mist)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                .frame(width: 78, height: 78)
            }
            .padding(12)
            .background(cardBackground)

            VStack(alignment: .leading, spacing: 10) {
                Text("Tasks")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)

                metricRow(title: "Due Today", value: summary.tasksDueToday, icon: "calendar", tint: palette.accentB)
                metricRow(title: "Overdue", value: summary.tasksOverdue, icon: "exclamationmark.triangle", tint: palette.accentC)

                Spacer(minLength: 0)
            }
            .padding(12)
            .background(cardBackground)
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

    private func metricChip(title: String, value: Int, tint: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(tint.opacity(0.18))
                .frame(width: 6, height: 6)
            Text(title)
                .font(.caption2)
                .foregroundStyle(palette.mist)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Text("\(value)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.ink)
                .monospacedDigit()
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(tint.opacity(0.12))
        )
        .frame(maxWidth: .infinity, alignment: .leading)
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
        }
    }
}
#endif
